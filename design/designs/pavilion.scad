// pavilion.scad — the first FCAD test design.
// A small open pavilion you can walk around in Godot:
// a floor, four pillars and a flat roof.
//
// Units are millimetres (the CAD habit). The export script
// turns them into metres for Godot.

floor_size   = 6000;  // 6 m square floor
floor_height = 200;   // 20 cm thick
pillar_size  = 300;   // 30 cm square pillars
pillar_h     = 2800;  // 2.8 m tall
roof_over    = 400;   // roof sticks out 40 cm past the floor
roof_h       = 250;

// Floor: centred on the origin, top surface at z = floor_height.
translate([-floor_size/2, -floor_size/2, 0])
    cube([floor_size, floor_size, floor_height]);

// Pillars: one near each corner, placed with two loops.
inset = 300;
for (x = [-1, 1], y = [-1, 1])
    translate([x * (floor_size/2 - inset) - pillar_size/2,
               y * (floor_size/2 - inset) - pillar_size/2,
               floor_height])
        cube([pillar_size, pillar_size, pillar_h]);

// Roof: a slab on top of the pillars.
roof_size = floor_size + 2 * roof_over;
translate([-roof_size/2, -roof_size/2, floor_height + pillar_h])
    cube([roof_size, roof_size, roof_h]);
