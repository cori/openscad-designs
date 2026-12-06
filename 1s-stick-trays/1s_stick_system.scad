// 1S stick battery system: bench bin + F1 upright case + F2 flat wallet
// All parts sized for the worst-case 1S stick envelope (fits 320-850 mAh).
// Units: millimeters.
//
// Export:  openscad -D part=\"bin\" -o bin.stl 1s_stick_system.scad
//          part = "bin" | "case_f1" | "lid_f1" | "wallet_f2" | "lid_f2"

part = "rowtray";          // [bin, case_f1, lid_f1, wallet_f2, lid_f2, rowtray,
                       //  blank, blank_lava680, blank_gnb850]

/* [Stick envelopes]
   Union worst case covers BOTH size classes:
     BetaFPV Lava II 680mAh: 80 x 15 x 6.5   (long & skinny)
     GNB 850mAh:             65 x 18 x 8     (short & thick)
     RDQ 850mAh:             67 x 18 x 7.5   (fits inside the above) */
stick_l = 82;   // overall length incl. label wrap clearance (covers 80 mm Lava II 680)
stick_w = 19;   // width
stick_t = 9;    // thickness
lava680 = [80, 15, 6.5];
gnb850  = [65, 18, 8];
show_sticks = false;   // render-only: draw sticks in the tray (PNG previews)

/* [Common] */
wall  = 2.4;
floor = 2.4;
$fn = 64;

/* [Bench bin (gridfinity-ish 2x2 footprint, open)] */
bin_inner_x = 74;   // sticks' width axis
bin_inner_y = 74;   // 6 upright sticks @ ~12 mm pitch + slop
bin_wall_h  = 50;   // 70-72 mm sticks poke out ~20 mm
scoop_r     = 15;   // front-wall finger scoop radius
scoop_drop  = 12;   // scoop center below rim (must break the top edge)

/* [F1 upright case: 12 sticks, 2 rows of 6, enclosed] */
f1_pitch_x = 12;     // pitch along X on the sticks' 9 mm thickness
f1_nx      = 6;
f1_row_gap = 4;
f1_slack   = 1.5;    // per-side interior slack
f1_depth   = 76;     // interior height (72 stick + clearance)
f1_skirt   = 14;     // lid skirt / case collar height
lid_clear  = 0.25;   // friction-lid clearance per side
reg_step   = 1.0;    // case rim step-back depth (collar = wall - step)

/* [F2 flat wallet: 12 sticks, one layer, 2 columns x 6 rows] */
f2_col_gap = 6;
f2_row_gap = 2;
f2_z_slack = 2;
f2_skirt   = 6;

/* [Row tray: N shallow bins in a row, stackable, stage color-coded] */
row_slots      = 5;    // bins across the tray
slot_across    = 2;    // sticks side by side per bin slot (loose layers)
row_layers     = 3;    // loose layers -> slot_across*layers = 6 sticks bounded per slot
slot_slack_x   = 6;    // stick-length slack = finger pull room at the bin ends
slot_slack_y   = 4;
div_wall       = 2.4;  // divider between slots
stack_chamfer  = 1.6;  // 45-deg self-centering chamfer (bottom edge + rim)

collar = wall - reg_step;   // 1.4 mm case collar thickness

module rr(x, y, z)  // box with rounded XY corners (lidless parts only)
  { translate([wall, wall, 0])
      minkowski() { cube([x-2*wall, y-2*wall, z]); cylinder(r=wall, h=0.01); } }

/* ---------------- bench bin ---------------- */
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

/* ---------------- enclosed box + friction lid pattern ---------------- */
// box(depth): outer box with cavity of `depth`, stepped collar of `skirt` on rim
module cased_box(ix, iy, depth, skirt) {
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
  lx = ox - 2*reg_step + 2*lid_clear + 2*wall;
  ly = oy - 2*reg_step + 2*lid_clear + 2*wall;
  difference() {
    cube([lx, ly, floor + skirt]);
    translate([wall, wall, floor])
      cube([ox - 2*reg_step + 2*lid_clear,   // exact collar OD + clearance
            oy - 2*reg_step + 2*lid_clear,
            skirt + 0.1]);
  }
}

/* ---------------- row tray ---------------- */
// Sticks lie along X inside each slot; slots in a row along Y.
// Shallow (row_layers deep), so capacity stays small per slot and everything
// is reachable. 45-degree chamfers on the bottom outer edge and the rim inner
// edge let loaded trays stack self-centering; empty trays nest on the chamfers.
slot_x = stick_l + slot_slack_x;                       // 88
slot_y = slot_across * stick_w + (slot_across - 1) * 1.0 + slot_slack_y;  // 43
slot_z = row_layers * stick_t + 2;                     // 29
row_y  = row_slots * slot_y + (row_slots - 1) * div_wall + 2 * wall;
row_x  = slot_x + 2 * wall;

module rrect(x, y, z, r)  // rounded-XY-corner box
  { translate([r, r, 0])
      minkowski() { cube([x - 2*r, y - 2*r, z]); cylinder(r=r, h=0.01); } }

/* ---------------- test-fit blank ---------------- */
// Solid block at the exact stick envelope: if this drops into a slot,
// every real stick does. Slightly rounded edges like a pouch cell.
module blank()
  rrect(stick_l, stick_w, stick_t, 2);
module blank_dim(d)  // exact-size blank of a specific stick class
  rrect(d[0], d[1], d[2], 2);

module rowtray() {
  ox = row_x;  oy = row_y;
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
  // full-height dividers (stiffen + separate slots), embedded into the floor so
  // CGAL fuses them; tops stop at the flare start so stacked trays still seat
  for (i = [1:row_slots-1])
    translate([wall, wall + i*slot_y + (i-1)*div_wall, floor - 0.6])
      cube([slot_x, div_wall, slot_z - c + 0.6]);
  // render-only stick ghosts: slot_across x row_layers loose sticks per slot
  if (show_sticks)
    color("DarkOliveGreen", 0.75)
      for (s = [0:row_slots-1], l = [0:row_layers-1], i = [0:slot_across-1])
        translate([wall + slot_slack_x/2,
                   wall + s*(slot_y + div_wall) + slot_slack_y/2
                   + i*(stick_w + 1.0),
                   floor + l*stick_t])
          cube([stick_l, stick_w, stick_t]);
}
f1_inner_x = f1_nx * f1_pitch_x - (f1_pitch_x - stick_t) + 2*f1_slack; // 72
f1_inner_y = 2 * stick_w + f1_row_gap + 2*f1_slack;                    // 45
f2_inner_x = 2 * stick_l + f2_col_gap;                                 // 150
f2_inner_y = 6 * stick_w + 5 * f2_row_gap;                             // 124

/* ---------------- dispatch ---------------- */
echo(str("part=", part, " f1_inner=", f1_inner_x, "x", f1_inner_y,
         " f2_inner=", f2_inner_x, "x", f2_inner_y));
if (part == "bin")       bin();
if (part == "case_f1")   cased_box(f1_inner_x, f1_inner_y, f1_depth, f1_skirt);
if (part == "lid_f1")    cased_lid(f1_inner_x, f1_inner_y, f1_skirt);
if (part == "wallet_f2") cased_box(f2_inner_x, f2_inner_y, stick_t + f2_z_slack, f2_skirt);
if (part == "lid_f2")    cased_lid(f2_inner_x, f2_inner_y, f2_skirt);
if (part == "rowtray")   rowtray();
if (part == "blank")     blank();
if (part == "blank_lava680") blank_dim(lava680);
if (part == "blank_gnb850")  blank_dim(gnb850);
