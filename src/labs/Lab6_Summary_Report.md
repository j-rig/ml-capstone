# AE 303 — Lab 6 Summary Report
## Experimental Aerodynamics: Round Jet PIV Measurement

**System:** EduPIV (Dantec Dynamics) 2D Particle Image Velocimetry system
**Facility:** San Diego State University, AE 303 Experimental Aerodynamics lab (Instructor: Prof. Xiaofeng Liu)
**Flow:** Free turbulent round jet emitted from a 3D-printed nozzle, submerged in a water tank

---

## 1. Objective

1. Become familiar with the principles and practice of the particle image velocimetry (PIV) measurement technique.
2. Investigate the near-field characteristics of a free turbulent round jet — the streamwise evolution of the cross-jet distributions of time-averaged velocity, Reynolds normal and shear stresses, and vorticity.
3. Compare the measured flow structure with the expected/literature behavior of a round jet.

## 2. Equipment and Test Conditions

| Quantity | Symbol | Value |
|---|---|---|
| Nozzle exit diameter | D | 50 mm |
| Nominal flow range | — | 2–5 cm/s |
| Camera trigger rate | f_s | 150 Hz |
| Number of snapshots | N | 300 (2.0 s of data) |
| Exposure time | — | 750 µs |
| Light sheet thickness | — | ~4 mm |
| PIV interrogation window | — | Adaptive, 32×32 min / 64×64 max px, 16 px step (50% overlap) |
| Resulting vector grid | — | 119 × 74 points |
| Measured grid spacing | Δx = Δy | 0.1121 mm (uniform, verified — see §4) |

The lab manual states the flow is assumed **ergodic** over a 2-second sample, i.e. the 300-snapshot time average is treated as a converged, representative statistic of the flow (rather than needing a longer record).

## 3. Data

Each of the 300 `.csv` files exported from DynamicStudio is one PIV snapshot: a 119×74 vector field giving grid position (`x (mm)`, `y (mm)`), velocity (`U[m/s]`, `V[m/s]`), and a `Status` flag marking vectors DynamicStudio considers unreliable. Across all 300 snapshots, **1.09% of vectors were flagged bad** and treated as missing data (NaN) rather than being interpolated/filled — a small fraction, but visible as faint local gaps in the vorticity map (§5.4), since differentiation amplifies the effect of missing neighbors.

**Assumption, stated explicitly (not just baked into the code):** the lab manual does not label which in-plane image axis is streamwise and which is cross-stream. Reasoning from the Equipment/Procedure sections — the nozzle is mounted **horizontal**, and the camera looks **perpendicular to the vertical tank wall** — the camera's horizontal image axis lines up with the jet's horizontal shooting direction. The raw `x` coordinate is therefore taken as **streamwise** (downstream distance from the nozzle exit) and `y` as **cross-stream**. This is corroborated after the fact by the data itself: the two turbulent shear-layer bands visibly *spread* with increasing `x` (§5.1–5.4) — spreading with downstream distance is a defining signature of a turbulent jet shear layer and only makes physical sense if `x` is the streamwise coordinate.

## 4. Data Reduction Method

All reduction was performed by `lab6_analysis.m` (included alongside this report), which reads the 300 raw `.csv` files directly — no numbers were hand-copied. An independent Python re-implementation, `lab6_verification.py`, re-derives every quantity below directly from the same raw files and agrees with MATLAB to 6 significant figures at a check grid point (see script output) — this cross-check rules out a tool-specific indexing or sign-convention bug.

