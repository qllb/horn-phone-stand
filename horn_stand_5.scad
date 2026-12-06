// ============================================================================
// horn_stand_5.scad — Upright Base + Removable Top Horn Lid (2-piece stand)
//
// Part 1 (Base + Phone Holder): Prints UPRIGHT as it sits on the desk.
//   - Seamless monolithic rounded exterior, zero outer supports (<=45°).
//   - Only the hidden underside of the front phone wall (inside the open
//     acoustic elbow) uses supports; wide open to remove and 100% hidden
//     inside the assembled horn.
//
// Part 2 (Top Horn Lid): Prints upright on its flat front mouth face.
//   - ZERO supports, ZERO bridges (max overhang <= 25°).
//   - Self-centering trapezoidal stepped lap-joint drops cleanly onto Part 1.
// ============================================================================

// --- Layout mode ---
// "print_plate" : Part 1 (upright) + Part 2 (on mouth rim) side by side
// "base"        : Part 1 only (Main base + phone slot, upright)
// "lid"         : Part 2 only (Top horn lid, standing on flat mouth rim)
// "assembled"   : Assembled upright preview on desk
// "exploded"    : Assembled upright preview with lid lifted 18 mm
layout = "print_plate";

// --- Phone + case dimensions (add ~1.5 mm clearance) ---
slot_w     = 76.0;  // Inner phone slot width
slot_t     = 13.0;  // Inner phone slot thickness
slot_depth = 26.0;  // Straight phone slot depth
tilt       = 15.0;  // Comfortable backward viewing angle (degrees)

// --- Soft 3D-flared horn & shell dimensions ---
wall        = 3.6;  // Horn side/roof wall thickness (room for clean lap joint)
floor_t     = 5.0;  // Sturdy desk floor thickness
horn_len    = 78.0; // Length of front flared horn (Y = 0 .. horn_len)
mouth_w     = 94.0; // Inner mouth width (true 3D horizontal flare!)
mouth_h     = 36.0; // Inner mouth height (keeps lower screen visible)
bend_r      = 13.0; // Smooth inner acoustic elbow radius
r_top_base  = 7.5;  // Rounded top/vertical outer corner radius at slot/throat
r_top_mouth = 13.0; // Generous soft rounded top corner radius at mouth
r_bot_edge  = 5.0;  // 45°-tangent soft bottom edge radius (<=45° overhang!)
heel_ext    = 15.0; // Rear anti-tip extension behind elbow back

// --- Split seam & stepped rabbet lap-joint ---
z_split    = 13.5;  // Horizontal split height along straight vertical horn side walls
lip_h      = 2.4;   // Height of raised inner registration lip on Part 1
lip_y0     = 8.0;   // Start lip slightly forward of elbow where roof is well above lip
lip_clear  = 0.25;  // Lateral fit clearance between Part 1 lip and Part 2 recess
lip_z_clr  = 0.35;  // Vertical top clearance inside Part 2 recess

// --- Built-in phone corner seat ledges ---
use_seat_ledge = true;
seat_ledge_w   = 4.5; // Width of left/right corner ledges (middle 67 mm open!)

// --- Resolution ---
horn_steps  = 28;
arc_steps   = 24;
corner_segs = 10;

// --- Derived geometry ---
W_slot_out   = slot_w + 2 * wall;         // 83.2 mm
W_mouth_out  = mouth_w + 2 * wall;        // 101.2 mm
throat_h     = slot_t;                    // 13.0 mm
H_throat_out = floor_t + throat_h + wall; // 21.6 mm
H_mouth_out  = floor_t + mouth_h + wall;  // 44.6 mm

a_end        = 90 - tilt;                 // 75°
R_in_cav     = bend_r;                    // 13.0 mm
R_out_cav    = bend_r + slot_t;           // 26.0 mm
R_in_out     = R_in_cav - wall;           // 9.4 mm
R_out_out    = R_out_cav + wall;          // 29.6 mm (back of elbow)
z_center     = floor_t + R_out_cav;       // 31.0 mm (center of elbow arcs at Y=0)

// Smooth C1 easing (horizontal tangent at t=0, gentle flare to t=1)
function smooth_flare(t) = t * t * (1.7 - 0.7 * t);
function smooth_s(t)     = t * t * (3 - 2 * t);

