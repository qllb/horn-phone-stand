// ============================================================================
// horn_stand_6.scad — Acoustically Optimized 2-Piece Exponential/Tractrix Horn
//
// Acoustic upgrades over horn_stand_5:
//   1. Tight compression throat (56 x 7.5 mm, S_t ~ 416 mm^2) directly under
//      the phone's bottom speaker zone (universal left/right speaker fit) with
//      snug acoustic baffle seat to minimize back-leakage.
//   2. True continuous exponential area law S(s) = S_t * exp(m * s) starting
//      INSIDE the curved acoustic bend and continuing to a tractrix-style
//      bell mouth (120 x 40.5 mm, S_m ~ 4,790 mm^2 -> ~11.5x expansion ratio,
//      cutoff f_c ~ 590 Hz matched to smartphone speaker rolloff).
//   3. Sloped low-profile horn floor (4.0 -> 2.8 mm at mouth) for 2*pi desk
//      boundary loading (effectively doubling mouth size on a desk).
//   4. Thick, non-resonant acoustic walls around the high-pressure throat
//      tapering smoothly to a 3.6 mm bell lip, with airtight lap-joint rails.
//
// Print strategy (2-piece Upright Base + Removable Top Horn Lid):
//   - Part 1 (Base): Prints upright; zero exterior supports (<=45°). Only the
//     hidden inner underside of the hanging front phone wall needs supports.
//   - Part 2 (Lid): Prints upright on its flat front mouth rim; ZERO supports,
//     ZERO bridges (max overhang <= 38°).
// ============================================================================

// --- Layout mode ---
// "print_plate" : Part 1 (upright) + Part 2 (on mouth rim) side by side
// "base"        : Part 1 only (Main base + phone slot, upright)
// "lid"         : Part 2 only (Top horn lid, standing on flat mouth rim)
// "assembled"   : Assembled upright preview on desk
// "exploded"    : Assembled upright preview with lid lifted 18 mm
// "cutaway"     : Centerline X>=0 acoustic cross-section preview
layout = "print_plate";

// --- Phone + case dimensions (add ~1.5 mm clearance) ---
slot_w     = 76.0;  // Inner phone slot width
slot_t     = 13.0;  // Inner phone slot thickness
slot_depth = 26.0;  // Straight phone slot depth
tilt       = 15.0;  // Comfortable backward viewing angle (degrees)

// --- Acoustic exponential + tractrix bell horn parameters ---
throat_w     = 56.0;  // Acoustic compression throat width (catches L & R speakers)
throat_h     = 7.5;   // Acoustic compression throat height (tight impedance match!)
mouth_w_exp  = 114.0; // Exponential inner mouth width before bell roll-off
mouth_h_exp  = 37.0;  // Exponential inner mouth height before bell roll-off
bell_w       = 6.0;   // Extra tractrix-style mouth width roll-off (total 120 mm)
bell_h       = 3.5;   // Extra tractrix-style mouth height roll-off (total 40.5 mm)
horn_len     = 86.0;  // Front horn length (Y = 0 .. horn_len)
bend_r       = 15.0;  // Inner acoustic elbow bend radius (smooth HF reflection)

// --- Shell thickness & soft edge rounding ---
wall        = 3.6;  // Mouth/slot wall thickness (thick rigid walls prevent buzz)
floor_t     = 4.0;  // Acoustic floor thickness at elbow exit (Y = 0)
floor_mouth = 2.8;  // Sloped low floor at mouth for 2*pi desk boundary coupling
r_top_base  = 6.5;  // Rounded top/vertical outer corner radius at slot/throat
r_top_mouth = 14.0; // Generous soft rounded bell corner radius at mouth
r_bot_edge  = 4.5;  // 45°-tangent soft bottom edge radius (<=45° overhang!)
heel_ext    = 15.0; // Rear anti-tip extension behind elbow back

// --- Split seam & airtight stepped rabbet lap-joint ---
z_split    = 11.5;  // Horizontal split height along vertical horn side walls
lip_h      = 2.4;   // Height of raised inner registration lip on Part 1
lip_y0     = 12.0;  // Start lip cleanly forward of elbow where roof is high
lip_clear  = 0.25;  // Lateral fit clearance between Part 1 lip and Part 2 recess
lip_z_clr  = 0.35;  // Vertical top clearance inside Part 2 recess

// --- Resolution ---
horn_steps  = 32;
arc_steps   = 26;
corner_segs = 10;