- **Grid**: verified to be identical across all 300 snapshots, with uniform spacing Δx = Δy = 0.11208 mm in both directions (confirmed numerically, not assumed).
- **Coordinates**: non-dimensionalized by the nozzle exit diameter, x/D and y/D, per the report requirement.
- **Mean velocity**: Ū, V̄ = time average of u, v over the 300 snapshots (NaN-flagged vectors excluded from the average at each grid point, rather than propagating).
- **Reynolds stresses**: fluctuations u′ = u − Ū, v′ = v − V̄ computed at every snapshot, then time-averaged to form the normal stresses 𝑢′² , 𝑣′² and the shear stress 𝑢′𝑣′.
- **Vorticity** (ω_z = ∂v/∂x − ∂u/∂y): **assumption, stated explicitly** — the manual does not specify whether the requested "vorticity magnitude distribution" should come from the mean velocity field or from a time average of the *instantaneous* vorticity. For methodological consistency with the Reynolds-stress computation above, the instantaneous vorticity was computed at every snapshot (central differences on the velocity grid) and then time-averaged. The gradient-axis orientation was verified with a self-check (differentiating the known X-coordinate grid itself, which must give dX/dx ≈ 1 and dX/dy ≈ 0) before trusting it on real velocity data — both scripts print this check and it passes.

## 5. Results

### 5.1 Time-averaged u-velocity contour map (Requirement 2)

![Mean u-velocity](figures/mean_u_contour.png)