// 2D XZ cross-section (CCW in XZ, symmetric about X=0) with:
// - 45°-tangent soft bottom corners (`r_bot`) for <=45° support-free bed layers
// - True circular rounded top corners (`r_top`)
function arch_section_2d(w, z0, z1, r_bot, r_top, segs = 10) =
    let(
        h    = z1 - z0,
        hw   = w / 2,
        rt   = min(r_top, hw - 0.5, h * 0.62),
        rb   = min(r_bot, hw - 0.5, max(0.2, h - rt - 0.5)),
        s2   = sqrt(2) / 2,
        x_b0 = hw - rb * (2 - 2 * s2),
        br_arc = [for (i = [0 : segs])
            let(a = -45 + 45 * i / segs)
            [hw - rb + rb * cos(a), z0 + rb + rb * sin(a)]
        ],
        tr_arc = [for (i = [0 : segs])
            let(a = 90 * i / segs)
            [hw - rt + rt * cos(a), z1 - rt + rt * sin(a)]
        ],
        tl_arc = [for (i = [0 : segs])
            let(a = 90 + 90 * i / segs)
            [-hw + rt + rt * cos(a), z1 - rt + rt * sin(a)]
        ],
        bl_arc = [for (i = [0 : segs])
            let(a = 180 + 45 * i / segs)
            [-hw + rb + rb * cos(a), z0 + rb + rb * sin(a)]
        ]
    )
    concat(
        [[x_b0, z0]],
        br_arc,
        tr_arc,
        tl_arc,
        bl_arc,
        [[-x_b0, z0]]
    );

// Watertight loft along +Y from stacked XZ slices [[pts_xz, y], ...]
// CCW in XZ viewed from -Y -> outward normals!
module loft_y(slices) {
    L = len(slices);
    n = len(slices[0][0]);
    pts = [for (k = [0 : L - 1], i = [0 : n - 1])
        [slices[k][0][i][0], slices[k][1], slices[k][0][i][1]]
    ];
    cap0 = [[for (i = [n - 1 : -1 : 0]) i]];
    cap1 = [[for (i = [0 : n - 1]) (L - 1) * n + i]];
    sides = [for (k = [0 : L - 2], i = [0 : n - 1])
        let(
            j = (i + 1) % n,
            a = k * n + i,
            b = k * n + j,
            c = (k + 1) * n + j,
            d = (k + 1) * n + i
        )
        each [[a, b, c], [a, c, d]]
    ];
    polyhedron(points = pts, faces = concat(cap0, cap1, sides), convexity = 10);
}

// Watertight loft along elbow/slot moving toward -Y/+Z (opposite direction of +Y, so flipped winding!)
module loft_rings_neg_y(rings) {
    L = len(rings);
    n = len(rings[0]);
    pts = [for (k = [0 : L - 1], i = [0 : n - 1]) rings[k][i]];
    // Ring 0 faces +Y; Ring L-1 faces slot top (-Y/+Z)
    cap0 = [[for (i = [0 : n - 1]) i]];
    cap1 = [[for (i = [n - 1 : -1 : 0]) (L - 1) * n + i]];
    sides = [for (k = [0 : L - 2], i = [0 : n - 1])
        let(
            j = (i + 1) % n,
            a = k * n + i,
            b = k * n + j,
            c = (k + 1) * n + j,
            d = (k + 1) * n + i
        )
        each [[a, d, c], [a, c, b]]
    ];
    polyhedron(points = pts, faces = concat(cap0, cap1, sides), convexity = 10);
}

// Map 2D XZ section around elbow arc centered at (0, 0, z_center)
function elbow_ring(sec_xz, a) =
    [for (p = sec_xz)
        let(r = z_center - p[1])
        [p[0], -r * sin(a), z_center - r * cos(a)]
    ];

// Offset elbow_ring(a_end) straight along slot_dir = (0, -cos(a_end), sin(a_end))
function slot_ring(sec_xz, d) =
    let(
        base = elbow_ring(sec_xz, a_end),
        dy   = -cos(a_end) * d,
        dz   =  sin(a_end) * d
    )
    [for (p = base) [p[0], p[1] + dy, p[2] + dz]];

// --- Horn Outer & Inner 3D-Flared Lofts (Y = 0 .. horn_len) ---
function horn_w_out(t)  = W_slot_out + (W_mouth_out - W_slot_out) * smooth_s(t);
function horn_h_out(t)  = H_throat_out + (H_mouth_out - H_throat_out) * smooth_flare(t);
function horn_rt_out(t) = r_top_base + (r_top_mouth - r_top_base) * smooth_s(t);