// --- Derived acoustic path geometry ---
a_end     = 90 - tilt; // 75°
L_bend    = (bend_r + 5.5) * (a_end * PI / 180); // ~26.8 mm centerline bend length
L_tot     = L_bend + horn_len;                   // ~112.8 mm total acoustic horn length
u_el      = L_bend / L_tot;                      // normalized path pos at Y = 0

// True continuous exponential + u^5 tractrix bell-flare expansion laws
function horn_w_in_u(u) = throat_w * pow(mouth_w_exp / throat_w, u) + bell_w * pow(max(0, u), 5);
function horn_h_in_u(u) = throat_h * pow(mouth_h_exp / throat_h, u) + bell_h * pow(max(0, u), 5);

w_el_in   = horn_w_in_u(u_el); // ~66.3 mm inner width at Y = 0
h_el_in   = horn_h_in_u(u_el); // ~11.0 mm inner height at Y = 0

W_slot_out   = slot_w + 2 * wall;                   // 83.2 mm
W_mouth_out  = (mouth_w_exp + bell_w) + 2 * wall;   // 127.2 mm
H_throat_out = floor_t + h_el_in + wall;            // ~18.6 mm at Y = 0
H_mouth_out  = floor_mouth + mouth_h_exp + bell_h + wall; // ~46.9 mm at mouth

// Elbow arc geometry (centered at Y = 0, Z = z_center)
// Outer elbow/slot has radial thickness `slot_t + 2*wall` so phone slot fits cleanly
R_in_slot_cav  = bend_r;                           // 15.0 mm
R_out_slot_cav = bend_r + slot_t;                  // 28.0 mm
R_in_out       = R_in_slot_cav - wall;             // 11.4 mm
R_out_out      = R_out_slot_cav + wall;            // 31.6 mm
// Match outer elbow bottom at a=0 to Z=0 -> z_center = R_out_out?
// Wait: at Y=0, inner acoustic floor is at floor_t (4.0) and inner acoustic roof is at floor_t + h_el_in (15.0).
// So elbow center is at z_center = floor_t + h_el_in + bend_r = 30.0 mm!
// Check outer slot radial bounds around z_center = 30.0:
//   Inner cavity roof at a=0 is at r = bend_r = 15.0 -> Z = 30.0 - 15.0 = 15.0 mm (exact!)
//   Inner cavity floor at a=0 is at r = bend_r + h_el_in = 26.0 -> Z = 30.0 - 26.0 = 4.0 mm (exact!)
//   Outer roof at a=0 is at r = bend_r - wall = 11.4 -> Z = 30.0 - 11.4 = 18.6 mm (exact!)
//   Outer bottom at a=0 is at r = 30.0 -> Z = 0.0 mm (exact!)
z_center   = floor_t + h_el_in + bend_r; // 30.0 mm
R_el_outer = z_center;                   // 30.0 mm (outer back of elbow / slot)

// Smooth outer horn width & floor functions along Y = 0 .. horn_len
function smooth_s(t)    = t * t * (3 - 2 * t);
function floor_y(y)     = floor_t + (floor_mouth - floor_t) * min(1, max(0, y / horn_len));
function u_from_y(y)    = (L_bend + y) / L_tot;

// Smooth monotonic outer width: starts at W_slot_out (thick rigid throat walls),
// smoothly flares out to W_mouth_out, always strictly >= w_in(y) + 2*wall!
function horn_w_out_y(y) =
    let(
        t   = min(1, max(0, y / horn_len)),
        u   = u_from_y(min(horn_len, max(0, y))),
        w_min = horn_w_in_u(u) + 2 * wall,
        w_env = W_slot_out + (W_mouth_out - W_slot_out) * (0.72 * pow(t, 1.35) + 0.28 * pow(t, 3.5))
    )
    max(w_min, w_env);

function horn_z_in_top_y(y) =
    let(
        yc = min(horn_len, max(0, y)),
        u  = u_from_y(yc),
        z_m = floor_mouth + mouth_h_exp + bell_h,
        // Exact tangent slope at mouth for clean extension beyond horn_len
        u_prev = u_from_y(horn_len - 1.0),
        slope_m = (z_m - (floor_y(horn_len - 1.0) + horn_h_in_u(u_prev)))
    )
    y <= horn_len ? floor_y(yc) + horn_h_in_u(u) : z_m + (y - horn_len) * slope_m;

function horn_h_out_y(y) = horn_z_in_top_y(min(horn_len, max(0, y))) + wall;
function horn_rt_out_y(y) = r_top_base + (r_top_mouth - r_top_base) * smooth_s(min(1, max(0, y / horn_len)));

