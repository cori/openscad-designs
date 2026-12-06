// 1S stick battery system — row tray + test-fit blanks + field-carry cases.
// Units: millimeters. Full details in the part modules below.
// CLI export: openscad -D 'part="rowtray"' -o rowtray.stl 1s_stick_system.scad

part = "rowtray"; // [rowtray, blank, blank_lava680, blank_gnb850, case_f1, lid_f1, wallet_f2, lid_f2, bin]

/* [Battery] */
// Longest stick you fly, with a little wiggle room (mm)
stick_length = 82;   // 80 covers BetaFPV Lava II 680 mAh
// Widest stick (mm)
stick_width = 19;    // GNB / RDQ 850 mAh class
// Thickest stick (mm)
stick_thick = 9;

/* [Tray] */
// Bins in a row
bins = 5;
// Sticks side by side per bin
across = 2;
// Loose layers deep per bin
layers = 3;

/* [Fit & Feel] */
// Finger room at the ends of each bin (mm)
end_gap = 6;
// Rattle room across the sticks (mm)
side_gap = 4;

/* [Vertical Case (F1)] */
// How deep inside (mm) — stick length plus wiggle
case_depth = 76;
// Lid looseness (mm per side)
lid_loose = 0.25;

/* [Hidden] */
wall  = 2.4;
floor = 2.4;
$fn = 64;
show_sticks = false;      // render-only ghost sticks for previews

// tray internals
div_wall      = 2.4;      // divider between bins
stack_chamfer = 1.6;      // 45-deg stack foot / rim flare
stick_gap     = 1.0;      // gap between side-by-side sticks

// exact stick classes for the test-fit blanks
lava680 = [80, 15, 6.5];
gnb850  = [65, 18, 8];

// bench bin (superseded design, kept for the record)
bin_inner_x = 74;  bin_inner_y = 74;  bin_wall_h = 50;
scoop_r     = 15;  scoop_drop  = 12;

// F1 case internals (12 sticks, 2 rows of 6)
f1_pitch_x = 12;  f1_nx = 6;  f1_row_gap = 4;  f1_slack = 1.5;
f1_skirt   = 14;
// F2 wallet internals (12 sticks, one layer, 2 columns x 6)
f2_col_gap = 6;   f2_row_gap = 2;  f2_z_slack = 2;  f2_skirt = 6;
// case register
reg_step = 1.0;

/* ===================== modules ===================== */

module rrect(x, y, z, r)  // rounded-XY-corner box
  { translate([r, r, 0])
      minkowski() { cube([x - 2*r, y - 2*r, z]); cylinder(r=r, h=0.01); } }

module rr(x, y, z)  // rounded-corner box, r = wall (lidless parts only)
  { translate([wall, wall, 0])
      minkowski() { cube([x-2*wall, y-2*wall, z]); cylinder(r=wall, h=0.01); } }

/* ---------------- row tray ---------------- */
// Sticks lie along X inside each bin; bins in a row along Y.
// Shallow, so capacity stays small per bin and everything is reachable.
// 45-degree chamfers on the bottom outer edge and the rim inner edge let
// loaded trays stack self-centering.
module rowtray() {
  slot_x = stick_length + end_gap;
  slot_y = across * stick_width + (across - 1) * stick_gap + side_gap;
  slot_z = layers * stick_thick + 2;
  ox = slot_x + 2*wall;
  oy = bins * slot_y + (bins - 1) * div_wall + 2*wall;
  oz = floor + slot_z;
  c  = stack_chamfer;
  difference() {
    // body: bottom edge chamfered via hull (self-centering stack foot).
    // The full-size rrect runs to full height so the rim stays square up top.
    hull() {
      translate([c, c, 0]) rrect(ox - 2*c, oy - 2*c, c, max(4 - c, 0.1));
      rrect(ox, oy, oz, 4);
    }
    // open well: straight to oz-c, then flares out by c (seats the tray above)
    hull() {
      translate([wall, wall, floor])
        rrect(ox - 2*wall, oy - 2*wall, oz - c, max(4 - wall, 0.1));
      translate([wall - c, wall - c, oz - c])
        rrect(ox - 2*wall + 2*c, oy - 2*wall + 2*c, c + 0.01, 4);
    }
  }
  // full-height dividers (stiffen + separate bins), embedded into the floor so
  // CGAL fuses them; tops stop at the flare start so stacked trays still seat
  for (i = [1:bins-1])
    translate([wall, wall + i*slot_y + (i-1)*div_wall, floor - 0.6])
      cube([slot_x, div_wall, slot_z - c + 0.6]);
  // render-only stick ghosts
  if (show_sticks)
    color("DarkOliveGreen", 0.75)
      for (s = [0:bins-1], l = [0:layers-1], i = [0:across-1])
        translate([wall + end_gap/2,
                   wall + s*(slot_y + div_wall) + side_gap/2
                   + i*(stick_width + stick_gap),
                   floor + l*stick_thick])
          cube([stick_length, stick_width, stick_thick]);
  echo(str("rowtray: tray ", ox, "x", oy, "x", oz,
           " | bin interior ", slot_x, "x", slot_y, "x", slot_z,
           " | holds ", across * layers, " sticks per bin"));
}

