# Open Gesture Control

Some BMWs let you circle a finger in the air to change the volume. This does the same in a car that never had it. A small box sticks next to the radio, and you can build one yourself.

It is a Bluetooth keyboard that only has media keys. It pairs with your phone, so it works in any car that plays audio from your phone, and nothing in the car is opened or cut.

| Move | Phone |
| --- | --- |
| circle a finger right | volume up, one click per 120° |
| circle a finger left | volume down |
| swipe right | next track |
| swipe left | previous track |
| wave | play or pause |

![The case taken apart](docs/exploded.png)

## Parts

- ESP32-C3 SuperMini
- GY-PAJ7620 gesture sensor
- 4 short, thin wires
- about 10 g of filament
- a USB-C cable and a 12 V USB charger
- double-sided tape

## Wiring

| Sensor | ESP32-C3 |
| --- | --- |
| VIN | 3.3 |
| GND | G |
| SDA | 4 |
| SCL | 3 |

Leave the sensor's INT pin empty.

## Put the code on it

The quick way needs no tools. Get `open-gesture-control.bin` from the project page, open [Espressif's flasher](https://espressif.github.io/esptool-js/) in Chrome or Edge, connect to the board, and program the file at address `0x0`.

To build it yourself, set up the libraries once:

```bash
arduino-cli core install esp32:esp32@2.0.17
arduino-cli lib install "RevEng PAJ7620@1.5.0"

git clone https://github.com/T-vK/ESP32-BLE-Keyboard ~/Documents/Arduino/libraries/ESP32-BLE-Keyboard
git -C ~/Documents/Arduino/libraries/ESP32-BLE-Keyboard checkout b7aaf9b
git -C ~/Documents/Arduino/libraries/ESP32-BLE-Keyboard apply "$PWD/firmware/patches/ble-keyboard-pairing.patch"
```

The patch matters. Without it the library asks for a pairing mode that needs a screen, and phones connect but ignore every key.

Then plug in the board and run:

```bash
make flash
```

Pair your phone with "Open Gesture". It reconnects by itself after that.

If the upload fails, unplug the board, hold BOOT, plug it back in and run `make flash` again.

## Put it in the car

Press the box shut and tape it to the dash. The sensor reads from 5 to 15 cm away, so pick a flat spot with clear space in front. On a 2013 Civic the right side of the console, under the vent, is in reach. Run the cable to the 12 V socket.

## How it counts a circle

The sensor can recognise a circle, but it reports it after the hand stops. The volume has to move while the hand moves. So `firmware/open-gesture-control/circle_tracker.h` reads the hand's position 100 times a second and adds up how far its direction of travel turns. The size and speed of the circle don't matter. Every 120° is one click. The first click waits for 240°, which keeps swipes from changing the volume.

`make test` runs the tracker on your computer against generated circles and the recordings in `tests/recordings`.

## Case

24 × 47 × 18 mm, two parts, no screws. Print the files in `case/stl` flat, without supports. Print `fit_test.stl` first. It is only the front 8 mm of the shell, enough to check that both boards fit.

The gap between the sensor's two holes (`hole_sep` in `case/open-gesture-control.scad`) was read off a photo. Measure yours. Run `make stl` after a change.

PLA softens near 60 °C, and dashboards in a [2018 study](https://news.asu.edu/20180516-discoveries-asu-study-hot-cars-can-hit-deadly-temperatures-within-one-hour) averaged 69 °C after an hour in the sun. Print it in PETG or ASA if the car parks outside.

## See what the sensor sees

```bash
make monitor
```

This opens a live view of the hand at http://127.0.0.1:8766. Stop it before you flash, because only one program can hold the serial port.

## Files

```
firmware/open-gesture-control    the sketch and the circle tracker
firmware/patches     the pairing fix for the BLE keyboard library
case                 OpenSCAD source and printable STLs
tools                the live monitor
tests                the tracker's tests and recorded hands
```

## License

MIT
