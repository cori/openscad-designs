// The Big Orange Splot — parametric splot (paint-splat) profile generator.
//
// splot_profile() returns the outside outline of a splot as a list of
// [x, y] points, centered on the origin and normalized so the largest
// radius equals size/2 (i.e. `size` is the overall diameter).
//
// Shape model: a fat central mass (base radius) plus several radiating
// gaussian "drips" (one hero drip per splot) plus three seeded sine
// harmonics for organic unevenness / a ragged edge.
//
// seed + size + spikiness are the inputs; everything else derives from the seed.
// spikiness scales the drip amplitudes: <1 rounder, >1 spikier.

/* [Splot] */
seed = 7;          // [0:999] seed for the random shape
size = 80;         // [20:200] overall diameter in mm
thickness = 4;     // [1:20] extrusion height in mm
spikiness = 0.75;  // [0.3:0.05:1.6] drip length/spike amount
limbs = 0;         // [0:10] limb count: 0 = random per seed (kept in 3-8)

/* [Center opening] */
opening = 0;       // [0:0.1:150] center hole diameter in mm (0 = solid)

/* [Hidden] */
detail = 220;      // points around the outline

function clamp(v, lo, hi) = min(hi, max(lo, v));

function angdiff(a, b) = ((a - b + 540) % 360) - 180;

function lobe_sum(a, lobes, i = 0) =
    i >= len(lobes) ? 0
    : let(d = angdiff(a, lobes[i][0]) / lobes[i][1])
      lobes[i][2] * exp(-0.5 * d * d) + lobe_sum(a, lobes, i + 1);

// drips: [angle_deg, angular sigma_deg, amplitude as fraction of base radius]
// one hero drip (longer) plus one stringer (narrow + long) per splot
// limb count is bounded 3-8 either way so it stays a blob, not a flower
function splot_drips(seed, spikiness = 1, limbs = 0) =
    let(
        n       = limbs > 0 ? clamp(round(limbs), 3, 8)
                            : clamp(5 + floor(rands(0, 3.999, 1, seed)[0]), 3, 8),
        sector  = 360 / n,
        jitter  = rands(-0.38, 0.38, n, seed + 11),
        centers = [for (i = [0:n - 1]) (i + 0.5 + jitter[i]) * sector],
        widths  = rands(2.5, 7, n, seed + 23),
        amps0   = [for (a = rands(0, 1, n, seed + 37)) 0.12 + pow(a, 1.7) * 0.75],
        hero    = floor(rands(0, n - 0.001, 1, seed + 41)[0]),
        wide    = [for (i = [0:n - 1])
                    [centers[i], widths[i], amps0[i] * (i == hero ? 1.6 : 1) * spikiness]],
        stringer = [rands(0, 360, 1, seed + 97)[0],
                    rands(2.5, 4.5, 1, seed + 101)[0],
                    rands(0.35, 0.7, 1, seed + 103)[0] * spikiness]
    )
    concat(wide, [stringer]);

// three harmonics: two low-frequency wobbles + one ragged-edge ripple
function splot_wobble(seed) = [
    rands(0.04, 0.09, 1, seed + 53)[0], 2 + floor(rands(0, 2.999, 1, seed + 59)[0]), rands(0, 360, 1, seed + 61)[0],
    rands(0.02, 0.05, 1, seed + 67)[0], 5 + floor(rands(0, 3.999, 1, seed + 71)[0]), rands(0, 360, 1, seed + 73)[0],
    rands(0.008, 0.02, 1, seed + 79)[0], 11 + floor(rands(0, 5.999, 1, seed + 83)[0]), rands(0, 360, 1, seed + 89)[0]
];

function splot_raw_r(a, drips, wob) =
    0.5
    + lobe_sum(a, drips)
    + wob[0] * sin(wob[1] * a + wob[2])
    + wob[3] * sin(wob[4] * a + wob[5])
    + wob[6] * sin(wob[7] * a + wob[8]);

function splot_profile(seed = 7, size = 80, detail = 220, spikiness = 1, limbs = 0) =
    let(
        drips = splot_drips(seed, spikiness, limbs),
        wob   = splot_wobble(seed),
        raw   = [for (i = [0:detail - 1]) splot_raw_r(i * 360 / detail, drips, wob)],
        k     = (size / 2) / max(raw)
    )
    [for (i = [0:detail - 1])
        let(a = i * 360 / detail, r = splot_raw_r(a, drips, wob) * k)
        [r * cos(a), r * sin(a)]];

// minimum outline radius — used to cap the center opening so the hole can
// never punch through a thin neck and split the splot into loose pieces.
function splot_min_radius(seed, size, spikiness, limbs = 0) =
    let(
        drips = splot_drips(seed, spikiness, limbs),
        wob   = splot_wobble(seed),
        raw   = [for (i = [0:detail - 1]) splot_raw_r(i * 360 / detail, drips, wob)],
        k     = (size / 2) / max(raw)
    )
    min(raw) * k;

module splot_2d(seed = 7, size = 80, spikiness = 1, limbs = 0) {
    polygon(splot_profile(seed, size, detail, spikiness, limbs));
}

// one splot: solid (opening = 0) or with a center hole (downlight ring).
// the hole is capped at 2/3 of the minimum outline radius so the ring can
// never break into separate pieces; a clamp warns on the console.
module splot(seed = seed, size = size, thickness = thickness,
             spikiness = spikiness, limbs = limbs, opening = opening) {
    max_opening = 2 * splot_min_radius(seed, size, spikiness, limbs) * 2 / 3;
    open_d      = opening > 0 ? min(opening, max_opening) : 0;
    if (opening > max_opening)
        echo(str("opening clamped: requested ", opening,
                 " mm, max for this shape ", floor(max_opening * 10) / 10, " mm"));
    color("orange")
        difference() {
            linear_extrude(height = thickness)
                splot_2d(seed, size, spikiness, limbs);
            if (open_d > 0)
                translate([0, 0, -0.1])
                    linear_extrude(height = thickness + 0.2)
                        circle(d = open_d, $fn = 128);
        }
}

splot();