/* ---------------- test-fit blanks ---------------- */
// Solid block at the stick envelope: if this drops into a bin,
// every real stick does. Slightly rounded edges like a pouch cell.
module blank()
  rrect(stick_length, stick_width, stick_thick, 2);
module blank_dim(d)  // exact-size blank of one stick class
  rrect(d[0], d[1], d[2], 2);

/* ---------------- enclosed box + friction lid pattern ---------------- */
module cased_box(ix, iy, depth, skirt) {
  collar = wall - reg_step;
  ox = ix + 2*wall;  oy = iy + 2*wall;  oz = floor + depth + skirt;
  difference() {
    cube([ox, oy, oz]);
    translate([wall, wall, floor]) cube([ix, iy, depth + skirt + 0.01]);
    translate([-0.01, -0.01, oz - skirt]) cube([ox+0.02, oy+0.02, skirt + 0.1]);
  }
  // collar ring, inset reg_step from outer face; overlaps body 0.6 mm in Z
  // so CGAL fuses it into one volume (coincident-face contact won't fuse)
  translate([reg_step, reg_step, oz - skirt - 0.6])
    difference() {
      cube([ox - 2*reg_step, oy - 2*reg_step, skirt + 0.6]);
      translate([collar, collar, -0.01])
        cube([ix, iy, skirt + 0.62]);
    }
}
module cased_lid(ix, iy, skirt) {
  ox = ix + 2*wall;  oy = iy + 2*wall;
  lx = ox - 2*reg_step + 2*lid_loose + 2*wall;
  ly = oy - 2*reg_step + 2*lid_loose + 2*wall;
  difference() {
    cube([lx, ly, floor + skirt]);
    translate([wall, wall, floor])
      cube([ox - 2*reg_step + 2*lid_loose,
            oy - 2*reg_step + 2*lid_loose,
            skirt + 0.1]);
  }
}

module case_f1() {   // 12 sticks, 2 rows of 6, enclosed
  ix = f1_nx * f1_pitch_x - (f1_pitch_x - stick_thick) + 2*f1_slack;
  iy = 2 * stick_width + f1_row_gap + 2*f1_slack;
  cased_box(ix, iy, case_depth, f1_skirt);
}
module lid_f1() {
  ix = f1_nx * f1_pitch_x - (f1_pitch_x - stick_thick) + 2*f1_slack;
  iy = 2 * stick_width + f1_row_gap + 2*f1_slack;
  cased_lid(ix, iy, f1_skirt);
}
module wallet_f2() { // 12 sticks, one flat layer, 2 columns x 6
  cased_box(2 * stick_length + f2_col_gap,
            6 * stick_width + 5 * f2_row_gap,
            stick_thick + f2_z_slack, f2_skirt);
}
module lid_f2() {
  cased_lid(2 * stick_length + f2_col_gap,
            6 * stick_width + 5 * f2_row_gap,
            f2_skirt);
}

/* ---------------- bench bin (superseded; state = tray color now) ---------------- */
module bin() {
  ox = bin_inner_x + 2*wall;
  oy = bin_inner_y + 2*wall;
  oz = floor + bin_wall_h;
  difference() {
    rr(ox, oy, oz);
    translate([wall, wall, floor])
      cube([bin_inner_x, bin_inner_y, bin_wall_h + 1]);
    // front-wall finger scoop
    translate([ox/2, 0, oz - scoop_drop])
      rotate([-90, 0, 0]) cylinder(r=scoop_r, h=wall + 2);
  }
  // state legend on the BACK wall (clear of the scoop): embossed + triangles
  // (embedded 0.6 into the wall so CGAL fuses letters into one volume)
  emboss = 1.2;
  translate([ox/2, oy - 0.6, 27])
    rotate([90, 0, 180])
      linear_extrude(height=emboss)
        text("UP=CHARGED", size=4.8, halign="center", valign="center",
             font="DejaVu Sans:style=Bold");
  translate([ox/2, oy - 0.6, 15])
    rotate([90, 0, 180])
      linear_extrude(height=emboss)
        text("DN=CHARGE", size=4.8, halign="center", valign="center",
             font="DejaVu Sans:style=Bold");
  translate([ox/2 - 28, oy - 0.6, 24])          // up triangle (by line 1)
    rotate([90, 0, 180])
      linear_extrude(height=emboss) polygon([[0,0],[7,0],[3.5,6]]);
  translate([ox/2 + 28, oy - 0.6, 12])          // down triangle (by line 2)
    rotate([90, 0, 180])
      linear_extrude(height=emboss) polygon([[0,6],[7,6],[3.5,0]]);
}

/* ---------------- dispatch ---------------- */
echo(str("part=", part));
if (part == "bin")       bin();
if (part == "case_f1")   case_f1();
if (part == "lid_f1")    lid_f1();
if (part == "wallet_f2") wallet_f2();
if (part == "lid_f2")    lid_f2();
if (part == "rowtray")   rowtray();
if (part == "blank")     blank();
if (part == "blank_lava680") blank_dim(lava680);
if (part == "blank_gnb850")  blank_dim(gnb850);
