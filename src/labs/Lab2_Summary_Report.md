# AE 303 — Lab 2 Summary Report
## Test Section Flow Uniformity Characterization

**Facility:** San Diego State University low-speed subsonic wind tunnel (closed-return, 0–180 mph, 45W×32H×67L in test section)
**Instrumentation:** 35-tube pitot rake (34 total-pressure tubes + 1 local static tube, #7) + a separate static/total reference pair at the test-section inlet (ports 61/62)

---

## 1. Objective

1. Characterize the uniformity of the test-section flow field using a total-pressure rake.
2. Understand the wind tunnel's configuration and working principle.
3. Apply Bernoulli's equation to dynamic pressure and velocity measurement in the free stream.
4. Present a 2-D streamwise velocity distribution as a contour map.

**Report requirements** (verbatim from the manual): (1) calculate the spatially-averaged mean dynamic pressure for each tunnel speed; (2) calculate the unit Reynolds number for each mean dynamic pressure; (3) follow the data-reduction instructions in "Lab2_Data Analysis Suggestion"; (4) run the convergence test (0.005% threshold) and report how many samples were needed.

**Item 3 could not be completed as written:** no file named "Lab2_Data Analysis Suggestion" was included anywhere in the materials provided (PDFs or data file) — this is stated plainly rather than silently skipped. The manual's own Theory section (Equations 1–10) fully specifies the required dynamic-pressure, velocity, unit-Reynolds-number, and convergence-test calculations, so this report follows those equations directly instead.

## 2. Equipment and Test Conditions

| Quantity | Value |
|---|---|
| Rake geometry | 35 tubes (Table 1 / Figure 1): 15 along Z=0 from X=−19.5 to +19.5 in (tube #7 = local static), plus two 10-tube columns at X=±7.5 in, Z=−13.5 to +13.5 in |
| Inlet reference | Ports 61 (static), 62 (total) — independent of the rake |
| Tunnel settings tested | 0, 2, 5 in H₂O (nominal) |
| Samples per port per setting | 600, at 10 Hz (60 s total) — stated directly in the data file's own Notes sheet |
| Barometric pressure | 29.58 in Hg (same reading reused for all three settings) |
| Wind-tunnel temperature | 78.8 °F (0 in H₂O) → 82.1 °F (2 in H₂O) → 88.6 °F (5 in H₂O), rising with speed/run order |

## 3. Data Reduction Method

All reduction was performed by `lab2_analysis.m` (included alongside this report), which reads `Lab 2 Data Fall 2026.xlsx` directly. An independent Python re-implementation, `lab2_verification.py`, re-derives every number from the same raw file and matches MATLAB exactly, including the convergence sample counts.

**Dynamic pressure and spatial averaging** follow the manual's Eqs. (4)–(8) exactly: each of the 34 total-pressure tubes' dynamic pressure q_k is formed against tube #7's own simultaneous static reading (the rake's one shared local static reference, per the manual's own stated assumption that the lateral static gradient across the rake plane is negligible), time-averaged, then spatially averaged into q̂ and V̂.

**Absolute vs. gauge pressure, resolved explicitly rather than glossed over.** The data file's Notes sheet states "you must find and perform calculations with absolute pressure." The dynamic pressure q = P₀ − Pₛ does not actually need this (gauge vs. absolute is a constant offset common to both terms, which cancels in the subtraction); where it matters is the ideal-gas density calculation. This report therefore uses the *local* absolute static pressure — barometric pressure plus the rake's own measured (negative) gauge static reading at tube #7 — rather than just the raw barometric reading, as the most literal, defensible reading of that instruction.

**Convergence test** (Eqs. 9–10) was run on the *spatially-averaged* dynamic pressure's running time-average, for the two real-flow settings. Per the manual's own worked-example wording, "converged" means 5 *consecutive* sample counts all below the 0.005% threshold — not just the first lucky dip below it (see §5.3, where the data shows exactly why that distinction matters).

## 4. Results

### 4.1 Spatially-averaged dynamic pressure and velocity (Requirement 1)

| Setting | q̂ (psi) | V̂ (ft/s) | V̂ (mph) |
|---|---|---|---|
| 0 in H₂O | −0.0001 (≈0, noise) | 0.0 | 0.0 |
| 2 in H₂O | 0.0735 | 97.0 | 66.2 |
| 5 in H₂O | 0.1848 | 154.9 | 105.6 |

Both real-flow velocities fall comfortably within the tunnel's quoted 0–180 mph range — a good independent consistency check on the unit conversions, the same type of check used in Labs 4/5.

**Independent cross-check against the separate inlet reference (ports 61/62):** the rake's spatially-averaged q̂ agrees with the inlet pair's own q to within 1.4% (2 in H₂O: 0.0735 vs 0.0725 psi) and 2.1% (5 in H₂O: 0.1848 vs 0.1810 psi) — two independently-wired pressure measurements, in different locations, agreeing to within a couple percent is a meaningful confirmation that neither reading is grossly wrong.

### 4.2 Unit Reynolds number (Requirement 2)

| Setting | Re/L (per ft) |
|---|---|
| 2 in H₂O | 5.64×10⁵ |
| 5 in H₂O | 8.81×10⁵ |

### 4.3 Flow uniformity — 2-D velocity contour maps (Objective 1 & 4)

![Velocity contours](figures/velocity_contours.png)

The 34 individual tube velocities, mapped onto their actual rake positions (Table 1) and interpolated onto a regular grid, show the test section is reasonably — but not perfectly — uniform: velocity varies by about ±1% at 2 in H₂O (96.4–98.4 ft/s) and ±1.3% at 5 in H₂O (152.5–156.5 ft/s). **The same qualitative pattern appears at both speeds** — a mild low-velocity region near the center/lower-center of the measurement plane, with velocity increasing toward the outer edges of the rake's coverage. That the pattern repeats at two different tunnel speeds (rather than looking like independent random noise each time) is itself evidence that this is a real, repeatable flow-conditioning characteristic of this tunnel, not measurement noise.

### 4.4 Convergence test (Requirement 4)

![Convergence test](figures/convergence_test.png)

| Setting | Samples to converge (5 consecutive < 0.005%) |
|---|---|
| 0 in H₂O | **Did not converge** within 600 samples |
| 2 in H₂O | **19 samples** (≈1.9 s of the 60 s record) |
| 5 in H₂O | **34 samples** (≈3.4 s of the 60 s record) |

Both real-flow settings converge quickly — using under 6% of the recorded sample duration. The convergence plots also show *why* the manual's "5 consecutive" requirement matters rather than just checking for the first dip below threshold: both curves cross below 0.005% several times in the first ~100 samples before settling for good, so a naive "first time below threshold" check would have reported a falsely early convergence point.

**The 0 in H₂O (wind-off) case never converges by this percentage-based criterion**, and that is expected, not a bug: with no real flow, the true signal is ≈0 and the running mean is pure noise fluctuating around zero. Dividing by a value that is itself essentially zero (Eq. 9's denominator, x̄_N) amplifies that noise into large, erratic percentage swings no matter how many samples are averaged — a known limitation of a *percentage*-based convergence metric when the quantity being tracked has no real nonzero mean to converge toward.

## 5. Discussion

**Temperature rise over the session.** The wind-tunnel temperature rose from 78.8 °F to 88.6 °F across the three settings (which were presumably run in increasing-speed order) — each setting's *own* measured temperature was used in its density/Reynolds-number calculation rather than one global value, for the same reason given in Labs 3–6.

**On the flow-uniformity result.** A ±1–1.3% velocity variation across the core of the test section is a reasonably good, though not perfect, result for this class of tunnel — consistent with the manual's own framing that real tunnels fall short of a perfectly uniform free stream "due to limitations in wind tunnel design, especially insufficient flow straightening measures," and with the tunnel wall boundary layers it mentions (though most of these particular probe locations sit well inside the core, not immediately adjacent to a wall).

## 6. Conclusion

The rake-based spatial average and an independent inlet reference pair agree to within 1.4–2.1% at both real-flow settings, giving confidence in the q̂/V̂ values reported. The velocity contour maps show the test section is uniform to within about ±1–1.3%, with a repeatable (not random) spatial pattern at both speeds. The convergence test shows the time-averaging stabilizes extremely quickly (19–34 of 600 samples) for real flow, while correctly failing to "converge" for the physically meaningless zero-flow case — itself an instructive result about the limits of a percentage-based convergence metric. Two independently written data-reduction pipelines (MATLAB and Python) agree exactly on every reported number, including the convergence sample counts. The one open item is Requirement 3 (the "Lab2_Data Analysis Suggestion" file), which was not available in the supplied materials; this report instead followed the manual's own fully-specified equations, which cover the same ground.
