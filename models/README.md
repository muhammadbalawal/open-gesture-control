# Models

The case is 24 × 47 × 18 mm. It has two parts and no screws.

<img src="../docs/exploded.png" width="800" alt="The case taken apart, with the sensor and the board between the shell and the back plate">

| File | What it is |
| --- | --- |
| [`stl/fit_test.stl`](stl/fit_test.stl) | the front 8 mm of the shell, to check that both boards fit |
| [`stl/shell.stl`](stl/shell.stl) | the front and the sides |
| [`stl/back.stl`](stl/back.stl) | the plate that closes it |
| [`open-gesture-control.scad`](open-gesture-control.scad) | the source for all three |
| [`assembly.scad`](assembly.scad) | the case with both boards in it, for pictures |

## Print it

Print the files as they are, flat on the bed and without supports. Start with the fit test.

PLA softens near 60 °C, and dashboards in a [2018 study](https://news.asu.edu/20180516-discoveries-asu-study-hot-cars-can-hit-deadly-temperatures-within-one-hour) averaged 69 °C after an hour in the sun. Use PETG or ASA if the car parks outside.

## Put it together

1. Drop the sensor's two holes over the two pegs in the shell. The chip faces the window.
2. Slide the USB-C socket into the small hole and lay the board between the rails. The chip side faces the front.
3. Press the back on. Its tubes hold the sensor down and its ribs hold the case shut.

## Change it

The gap between the sensor's two holes was read off a photo. Measure yours and change `hole_sep` in `open-gesture-control.scad` if it isn't 9.4 mm. If the back is too loose or too tight, change `rib_int`.

Then run this from the top folder. It needs [OpenSCAD](https://openscad.org):

```bash
make stl
```
