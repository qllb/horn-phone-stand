// --- Phone + case dimensions (add ~1.5 mm clearance) ---
slot_w     = 76;    // Inner phone slot width
slot_t     = 13;    // Inner phone slot thickness
slot_depth = 28;    // Straight slot depth
tilt       = 10;    // Backward lean angle (degrees)

// --- Horn & wall dimensions ---
wall        = 1.6;  // Wall thickness (1.6 mm = 4 walls w/ 0.4 mm nozzle; min ~1.2 mm)
horn_len    = 84;   // Length of flat front horn section
mouth_h     = 46;   // Inner mouth height (larger opening)
bend_r      = 12;   // Inner bend radius at front of elbow

// --- Chamfers, feet & print orientation ---
edge_chamfer       = 1.0;  // Smooth 45° chamfer along outer bed/top edges
bridge_chamfer     = 16.0; // Symmetrical planar 45° horn corner chamfer (keeps mouth bridge <= 14 mm)
outer_horn_chamfer = true; // Match outer horn corners to inner bevel for uniform wall thickness
foot_cutout        = true; // Split rear feet with <=45° self-supporting underside
foot_w             = 12;   // Width of each rear foot
foot_ext           = 6;    // How far feet extend behind slot base (anti-tip stability)
print_on_side      = true; // true = ready to slice with ZERO supports; false = upright preview

// --- Resolution ---
arc_steps = 36;
rear_pts  = 44;

// --- Derived geometry ---
W           = slot_w + 2 * wall;
half_W      = W / 2;
h_slot_out  = slot_t + 2 * wall;
h_mouth_out = mouth_h + 2 * wall;
R_in        = bend_r;
R_out       = bend_r + h_slot_out;
a_end       = 90 - tilt;
slot_dir    = [-cos(a_end), sin(a_end)];

// Exact tangent angle where the expanding horn roof meets the inner bend arc
dx    = horn_len;
dy    = h_mouth_out - R_out;
D     = sqrt(dx * dx + dy * dy);
alpha = atan2(dx, -dy) - acos(min(0.99, R_in / D));

function pt(r, a) = [-r * sin(a), R_out - r * cos(a)];
function unit2(v) = v / norm(v);
function left_n(u) = [-u[1], u[0]];
function is_in(val, arr) = len([for (x = arr) if (x == val) x]) > 0;

T_out       = pt(R_in, -alpha);
T_in        = pt(R_in + wall, -alpha);
m_roof      = tan(alpha);
y_top_mouth = T_in[1] + (horn_len - T_in[0]) * m_roof;

// Auto-clamp chamfers so thin walls never pinch or close off the mouth
ec = min(max(0, edge_chamfer), 0.65 * wall);
bc = min(max(0, bridge_chamfer), (y_top_mouth - wall - 6) / 2, (slot_w - 6) / 2);

// Outer horn chamfer leg sizes chosen so 3D perpendicular wall thickness stays >= `wall`
// Bottom plane normal has ratio sqrt(2 + (bc/L)^2); top plane accounts for roof slope `alpha`
L_bot_in   = horn_len;
L_top_in   = horn_len - T_in[0];
bc_out_bot = bc + (2 - sqrt(2 + pow(bc / L_bot_in, 2))) * wall;
bc_out_top = bc + (1 + 1 / cos(alpha) - sqrt(2 + pow((m_roof - bc / L_top_in), 2) * pow(bc / L_top_in, 2) + pow(bc / L_top_in, 2))) * wall;

function arc_pts(c, r, a0, a1, steps) =
    [for (i = [0 : steps])
        let(a = a0 + (a1 - a0) * i / steps)
        [c[0] + r * cos(a), c[1] + r * sin(a)]
    ];

function cum_len(pts, i = 0, acc = 0) =
    i == 0 ? concat([0], cum_len(pts, 1, 0)) :
    i >= len(pts) ? [] :
    let(d = acc + norm(pts[i] - pts[i - 1]))
    concat([d], cum_len(pts, i + 1, d));

function find_seg(cl, target, i = 0) =
    (i >= len(cl) - 2 || target <= cl[i + 1]) ? i : find_seg(cl, target, i + 1);

function sample_at(pts, cl, target) =
    let(
        i  = find_seg(cl, target),
        d0 = cl[i],
        d1 = cl[i + 1],
        t  = (d1 > d0) ? (target - d0) / (d1 - d0) : 0
    )
    pts[i] + t * (pts[i + 1] - pts[i]);

