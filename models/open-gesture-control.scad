// Open Gesture Control case: a closed box with a flat back for double-sided tape.
//
// Two printed parts, no screws, no clips. PLA snaps instead of bending, so the back plate holds
// by crush ribs. The USB-C socket and two rails hold the ESP32-C3. Two pegs hold the sensor.
//
// Print the shell front face down and the back plate flat. No supports.
//
//   openscad -D 'part="shell"' -o stl/shell.stl open-gesture-control.scad

part = "both";   // "shell", "back", "both", "fit_test"

// ESP32-C3 SuperMini, from three KiCad footprints that agree
c3_len   = 22.52;
c3_wid   = 18.0;
c3_pcb   = 1.0;
plastic  = 2.5;       // header plastic
pins_h   = 6.0;       // pin below the plastic
usb_w    = 8.94;
usb_h    = 3.26;
usb_over = 1.2;
clr      = 0.25;

// GY-PAJ7620, from the usini KiCad footprint. u runs from the hole edge to the header edge.
sb_u     = 13.46;
sb_v     = 14.48;
hole_sep = 9.4;       // read off a photo, so measure yours
hole_u   = 2.5;
chip_u   = 3.6;
header_u = 12.19;
sb_pcb   = 1.6;
sb_stand = 2.2;       // room for the chip
sb_pins  = 8.5;
peg_d    = 2.2;       // thinner than the 3 mm hole, so the spacing can be 0.4 mm off
stand_d  = 4.4;

// case
W       = 24;
R       = W / 2;
rc      = 3;
wall    = 2.0;
front_t = 2.0;
chamfer = 2.5;
plate_t = 2.0;
lip_h   = 4.0;
lip_w   = 1.2;
lip_clr = 0.2;
rib_int = 0.15;       // how far the ribs crush: 0.1 is looser, 0.2 is tighter
usb_pad = 0.6;

usb_hole  = [9.6, 3.9];
usb_rec   = [12.8, 7.0];   // lets the body of the plug sink in
usb_rec_d = 0.8;

win_in  = [5.6, 7.6];
win_out = [8.2, 10.2];
ring_r  = [6.9, 8.4];   // any wider leaves a sliver at the edge that the slicer calls a floating cantilever
ring_w  = 0.9;
ring_d  = 0.6;

$fn = 64;

// derived, with the front face at z = 0 and the open back at z = D
pcb_top_z = front_t + usb_pad + usb_h;
pcb_bot_z = pcb_top_z + c3_pcb;
D         = pcb_bot_z + plastic + pins_h + 0.2;
usb_cz    = front_t + usb_pad + usb_h / 2;

c3_y0    = wall;
c3_y1    = c3_y0 + c3_len + clr;
header_y = c3_y1 + 0.8 + (sb_u - header_u);
sensor_y = header_y + (header_u - chip_u);
L        = sensor_y + R;
peg_y    = sensor_y + (chip_u - hole_u);
sb_back  = front_t + sb_stand + sb_pcb;

module outline(o = 0) {
  offset(delta = o) hull() {
    translate([0, sensor_y]) circle(r = R);
    translate([-W / 2 + rc, rc]) circle(r = rc);
    translate([ W / 2 - rc, rc]) circle(r = rc);
  }
}

module rrect(size, r) { offset(r = r) square([size[0] - 2 * r, size[1] - 2 * r], center = true); }

module usb_opening() translate([0, -1, usb_cz]) rotate([-90, 0, 0]) {
  linear_extrude(wall + 2) rrect(usb_hole, 1.6);
  linear_extrude(1 + usb_rec_d) rrect(usb_rec, 2.5);
}

module sensor_window() translate([0, sensor_y, -0.01]) hull() {
  linear_extrude(0.01) rrect(win_out, 2);
  translate([0, 0, front_t + 0.02]) linear_extrude(0.01) rrect(win_in, 1);
}

module finger_rings() for (r = ring_r)
  translate([0, sensor_y, -1]) linear_extrude(ring_d + 1)
    difference() { circle(r = r + ring_w / 2); circle(r = r - ring_w / 2); }

module board_supports() {
  translate([-usb_w / 2, c3_y0 - usb_over, front_t - 0.01]) cube([usb_w, usb_over + 6, usb_pad + 0.01]);
  for (m = [0, 1]) mirror([m, 0, 0]) {
    translate([c3_wid / 2 + clr, c3_y0 + 2, front_t - 0.01])
      cube([W / 2 - wall - c3_wid / 2 - clr + 0.01, c3_y1 - c3_y0 - 1.4, pcb_bot_z + 1 - front_t]);
    translate([7.6, c3_y1, front_t - 0.01])
      cube([W / 2 - wall - 7.6 + 0.01, 0.7, pcb_bot_z + 0.6 - front_t]);
  }
}

module sensor_pegs() for (s = [-1, 1]) translate([s * hole_sep / 2, peg_y, front_t - 0.01]) {
  difference() {
    cylinder(d = stand_d, h = sb_stand);
    translate([-s * hole_sep / 2, sensor_y - peg_y, -1])
      linear_extrude(sb_stand + 2) rrect([win_in[0] + 0.6, win_in[1] + 0.6], 1.3);
  }
  cylinder(d = peg_d, h = sb_stand + sb_pcb + 1.5);
  translate([0, 0, sb_stand + sb_pcb + 1.5]) cylinder(d1 = peg_d, d2 = peg_d - 0.8, h = 0.5);
}

module shell() {
  difference() {
    hull() {
      linear_extrude(0.01) outline(-chamfer);
      translate([0, 0, chamfer]) linear_extrude(D - chamfer) outline();
    }
    translate([0, 0, front_t]) linear_extrude(D) outline(-wall);
    sensor_window();
    finger_rings();
    usb_opening();
  }
  board_supports();
  sensor_pegs();
}

lip_o = -wall - lip_clr;

module lip() {
  linear_extrude(lip_h - 0.8) difference() { outline(lip_o); outline(lip_o - lip_w); }
  linear_extrude(lip_h) difference() { outline(lip_o - 0.4); outline(lip_o - lip_w); }
}

module crush_ribs() linear_extrude(lip_h - 1.0) intersection() {
  difference() { outline(-wall + rib_int); outline(lip_o - 0.1); }
  union() {
    for (y = [9, 21]) translate([-W, y - 0.5]) square([2 * W, 1.0]);
    translate([-0.5, sensor_y]) square([1.0, R + 1]);
    for (x = [-6, 6]) translate([x - 0.5, -1]) square([1.0, 5]);
  }
}

module sensor_clamps() for (s = [-1, 1]) translate([s * hole_sep / 2, peg_y, 0]) difference() {
  cylinder(d = stand_d, h = D - sb_back - 0.1);
  translate([0, 0, D - sb_back - 0.1 - 3]) cylinder(d = peg_d + 0.6, h = 4);
}

module back() {
  linear_extrude(plate_t) outline();
  translate([0, 0, plate_t - 0.01]) {
    lip();
    crush_ribs();
    sensor_clamps();
  }
}

module back_in_place() translate([0, 0, D + plate_t]) mirror([0, 0, 1]) back();

if (part == "shell") shell();
if (part == "back") back();
if (part == "both") { shell(); translate([W + 8, 0, 0]) back(); }
if (part == "fit_test") intersection() { shell(); translate([-50, -50, 0]) cube([100, 150, 8]); }

echo(str("outside: ", W, " x ", L, " x ", D + plate_t, " mm"));
