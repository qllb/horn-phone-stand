# Passive Acoustic Horn Phone Stand (OpenSCAD)

A parametric, 3D-printable smartphone stand with an integrated passive acoustic horn amplifier. Designed iteratively in OpenSCAD using direct Python STL triangle inspection to verify printability (overhangs, bridges, manifold topology) and acoustic horn geometry.

The latest and recommended version is **[horn_stand_6.scad](horn_stand_6.scad)** (exported print plate: **[horn_stand_6.stl](horn_stand_6.stl)**).

---

## 1. Setup & Tools for Modeling

### Core Toolchain
- **Gemini Neon**  
- **OpenSCAD** (tested with `OpenSCAD 2026.10.11`, macOS CLI)
  Used for parametric CSG modeling, CGAL manifold verification (`Status: NoError`, `Genus` check), STL export, and orthographic PNG preview rendering.
- **Python 3** (tested with `Python 3.15.2`, **standard library only** — `struct`, `math`, `zlib`, `collections`)
  Used for automated post-export STL mesh verification (triangle normal overhang angles, horizontal bridge area/spans, single-angle slicer bridge simulation, symmetry, and acoustic bore profiling), plus optional zero-dependency orthographic PNG software rendering when running headless.
- **FDM Slicer** (PrusaSlicer / OrcaSlicer / Bambu Studio / Cura)
  Generating G-code for printing, obviously
### Useful OpenSCAD CLI Commands

Export the combined 2-piece print plate STL (default layout):
```bash
openscad -o horn_stand_6.stl horn_stand_6.scad
```

Export individual parts or inspection views using `-D`:
```bash
# Part 1 only (Main Base + Phone Holder, upright)
openscad -o horn_stand_6_base.stl -D 'layout="base"' horn_stand_6.scad

# Part 2 only (Top Horn Lid, standing on flat front mouth rim)
openscad -o horn_stand_6_lid.stl -D 'layout="lid"' horn_stand_6.scad

# Assembled upright preview / exploded view / centerline acoustic cutaway
openscad -o horn_stand_6_assembled.stl -D 'layout="assembled"' horn_stand_6.scad
openscad -o horn_stand_6_exploded.stl  -D 'layout="exploded"'  horn_stand_6.scad
openscad -o horn_stand_6_cutaway.stl   -D 'layout="cutaway"'   horn_stand_6.scad
```

Render an orthographic PNG preview directly from CLI:
```bash
openscad --render -o preview.png --imgsize=800,800 \
  --camera=0,0,0,65,0,50,220 --viewall --autocenter --projection o \
  -D 'layout="assembled"' horn_stand_6.scad
```
*(Tip: pass `--render` when inspecting boolean joints so CGAL renders the exact exported mesh rather than OpenCSG preview approximations.)*

---

## 2. Modeling & Verification Approach

### Closed-Loop CAD + Mesh Audit Workflow
Instead of guessing whether a model will slice cleanly, every iteration follows a strict loop:

1. **Parametric analytical geometry in OpenSCAD**
   - Complex curved shells and 3D-flared acoustic waveguides are built with custom watertight `polyhedron` lofts (`loft_y`, `loft_rings_neg_y`, `arch_section_2d`) rather than chains of `hull()` calls. This keeps full CGAL renders fast (`~0.1–0.2 s`), eliminates faceting artifacts, and gives exact mathematical control over flare curves and overhang angles.
   - **Single-pass boolean subtraction**: outer shells and registration features are unioned first, then the acoustic cavity is subtracted once—preventing coplanar-face sliver artifacts that break manifold topology.
2. **Design-for-FDM geometry primitives**
   - **`45°`-tangent soft bottom fillets (`arch_section_2d`)**: Standard circular bottom fillets start nearly horizontal (`>70°` overhang) and curl on FDM beds. Starting at a `45°` chamfer from `Z = 0` and transitioning G1-tangentially into a true circular arc keeps the silhouette soft while capping the maximum bed-side overhang at `45.0°`.
   - **Self-supporting registration joints**: Interlocking stepped lap-joint rails are angled along the build direction (`≤44°` rear taper ramp on Part 2) so mating features require zero supports.