The field of view captures a close-up region spanning x/D ≈ 0–0.27, y/D ≈ 0–0.17, just downstream of the nozzle exit. A high-speed, nearly uniform ("top-hat") core (U ≈ 0.034–0.037 m/s, inside the manual's quoted 2–5 cm/s flow range) is flanked above and below by two thin, high-shear bands where the velocity drops sharply to near zero. Both bands visibly **spread outward with increasing x/D** — the classic signature of a developing turbulent shear layer entraining the surrounding quiescent water.

### 5.2 Reynolds normal stress contours, u′² and v′² (Requirement 3)

![Reynolds normal stresses](figures/reynolds_normal_stress.png)

Both normal stresses peak sharply inside the two shear layers (where the mean-velocity gradient, and hence turbulence production, is largest) and fall off toward both the quiescent fluid and the core. **u′² is roughly 2–3× larger than v′²** at the shear-layer peaks — streamwise fluctuations dominate over cross-stream fluctuations in a developing shear layer, as expected before the turbulence has had a chance to become more isotropic farther downstream.

### 5.3 Reynolds shear stress contour, u′v′ (Requirement 4)

![Reynolds shear stress](figures/reynolds_shear_stress.png)

u′v′ is **antisymmetric about the jet core**: negative in the lower shear layer, positive in the upper one. This matches the gradient-diffusion expectation −u′v′ ∝ ∂Ū/∂y: in the lower shear layer Ū increases with y (entering the core), giving a negative shear stress; in the upper shear layer Ū decreases with y (leaving the core), giving a positive one.

### 5.4 Vorticity magnitude distribution (Requirement 5)

![Vorticity magnitude](figures/vorticity_magnitude.png)

The mean vorticity is concentrated in the same two shear-layer bands (|ω_z| peaking at roughly 100–115 s⁻¹ right at the nozzle exit and decaying downstream as the layers thicken and diffuse), with the sign flipping between the lower and upper layer — consistent with ω_z ≈ −∂Ū/∂y and the velocity-profile shape in §5.1. The field is visibly noisier (speckled) than the velocity/stress maps; this is expected, since spatial differentiation amplifies the underlying PIV vector noise far more than a simple average does.

### 5.5 Streamwise variation of profiles at selected stations (Requirement 6)

![Streamwise profiles](figures/streamwise_profiles.png)

Five stations spanning the available field of view (x/D = 0.011, 0.074, 0.134, 0.197, 0.258) show:

- **Mean velocity:** the top-hat core narrows slightly and the shear layers visibly thicken/round off with increasing x/D — the profile transitions from a near-rectangular shape close to the nozzle to a smoother, more rounded shape farther downstream.
- **Reynolds normal stresses:** the stress peaks **drop in magnitude but spread wider in y/D** moving downstream — the turbulence intensity peak at the very first station (x/D = 0.011) is roughly 1.5–3× higher than at the farthest station, consistent with the shear layer not yet being "diluted" right at the nozzle lip.
- **Reynolds shear stress and vorticity:** both show the same downstream trend — the sharp, narrow, high-amplitude peak right at the nozzle lip relaxes into a broader, lower-amplitude distribution by x/D = 0.26.

### 5.6 Discussion of near-field characteristic behavior (Requirement 7)

See §6 below.

## 6. Discussion

The measured flow shows the behavior expected of a **developing turbulent jet shear layer in its very near field** (all data here are within x/D ≈ 0.27, i.e. less than a third of a diameter downstream of the nozzle exit): a core that still closely retains the top-hat exit-velocity profile, flanked by two thin, intensely turbulent shear layers that spread and weaken (in peak Reynolds-stress/vorticity magnitude) with downstream distance as they entrain and mix with the surrounding quiescent water. The antisymmetric sign pattern of the Reynolds shear stress and vorticity about the jet core is exactly what the mean-shear sign in the velocity profile predicts, which is an internal consistency check on the sign conventions used (also directly confirmed by the self-check in §4).

**A limitation worth flagging rather than hiding:** the field of view is only y/D ≈ 0.17 tall — far narrower than the 50 mm nozzle diameter itself — so this dataset shows only a local slice of one side of the jet's shear layer, not the full jet half-width or centerline. Standard near-field quantities that require the *full* lateral profile (jet half-width vs. x, centerline velocity decay) cannot be meaningfully extracted from this crop and were intentionally not attempted here; a wider field of view (or several FOVs stitched together) would be needed for that.

**Order-of-magnitude Reynolds number check:** using the water properties (ρ ≈ 998 kg/m³, μ ≈ 1.0×10⁻³ Pa·s), the nozzle diameter D = 50 mm, and the measured core velocity U ≈ 0.035 m/s, Re_D = ρUD/μ ≈ 1.7×10³. This is a transitional-to-low-turbulent regime for a round jet (fully turbulent jets are typically cited for Re_D ≳ 10⁴), which is consistent with the still highly coherent (not yet fully chaotic/randomized) shear-layer structure visible in the vorticity and stress maps this close to the nozzle exit.

## 7. Conclusion

The PIV-measured round jet near field shows a top-hat mean-velocity core bounded by two spreading, antisymmetric turbulent shear layers, with Reynolds normal/shear stresses and vorticity all concentrated in those shear layers and relaxing (lower peak magnitude, broader spatial extent) with increasing downstream distance — a textbook picture of the earliest stage of turbulent jet shear-layer development. Two independent data-reduction pipelines (MATLAB and Python), reading the same raw PIV files, agree to 6 significant figures, giving confidence the reduction itself (grid orientation, NaN masking, time-averaging, and the vorticity sign/axis convention) is correct. The main caveat on generalizing these results is the narrow field of view, which precludes computing whole-jet quantities like the half-width or centerline decay rate.

---

## References

1. Adrian, L., Adrian, R. J., & Westerweel, J. (2011). *Particle image velocimetry* (No. 30). Cambridge University Press.
2. Adrian, R. J. (1984). Scattering particle characteristics and their effect on pulsed laser measurements of fluid flow: speckle vs. particle image velocimetry. *Applied Optics*, 23, 1690–1691.
3. Adrian, R. J., & Yao, C. S. (1984, September). Development of pulsed laser velocimetry (PLV) for measurement of fluid flow. In G. Patterson & J. Zakin (Eds.), *Proceedings of the 8th biennial symposium on turbulence*, Rolla, Missouri.
4. Adrian, R. J. (2005). Twenty years of particle image velocimetry. *Experiments in Fluids*, 39, 159–169.
5. Raffel, M., Willert, C. E., Scarano, F., Kähler, C. J., Wereley, S. T., & Kompenhans, J. (2018). *Particle image velocimetry: A practical guide.* Springer.
6. Roth, G. I., & Katz, J. (2001). Five techniques for increasing the speed and accuracy of PIV interrogation. *Measurement Science and Technology*, 12, 238–245.
