// ============================================================================
// horn_stand_4.scad — Two-piece soft-rounded passive horn phone stand
// Splits symmetrically down the center plane so both halves print flat on
// their outer side walls with ZERO supports, ZERO bridges, and <=45° fillets.
// ============================================================================

// --- Layout mode ---
// "print_plate" : Both halves side-by-side ready to slice (ZERO supports)
// "left"        : Left half only (with alignment pins)
// "right"       : Right half only (with alignment sockets)
// "assembled"   : Upright assembled preview on desk
layout = "print_plate";

// --- Phone + case dimensions (add ~1.5 mm clearance) ---
slot_w     = 76.0;  // Inner phone slot width
slot_t     = 13.0;  // Inner phone slot thickness
slot_depth = 26.0;  // Straight slot depth before acoustic elbow
tilt       = 15.0;  // Comfortable backward viewing angle (degrees)

// --- Soft rounded horn & shell dimensions ---
wall       = 2.4;   // Side wall & acoustic tunnel thickness
front_wall = 3.2;   // Front phone slot wall thickness
back_wall  = 5.2;   // Rear phone slot wall (sturdy + houses top-rear pin)
floor_t    = 5.6;   // Weighted desk floor (stability + houses bottom pin)
roof_wall  = 5.2;   // Horn roof thickness at mouth (houses front-top pin)
horn_len   = 76.0;  // Length of front curved horn
mouth_h    = 36.0;  // Inner mouth height (keeps lower screen unobstructed)
bend_r     = 14.0;  // Smooth inner acoustic elbow bend radius
edge_r     = 7.0;   // Soft 45°-tangent outer edge rounding radius
slot_z0    = 4.5;   // Side margin outside phone slot (gives W = slot_w + 9)
heel_back  = 48.0;  // Rear anti-tip extension behind elbow center
r_heel     = 9.5;   // Soft rear heel rounding radius

// --- Built-in phone seat ledges (holds phone above elbow, keeps speakers open) ---
use_seat_ledge = true;
seat_ledge_w   = 4.5; // Width of left/right corner seat ledges inside slot
seat_ledge_h   = 2.2; // Depth of ledge shelf along slot walls

// --- Two-piece alignment pins & sockets ---
pin_dia    = 2.8;   // Pin diameter (Left half, points straight +Z)
pin_h      = 3.8;   // Pin height
pin_clear  = 0.22;  // Radial clearance for socket (0.15 = tight press, 0.25 = glue slip)
pin_chamf  = 0.7;   // 45° lead-in chamfer on pins and sockets

// --- Resolution ---
curve_steps = 36;
fillet_steps = 10;
$fn = 36;

// --- Derived geometry ---
W       = slot_w + 2 * slot_z0;
half_W  = W / 2;
a_end   = 90 - tilt;
slot_dir = [-cos(a_end), sin(a_end)]; // Upward along phone slot
slot_n   = [ sin(a_end), cos(a_end)]; // Forward perpendicular to slot

cy         = floor_t + slot_t + bend_r;
R_in_cav   = bend_r;
R_out_cav  = bend_r + slot_t;
R_in_out   = R_in_cav - front_wall;
R_out_back = R_out_cav + back_wall;

y_mouth_in_top  = floor_t + mouth_h;
y_mouth_out_top = y_mouth_in_top + roof_wall;

function pt(r, a) = [-r * sin(a), cy - r * cos(a)];
function unit2(v) = v / norm(v);
function left_n(u) = [-u[1], u[0]];
function is_in(val, arr) = len([for (x = arr) if (x == val) x]) > 0;

function bezier3(p0, p1, p2, p3, t) =
    let(u = 1 - t)
    u*u*u * p0 + 3*u*u*t * p1 + 3*u*t*t * p2 + t*t*t * p3;

function bezier_pts(p0, p1, p2, p3, steps, skip_first = false) =
    [for (i = [skip_first ? 1 : 0 : steps])
        bezier3(p0, p1, p2, p3, i / steps)
    ];

function arc_pts(c, r, a0, a1, steps, skip_first = false) =
    [for (i = [skip_first ? 1 : 0 : steps])
        let(a = a0 + (a1 - a0) * i / steps)
        [c[0] + r * cos(a), c[1] + r * sin(a)]
    ];