function resample_polyline(pts, n) =
    let(
        cl    = cum_len(pts),
        total = cl[len(cl) - 1]
    )
    [for (k = [0 : n])
        k == 0 ? pts[0] :
        k == n ? pts[len(pts) - 1] :
        sample_at(pts, cl, total * k / n)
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

// --- Shared outer profile geometry (CCW in XY side-view) ---
P_end       = pt(R_out, a_end);
foot_join_h = min(6, slot_depth * 0.3);
P_join      = P_end + foot_join_h * slot_dir;
P_sf        = pt(R_in,  a_end) + slot_depth * slot_dir;
P_sb        = pt(R_out, a_end) + slot_depth * slot_dir;

// Rear foot boundary (from P_join down around rounded rear foot to [0, 0])
x_foot_back = P_end[0] - max(2, foot_ext);
dx_sh       = P_join[0] - x_foot_back;
Ky          = P_join[1] - dx_sh; // 45° shoulder intersection with vertical rear face
r_top       = min(3.5, dx_sh * 0.65);
L_top       = r_top * tan(22.5);
r_bot       = min(4.0, (Ky - L_top) * 0.45);

foot_raw = concat(
    [P_join],
    arc_pts([x_foot_back + r_top, Ky - L_top], r_top, 135, 180, 10),
    arc_pts([x_foot_back + r_bot, r_bot],      r_bot, 180, 270, 12),
    [[0, 0]]
);

body_raw = concat(
    [P_join],
    [for (i = [0 : arc_steps]) pt(R_out, a_end * (1 - i / arc_steps))]
);

foot_rear = resample_polyline(foot_raw, rear_pts);
body_rear = resample_polyline(body_raw, rear_pts);

// Exact <=45° bevel length between foot and curved elbow
foot_bevel = max([for (i = [0 : rear_pts]) norm(foot_rear[i] - body_rear[i])]);
fw         = max(foot_w, ec + 0.5);
use_cutout = foot_cutout && (W > 2 * (fw + foot_bevel) + 4);

front_part = concat(
    [[horn_len, 0], [horn_len, h_mouth_out]],
    [for (i = [0 : arc_steps]) pt(R_in, -alpha + (a_end + alpha) * i / arc_steps)],
    [P_sf, P_sb]
);

// Open faces (mouth = edge 0, slot top = edge i_sf) stay flat and un-recessed
i_sf       = 2 + arc_steps + 1;
open_edges = [0, i_sf];

foot_prof      = concat(front_part, foot_rear);
body_prof      = concat(front_part, body_rear);
outer_end_prof = offset_poly(foot_prof, ec, open_edges);

// --- Un-beveled inner acoustic cavity 2D profile (CCW) ---
x_ext = horn_len + 4;
y_top_ext_raw = T_in[1] + (x_ext - T_in[0]) * m_roof;

cavity_2d = concat(
    [[x_ext, wall], [x_ext, y_top_ext_raw]],
    [for (i = [0 : arc_steps]) pt(R_in + wall, -alpha + (a_end + alpha) * i / arc_steps)],
    [
        pt(R_in  + wall, a_end) + (slot_depth + 4) * slot_dir,
        pt(R_out - wall, a_end) + (slot_depth + 4) * slot_dir
    ],
    [for (i = [0 : arc_steps]) pt(R_out - wall, a_end * (1 - i / arc_steps))]
);

// --- Exact planar corner bevel tetrahedra (zero quad twist, strictly < 45° overhang) ---
// Bottom corner bevel on Z = z0 side, removing corner (y < y0 + t*b, z < z0 + t*b)
module bot_bevel_tet(x0, y0, z0, b) {
    xe  = horn_len + 8;
    s   = (xe - x0) / (horn_len - x0);
    be  = s * b;
    pad = 2;
    p0  = [x0, y0, z0];
    // Points p1, p2 lie strictly on the exact plane (x-x0)*(b/L) - (y-y0) - (z-z0) = 0
    p1  = [xe, y0 + be + pad, z0 - pad];
    p2  = [xe, y0 - pad,      z0 + be + pad];
    c   = [xe, y0 - pad * 4,  z0 - pad * 4];
    polyhedron(
        points = [p0, p1, p2, c],
        faces  = [[0, 1, 2], [0, 3, 1], [0, 2, 3], [1, 3, 2]],
        convexity = 4
    );
}

// Top sloped-roof corner bevel on Z = z0 side, removing corner (y > y_roof(x) - t*b, z < z0 + t*b)
module top_bevel_tet(x0, y0, z0, b) {
    xe   = horn_len + 8;
    s    = (xe - x0) / (horn_len - x0);
    be   = s * b;
    y_re = y0 + (xe - x0) * m_roof;
    pad  = 2;
    p0   = [x0, y0, z0];
    // Points p1, p2 lie strictly on the exact plane (x-x0)*(b/L) + (y - y_roof(x)) - (z-z0) = 0
    p1   = [xe, y_re - be - pad, z0 - pad];
    p2   = [xe, y_re + pad,      z0 + be + pad];
    c    = [xe, y_re + pad * 4,  z0 - pad * 4];
    polyhedron(
        points = [p0, p1, p2, c],
        faces  = [[0, 2, 1], [0, 1, 3], [0, 3, 2], [1, 2, 3]],
        convexity = 4
    );
}

// --- Half-models (Z in [0, half_W]); mirrored across Z = half_W for exact symmetry ---
module outer_half() {
    outer_half_layers = concat(
        ec > 0.05 ? [[outer_end_prof, 0], [foot_prof, ec]] : [[foot_prof, 0]],
        use_cutout ? [
            [foot_prof, fw],
            [body_prof, fw + foot_bevel],
            [body_prof, half_W + 0.01]
        ] : [
            [foot_prof, half_W + 0.01]
        ]
    );

    difference() {
        loft_layers(outer_half_layers);
        if (outer_horn_chamfer && bc > 0.1) {
            bot_bevel_tet(0,        0,        0, bc_out_bot);
            top_bevel_tet(T_out[0], T_out[1], 0, bc_out_top);
        }
    }
}

module cavity_half() {
    difference() {
        translate([0, 0, wall])
            linear_extrude(height = half_W - wall + 0.02, convexity = 10)
                polygon(cavity_2d);
        if (bc > 0.1) {
            bot_bevel_tet(0,       wall,    wall, bc);
            top_bevel_tet(T_in[0], T_in[1], wall, bc);
        }
    }
}

module passive_amplifier() {
    difference() {
        union() {
            outer_half();
            translate([0, 0, W]) mirror([0, 0, 1]) outer_half();
        }
        union() {
            cavity_half();
            translate([0, 0, W]) mirror([0, 0, 1]) cavity_half();
        }
    }
}

if (print_on_side) {
    passive_amplifier();
} else {
    rotate([90, 0, 0]) passive_amplifier();
}