3. **Direct Python STL Triangle Audit**
   - After every OpenSCAD export, a Python script parses every triangle `(v1, v2, v3)` of the STL, computes unit face normals `(nx, ny, nz)` and areas, and flags:
     - **CGAL topology anomalies** (`Status != NoError`, unexpected `Genus` indicating internal slivers or inverted winding).
     - **Steep overhangs** (`45.5° < arcsin(-nz) < 89°`).
     - **Horizontal bridges** (`arcsin(-nz) ≥ 89°` above `Z = 0`), plus a **single-angle slicer bridge simulator** testing all global bridge angles `0°..175°` to catch L-shaped ceiling traps.
     - **Floating downward local Z-minima** (unsupported islands starting in mid-air).
   - If unintended supports or bridges are found, the geometry is modified and re-audited until clean.

### Evolution of Iterations (and What Audits Caught)

| Version | Files | Architecture | Key Findings / Fixes |
|---|---|---|---|
| **v1** | `horn_stand_1.scad` | Single-piece upright | Rounded 3D flare, but long flat horn ceiling and rear bend overhangs require hard-to-remove internal supports. |
| **v2** | `horn_stand_wo_supports.scad`, `horn_stand_2.scad` | Single-piece side-print | Printed on side wall with inner corner bevels. Python audit revealed **twisted-quad diagonal asymmetry** (6 asymmetric mouth vertices) and **`46.33°` overshoot** past `horn_len`. |
| **v3** | `horn_stand_3.scad` | Single-piece side-print (planar octagonal bevels) | Fixed asymmetry with exact planar tetrahedral cuts + half-model mirroring (`max = 45.0°`, uniform `1.6 mm` walls). Stricter slicer-level audit exposed the **L-shaped single-bridge-angle trap**: because the `Z = 77.6 mm` ceiling is one connected L-shape, any single global bridge angle creates `19.5–90.8 mm` bridges (and triggers auto-supports). |
| **v4** | `horn_stand_4.scad` | 2-piece **vertical center split** (left/right halves + 4 pins/sockets) | Printed flat on outer side walls with cavities facing up: **`0` steep overhangs, `0` bridges**. Python audit caught 12 floating `90°` triangles at `Z = 4.0 mm` under the phone seat ledges (fixed by extending ledges to `Z = 0`). Downside: visible center seam and constant horn width. |
| **v5** | `horn_stand_5.scad` | 2-piece **upright base + removable top horn lid** | Seamless monolithic exterior + true 3D width/height flare. Part 2 prints upright on its flat front mouth rim with **`0` supports, `0` bridges**; Part 1 prints upright with supports **only** on the hidden underside of the hanging front phone wall. Python audit caught inverted loft winding (`Genus: 36`), coplanar lap-joint slivers (`Genus: -5`), and an `11.9 mm²` horizontal end step on Part 2's rabbet recess—all fixed. |
| **v6** | `horn_stand_6.scad`, `horn_stand_6.stl` | **Acoustically optimized** 2-piece upright exponential/tractrix horn | Compression throat, continuous exponential + tractrix bell flare (`~11.5×` expansion, `f_c ≈ 591 Hz`), sloped desk-coupled floor, thick throat walls. Python audit caught a `15 mm²` step inside the thicker throat wall on Part 2 (fixed with an `8.5 mm` self-supporting rear ramp → **`0.00 mm²` steep overhangs & `0.00 mm²` bridges on Part 2**). |

---

## 3. Acoustic Update Approach (`v5` → `v6`)

Passive smartphone horns fail (sounding hollow, quiet, or nasal) when they act as wide-open tubes rather than impedance-matching acoustic waveguides. Five acoustic physics updates were implemented in [horn_stand_6.scad](horn_stand_6.scad):

### 1. Compression Throat & Back-Leakage Baffle
- **Problem in `v5`**: The `76 × 13 mm` phone slot opened directly into a `~988 mm²` channel, giving only `~3.1×` expansion and letting sound escape upward around the phone.
- **Fix in `v6`**: Below the `76 × 13 mm` phone slot, the phone rests squarely on a contoured baffle that compresses the acoustic entrance to **`throat_w = 56 mm × throat_h = 7.5 mm` (`S_t ≈ 416 mm²`)**, centered radially on the phone's bottom edge. The `56 mm` width spans both left- and right-side bottom speaker positions across phone models while sealing the dead far corners and minimizing upward back-leakage.

