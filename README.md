# openscad-designs

Parametric OpenSCAD designs by cori. The `.scad` sources live here; they are imported
into **Thingport** (https://thingport.407.lol), which renders them in-browser and lets
anyone tweak parameters via its OpenSCAD script customizer (self-hosted MakerWorld
Customizer equivalent).

## Layout

- one directory per design: `<design>/<design>.scad` + optional assets (`.dxf`, `.stl`, fonts)
- write parameters with standard OpenSCAD Customizer syntax (`x = 10; // [1:50]`,
  `/* [Hidden] */` guard at the bottom) so Thingport generates sliders/dropdowns
- keep designs single-file where possible; avoid includes beyond well-known libraries
  (BOSL2, MCAD, NopSCADlib)

Hosting task: Marvin → "OpenSCAD customizer hosting (Runtipi)"