module horn_outer_solid(y_start = -0.1, y_end = horn_len, w_delta = 0, z_top_delta = 0) {
    slices = [for (i = [0 : horn_steps])
        let(
            y  = y_start + (y_end - y_start) * i / horn_steps,
            t  = min(1, max(0, y / horn_len)),
            w  = horn_w_out(t) + w_delta,
            z1 = horn_h_out(t) + z_top_delta,
            rt = max(1.5, horn_rt_out(t) + w_delta / 2),
            rb = max(1.0, r_bot_edge + w_delta / 2)
        )
        [arch_section_2d(w, 0, z1, rb, rt, corner_segs), y]
    ];
    loft_y(slices);
}

module horn_inner_cavity(y_start = -0.8, y_end = horn_len + 4) {
    slices = [for (i = [0 : horn_steps])
        let(
            y     = y_start + (y_end - y_start) * i / horn_steps,
            t     = min(1, max(0, y / horn_len)),
            t_ext = y > horn_len ? 1 + (y - horn_len) / horn_len : max(0, y / horn_len),
            w     = (W_slot_out + (W_mouth_out - W_slot_out) * smooth_s(min(1, t_ext))) - 2 * wall,
            z1    = (H_throat_out + (H_mouth_out - H_throat_out) * (y <= horn_len ? smooth_flare(t) : 1 + 1.3 * (y - horn_len) / horn_len)) - wall,
            rt    = max(2.0, horn_rt_out(t) - wall),
            rb    = max(1.5, r_bot_edge - wall * 0.5)
        )
        [arch_section_2d(w, floor_t, z1, rb, rt, corner_segs), y]
    ];
    loft_y(slices);
}

// --- Curved Elbow + Straight Tilted Phone Slot (Y <= 0) ---
module elbow_and_slot_outer() {
    sec = arch_section_2d(W_slot_out, 0, H_throat_out, r_bot_edge, r_top_base, corner_segs);
    rings = concat(
        [[for (p = sec) [p[0], 0.05, p[1]]]], // tiny overlap at Y=0
        [for (i = [0 : arc_steps]) elbow_ring(sec, a_end * i / arc_steps)],
        [slot_ring(sec, slot_depth)]
    );
    loft_rings_neg_y(rings);
}

module elbow_and_slot_cavity() {
    // Inner curved elbow (matches horn inner cavity at Y=0!)
    sec_el = arch_section_2d(slot_w, floor_t, floor_t + throat_h, max(1.5, r_bot_edge - wall * 0.5), r_top_base - wall, corner_segs);
    rings_el = concat(
        [[for (p = sec_el) [p[0], 1.2, p[1]]]],
        [for (i = [0 : arc_steps]) elbow_ring(sec_el, a_end * i / arc_steps)]
    );
    loft_rings_neg_y(rings_el);

    // Straight phone slot (crisp gentle 2.2 mm inner corner rounds so phone sits squarely!)
    sec_sl = arch_section_2d(slot_w, floor_t, floor_t + throat_h, 2.2, 2.2, corner_segs);
    rings_sl = [
        slot_ring(sec_sl, -0.8),
        slot_ring(sec_sl, slot_depth + 8)
    ];
    loft_rings_neg_y(rings_sl);
}

// --- Seamless Self-Supporting Rounded Rear Anti-Tip Base (Y <= 0, max overhang <= 45°!) ---
module rear_anti_tip_base() {
    y_back_el = -R_out_out * sin(a_end);           // -28.6 mm
    z_back_el = z_center - R_out_out * cos(a_end); // 23.3 mm
    y_heel    = y_back_el - heel_ext;              // -43.6 mm (well past 165mm phone CoG!)
    z_blend   = z_back_el + 12.0;                  // blends cleanly into tilted slot back wall!
    s2        = sqrt(2) / 2;

    // 2D XY shape with rounded REAR corners (`r_rear`) and square FRONT edge at `y_hi`
    // so it merges 100% seamlessly into the Y = 0 horn side walls with zero notch!
    function heel_xy(w, y_lo, y_hi, r_rear, segs = 10) =
        let(
            hw = w / 2,
            rc = min(r_rear, hw - 0.5, max(0.5, (y_hi - y_lo) - 1.0))
        )
        concat(
            [for (i = [0 : segs]) let(a = -90 + 90 * i / segs) [ hw - rc + rc * cos(a), y_lo + rc + rc * sin(a)]],
            [[ hw, y_hi], [-hw, y_hi]],
            [for (i = [0 : segs]) let(a = 180 + 90 * i / segs) [-hw + rc + rc * cos(a), y_lo + rc + rc * sin(a)]]
        );

