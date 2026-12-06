$fn = 64;

// --- Phone + case dimensions (add ~1.5 mm clearance) ---
slot_w     = 85;    // Inner phone slot width
slot_t     = 13;    // Inner phone slot thickness
slot_depth = 28;    // Straight slot depth
tilt       = 10;    // Backward lean angle (degrees)

// --- Horn & wall dimensions ---
wall        = 1.6;  // Wall thickness (1.6 mm = 4 walls with 0.4 mm nozzle; min ~1.2 mm)
horn_len    = 72;   // Length of flat front horn section
mouth_h     = 28;   // Inner mouth height (keep <= 30 mm for clean bridging)
bend_r      = 12;   // Inner bend radius at front of elbow

// --- Support-free printing & edge finishing ---
edge_chamfer   = 0.8;  // 45° chamfer on bed-side & top-side outer rims
bridge_chamfer = 4.0;  // 45° inner bevel inside horn (cuts mouth bridge by 2x this)
foot_cutout    = true; // Split rear feet with 45° self-supporting underside
foot_w         = 12;   // Width of each rear foot
print_on_side  = true; // true = ready to slice with ZERO supports; false = upright preview

// --- Derived geometry ---
W           = slot_w + 2 * wall;
h_slot_out  = slot_t + 2 * wall;
h_mouth_out = mouth_h + 2 * wall;
R_in        = bend_r;
R_out       = bend_r + h_slot_out;
a_end       = 90 - tilt;

// Exact tangent angle where the expanding horn roof meets the inner bend arc
dx    = horn_len;
dy    = h_mouth_out - R_out;
D     = sqrt(dx * dx + dy * dy);
alpha = atan2(dx, -dy) - acos(min(0.99, R_in / D));

ec = min(edge_chamfer, wall * 0.6);
bc = max(0, min(bridge_chamfer, (slot_t - 3) / 2));

arc_steps = 36;
slot_dir  = [-cos(a_end), sin(a_end)];

function pt(r, a) = [-r * sin(a), R_out - r * cos(a)];

T_in = pt(R_in + wall, -alpha);

// Rear foot geometry (extended slightly behind elbow so tall phones don't tip)
P_back          = pt(R_out, a_end);
x_foot_back     = P_back[0] - 6;
foot_r          = 3.0;
foot_protrusion = sqrt(x_foot_back * x_foot_back + R_out * R_out) - R_out + 1;
use_cutout      = foot_cutout && (W > 2 * foot_w + 2 * foot_protrusion + 2);

// --- 2D Profiles (Side view: +X = front mouth, +Y = up, Y=0 = desk) ---

module outer_body_2d() {
    outer_arc = [for (i = [0 : arc_steps]) pt(R_out, a_end * i / arc_steps)];
    inner_arc = [for (i = [0 : arc_steps]) pt(R_in, a_end - (a_end + alpha) * i / arc_steps)];
    p_slot_back  = pt(R_out, a_end) + slot_depth * slot_dir;
    p_slot_front = pt(R_in,  a_end) + slot_depth * slot_dir;

    polygon(concat(
        [[horn_len, 0]],
        outer_arc,
        [p_slot_back, p_slot_front],
        inner_arc,
        [[horn_len, h_mouth_out]]
    ));
}

module foot_2d() {
    p_top = pt(R_out - foot_r, a_end);
    hull() {
        translate([x_foot_back + foot_r, foot_r]) circle(r = foot_r);
        translate([-foot_r, foot_r])              circle(r = foot_r);
        translate([p_top[0], p_top[1]])           circle(r = foot_r);
    }
}

// Inner cutout for straight phone slot + curved elbow (full width, un-chamfered)
module slot_elbow_cutout_2d() {
    r_o = R_out - wall;
    r_i = R_in  + wall;
    outer_arc = [for (i = [0 : arc_steps]) pt(r_o, a_end * i / arc_steps)];
    inner_arc = [for (i = [0 : arc_steps]) pt(r_i, a_end - (a_end + alpha) * i / arc_steps)];
    p_slot_back  = pt(r_o, a_end) + (slot_depth + 6) * slot_dir;
    p_slot_front = pt(r_i, a_end) + (slot_depth + 6) * slot_dir;

