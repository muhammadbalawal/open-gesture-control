# knobless

A volume knob with no knob. A small box sticks next to the car radio. You circle your hand in front of it and the volume moves.

It is a Bluetooth keyboard that only has media keys. It pairs with your phone, so it works in any car that plays audio from your phone, and nothing in the car is opened or cut.

| Hand | Phone |
| --- | --- |
| circle right | volume up, one click per 120° |
| circle left | volume down |
| swipe right | next track |
| swipe left | previous track |
| wave | play or pause |

![The case taken apart](docs/exploded.png)

## Parts

- ESP32-C3 SuperMini
- GY-PAJ7620 gesture sensor
- 4 short wires
- about 10 g of filament
- a USB-C cable and a 12 V socket adapter

## Wiring

| Sensor | ESP32-C3 |
| --- | --- |
| VIN | 3.3 |
| GND | G |
| SDA | 4 |
| SCL | 3 |

Leave the sensor's INT pin empty.

## Firmware

The BLE keyboard library asks for a pairing mode that needs a screen, so phones connect and then ignore every key. The patch in `firmware/patches` switches it to plain pairing.

```bash
arduino-cli core install esp32:esp32@2.0.17
arduino-cli lib install "RevEng PAJ7620@1.5.0"

cd ~/Documents/Arduino/libraries
git clone https://github.com/T-vK/ESP32-BLE-Keyboard
cd ESP32-BLE-Keyboard
git checkout b7aaf9b
git apply ~/Documents/github/knobless/firmware/patches/ble-keyboard-pairing.patch
```

Then plug in the board and run:

```bash
make flash
```

Pair your phone with "knobless". It reconnects by itself after that.

If the upload fails, unplug the board, hold BOOT, plug it back in and run `make flash` again.

## How it counts a circle

The sensor can recognise a circle, but it reports it after the hand stops. A knob has to move while the hand moves. So `firmware/knobless/circle_tracker.h` reads the hand's position 100 times a second and adds up how far its direction of travel turns. Every 120° is one click. The first click waits for 240°, which keeps swipes from changing the volume.

An earlier version measured the angle around the centre of the last 0.6 seconds of movement. These are the two versions on the same input:

| Test | Around the centre | Direction of travel |
| --- | --- | --- |
| 6 simulated circles at 3 s each, 18 clicks expected | 9 | 17 |
| false clicks in 53 recorded swipes and stray hands | 5 | 2 |

`make test` runs the tracker on your computer against generated circles and the recordings in `tests/recordings`.

## Case

24 × 47 × 18 mm, two parts, no screws. Print the files in `case/stl` flat, without supports. Print `fit_test.stl` first. It is only the front 8 mm of the shell, enough to check that both boards fit.

The gap between the sensor's two holes (`hole_sep` in `case/knobless.scad`) was read off a photo. Measure yours. Run `make stl` after a change.

PLA softens near 60 °C, and dashboards in a [2018 study](https://news.asu.edu/20180516-discoveries-asu-study-hot-cars-can-hit-deadly-temperatures-within-one-hour) averaged 69 °C after an hour in the sun. Print it in PETG or ASA if the car parks outside.

## See what the sensor sees

```bash
make monitor
```

This opens a live view of the hand at http://127.0.0.1:8766. Stop it before you flash, because only one program can hold the serial port.

## Files

```
firmware/knobless    the sketch and the circle tracker
firmware/patches     the pairing fix for the BLE keyboard library
case                 OpenSCAD source and printable STLs
tools                the live monitor
tests                the tracker's tests and recorded hands
```

## License

MIT