    function bot_inset(z) =
        let(
            rb  = r_bot_edge,
            z45 = rb * (1 - s2),
            d45 = rb * (1 - s2)
        )
        z >= rb ? 0 :
        z >= z45 ? rb * (1 - sqrt(max(0, 1 - pow((rb - z) / rb, 2)))) :
        d45 + (z45 - z);

    // Smooth rear S-curve strictly leaning INWARD as Z rises, arriving flush with tilted back wall at z_blend
    y_at_blend = y_back_el - (z_blend - z_back_el) * tan(tilt);
    function y_rear(z) =
        let(t = min(1, max(0, (z - r_bot_edge) / (z_blend - r_bot_edge))))
        y_heel + (y_at_blend - y_heel) * smooth_s(t);

    // Front boundary of heel stays at Y = 0.5 below z_split (seamless into horn!),
    // then tucks cleanly inside the solid phone slot back/sides above z_split!
    function y_front(z) =
        z <= z_split - 0.5 ? 0.5 :
        let(
            // Tuck strictly behind the front elbow cavity wall so it never blocks the open elbow/horn
            t = min(1, max(0, (z - (z_split - 0.5)) / (z_blend - (z_split - 0.5))))
        )
        0.5 + (y_at_blend + 10.0 - 0.5) * smooth_s(t);

    // Width tapers very slightly at top only where it merges inside the slot side walls
    z_list = concat(
        [0, r_bot_edge * (1 - s2)],
        [for (i = [1 : 6]) r_bot_edge * (1 - s2) + (r_bot_edge - r_bot_edge * (1 - s2)) * i / 6],
        [for (i = [1 : 22]) r_bot_edge + (z_blend - r_bot_edge) * i / 22]
    );

    L = len(z_list);
    layers_xy = [for (z = z_list)
        let(
            d  = bot_inset(z),
            // Taper slightly inward near z_blend so top cap hides completely inside tilted back wall!
            w_taper = z > z_back_el ? (z - z_back_el) / (z_blend - z_back_el) * 0.4 : 0,
            w  = W_slot_out - 2 * d - w_taper,
            yl = y_rear(z) + d,
            yh = max(yl + 4.0, y_front(z))
        )
        [heel_xy(w, yl, yh, max(1.5, r_top_base - d), corner_segs), z]
    ];

    n = len(layers_xy[0][0]);
    pts = [for (k = [0 : L - 1], i = [0 : n - 1])
        [layers_xy[k][0][i][0], layers_xy[k][0][i][1], layers_xy[k][1]]
    ];
    bot_cap = [[for (i = [0 : n - 1]) i]];
    top_cap = [[for (i = [n - 1 : -1 : 0]) (L - 1) * n + i]];
    sides = [for (k = [0 : L - 2], i = [0 : n - 1])
        let(
            j = (i + 1) % n,
            a = k * n + i,
            b = k * n + j,
            c = (k + 1) * n + j,
            d = (k + 1) * n + i
        )
        each [[a, d, c], [a, c, b]]
    ];
    polyhedron(points = pts, faces = concat(bot_cap, top_cap, sides), convexity = 10);
}

// --- Built-in Self-Supporting Phone Corner Seat Ledges (45° undersides!) ---
module phone_seat_ledges() {
    y_f = -R_in_cav  * sin(a_end);
    z_f =  z_center - R_in_cav  * cos(a_end);
    y_b = -R_out_cav * sin(a_end);
    z_b =  z_center - R_out_cav * cos(a_end);

    for (sx = [-1, 1]) {
        hull() {
            translate([sx * (slot_w / 2 - seat_ledge_w / 2), (y_f + y_b) / 2, (z_f + z_b) / 2])
                rotate([tilt, 0, 0])
                    cube([seat_ledge_w + 1.0, slot_t + 1.0, 0.8], center = true);
            translate([sx * (slot_w / 2 + 0.5), (y_f + y_b) / 2, (z_f + z_b) / 2 - seat_ledge_w - 0.5])
                rotate([tilt, 0, 0])
                    cube([0.5, slot_t + 1.0, 0.8], center = true);
        }
    }
}

