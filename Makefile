# Arduino libraries go in build/arduino, so this never touches the ones you already have.
export ARDUINO_DIRECTORIES_USER := $(CURDIR)/build/arduino

ESP32 = $(shell arduino-cli config get directories.data)/packages/esp32
BOARD := esp32:esp32:esp32c3:CDCOnBoot=cdc
CORE_VERSION := 2.0.17
PORT ?= $(firstword $(wildcard /dev/cu.usbmodem* /dev/ttyACM*))

SKETCH := firmware/open-gesture-control
COMPILED := build/firmware/open-gesture-control.ino
IMAGE := build/open-gesture-control.bin
KEYBOARD := $(ARDUINO_DIRECTORIES_USER)/libraries/ESP32-BLE-Keyboard

CASE := models/open-gesture-control.scad
STLS := $(addprefix models/stl/,shell.stl back.stl fit_test.stl)
PIECES := shell back c3_pcb c3_metal c3_dark c3_gold c3_led s_pcb s_chip s_lens s_dark s_gold

.PHONY: test setup firmware flash image monitor stl pieces

test:
	@mkdir -p build
	$(CXX) -std=c++11 -Wall -Wextra -Werror tests/circle_tracker_test.cpp -o build/circle_tracker_test
	./build/circle_tracker_test

setup: $(KEYBOARD)
	arduino-cli core install esp32:esp32@$(CORE_VERSION)
	arduino-cli lib install "RevEng PAJ7620@1.5.0"

$(KEYBOARD):
	git clone --quiet https://github.com/T-vK/ESP32-BLE-Keyboard $@
	git -C $@ checkout --quiet b7aaf9b
	git -C $@ apply $(CURDIR)/firmware/patches/ble-keyboard-pairing.patch

# The compiler writes source paths into the firmware. The prefix map keeps your home folder out of it.
firmware:
	arduino-cli compile --fqbn $(BOARD) --output-dir build/firmware \
		--build-property "compiler.cpp.extra_flags=-fmacro-prefix-map=$(ESP32)=esp32" $(SKETCH)

flash: firmware
	arduino-cli upload --port $(PORT) --fqbn $(BOARD) --input-dir build/firmware

# One file with the bootloader, the partition table and the sketch, to flash at address 0x0.
image: ESPTOOL_FOLDER = $(ESP32)/tools/esptool_py/*
image: ESPTOOL = $(or $(addprefix python3 ,$(wildcard $(ESPTOOL_FOLDER)/esptool.py)),$(wildcard $(ESPTOOL_FOLDER)/esptool))
image: firmware
	$(ESPTOOL) --chip esp32c3 merge_bin -o $(IMAGE) \
		--flash_mode dio --flash_freq 80m --flash_size 4MB \
		0x0 $(COMPILED).bootloader.bin \
		0x8000 $(COMPILED).partitions.bin \
		0xe000 $(ESP32)/hardware/esp32/$(CORE_VERSION)/tools/partitions/boot_app0.bin \
		0x10000 $(COMPILED).bin

monitor:
	uv run tools/monitor.py

stl: $(STLS)

models/stl/%.stl: $(CASE)
	openscad --export-format binstl -D 'part="$*"' -o $@ $<

# Every piece of the finished box as its own file, for 3D scenes.
pieces: $(PIECES:%=build/pieces/%.stl)

build/pieces/%.stl: models/assembly.scad $(CASE)
	@mkdir -p $(@D)
	openscad --export-format binstl -D 'piece="$*"' -o $@ $<
