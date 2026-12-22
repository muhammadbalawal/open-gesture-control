BOARD := esp32:esp32:esp32c3:CDCOnBoot=cdc
PORT ?= $(firstword $(wildcard /dev/cu.usbmodem*))
STLS := case/stl/shell.stl case/stl/back.stl case/stl/fit_test.stl

PARTS := shell back c3_pcb c3_metal c3_dark c3_gold c3_led s_pcb s_chip s_lens s_dark s_gold
SITE ?= ../portfolio/public/knobless

.PHONY: test firmware flash monitor stl parts site

test:
	@mkdir -p build
	$(CXX) -std=c++11 -Wall -Wextra -Werror tests/circle_tracker_test.cpp -o build/circle_tracker_test
	./build/circle_tracker_test

firmware:
	arduino-cli compile --fqbn $(BOARD) --output-dir build/firmware firmware/knobless

flash: firmware
	arduino-cli upload --port $(PORT) --fqbn $(BOARD) --input-dir build/firmware

monitor:
	uv run tools/monitor.py

stl: $(STLS)

case/stl/%.stl: case/knobless.scad
	openscad --export-format binstl -D 'part="$*"' -o $@ $<

parts: $(PARTS:%=build/parts/%.stl)

build/parts/%.stl: case/assembly.scad case/knobless.scad
	@mkdir -p $(@D)
	openscad --export-format binstl -D 'piece="$*"' -o $@ $<

site: stl
	mkdir -p $(SITE)
	cp $(STLS) case/knobless.scad $(SITE)
	git archive --format zip --prefix knobless/ -o $(abspath $(SITE))/knobless.zip HEAD