    polygon(concat(
        outer_arc,
        [p_slot_back, p_slot_front],
        inner_arc
    ));
}

// Convex inner cutout for front horn (inset by `d` on top & bottom walls for bridge bevel)
module horn_cutout_2d(d = 0) {
    tx = T_in[0] + d * sin(alpha);
    ty = T_in[1] - d * cos(alpha);
    x0 = -0.5;
    x1 = horn_len + 10;
    y_top0 = ty + (x0 - tx) * tan(alpha);
    y_top1 = ty + (x1 - tx) * tan(alpha);

    polygon([
        [x0, wall + d],
        [x1, wall + d],
        [x1, y_top1],
        [x0, y_top0]
    ]);
}

// --- 3D Builders ---

// Clean 45° chamfered extrusion that works on concave 2D profiles
module chamfered_extrude(height, c = 0.8, steps = 6) {
    if (c > 0.05) {
        dz = c / steps;
        for (i = [0 : steps - 1]) {
            d_bot = c - (i + 0.5) * dz;
            translate([0, 0, i * dz])
                linear_extrude(height = dz + 0.02)
                    offset(delta = -d_bot) children();

            d_top = (i + 0.5) * dz;
            translate([0, 0, height - c + i * dz])
                linear_extrude(height = dz + 0.02)
                    offset(delta = -d_top) children();
        }
    }
    translate([0, 0, c])
        linear_extrude(height = height - 2 * c + 0.02)
            children();
}

module rear_feet_3d() {
    if (!use_cutout) {
        chamfered_extrude(W, ec) foot_2d();
    } else {
        // Left foot (on build plate) + 45° inward bevel
        hull() {
            linear_extrude(height = 0.02) offset(delta = -ec) foot_2d();
            translate([0, 0, ec]) linear_extrude(height = 0.02) foot_2d();
        }
        translate([0, 0, ec])
            linear_extrude(height = foot_w - ec + 0.02) foot_2d();
        translate([0, 0, foot_w])
            intersection() {
                linear_extrude(height = foot_protrusion) foot_2d();
                translate([0, R_out, 0])
                    cylinder(r1 = R_out + foot_protrusion, r2 = R_out, h = foot_protrusion);
            }

        // Right foot (top side) + 45° self-supporting outward bevel
        translate([0, 0, W - foot_w - foot_protrusion])
            intersection() {
                linear_extrude(height = foot_protrusion) foot_2d();
                translate([0, R_out, 0])
                    cylinder(r1 = R_out, r2 = R_out + foot_protrusion, h = foot_protrusion);
            }
        translate([0, 0, W - foot_w - 0.02])
            linear_extrude(height = foot_w - ec + 0.02) foot_2d();
        hull() {
            translate([0, 0, W - ec - 0.02]) linear_extrude(height = 0.02) foot_2d();
            translate([0, 0, W - 0.02])      linear_extrude(height = 0.02) offset(delta = -ec) foot_2d();
        }
    }
}

module passive_amplifier() {
    difference() {
        union() {
            chamfered_extrude(W, ec) outer_body_2d();
            rear_feet_3d();
        }

        // 1. Full-width phone slot + curved elbow channel
        translate([0, 0, wall])
            linear_extrude(height = slot_w)
                slot_elbow_cutout_2d();

        // 2. Front horn channel with smooth 45° bridge-shortening bevel under top wall
        translate([0, 0, wall])
            linear_extrude(height = slot_w - bc + 0.02)
                horn_cutout_2d(0);

        if (bc > 0.1) {
            hull() {
                translate([0, 0, W - wall - bc])
                    linear_extrude(height = 0.02) horn_cutout_2d(0);
                translate([0, 0, W - wall - 0.02])
                    linear_extrude(height = 0.02) horn_cutout_2d(bc);
            }
        }
    }
}

if (print_on_side) {
    passive_amplifier();
} else {
    rotate([90, 0, 0]) passive_amplifier();
}

