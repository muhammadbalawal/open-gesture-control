# Open Gesture Control

[![tests](https://github.com/muhammadbalawal/open-gesture-control/actions/workflows/tests.yml/badge.svg)](https://github.com/muhammadbalawal/open-gesture-control/actions/workflows/tests.yml)

Some BMWs let you circle a finger in the air to change the volume. This does the same in a car that never had it. A small box sticks next to the radio, and you can build one yourself.

**[Project page with the 3D build guide](https://balawal.com/projects/open-gesture-control)**

<img src="docs/drive.gif" width="800" alt="A crash test dummy in a Honda Civic circles a finger in front of a small orange box and the volume goes up">

| Move | Phone |
| --- | --- |
| circle a finger right | volume up, one click per 120° |
| circle a finger left | volume down |
| swipe right | next track |
| swipe left | previous track |
| wave | play or pause |

The box is a Bluetooth keyboard that only has media keys. It pairs with your phone, so it works in any car that plays audio from your phone. You don't open or cut anything in the car.

## Build one

### 1. Get the parts

| Part | Quantity | Note |
| --- | --- | --- |
| ESP32-C3 SuperMini | 1 | runs the code and the Bluetooth |
| GY-PAJ7620 | 1 | gesture sensor |
| short, thin wire | 4 | thin enough to fold into the box |
| filament | 10 g | PETG or ASA if the car parks in the sun |
| USB-C cable | 1 | |
| 12 V USB charger | 1 | |
| double-sided tape | 1 strip | |

You also need a 3D printer and a soldering iron.

### 2. Print the case

Print [`fit_test.stl`](models/stl/fit_test.stl) first to check that your boards fit, then the [shell](models/stl/shell.stl) and the [back](models/stl/back.stl). The [models folder](models) has the print notes.

### 3. Solder four wires

<img src="docs/wiring.svg" width="640" alt="Wiring between the sensor and the board">

| Sensor | ESP32-C3 |
| --- | --- |
| VIN | 3.3 |
| GND | G |
| SCL | 3 |
| SDA | 4 |

Leave the sensor's INT pin empty.

### 4. Flash the board

You need [arduino-cli](https://arduino.github.io/arduino-cli/latest/installation/). Install the libraries once, plug in the board, then flash it:

```bash
make setup
make flash
```

If the upload fails, unplug the board, hold BOOT, plug it back in and run `make flash` again.

To flash from the browser instead, download `open-gesture-control.bin` from the [project page](https://balawal.com/projects/open-gesture-control) and open [Espressif's flasher](https://espressif.github.io/esptool-js/) in Chrome or Edge. Program the file at address `0x0`.

### 5. Pair it and stick it in the car

Pair your phone with "Open Gesture". It reconnects by itself after that.

Press the box shut and tape it to the dash. The sensor reads from 5 to 15 cm away, so pick a flat spot with clear space in front. On a 2013 Civic the right side of the console, under the vent, is in reach. Run the cable to the 12 V socket.

## Models

| [Shell](models/stl/shell.stl) | [Back](models/stl/back.stl) | [Fit test](models/stl/fit_test.stl) |
| --- | --- | --- |
| [<img src="models/images/shell.jpg" alt="Shell">](models/stl/shell.stl) | [<img src="models/images/back.jpg" alt="Back">](models/stl/back.stl) | [<img src="models/images/fit_test.jpg" alt="Fit test">](models/stl/fit_test.stl) |

Click one to turn it around in GitHub's 3D viewer. The case is one OpenSCAD file, [`open-gesture-control.scad`](models/open-gesture-control.scad), with every measurement at the top.

## How it counts a circle

The sensor can recognise a circle, but it reports it after the hand stops. The volume has to move while the hand moves. So [`circle_tracker.h`](firmware/open-gesture-control/circle_tracker.h) reads the hand's position 100 times a second and adds up how far its direction of travel turns. The size and speed of the circle don't matter. Every 120° is one click. The first click waits for 240°, which keeps swipes from changing the volume.

`make test` runs the tracker on your computer against generated circles and the recordings in [`tests/recordings`](tests/recordings).

`make monitor` opens a live view of what the sensor sees at http://127.0.0.1:8766. It needs [uv](https://docs.astral.sh/uv/). Stop it before you flash, because only one program can hold the serial port.

## Folders

```
firmware/open-gesture-control   the sketch and the circle tracker
firmware/patches                the pairing fix for the BLE keyboard library
models                          the case: OpenSCAD source, STLs and print notes
docs                            pictures and the wiring drawing
tests                           tests for the tracker, with recorded hands
tools                           the live view
```

The patch is needed because the [BLE keyboard library](https://github.com/T-vK/ESP32-BLE-Keyboard) asks for a pairing mode that needs a screen. Without the patch, phones connect but ignore every key. `make setup` applies it.

## License

[MIT](LICENSE)
