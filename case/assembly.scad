// The case with both boards in it, lying on its back. For pictures and the 3D view, not for printing.
//
//   openscad -D 'part="none"' -D 'piece="c3_pcb"' -o c3_pcb.stl assembly.scad

include <open-gesture-control.scad>
part = "none";

piece = "all";   // "all", "params" or one name from the list at the bottom

module dash() translate([0, 0, D + plate_t]) rotate([0, 180, 0]) children();

// ESP32-C3 SuperMini: y runs toward the USB end, z = 0 is the component side
module c3_place() translate([0, c3_y0 + c3_len, pcb_top_z]) rotate([180, 0, 0]) children();
pin_ys = [for (i = [0 : 7]) c3_len - 2.37 - i * 2.54];

module c3_pcb() difference() {
  translate([-c3_wid / 2, 0, -c3_pcb]) cube([c3_wid, c3_len, c3_pcb]);
  for (x = [-7.62, 7.62], y = pin_ys) translate([x, y, -2]) cylinder(d = 1.0, h = 4, $fn = 16);
}
module c3_metal() {
  translate([0, c3_len + usb_over - 7.35 / 2, usb_h / 2]) rotate([90, 0, 0])
    linear_extrude(7.35, center = true) hull() for (s = [-1, 1]) translate([s * (usb_w - usb_h) / 2, 0]) circle(d = usb_h, $fn = 40);
  translate([-4.6 - 1.6, 4.4 - 1.25, 0]) cube([3.2, 2.5, 0.8]);
  for (x = [-2.8, 2.5]) translate([x - 1.75, 14.2 - 1.5, 0]) cube([3.5, 3.0, 1.0]);
}
module c3_dark() {
  translate([1.1, 9.0, 0]) rotate(45) translate([-2.5, -2.5, 0]) cube([5, 5, 0.85]);
  translate([-5.6 - 0.8, 9.2 - 1.5, 0]) cube([1.6, 3.0, 1.1]);
  for (p = [[-5.8, 5.8], [-3.5, 12], [4.5, 6], [5.5, 3.5], [-1.5, 4.5], [4.6, 13], [-6.2, 15.5], [-4.5, 17.8], [5.6, 16.8]])
    translate([p[0] - 0.5, p[1] - 0.25, 0]) cube([1.0, 0.5, 0.45]);
  for (x = [-2.8, 2.5]) translate([x, 14.2, 1.0]) cylinder(d = 1.5, h = 0.5, $fn = 24);
  for (x = [-7.62, 7.62]) translate([x - 1.27, pin_ys[7] - 1.27, -c3_pcb - plastic]) cube([2.54, 8 * 2.54, plastic]);
}
module c3_gold() for (x = [-7.62, 7.62], y = pin_ys) translate([x, y, 0]) {
  translate([0, 0, -0.01]) cylinder(d = 1.7, h = 0.06, $fn = 24);
  translate([-0.32, -0.32, -c3_pcb - plastic - pins_h]) cube([0.64, 0.64, pins_h + plastic + c3_pcb + 0.9]);
  cylinder(d1 = 1.5, d2 = 0.7, h = 0.7, $fn = 20);
}
module c3_red() translate([-2.75, 0.55, 0]) cube([5.5, 1.5, 0.05]);
module c3_led() translate([4.3 - 0.5, 11.2 - 0.25, 0]) cube([1.0, 0.5, 0.4]);

// GY-PAJ7620: x runs from the hole edge to the header, z = 0 is the component side
y_he = sensor_y + chip_u;
z0s  = front_t + sb_stand;
module s_place() multmatrix([[0, -1, 0, 0], [-1, 0, 0, y_he], [0, 0, -1, z0s], [0, 0, 0, 1]]) children();

module s_pcb() difference() {
  translate([0, -sb_v / 2, -sb_pcb]) cube([sb_u, sb_v, sb_pcb]);
  for (s = [-1, 1]) translate([hole_u, s * hole_sep / 2, -3]) cylinder(d = 3.1, h = 6, $fn = 40);
  for (i = [-2 : 2]) translate([header_u, i * 2.54, -3]) cylinder(d = 1.0, h = 6, $fn = 16);
}
module s_chip() translate([chip_u - 2.3, -1.4, 0]) cube([4.6, 2.8, 1.68]);
module s_lens() for (dx = [-1.1, 1.0]) translate([chip_u + dx, 0, 1.68]) cylinder(d = 1.1, h = 0.05, $fn = 28);
module s_dark() {
  translate([header_u - 1.27, -6.35, -sb_pcb - 2.5]) cube([2.54, 12.7, 2.5]);
  for (p = [[7.3, -3.2], [7.3, 0.6], [9.0, 3.6], [6.6, 4.6], [9.0, -4.8]]) translate([p[0] - 0.5, p[1] - 0.25, 0]) cube([1.0, 0.5, 0.45]);
  translate([8.0 - 0.8, -1.5, 0]) cube([1.6, 1.5, 1.0]);
}
module s_gold() for (i = [-2 : 2]) translate([header_u, i * 2.54, 0]) {
  translate([0, 0, -0.01]) cylinder(d = 1.7, h = 0.06, $fn = 24);
  translate([-0.32, -0.32, -sb_pcb - sb_pins]) cube([0.64, 0.64, sb_pins + sb_pcb + 0.9]);
  cylinder(d1 = 1.5, d2 = 0.7, h = 0.7, $fn = 20);
}

module show(name) if (piece == name || piece == "all") dash() children();

show("shell") shell();
show("back") back_in_place();
show("c3_pcb") c3_place() c3_pcb();
show("c3_metal") c3_place() c3_metal();
show("c3_dark") c3_place() c3_dark();
show("c3_gold") c3_place() c3_gold();
show("c3_red") c3_place() c3_red();
show("c3_led") c3_place() c3_led();
show("s_pcb") s_place() s_pcb();
show("s_chip") s_place() s_chip();
show("s_lens") s_place() s_lens();
show("s_dark") s_place() s_dark();
show("s_gold") s_place() s_gold();

if (piece == "params")
  echo(str("PARAMS {\"H\":", D + plate_t, ",\"L\":", L, ",\"W\":", W, ",\"sensor_y\":", sensor_y,
           ",\"peg_y\":", peg_y, ",\"hole_sep\":", hole_sep, ",\"usb_z\":", D + plate_t - usb_cz,
           ",\"chip_top\":", D + plate_t - (z0s - 1.68), ",\"ring\":", ring_r[1],
           ",\"tube_top\":", D + plate_t - sb_back - 0.1, ",\"c3_y0\":", c3_y0, "}"));