// 2D XZ cross-section (CCW in XZ, symmetric about X=0) with:
// - 45°-tangent soft bottom corners (`r_bot`) for <=45° support-free bed layers
// - True circular rounded top corners (`r_top`)
function arch_section_2d(w, z0, z1, r_bot, r_top, segs = 10) =
    let(
        h    = z1 - z0,
        hw   = w / 2,
        rt   = min(r_top, hw - 0.5, h * 0.60),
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

// Watertight loft along elbow/slot moving toward -Y/+Z
module loft_rings_neg_y(rings) {
    L = len(rings);
    n = len(rings[0]);
    pts = [for (k = [0 : L - 1], i = [0 : n - 1]) rings[k][i]];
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

function elbow_ring(sec_xz, a) =
    [for (p = sec_xz)
        let(r = z_center - p[1])
        [p[0], -r * sin(a), z_center - r * cos(a)]
    ];

function slot_ring(sec_xz, d) =
    let(
        base = elbow_ring(sec_xz, a_end),
        dy   = -cos(a_end) * d,
        dz   =  sin(a_end) * d
    )
    [for (p = base) [p[0], p[1] + dy, p[2] + dz]];

// --- Front Exponential + Tractrix Bell Horn Lofts (Y = 0 .. horn_len) ---
module horn_outer_solid(y_start = -0.1, y_end = horn_len, w_delta = 0, z_top_delta = 0) {
    slices = [for (i = [0 : horn_steps])
        let(
            y  = y_start + (y_end - y_start) * i / horn_steps,
            w  = horn_w_out_y(y) + w_delta,
            z1 = horn_h_out_y(y) + z_top_delta,
            rt = max(1.5, horn_rt_out_y(y) + w_delta / 2),
            rb = max(1.0, r_bot_edge + w_delta / 2)
        )
        [arch_section_2d(w, 0, z1, rb, rt, corner_segs), y]
    ];
    loft_y(slices);
}

module horn_inner_cavity(y_start = -0.8, y_end = horn_len + 5) {
    slices = [for (i = [0 : horn_steps])
        let(
            y     = y_start + (y_end - y_start) * i / horn_steps,
            yc    = min(horn_len, max(0, y)),
            u     = u_from_y(yc),
            // Smooth linear tangent extension past mouth for clean boolean subtraction
            w_m   = horn_w_in_u(1.0),
            w_m1  = horn_w_in_u(u_from_y(horn_len - 1.0)),
            w     = y <= horn_len ? horn_w_in_u(u) : w_m + (y - horn_len) * (w_m - w_m1),
            z0    = y <= horn_len ? floor_y(yc) : floor_mouth - (y - horn_len) * ((floor_t - floor_mouth) / horn_len),
            z1    = horn_z_in_top_y(y),
            rt    = max(2.2, horn_rt_out_y(yc) - wall),
            rb    = max(1.8, r_bot_edge - wall * 0.4)
        )
        [arch_section_2d(w, z0, z1, rb, rt, corner_segs), y]
    ];
    loft_y(slices);
}

// --- Curved Elbow + Straight Tilted Phone Slot Outer Shell (Y <= 0) ---
module elbow_and_slot_outer() {
    // At a = 0 (Y = 0), outer cross-section is Z in [0, H_throat_out] = [0, 18.6] (r in [11.4, 30.0] -> radial thickness 18.6)
    // Wait: straight phone slot needs radial thickness `slot_t + 2*wall = 13.0 + 7.2 = 20.2 mm`!
    // So as angle `a` goes 0 -> a_end, outer back radius smoothly grows from 30.0 to 31.6 mm (1.6 mm smooth blend, buried inside rear heel!).
    rings = concat(
        [[for (p = arch_section_2d(W_slot_out, 0, H_throat_out, r_bot_edge, r_top_base, corner_segs)) [p[0], 0.1, p[1]]]],
        [for (i = [0 : arc_steps])
            let(
                t     = i / arc_steps,
                a     = a_end * t,
                z_lo  = -(R_out_out - R_el_outer) * smooth_s(t), // 0 -> -1.6 (r_out = 30.0 -> 31.6)
                sec   = arch_section_2d(W_slot_out, z_lo, H_throat_out, r_bot_edge, r_top_base, corner_segs)
            )
            elbow_ring(sec, a)
        ],
        [
            let(sec_top = arch_section_2d(W_slot_out, -(R_out_out - R_el_outer), H_throat_out, r_top_base, r_top_base, corner_segs))
            slot_ring(sec_top, slot_depth)
        ]
    );
    loft_rings_neg_y(rings);
}

// --- Continuous Exponential Inner Acoustic Elbow + Phone Compression Slot ---
module elbow_and_slot_cavity() {
    // 1. Expanding curved acoustic bend:
    //    At a = 0 (Y = 0, u = u_el): w = w_el_in (~66.3), z in [floor_t=4.0, floor_t+h_el_in=15.0] -> r in [15.0, 26.0]
    //    At a = a_end (throat under phone, u = 0): w = throat_w (56.0), h = throat_h (7.5),
    //    centered radially on the phone's thickness (slot r in [15.0, 28.0], center r = 21.5 -> throat r in [17.75, 25.25]!)
    //    => z_local = z_center - r: at a = a_end, z_lo = 30.0 - 25.25 = 4.75, z_hi = 30.0 - 17.75 = 12.25 (height = 7.5 mm!)
    r_slot_mid = (R_in_slot_cav + R_out_slot_cav) / 2; // 21.5 mm
    z_th_lo    = z_center - (r_slot_mid + throat_h / 2); // 4.75 mm
    z_th_hi    = z_center - (r_slot_mid - throat_h / 2); // 12.25 mm

    // Build smooth continuous exponential rings from a = 0 (u = u_el) back to a = a_end (u = 0)
    rings_el = concat(
        // Slight +Y overlap into front horn cavity at Y = 0
        [[for (p = arch_section_2d(w_el_in, floor_t, floor_t + h_el_in, max(1.8, r_bot_edge - wall * 0.4), max(2.2, r_top_base - wall), corner_segs)) [p[0], 1.2, p[1]]]],
        [for (i = [0 : arc_steps])
            let(
                t    = i / arc_steps,       // 0 at Y=0, 1 at throat (a_end)
                a    = a_end * t,
                u    = u_el * (1 - t),      // normalized acoustic distance from throat (u=0 -> u_el)
                w    = horn_w_in_u(u),
                h    = horn_h_in_u(u),
                // Smoothly center height from [floor_t, floor_t+h_el_in] at t=0 to [z_th_lo, z_th_hi] at t=1
                zmid = (floor_t + h_el_in / 2) * (1 - smooth_s(t)) + ((z_th_lo + z_th_hi) / 2) * smooth_s(t),
                z0   = zmid - h / 2,
                z1   = zmid + h / 2,
                rb   = 1.8 + (max(1.8, r_bot_edge - wall * 0.4) - 1.8) * (1 - t),
                rt   = 2.2 + (max(2.2, r_top_base - wall) - 2.2) * (1 - t),
                sec  = arch_section_2d(w, z0, z1, rb, rt, corner_segs)
            )
            elbow_ring(sec, a)
        ],
        // Tiny 2.2 mm acoustic compression funnel right under phone bottom edge (45° lead-in from throat -> slot!)
        [
            let(sec_fun = arch_section_2d(throat_w + 4.0, z_center - R_out_slot_cav + 1.0, z_center - R_in_slot_cav - 1.0, 2.0, 2.0, corner_segs))
            slot_ring(sec_fun, 1.8)
        ]
    );
    loft_rings_neg_y(rings_el);

    // 2. Straight Phone Slot (76 x 13 mm, sitting cleanly on top of the 56 x 7.5 mm compression baffle!)
    //    Starts at d = 0 (phone rests squarely on the 10 mm left/right ledges and 2.75 mm front/back baffle lips!)
    //    Wait: step from funnel at d = 1.8 -> full 76 x 13 mm slot at d = 0.0?
    //    Start slot at d = 0.0 so phone bottom sits directly at d = 0.0 above the 56 x 7.5 mm acoustic throat!
    sec_sl = arch_section_2d(slot_w, z_center - R_out_slot_cav, z_center - R_in_slot_cav, 2.2, 2.2, corner_segs);
    rings_sl = [
        slot_ring(sec_sl, 0.0),
        slot_ring(sec_sl, slot_depth + 8)
    ];
    loft_rings_neg_y(rings_sl);
}

// --- Seamless Self-Supporting Rounded Rear Anti-Tip Base (Y <= 0, max overhang <= 45°!) ---
module rear_anti_tip_base() {
    y_back_el = -R_out_out * sin(a_end);           // -30.5 mm
    z_back_el = z_center - R_out_out * cos(a_end); // 21.8 mm
    y_heel    = y_back_el - heel_ext;              // -45.5 mm (well past 165mm phone CoG!)
    z_blend   = z_back_el + 13.0;
    s2        = sqrt(2) / 2;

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

    y_at_blend = y_back_el - (z_blend - z_back_el) * tan(tilt);
    function y_rear(z) =
        let(t = min(1, max(0, (z - r_bot_edge) / (z_blend - r_bot_edge))))
        y_heel + (y_at_blend - y_heel) * smooth_s(t);

    function y_front(z) =
        z <= z_split - 0.5 ? 0.5 :
        let(t = min(1, max(0, (z - (z_split - 0.5)) / (z_blend - (z_split - 0.5)))))
        0.5 + (y_at_blend + 10.0 - 0.5) * smooth_s(t);

    z_list = concat(
        [0, r_bot_edge * (1 - s2)],
        [for (i = [1 : 6]) r_bot_edge * (1 - s2) + (r_bot_edge - r_bot_edge * (1 - s2)) * i / 6],
        [for (i = [1 : 22]) r_bot_edge + (z_blend - r_bot_edge) * i / 22]
    );

    L = len(z_list);
    layers_xy = [for (z = z_list)
        let(
            d       = bot_inset(z),
            w_taper = z > z_back_el ? (z - z_back_el) / (z_blend - z_back_el) * 0.4 : 0,
            w       = W_slot_out - 2 * d - w_taper,
            yl      = y_rear(z) + d,
            yh      = max(yl + 4.0, y_front(z))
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

// Solid stepped lap-joint volume with self-supporting <=38° rear ramp for Part 2!
module horn_lap_solid(w_inset_outer, z_lo, z_hi, y0, y1, taper_rear = 0) {
    y_min = max(0.0, y0 - taper_rear);
    slices = concat(
        taper_rear > 0.05 ? [
            let(
                // Taper all the way past the inner acoustic wall at y_min so 0 horizontal step remains!
                w_target = min(horn_w_out_y(y_min) - 2 * (w_inset_outer + taper_rear * 0.68), horn_w_in_u(u_from_y(y_min)) - 2.0),
                z1 = horn_h_out_y(y_min) + 4.0
            )
            [arch_section_2d(w_target, 0, z1, max(1.0, r_bot_edge - w_inset_outer), max(1.5, horn_rt_out_y(y_min) - w_inset_outer), corner_segs), y_min]
        ] : [],
        [for (i = [0 : horn_steps])
            let(
                y  = y0 + (y1 - y0) * i / horn_steps,
                w  = horn_w_out_y(y) - 2 * w_inset_outer,
                z1 = horn_h_out_y(y) + 4.0
            )
            [arch_section_2d(w, 0, z1, max(1.0, r_bot_edge - w_inset_outer), max(1.5, horn_rt_out_y(y) - w_inset_outer), corner_segs), y]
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
            elbow_and_slot_outer();
            rear_anti_tip_base();

            // Lower U-shaped flared horn trough (Y >= 0, Z <= z_split)
            intersection() {
                horn_outer_solid(-0.3, horn_len);
                translate([-100, -0.5, -1])
                    cube([200, horn_len + 2, z_split + 1]);
            }

            // Raised inner stepped lap-joint lip along both flared horn side walls
            horn_lap_solid(wall * 0.5, z_split - 1.0, z_split + lip_h, lip_y0, horn_len - 1.5);
        }

        // Subtract full continuous exponential acoustic cavity & phone slot ONCE
        horn_inner_cavity(-1.0, horn_len + 5);
        elbow_and_slot_cavity();
    }
}

// ============================================================================
// PART 2: Top Horn Lid (assembled: Y in [0, horn_len], Z >= z_split)
// ============================================================================
module part2_lid_assembled() {
    difference() {
        intersection() {
            horn_outer_solid(-0.2, horn_len);
            translate([-100, 0.0, z_split])
                cube([200, horn_len + 1, 100]);
        }

        horn_inner_cavity(-1.0, horn_len + 5);

        // Matching stepped lap-joint recess with self-supporting <=42° rear ramp -> ZERO bridges!
        horn_lap_solid(
            wall * 0.5 - lip_clear,
            z_split - 1.0,
            z_split + lip_h + lip_z_clr,
            lip_y0 - lip_clear,
            horn_len - 1.5 + lip_clear,
            taper_rear = 8.5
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
    translate([145, 22, 0])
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
} else if (layout == "cutaway") {
    intersection() {
        union() {
            part1_base();
            part2_lid_assembled();
        }
        translate([0, -100, -10]) cube([200, 300, 200]);
    }
}