### 2. Continuous Exponential Expansion Starting Inside the Bend
- **Law**: Cross-sectional area follows an exponential horn law:
  $$S(s) = S_t \cdot e^{m s}, \qquad m = \frac{\ln(S_m / S_t)}{L_{\text{tot}}}, \qquad f_c = \frac{c \cdot m}{4\pi}$$
- **Geometry in `v6`**:
  - Throat area: $S_t \approx 416\text{ mm}^2$ (`56 × 7.5 mm`)
  - Mouth area: $S_m \approx 4,793\text{ mm}^2$ (`120 × 40.5 mm`, rounded)
  - **Expansion ratio**: $S_m / S_t \approx \mathbf{11.5\times}$ (vs. `3.1×` in `v5`)
  - Effective acoustic path length: $L_{\text{tot}} \approx 112.8\text{ mm}$ (`26.8 mm` curved bend + `86.0 mm` front horn)
  - **Horn cutoff frequency**: $f_c \approx \mathbf{591\text{ Hz}}$ — matched directly to where smartphone micro-speakers naturally begin producing useful output (`500–650 Hz`), maximizing midrange and vocal efficiency.
  - Expansion starts **immediately at `s = 0`** inside the smooth `bend_r = 15 mm` curved elbow (`56 × 7.5 mm` → `66.3 × 11.0 mm` at `Y = 0` → `120 × 40.5 mm` at mouth), avoiding abrupt area discontinuities that cause internal standing waves.

### 3. Tractrix-Style Bell Mouth Roll-Off
- Adding a smooth `u^5` outward flare term (`bell_w = 6.0 mm`, `bell_h = 3.5 mm`) toward the mouth softens the transition from guided wave to free air, reducing mouth edge diffraction and "cupped-hands" coloration while keeping the maximum roof flare angle (`~33.4°`) comfortably support-free when Part 2 prints on its mouth rim.

### 4. Desk Boundary Loading (`2π` Half-Space Coupling)
- The inner horn floor slopes smoothly downward from `floor_t = 4.0 mm` at `Y = 0` to `floor_mouth = 2.8 mm` at the front mouth lip. Placed on a hard desk, the desk surface acts as an acoustic mirror, effectively **doubling the acoustic mouth area** and lowering mouth-reflection roll-off from `~1.4 kHz` down to `~990 Hz`.

### 5. Non-Resonant Throat Walls & Airtight Seam
- Because the outer shell stays smoothly matched to `W_slot_out = 83.2 mm` at `Y = 0` while the inner throat narrows to `56–66 mm`, wall thickness is naturally thickest (`~8.4 mm`) around the high-pressure throat where plastic vibration/buzz is most likely, tapering smoothly to `3.6 mm` at the bell mouth.
- The flared trapezoidal stepped lap-joint (`lip_h = 2.4 mm`) provides a wide mating surface for an airtight glue seal.

---

## 4. Reproducibility: Verification Script, Tuning & Printing Guide

### Minimal Python STL Overhang & Bridge Audit Script
Save as `audit_stl.py` and run `python3 audit_stl.py horn_stand_6_lid.stl` (supports both binary and ASCII STL, zero external packages):

