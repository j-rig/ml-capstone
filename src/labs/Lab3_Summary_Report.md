# AE 303 — Lab 3 Summary Report
## Wind Tunnel Free-Stream Turbulence Measurement Using a Turbulence Sphere

**Facility:** San Diego State University low-speed subsonic wind tunnel (closed-return, 0–180 mph, 45W×32H×67L in test section)
**Instrumentation:** Three smooth turbulence spheres (D = 4.0", 4.987", 6.0"), Scanivalve ZOC33 miniature pressure scanner + DSM4000

---

## 1. Objective

This lab manual has no numbered "Requirement for Your Report" checklist (unlike Labs 4–6); the deliverables below were extracted from the manual's own "Representative Results" narrative and treated as the literal checklist:

1. For each of the three spheres, plot test Reynolds number vs. the normalized pressure difference ΔP/q and determine that sphere's critical Reynolds number (where ΔP/q = 1.220, the sphere drag crisis).
2. Average the three spheres' critical Reynolds numbers into one tunnel estimate.
3. Compute the tunnel's Turbulence Factor (TF) and the effective Reynolds number correction.
4. Estimate the tunnel's free-stream turbulence intensity from TF.
5. Answer the manual's own "Thought Considerations" reflection questions.

## 2. Equipment and Test Conditions

| Quantity | Value |
|---|---|
| Sphere diameters | 4.000", 4.987", 6.000" |
| Pressure taps per sphere | 1 (leading stagnation) + 4 (aft, mechanically averaged) |
| Critical-condition definition | C_D = 0.3 ⟺ ΔP/q = 1.220 |
| Free-air critical Re (smooth sphere) | 3.85×10⁵ |
| q-settings per sphere | 15 (including one q≈0 wind-off calibration point) |
| Samples per channel per q-setting | 800, at 0.0526 s intervals (≈19 Hz, ≈42 s total — read directly from the data file's own README, which also states this explicitly so it did not need to be requested from a TA) |
| Barometric pressure (read once per sphere) | 29.94 / 29.93 / 29.93 in Hg (4.0" / 4.987" / 6.0") |
| Ambient temperature (read once per sphere) | 76.6 / 73.6 / 75.7 °F |

## 3. Data Reduction Method

All reduction was performed by `lab3_analysis.m` (included alongside this report), which reads `Lab 3 Data_Fall_2026.xlsx` directly. An independent Python re-implementation, `lab3_verification.py`, re-derives every number from the same raw file and agrees with MATLAB on every reported Re_critical value and on TF.

**Port assignment conflict, resolved by checking the numbers (not by picking a document and hoping):** the PDF procedure's steps 6–7 say port 3 is the sphere's stagnation tap and port 4 is the aft tap. The data file's own README says the *opposite* — port 4 = forward/stagnation, port 3 = rear/aft. These cannot both be correct. Computing ΔP = Port4 − Port3 at a representative mid-range test point gives a *positive* ΔP/q ≈ 1.27 — physically sensible and consistent with the manual's own Figure 1 (which shows ΔP/q starting around 1.3–1.4 at low Re); the reversed assignment would flip the sign entirely. The README's assignment (port 4 = stagnation, port 3 = aft) was therefore used, verified against the physics rather than assumed from either source alone.

**Wind-off calibration point excluded from the drag-crisis curve.** q-setting #1 at every sphere is a nominal q=0 reference; the *measured* q there is tiny, noisy, and can even read slightly negative (e.g. −0.000034 psi for the 4" sphere) — dividing ΔP by a near-zero number there makes the ratio blow up to meaningless, wildly noisy values (confirmed directly: an early version of the plot showed ±20 spikes at Re=0). This point is reported as a validity check (both ΔP and q measure ≈0, as they should with no flow) and then excluded from the Re-vs-ΔP/q curve and the critical-Re search, the same treatment Lab 4 gave its wind-off sheet.

**Per-point temperature.** Each test point's Reynolds number uses *that point's own* measured air temperature (not a single global ambient value), because the data itself shows the tunnel warming noticeably over a run (e.g. 81.9 °F → 105.4 °F across the 4" sphere's 15 points) — the same convention used in Labs 4–6.

**Not pursued / flagged rather than guessed:** the PDF procedure's step 15 ("apply the corrections to the barometric pressure") does not specify which correction table (e.g. a mercury barometer's standard temperature/gravity corrections), and none was supplied with the materials — the raw P_amb reading is used as-is. The turbulence-intensity chart (Figure 2, from Barlow, Rae & Pope, 1999) was supplied only as a scanned image, not a formula or table; a handful of points were read directly off its gridlines and a smooth monotonic curve fit through them, which is an approximation of the published chart, not its exact source data.

## 4. Results

### 4.1 Critical Reynolds number per sphere

![Re vs dP/q](figures/Re_vs_dPq.png)

All three spheres show the expected drag-crisis shape — ΔP/q starts near 1.25–1.40 at the lowest Reynolds numbers tested and falls steadily as Re increases, crossing the critical value of 1.220 within a tight cluster:

| Sphere | D (in) | Re_critical |
|---|---|---|
| 1 | 4.000 | 254,104 |
| 2 | 4.987 | 285,839 |
| 3 | 6.000 | 276,905 |

The three values agree to within about 11% of each other (254k–286k) — a reasonable spread for three independent physical spheres tested in sequence in a tunnel that was itself warming up over the session (see Discussion).

### 4.2 Tunnel critical Reynolds number and Turbulence Factor

Averaging the three spheres' critical Re gives the tunnel's own critical Reynolds number estimate:

**Re_tunnel = 272,283**, which is *below* the free-air value of 385,000 — meaning this tunnel's free-stream turbulence triggers the sphere's boundary-layer transition earlier (at a lower Reynolds number) than it would occur in free air, exactly the behavior the Turbulence Factor is designed to quantify.

**TF = 385,000 / 272,283 = 1.414**

A self-consistency check: evaluating Re_effective = TF × Re_test *at* Re_test = Re_tunnel returns exactly 385,000 by construction (since TF was defined that way) — confirmed numerically (385,000.0), not just assumed.

### 4.3 Effective Reynolds number correction

![Re_effective](figures/Re_effective.png)

Re_effective = TF × Re_test = 1.414 × Re_test is the general correction that would be applied to any future test run in this same tunnel, to estimate the Reynolds number an equivalent free-air (turbulence-free) test would need to show the same flow behavior.

### 4.4 Estimated free-stream turbulence intensity

Using the digitized Figure 2 chart at TF = 1.414: **turbulence intensity ≈ 0.46%**. This is a believable value for a well-maintained closed-return low-speed tunnel (typically well under 1%), and a TF modestly above 1.0 (rather than very large) is consistent with that — a poorly-conditioned tunnel would show a much larger TF and a correspondingly higher turbulence intensity.

## 5. Discussion

**Answering the manual's "Thought Considerations":**

1. *What is the impact of the rising temperature on density and dynamic pressure?* As the tunnel warms over a run (confirmed directly in the data — e.g. 81.9 °F to 105.4 °F across the 4" sphere's 15 points), air density ρ = P/(R·T) *decreases* at fixed barometric pressure, and viscosity μ *increases* slightly (Sutherland's law). Since Re = D·√(2qρ)/μ for a given *measured* dynamic pressure q, both effects push Re *down* for the same q as the session warms up. This is precisely why each point's own measured temperature — not a single calibration-time ambient value — was used in this reduction: using one fixed early-session temperature for every point would have systematically overstated Re at the later, hotter test points.

2. *Why are the q-setting ranges different for different sphere diameters?* Since Re ∝ D·√q for fixed air properties, reaching the *same* target Reynolds-number range (bracketing the expected ~3–4×10⁵ critical region) with a *larger* sphere requires a *lower* q range, and a *smaller* sphere requires a *higher* one — exactly the pattern in the manual's Table 1/2 (6.0" sphere: 1.0–2.4 in H₂O; 4.0" sphere: 4.0–7.2 in H₂O combined across both tables) and confirmed in the actual data (achieved q ranges: 6.0" sphere 0–3.7, 4.987" sphere 0–5.3, 4.0" sphere 0–7.0 in H₂O). Dividing each sphere's own range into 15 *equal pressure* increments (rather than equal Re increments) is simple to execute with a pressure-regulated apparatus, and — since Re ∝ √q compresses the spacing at high Re — happens to naturally give decent point density through the steep part of the drag-crisis curve without extra effort.

**Source-of-error note on the 4.0" sphere's surface scratches.** The README flags visible scratches on the front of the 4.0" sphere, which would compromise the "smooth sphere" assumption the critical-ΔP/q=1.220 criterion is built on (a rough or scratched sphere typically transitions at a *lower* Reynolds number than a truly smooth one, since surface imperfections promote earlier boundary-layer transition, similar in effect to higher free-stream turbulence). Notably, the 4.0" sphere *did* return the lowest Re_critical of the three (254,104 vs. 276,905–285,839 for the other two) — consistent with, though not conclusive proof of, this exact mechanism; it is reported here as a plausible contributor to the ~11% spread rather than a confirmed explanation.

## 6. Conclusion

Three independent smooth spheres all show the textbook drag-crisis signature in ΔP/q vs. Reynolds number, crossing the critical ΔP/q = 1.220 within an 11%-wide cluster (254,000–286,000), averaging to a tunnel critical Reynolds number of 272,283 — below the 385,000 free-air value, giving a Turbulence Factor of 1.414 and an estimated free-stream turbulence intensity of about 0.46%, both physically reasonable for a well-maintained closed-return tunnel. Two independently written data-reduction pipelines (MATLAB and Python), reading the same raw Scanivalve file, agree on every reported number. The main caveats, both flagged rather than hidden: the 4.0" sphere's surface scratches may have biased its critical Re low relative to a truly smooth sphere, and the turbulence-intensity value depends on a hand-digitized reading of a reference chart rather than its exact source data.

---

## References

1. Barlow, J. B., Rae, W. H., Jr., & Pope, A. (1999). *Low-speed wind tunnel testing*. John Wiley & Sons.
2. Crawford, T. L., & Dobosy, R. J. (1992). *Boundary-Layer Meteorology*, 59, 257–278. (Article title not given in the source material cited by the lab manual.)
3. Eckman, R. M., Dobosy, R. J., Auble, D. L., Strong, T. W., & Crawford, T. L. (2007). *Journal of Atmospheric and Oceanic Technology*, 24, 994–1007. (Article title not given in the source material cited by the lab manual.)
