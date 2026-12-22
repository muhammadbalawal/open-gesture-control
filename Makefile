BOARD := esp32:esp32:esp32c3:CDCOnBoot=cdc
PORT ?= $(firstword $(wildcard /dev/cu.usbmodem*))
STLS := case/stl/shell.stl case/stl/back.stl case/stl/fit_test.stl

PARTS := shell back c3_pcb c3_metal c3_dark c3_gold c3_led s_pcb s_chip s_lens s_dark s_gold
SITE ?= ../portfolio/public/open-gesture-control

ESP32 := $(HOME)/Library/Arduino15/packages/esp32
IMAGE := build/open-gesture-control.bin

.PHONY: test firmware flash image monitor stl parts site

test:
	@mkdir -p build
	$(CXX) -std=c++11 -Wall -Wextra -Werror tests/circle_tracker_test.cpp -o build/circle_tracker_test
	./build/circle_tracker_test

firmware:
	arduino-cli compile --fqbn $(BOARD) --output-dir build/firmware firmware/open-gesture-control

flash: firmware
	arduino-cli upload --port $(PORT) --fqbn $(BOARD) --input-dir build/firmware

image: firmware
	$(firstword $(wildcard $(ESP32)/tools/esptool_py/*/esptool)) --chip esp32c3 merge_bin -o $(IMAGE) \
		--flash_mode dio --flash_freq 80m --flash_size 4MB \
		0x0 build/firmware/open-gesture-control.ino.bootloader.bin \
		0x8000 build/firmware/open-gesture-control.ino.partitions.bin \
		0xe000 $(ESP32)/hardware/esp32/2.0.17/tools/partitions/boot_app0.bin \
		0x10000 build/firmware/open-gesture-control.ino.bin

monitor:
	uv run tools/monitor.py

stl: $(STLS)

case/stl/%.stl: case/open-gesture-control.scad
	openscad --export-format binstl -D 'part="$*"' -o $@ $<

parts: $(PARTS:%=build/parts/%.stl)

build/parts/%.stl: case/assembly.scad case/open-gesture-control.scad
	@mkdir -p $(@D)
	openscad --export-format binstl -D 'piece="$*"' -o $@ $<

site: stl image
	mkdir -p $(SITE)
	cp $(STLS) case/open-gesture-control.scad $(IMAGE) $(SITE)
	git archive --format zip --prefix open-gesture-control/ -o $(abspath $(SITE))/open-gesture-control.zip HEAD