```python
#!/usr/bin/env python3
import sys, struct, math

def load_stl(path):
    data = open(path, "rb").read()
    if len(data) >= 84:
        n = struct.unpack("<I", data[80:84])[0]
        if 84 + n * 50 == len(data):
            return [struct.unpack_from("<12fH", data, 84 + i * 50)[3:12] for i in range(n)]
    tris, verts = [], []
    for line in data.decode("utf-8", "ignore").splitlines():
        s = line.strip().split()
        if s and s[0] == "vertex":
            verts.append((float(s[1]), float(s[2]), float(s[3])))
        elif s and s[0] == "endfacet" and len(verts) == 3:
            tris.append(verts[0] + verts[1] + verts[2]); verts = []
    return tris

def audit(path, limit_deg=45.5):
    tris = load_stl(path)
    zmin = min(t[k] for t in tris for k in (2, 5, 8))
    bed = steep_area = bridge_area = max_safe = 0.0
    steep_n = bridge_n = 0
    for t in tris:
        v1, v2, v3 = t[0:3], t[3:6], t[6:9]
        u = (v2[0]-v1[0], v2[1]-v1[1], v2[2]-v1[2])
        v = (v3[0]-v1[0], v3[1]-v1[1], v3[2]-v1[2])
        nx, ny, nz = u[1]*v[2]-u[2]*v[1], u[2]*v[0]-u[0]*v[2], u[0]*v[1]-u[1]*v[0]
        mag = math.sqrt(nx*nx + ny*ny + nz*nz)
        if mag < 1e-12: continue
        nz /= mag; area = 0.5 * mag
        if nz < -0.999 and max(v1[2], v2[2], v3[2]) < zmin + 0.05:
            bed += area; continue
        if nz < -0.001:
            ang = math.degrees(math.asin(min(1.0, max(-1.0, -nz))))
            if ang > 89.0: bridge_n += 1; bridge_area += area
            elif ang > limit_deg: steep_n += 1; steep_area += area
            else: max_safe = max(max_safe, ang)
    print(f"{path}: {len(tris)} tris | bed={bed:.1f} mm^2 | max_safe={max_safe:.2f} deg")
    print(f"  steep (>{limit_deg} deg): {steep_n} tris ({steep_area:.2f} mm^2)")
    print(f"  bridges (>89 deg): {bridge_n} tris ({bridge_area:.2f} mm^2)")

if __name__ == "__main__":
    for p in sys.argv[1:]: audit(p)
```

Expected verified output on `horn_stand_6`:
- **Part 1 (`layout="base"`)**: `Genus: 1`, bed `11,433 mm²`, `0 mm²` exterior steep overhangs; `856.8 mm²` curved + `46.0 mm²` flat overhang strictly inside the hidden elbow underside (`X ∈ [-32.2, 32.3], Y ∈ [-13.4, -0.3], Z ∈ [14.1, 19.3]`).
- **Part 2 (`layout="lid"`)**: `Genus: 0`, bed `648.7 mm²`, max overhang `44.27°` (`≤34°` on bell roof), **`0` steep overhangs (`0.00 mm²`)**, **`0` horizontal bridges (`0.00 mm²`)**.

### Key Parameters to Tune in [horn_stand_6.scad](horn_stand_6.scad)
- `slot_w = 76.0`, `slot_t = 13.0`: Measure your phone **with its case** and add `~1.5 mm` clearance so the phone drops in smoothly without rattling.
- `tilt = 15.0`: Backward viewing angle (`12°–20°` works well; increase `heel_ext` if using `>18°` with a heavy phone).
- `lip_clear = 0.25`: Lateral clearance for the stepped lap-joint (`0.20` for well-tuned printers / snug fit; `0.30` if elephant's foot or outer-wall expansion is noticeable).
- `throat_w = 56.0`, `throat_h = 7.5`: Keep `throat_w` wide enough to clear your phone's bottom speaker grille; you can narrow it slightly toward one side if customizing for a single phone model for even higher acoustic loading.

### Recommended Slicing & Assembly Settings
- **Material**: PLA or PETG (rigid plastics reflect high frequencies better than soft TPU; matte PLA looks great on the rounded bell).
- **Nozzle / Layer height**: `0.4 mm` nozzle, `0.20 mm` layer height (`0.16 mm` makes the curved horn floor and `45°`-tangent bottom fillet extra smooth).
- **Walls / Infill**: `3–4` perimeters (`1.2–1.6 mm`), `15–20%` gyroid infill (keeps the rear anti-tip heel weighty and deadens wall resonance).
- **Supports**:
  - **Part 1 (Base)**: Enable **Supports on build plate only** (tree/organic or standard grid) with a single support enforcer under the hanging front phone wall—no supports needed anywhere on the exterior.
  - **Part 2 (Lid)**: **No supports.** Add a `5 mm` outer brim for extra bed stability while printing the tall thin-walled arch.
- **Assembly**: Test-fit Part 2 onto Part 1's flared stepped rails first (it self-centers in X and Y). Apply a thin, continuous bead of CA/superglue or silicone along both lap-joint rails and the `Y = 0` rear hood mating edge so the acoustic waveguide is **100% airtight**.