// Exact inward offset of a CCW 2D polygon; edges in `open_edges` stay flat & flush
function offset_poly(pts, d, open_edges = []) =
    let(n = len(pts))
    [for (i = [0 : n - 1])
        let(
            ip     = (i + n - 1) % n,
            in_    = (i + 1) % n,
            u_prev = unit2(pts[i] - pts[ip]),
            u_next = unit2(pts[in_] - pts[i]),
            n_prev = left_n(u_prev),
            n_next = left_n(u_next),
            p_open = is_in(ip, open_edges),
            n_open = is_in(i, open_edges)
        )
        (d == 0 || (p_open && n_open)) ? pts[i] :
        n_open ? pts[i] + (d / (u_next * n_prev)) * u_next :
        p_open ? pts[i] + (d / ((-u_prev) * n_next)) * (-u_prev) :
        let(
            b     = n_prev + n_next,
            denom = b * n_prev
        )
        pts[i] + (d / denom) * b
    ];

// 45°-tangent soft rounded edge profile: returns [[inset_d, z], ...] from z = z_base to z = R
// Strictly <= 45° overhang everywhere; transitions smoothly (G1) into circular arc of radius R.
function fillet_45_profile(R, z_base = 0, steps = 10) =
    let(
        s2  = sqrt(2) / 2,
        z45 = R * (1 - s2),
        d45 = R * (1 - s2),
        d0  = d45 + max(0, z45 - z_base)
    )
    concat(
        z_base < z45 - 0.01 ? [[d0, z_base]] : [],
        [for (i = [0 : steps])
            let(
                th = 45 * (1 - i / steps), // 45° down to 0° (vertical)
                z  = R * (1 - sin(th)),
                d  = R * (1 - cos(th))
            )
            if (z >= z_base - 0.001) [d, max(z, z_base)]
        ]
    );

