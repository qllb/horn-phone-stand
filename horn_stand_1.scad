$fn = 48;

// --- Phone + case dimensions (add ~1.5 mm clearance) ---
slot_w     = 80;    // Inner slot width
slot_t     = 13;    // Inner slot thickness
slot_depth = 20;    // How deep the phone sits
tilt       = 10;    // Backward lean angle (degrees)

// --- Horn & shell dimensions ---
wall        = 1.2;  // Wall thickness
corner_r    = 9.0;  // Outer corner radius
horn_len    = 75;   // Length of flat front chute
mouth_w     = 90;   // Inner width at front opening
mouth_h     = 32;   // Inner height at front opening
bend_r      = 12;   // Inner bend radius (front concave curve)

// --- Support-free printing tweaks ---
bed_chamfer          = true; // 45° bottom chamfer instead of steep fillet on bed
inner_top_chamfer    = 12;   // 45° inside roof bevel near mouth to shorten bridge (0 = off)
self_supporting_bend = true; // 45° underside ramp under the rear curve

// --- Derived values ---
w_slot_out  = slot_w + 2 * wall;
h_slot_out  = slot_t + 2 * wall;
w_mouth_out = mouth_w + 2 * wall;
h_mouth_out = mouth_h + 2 * wall;
a_end       = 90 - tilt;
R_out       = bend_r + h_slot_out;
z_center    = R_out;
c_bed       = bed_chamfer ? min(corner_r * 0.75, 3.0) : corner_r;

// 2D cross-section centered at (0, 0): width along X, height along Y (+Y = top, -Y = bottom)
module rect_profile(w, h, r, use_bed_chamfer = false, top_chamfer = 0) {
    rc = max(0.3, min(r, w / 2 - 0.5, h / 2 - 0.5));
    cb = min(c_bed, w / 2 - 0.5, h / 2 - 0.5);
    ct = min(top_chamfer, w / 2 - 1, h * 0.4);

    difference() {
        hull() {
            // Rounded top corners
            translate([-(w / 2 - rc),  (h / 2 - rc)]) circle(r = rc);
            translate([ (w / 2 - rc),  (h / 2 - rc)]) circle(r = rc);

            if (use_bed_chamfer && cb > 0.3) {
                // True 45° chamfered bottom corners for clean first layers
                polygon([
                    [-(w / 2 - cb), -h / 2],
                    [ (w / 2 - cb), -h / 2],
                    [  w / 2,       -h / 2 + cb],
                    [ -w / 2,       -h / 2 + cb]
                ]);
            } else {
                translate([-(w / 2 - rc), -(h / 2 - rc)]) circle(r = rc);
                translate([ (w / 2 - rc), -(h / 2 - rc)]) circle(r = rc);
            }
        }

        // Optional 45° upper corner relief inside the horn to shorten ceiling bridges
        if (ct > 0.2) {
            polygon([
                [ w / 2 - ct, h / 2 + 1],
                [ w / 2 + 1,  h / 2 - ct],
                [ w / 2 + 1,  h / 2 + 1]
            ]);
            polygon([
                [-w / 2 - 1,  h / 2 + 1],
                [-w / 2 - 1,  h / 2 - ct],
                [-w / 2 + ct, h / 2 + 1]
            ]);
        }
    }
}

// Positioned 2D cross-section for rotate_extrude (strictly x > 0)
module elbow_2d(inset = 0) {
    w  = w_slot_out - 2 * inset;
    h  = h_slot_out - 2 * inset;
    r  = max(0.5, corner_r - inset);
    bc = (inset == 0) && bed_chamfer;

    translate([bend_r + h_slot_out / 2, 0])
        rotate([0, 0, 90])
            rect_profile(w, h, r, bc, 0);
}

// Thin 3D slice in the XZ plane for lofting the straight front horn
module horn_slice(w, h, r, use_bed_chamfer = false, top_chamfer = 0) {
    rotate([90, 0, 0])
        linear_extrude(height = 0.2, center = true)
            rect_profile(w, h, r, use_bed_chamfer, top_chamfer);
}

module horn_solid(inset = 0) {
    dw = -2 * inset;
    dh = -2 * inset;
    r  = max(0.5, corner_r - inset);
    bc = (inset == 0) && bed_chamfer;
    tc = (inset > 0) ? inner_top_chamfer : 0;

    // 1. Curved elbow via native rotate_extrude
    translate([0, 0, z_center])
        rotate([0, -90, 0])
            rotate([0, 0, 180])
                rotate_extrude(angle = a_end + 0.3, convexity = 4)
                    elbow_2d(inset);

    // 2. Straight phone slot (leans backward by `tilt` degrees)
    translate([0, 0, z_center])
        rotate([0, -90, 0])
            rotate([0, 0, 180 + a_end])
                rotate([-90, 0, 0])
                    translate([0, 0, -0.5])
                        linear_extrude(height = slot_depth + 0.5 + (inset > 0 ? 2 : 0))
                            elbow_2d(inset);

    // 3. Flat flared front horn (rests on z = 0)
    hull() {
        translate([0, (inset > 0 ? -0.3 : -0.05), h_slot_out / 2])
            horn_slice(w_slot_out + dw, h_slot_out + dh, r, bc, 0);
        translate([0, horn_len + (inset > 0 ? 2 : 0), h_mouth_out / 2])
            horn_slice(w_mouth_out + dw, h_mouth_out + dh, r, bc, tc);
    }
}

// Fills only the >45° overhang pocket under the curved bend
module bend_belly() {
    a45    = min(45, a_end);
    y45    = -R_out * sin(a45);
    z45    = z_center - R_out * cos(a45);
    y_heel = y45 + z45;
    R_in_c = R_out - c_bed;
    y45_in = -R_in_c * sin(a45);
    z45_in = z_center - R_in_c * cos(a45);

    hull() {
        translate([0, 0, 0.05])
            cube([w_slot_out - 2 * c_bed, 0.2, 0.1], center = true);
        translate([0, y_heel, 0.05])
            cube([w_slot_out - 2 * c_bed, 0.2, 0.1], center = true);
        translate([0, 0, c_bed])
            cube([w_slot_out, 0.2, 0.1], center = true);
        translate([0, y45, z45])
            cube([w_slot_out - 2 * c_bed, 0.2, 0.1], center = true);
        translate([0, y45_in, z45_in])
            cube([w_slot_out, 0.2, 0.1], center = true);
    }
}

// Sturdy rounded rear feet flush with the outer side walls
module rear_feet() {
    foot_w = 16;
    foot_r = min(corner_r, foot_w / 2 - 1);
    y_back = -R_out * sin(a_end);
    z_back = z_center - R_out * cos(a_end);

    y_bot_back  = y_back - 3;
    y_bot_front = y_back + 15;
    y_top_back  = y_back + 0.5;
    y_top_front = -(bend_r + wall + h_slot_out * 0.35) * sin(a_end);
    x_off       = w_slot_out / 2 - foot_w / 2;

    for (sx = [-1, 1]) {
        hull() {
            translate([sx * x_off, (y_bot_back + y_bot_front) / 2, 0])
                linear_extrude(height = 0.2)
                    rect_profile(foot_w, abs(y_bot_front - y_bot_back), foot_r);
            translate([sx * x_off, (y_top_back + y_top_front) / 2, z_back - 0.5])
                linear_extrude(height = 0.2)
                    rect_profile(foot_w, abs(y_top_front - y_top_back), foot_r);
        }
    }
}

difference() {
    union() {
        horn_solid(0);
        if (self_supporting_bend) bend_belly();
        rear_feet();
    }
    horn_solid(wall);
}