// Solid stepped lap-joint volume (no coplanar inner subtraction — cleanly trimmed by caller!)
// When `taper_rear > 0`, tapers the rear end (`y0`) inward at <=45° so Part 2 prints with 0 bridges!
module horn_lap_solid(w_inset_outer, z_lo, z_hi, y0, y1, taper_rear = 0) {
    y_min = y0 - taper_rear;
    slices = concat(
        taper_rear > 0.05 ? [
            let(
                t0 = min(1, max(0, y_min / horn_len)),
                w0 = horn_w_out(t0) - 2 * (w_inset_outer + taper_rear * 0.7),
                z1 = horn_h_out(t0) + 4.0
            )
            [arch_section_2d(w0, 0, z1, max(1.0, r_bot_edge - w_inset_outer), max(1.5, horn_rt_out(t0) - w_inset_outer), corner_segs), y_min]
        ] : [],
        [for (i = [0 : horn_steps])
            let(
                y  = y0 + (y1 - y0) * i / horn_steps,
                t  = min(1, max(0, y / horn_len)),
                w  = horn_w_out(t) - 2 * w_inset_outer,
                z1 = horn_h_out(t) + 4.0
            )
            [arch_section_2d(w, 0, z1, max(1.0, r_bot_edge - w_inset_outer), max(1.5, horn_rt_out(t) - w_inset_outer), corner_segs), y]
        ]
    );
    intersection() {
        loft_y(slices);
        translate([-100, y_min - 0.5, z_lo])
            cube([200, y1 - y_min + 1.0, z_hi - z_lo]);
    }
}

// ============================================================================
// PART 1: Main Base + Phone Holder (prints UPRIGHT on Z = 0)
// ============================================================================
module part1_base() {
    difference() {
        union() {
            // 1. Curved elbow + tilted phone slot + seamless rear anti-tip base (Y <= 0)
            elbow_and_slot_outer();
            rear_anti_tip_base();

            // 2. Lower U-shaped horn trough (Y >= 0, Z <= z_split)
            intersection() {
                horn_outer_solid(-0.3, horn_len);
                translate([-100, -0.5, -1])
                    cube([200, horn_len + 2, z_split + 1]);
            }

            // 3. Raised inner stepped lap-joint lip along both flared horn side walls
            horn_lap_solid(wall * 0.5, z_split - 1.0, z_split + lip_h, lip_y0, horn_len - 1.2);
        }

        // Subtract full inner acoustic channel & phone slot ONCE (zero coplanar slivers!)
        horn_inner_cavity(-1.0, horn_len + 5);
        elbow_and_slot_cavity();
    }

    // Add self-supporting 45° phone corner seat ledges inside slot
    if (use_seat_ledge) {
        intersection() {
            union() {
                elbow_and_slot_outer();
                rear_anti_tip_base();
            }
            phone_seat_ledges();
        }
    }
}

// ============================================================================
// PART 2: Top Horn Lid (in assembled coordinates: Y in [0, horn_len], Z >= z_split)
// ============================================================================
module part2_lid_assembled() {
    difference() {
        // Upper curved hood of the 3D-flared horn
        intersection() {
            horn_outer_solid(-0.2, horn_len);
            translate([-100, 0.0, z_split])
                cube([200, horn_len + 1, 100]);
        }

        // Inner acoustic roof cavity
        horn_inner_cavity(-1.0, horn_len + 5);

        // Matching stepped lap-joint recess along left & right rails (45° rear ramp -> 0 bridges!)
        horn_lap_solid(
            wall * 0.5 - lip_clear,
            z_split - 1.0,
            z_split + lip_h + lip_z_clr,
            lip_y0 - lip_clear,
            horn_len - 1.2 + lip_clear,
            taper_rear = wall * 1.1
        );
    }
}

// Part 2 oriented for ZERO-SUPPORT printing: standing on its flat front mouth face (Y = horn_len -> Z = 0)
module part2_lid_print() {
    translate([0, -z_split, horn_len])
        rotate([-90, 0, 0])
            part2_lid_assembled();
}

// --- Layout output ---
if (layout == "print_plate") {
    part1_base();
    // Place Part 2 neatly beside Part 1 standing on its flat front mouth rim
    translate([120, 22, 0])
        part2_lid_print();
} else if (layout == "base") {
    part1_base();
} else if (layout == "lid") {
    part2_lid_print();
} else if (layout == "assembled") {
    part1_base();
    part2_lid_assembled();
} else if (layout == "exploded") {
    part1_base();
    translate([0, 0, 18]) part2_lid_assembled();
}