// Watertight lofted polyhedron from stacked CCW 2D layers [[pts, z], ...]
module loft_layers(layers) {
    L = len(layers);
    n = len(layers[0][0]);
    pts = [for (k = [0 : L - 1], i = [0 : n - 1])
        [layers[k][0][i][0], layers[k][0][i][1], layers[k][1]]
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

// --- Smooth 2D Outer Silhouette (CCW in XY side-view) ---
P_out_sf     = pt(R_in_out,   a_end) + slot_depth * slot_dir;
P_out_sb     = pt(R_out_back, a_end) + slot_depth * slot_dir;
P_out_roof0  = pt(R_in_out, 0); // [0, cy - R_in_out], horizontal tangent!
flare_ang    = 20;

// Smooth curved horn roof from mouth back to elbow tangent (CCW order)
outer_roof_rev = bezier_pts(
    [horn_len, y_mouth_out_top],
    [horn_len - 24, y_mouth_out_top - 24 * tan(flare_ang)],
    [28, P_out_roof0[1]],
    P_out_roof0,
    curve_steps
);

// Concave front elbow arc (skip first point since outer_roof_rev ends at P_out_roof0)
outer_elbow_arc = [for (i = [1 : curve_steps]) pt(R_in_out, a_end * i / curve_steps)];

// Smooth organic G1-tangent anti-tip rear S-curve from slot back down to rounded heel on Y=0
P_rear_mid  = pt(R_out_back, a_end) + (slot_depth * 0.62) * slot_dir;
P_heel_side = [-heel_back, r_heel];
rear_sweep  = bezier_pts(
    P_rear_mid,
    P_rear_mid  - 11.0 * slot_dir,   // G1 tangent to tilted phone slot back wall (zero crease!)
    P_heel_side + [ 0.0,  16.0],     // G1 tangent to vertical rear heel arc
    P_heel_side,
    curve_steps
);
rear_heel_arc = arc_pts([-heel_back + r_heel, r_heel], r_heel, 180, 270, 18, skip_first = true);

outer_2d = concat(
    [[horn_len, 0]],         // 0: bottom-front mouth corner
    outer_roof_rev,          // 1 .. 1+curve_steps (edge 0 is mouth: [horn_len,0] -> [horn_len, y_mouth_out_top])
    outer_elbow_arc,         // curve_steps points
    [P_out_sf, P_out_sb],    // top of phone slot (open edge)
    rear_sweep,              // smooth flowing rear back
    rear_heel_arc            // smooth rounded heel onto Y=0
);

// Open edges stay flush during inward fillet offsetting: mouth = 0, slot top = i_sf_out
i_sf_out       = 1 + (curve_steps + 1) + curve_steps;
outer_open     = [0, i_sf_out];

// --- Smooth 2D Inner Acoustic Cavity (Horn + Elbow, CCW) ---
// Extends slightly past mouth (+X) for clean boolean subtraction
x_ext = horn_len + 6;
P_cav_roof0 = pt(R_in_cav, 0);
y_cav_ext   = y_mouth_in_top + (x_ext - horn_len) * tan(flare_ang);

inner_roof_rev = concat(
    [[x_ext, y_cav_ext]],
    bezier_pts(
        [horn_len, y_mouth_in_top],
        [horn_len - 24, y_mouth_in_top - 24 * tan(flare_ang)],
        [28, P_cav_roof0[1]],
        P_cav_roof0,
        curve_steps
    )
);
inner_elbow_front = [for (i = [1 : curve_steps]) pt(R_in_cav, a_end * i / curve_steps)];
// Inner horn+elbow cavity stops cleanly at start of straight slot (slot carved separately!)
inner_elbow_back  = [for (i = [0 : curve_steps]) pt(R_out_cav, a_end * (1 - i / curve_steps))];

horn_cav_2d = concat(
    [[x_ext, floor_t]],
    inner_roof_rev,
    inner_elbow_front,
    inner_elbow_back
);
// Edge 0 is open mouth (x_ext), edge i_elbow_top is throat junction with phone slot
i_elbow_top = 1 + len(inner_roof_rev) + len(inner_elbow_front) - 1;
horn_cav_open = [0, i_elbow_top];

// --- Straight Phone Slot 2D Profile (clean rectangular slot with tiny overlap into elbow) ---
slot_2d = [
    pt(R_in_cav,  a_end) - 0.5 * slot_dir,
    pt(R_in_cav,  a_end) + (slot_depth + 6) * slot_dir,
    pt(R_out_cav, a_end) + (slot_depth + 6) * slot_dir,
    pt(R_out_cav, a_end) - 0.5 * slot_dir
];

// --- Alignment Pin Coordinates (all 4 corners, centered inside solid walls) ---
P_pin_rear_top = pt(R_out_cav + back_wall / 2, a_end) + (slot_depth * 0.62) * slot_dir;
P_pin_rear_bot = [-34.5, 9.5];
P_pin_front_bot = [horn_len - 9.0, floor_t / 2];
// Front-top pin: evaluate roof Bezier near t = 0.10 (close to mouth) and center between outer & inner roof
t_ptop = 0.12;
p_roof_out_pin = bezier3(
    [horn_len, y_mouth_out_top],
    [horn_len - 24, y_mouth_out_top - 24 * tan(flare_ang)],
    [28, P_out_roof0[1]],
    P_out_roof0,
    t_ptop
);
p_roof_in_pin = bezier3(
    [horn_len, y_mouth_in_top],
    [horn_len - 24, y_mouth_in_top - 24 * tan(flare_ang)],
    [28, P_cav_roof0[1]],
    P_cav_roof0,
    t_ptop
);
P_pin_front_top = (p_roof_out_pin + p_roof_in_pin) / 2;

pin_positions = [
    P_pin_rear_top,
    P_pin_rear_bot,
    P_pin_front_bot,
    P_pin_front_top
];

// --- Builders ---

module outer_half_shell() {
    prof_z = fillet_45_profile(edge_r, 0, fillet_steps);
    layers = concat(
        [for (dz = prof_z) [offset_poly(outer_2d, dz[0], outer_open), dz[1]]],
        [[outer_2d, half_W]]
    );
    loft_layers(layers);
}

// Smoothly rounded inner acoustic horn & elbow cavity (exact parallel offset of outer edge fillet)
module horn_cavity_half() {
    // Inner curve is parallel to outer edge_r fillet at distance `wall`
    // Circle of radius R_in_f = edge_r - wall centered at (d_c = edge_r, z_c = edge_r)
    R_in_f = max(0.5, edge_r - wall);
    s2     = sqrt(2) / 2;
    z45_in = edge_r - R_in_f * s2;
    d45_in = edge_r - R_in_f * s2 - wall; // relative to inner wall (d=0 at z >= edge_r)
    // Wait: exact parallel distance from outer curve:
    // At z >= edge_r: outer is at d=0, inner wall is at d=0 (already inset by wall in 2D!)
    // Along arc theta in [0..45°]: outer d = edge_r*(1-cos), z = edge_r*(1-sin)
    // Inner point shifted inward along normal (+cos, +sin) by wall:
    //   z_in = edge_r - (edge_r - wall)*sin(th)
    //   d_in_from_inner = (edge_r - wall)*(1 - cos(th))
    // Along 45° line down to z = wall: slope is 45°, so d grows by (z45_in - z)!
    in_layers_f = concat(
        z45_in > wall + 0.05 ? [[d45_in + (z45_in - wall), wall]] : [],
        [for (i = [0 : fillet_steps])
            let(
                th = 45 * (1 - i / fillet_steps),
                z  = edge_r - R_in_f * sin(th),
                d  = R_in_f * (1 - cos(th))
            )
            if (z >= wall - 0.001) [d, max(z, wall)]
        ]
    );

    layers = concat(
        [for (dz = in_layers_f) [offset_poly(horn_cav_2d, dz[0], horn_cav_open), dz[1]]],
        [[horn_cav_2d, half_W + 1.0]]
    );
    loft_layers(layers);
}

// Clean straight phone slot cavity (starts at Z = slot_z0 with gentle 1.6 mm inner corner fillet)
module slot_cavity_half() {
    r_sc = 1.6;
    sc_steps = 5;
    layers = concat(
        [for (i = [0 : sc_steps])
            let(
                th = 90 * (1 - i / sc_steps), // 90° -> 0° (strictly upward-facing concave corner, 0° overhang!)
                z  = slot_z0 + r_sc * (1 - sin(th)),
                d  = r_sc * (1 - cos(th))
            )
            [offset_poly(slot_2d, d, [1, 3]), z]
        ],
        [[slot_2d, half_W + 1.0]]
    );
    loft_layers(layers);
}

// Built-in phone corner seat ledge (rests on Z = slot_z0 .. slot_z0 + seat_ledge_w, prints straight +Z!)
module seat_ledge_half() {
    // Small curved lip at the base of the straight slot on the outer corner only,
    // leaving the central ~67 mm completely unobstructed for bottom speakers.
    p_f0 = pt(R_in_cav,  a_end) - 2.0 * slot_dir;
    p_f1 = pt(R_in_cav,  a_end) + 0.2 * slot_dir;
    p_f2 = p_f1 - seat_ledge_h * slot_n;
    p_f3 = p_f0 - (seat_ledge_h * 0.4) * slot_n;

    p_b0 = pt(R_out_cav, a_end) - 2.0 * slot_dir;
    p_b1 = pt(R_out_cav, a_end) + 0.2 * slot_dir;
    p_b2 = p_b1 + seat_ledge_h * slot_n;
    p_b3 = p_b0 + (seat_ledge_h * 0.4) * slot_n;

    // Rests all the way down into the bed wall (Z = 0) so there is zero hanging underside
    linear_extrude(height = slot_z0 + seat_ledge_w, convexity = 4) {
        polygon([p_f0, p_f1, p_f2, p_f3]);
        polygon([p_b0, p_b1, p_b2, p_b3]);
    }
}

// Alignment pin pointing straight +Z from Z = half_W (ZERO overhang!)
module align_pin(pos) {
    r  = pin_dia / 2;
    ch = min(pin_chamf, r * 0.6, pin_h * 0.35);
    translate([pos[0], pos[1], half_W - 0.05])
        union() {
            cylinder(r = r, h = pin_h - ch + 0.05);
            translate([0, 0, pin_h - ch])
                cylinder(r1 = r, r2 = r - ch, h = ch);
        }
}

// Alignment socket pocketed straight -Z from Z = half_W (ZERO overhang!)
module align_socket(pos) {
    r   = pin_dia / 2 + pin_clear;
    dep = pin_h + 0.6;
    ch  = min(pin_chamf, 0.8);
    translate([pos[0], pos[1], half_W - dep])
        cylinder(r = r, h = dep + 0.2);
    // 45° lead-in chamfer at mouth of socket
    translate([pos[0], pos[1], half_W - ch])
        cylinder(r1 = r, r2 = r + ch, h = ch + 0.05);
}

// Base half body (Z in [0, half_W], outer wall on Z = 0, split face at Z = half_W)
module base_half() {
    union() {
        difference() {
            outer_half_shell();
            horn_cavity_half();
            slot_cavity_half();
        }
        if (use_seat_ledge) {
            intersection() {
                outer_half_shell();
                seat_ledge_half();
            }
        }
    }
}

// Left half (with alignment pins pointing +Z)
module left_half() {
    union() {
        base_half();
        for (p = pin_positions) align_pin(p);
    }
}

// Right half (mirrored X so it mates cleanly with Left half when flipped face-to-face,
// with alignment sockets pocketed -Z from Z = half_W!)
module right_half() {
    difference() {
        mirror([1, 0, 0]) base_half();
        for (p = pin_positions) align_socket([-p[0], p[1]]);
    }
}

// --- Output selection ---
if (layout == "print_plate") {
    // Left half on left, Right half placed neatly beside it (rotated 180° in XY to pack tightly!)
    translate([0, 0, 0]) left_half();
    translate([35, 118, 0]) rotate([0, 0, 180]) right_half();
} else if (layout == "left") {
    left_half();
} else if (layout == "right") {
    right_half();
} else if (layout == "assembled") {
    // Upright on desk (Y=0 becomes Z=0), with halves physically mated at center plane
    rotate([90, 0, 0]) {
        left_half();
        translate([0, 0, W])
            rotate([0, 180, 0])
                right_half();
    }
}
