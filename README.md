# CORRAL Enclosure Subsystem — CAD Files
**EEE4113F Group 7 | Alex Hillman (HLLALE010)**

---

## Repository Contents

| File | Description |
|------|-------------|
| `Chamber_Design.step` | Benthic chamber lid system — chamber body, lid, and end cap |
| `Buoy_Design.step` | Surface buoy — outer float shell, inner electronics stem, and lids |
| `Buoy_Design_Drawing.pdf` | Fusion 360 engineering drawing of the buoy |
| `buoy_profile.dat` | Axisymmetric profile data extracted from `Buoy_Design.step` for MATLAB stability analysis |
| `buoy_analysis.m` | MATLAB stability and sensitivity analysis script for the buoy submodule |

---

## Benthic Chamber Lid System (`Chamber_Design.step`)

### Overview
A redesigned lid system for a 100 mm OD (50% scale prototype) benthic dissolved-oxygen measurement chamber. The design replaces a foam-gasket-and-wing-nut arrangement with a tool-free bayonet closure, dual O-ring sealing, and a separable modular end cap.

### Geometry
- **Chamber body:** 100 mm OD, 84 mm bore, 8 mm wall, 73.5 mm tall. Carries three equally spaced lug recesses and a retaining lip on the upper inner wall.
- **Lid:** Bayonet-style, slides into the chamber bore and rotates through a short arc to engage three locking lugs. Carries a radial O-ring groove (1.7 × 3.8 mm) on the outer wall and a face O-ring groove on the upper flange.
- **End cap:** 100 mm OD, 1.5 mm thick flat disc. Six M3 fastener positions (heat-set inserts), interchangeable cable-gland ports, and a central pressure-relief valve port.

### Sealing
| Interface | Seal type | O-ring spec | Groove |
|-----------|-----------|-------------|--------|
| Lid-to-chamber (radial) | Radial O-ring | AS568-151 | 1.7 mm deep × 3.8 mm wide |
| End-cap-to-lid (face) | Face O-ring | AS568-151 | 2.0 mm deep × 3.4 mm wide |

### Design Notes
- Prototype is at **50% linear scale** of the 200 mm production chamber. Linear features scale ×2; pressure-induced force scales ×4.
- End cap thickness should be increased to **2.0 mm** in the next iteration — FEA identified excessive deflection (3.126 mm) at 1.5 mm thickness that compromises the face seal.
- FDM printed in PLA at 15% infill on an open-frame printer. M3 positions require heat-set threaded inserts after printing.
- Radial O-ring groove in the as-printed prototype uses a 0.4 mm radial clearance for FDM assembly tolerance — this reduces squeeze to 8.4% (below the Parker-recommended 15–25%). The final CAD geometry (1.7 mm groove depth) corrects this.

### Production Design Intent
| Chamber | Material |
|---------|----------|
| Transparent (light condition) | Cast acrylic (PMMA) |
| Opaque (dark condition) | PVC pipe section |
| Production lid (both) | Acetal (POM) |

---

## Surface Buoy (`Buoy_Design.step`)

### Overview
A mushroom/spar geometry surface buoy housing the topside electronics (power management, embedded systems, LoRa communications) above the waterline during benthic chamber deployment. The outer annular ring provides buoyancy via foam fill; the central cylindrical stem houses PCB shelves on vertical standoffs.

### Geometry
- **Overall envelope:** 150 mm OD × 149 mm tall
- **Outer float ring:** Wide annular shell, foam-filled (pool-noodle polyethylene, ρ ≈ 30 kg/m³) for positive buoyancy
- **Inner electronics stem:** Central cylinder with three PCB shelf positions on vertical standoffs. Electronics mounted low (z ≈ 25 mm) to keep CG below centre of buoyancy.
- **Lids:** Inner access lid (electronics compartment) + outer lid (weatherproofing)

### Floating Characteristics (from MATLAB analysis)
| Parameter | Value |
|-----------|-------|
| Total system mass (400 g electronics) | 692.2 g |
| Waterline height | 99.7 mm |
| Freeboard | 49.3 mm |
| Centre of gravity z_G | 54.4 mm |
| Centre of buoyancy z_CB | 63.7 mm |
| Metacentric height GM | 42.7 mm |
| Angle of vanishing stability | Not reached within 0–70° sweep |

CG is below CB — pendulum-stable in addition to positive GM.

### Stability Limits
- Electronics CG must remain **below z ≈ 105 mm** for positive GM. The low-mounted PCB shelf arrangement (z = 25 mm baseline) provides substantial margin.
- Freeboard remains positive across the full 100–800 g electronics mass range.
- Performance is essentially insensitive to water density (fresh vs seawater: < 1.2 mm freeboard variation).

### Prototype Scope
This prototype characterises the **floating geometry only**. No cable penetrations are present — this is a deliberate scoping decision to isolate buoyancy and stability behaviour. The production version will incorporate sealed cable glands at the base of the stem for tether and sensor cable connection.

---

## Running the MATLAB Analysis

### Requirements
- MATLAB (any recent version)
- `buoy_profile.dat` in the same folder as `buoy_analysis.m`

### Usage
```matlab
% Navigate to the folder containing buoy_analysis.m and buoy_profile.dat
cd path/to/folder
run('buoy_analysis.m')
```

### Outputs
The script prints stability results to the console and generates five figures:

| Figure | Content |
|--------|---------|
| Figure 1 | Buoy profile with waterline, CG, and CB marked |
| Figure 2 | GZ righting-arm curve (0–70° heel) |
| Figure 3 | Sensitivity of freeboard and GM to electronics mass |
| Figure 4 | Sensitivity of freeboard and GM to water density |
| Figure 5 | Sensitivity of GM to electronics vertical CG location |

PNG exports are saved to the working folder as `fig1_buoy_profile.png` through `fig5_sensitivity_elec_z.png`.

---

## File Format Notes
All STEP files are exported from Autodesk Fusion 360 in AP214 format and are compatible with Fusion 360, SolidWorks, FreeCAD, and most other CAD packages. Dimensions are in **millimetres**.

---

## Contact
Alex Hillman — HLLALE010 — University of Cape Town, EEE4113F 2026
