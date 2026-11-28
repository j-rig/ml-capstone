# AE 303 — Lab 4 Summary Report
## NACA 43012A Airfoil: Surface Pressure and Wake Survey Measurements

**Model:** NACA 43012A 2-D airfoil, chord c = 12 in
**Facility:** San Diego State University low-speed subsonic wind tunnel (closed-return, 45W×32H×67L in test section)
**Instrumentation:** 32 surface pressure ports + 20-tube wake pitot rake, Scanivalve MPS4264 pressure scanner

---

## 1. Objective

1. Measure the aerodynamic forces on the NACA 43012A airfoil from surface pressure distributions.
2. Independently determine the profile (total) drag coefficient from a wake-rake momentum survey (the method due to Jones).
3. Investigate how the surface pressure distribution changes with angle of attack, and identify flow separation from its shape.
4. Compare the two drag-measurement methods (pressure-integration vs. wake survey) and discuss what each one actually captures.
5. Compare the measured lift/moment behavior with expected NACA 4-digit-series airfoil characteristics.

## 2. Equipment and Test Conditions

| Quantity | Symbol | Value |
|---|---|---|
| Chord | c | 12 in |
| Span | b | 32 in (Equipment section value — see note below) |
| Aerodynamic center | x_ac/c, y_ac/c | 0.238, 0.07 |
| Angles of attack tested | α | −5°, 0°, 5°, 10°, 15°, 20° (twice, two rake positions) |
| Nominal tunnel setting | q | 5 in H₂O (actual q used in reduction is the *measured* freestream value, ≈0.1814 psi at every condition) |
| Barometric pressure | P_amb | 29.41 in Hg (read once, reused for every condition) |
| Test-section temperature | T | 106–115 °F, rising steadily over the session (see Discussion) |
| Samples per channel | — | 4,000 (verified directly from the data file's own "Sample 4000" column header) |
| Sample rate / total duration | — | **Not available** in the supplied materials — the lab manual itself instructs students to get this from the TA; it is flagged here rather than guessed. |
| Reynolds number | Re_c | ≈ 821,000 – 837,000 (see §5.7) |

**Geometry discrepancy, flagged rather than silently resolved:** the Equipment section states span b = 32 in, which exactly matches the tunnel's 32-inch test-section **height** (consistent with a full-span 2-D model — the standard way to approximate 2-D flow in a finite tunnel). Table 2's own caption instead says "Span = 24 in." Since 32 in is independently corroborated by the tunnel's own geometry and 24 in is not corroborated anywhere else in the provided materials, b = 32 in was used for the aspect-ratio context value; this does not affect any of the 2-D coefficients below (none of which depend on span).

## 3. Data Reduction Method

All reduction was performed by `lab4_analysis.m` (included alongside this report), which reads `Lab_4_Data_Fall_2026.xlsx` directly — no numbers were hand-copied. An independent Python re-implementation, `lab4_verification.py`, re-derives every number directly from the same raw file and agrees with MATLAB to 6 significant figures on every reported quantity (see that script's own printed comparison table) — this cross-check is what caught and fixed a real bug during development (see §6).

**Surface pressure coefficients.** Cp at each of the 32 ports = (P_port − P_static,freestream) / q1, with q1 = P_total,freestream − P_static,freestream taken from a **dedicated** reference Static/Total channel pair (recorded separately from the 52 numbered ports). This matches an explicit note found in the supplementary setup material: even the rake's own outermost "outside the wake" tube reads slightly below the true freestream q, so the dedicated reference pair — not any rake port — was used for q1.

Because the upper-surface ports (17–32) only run from x/c = 0 to 0.9 and the lower-surface ports (1–16) start at x/c = 0.015 (not the leading edge), each surface is missing one end point. Since upper and lower surfaces physically meet at exactly one point at each end, port 17 (x/c=0, the leading edge) is reused as the lower surface's leading-edge point, and port 16 (x/c=1, the trailing edge) is reused as the upper surface's trailing-edge point, before integrating either surface — stated here explicitly as the assumption it is, not silently baked into the code.

c_n, c_a, and c_mLE were computed from the manual's reduced (pressure-only, no skin-friction-data) equations; the (dy/dx)·d(x/c) terms in c_a and c_mLE were integrated directly against d(y/c) instead of first estimating dy/dx by finite differences on the 16-point surface grid — a plain change of integration variable, not an approximation, and one that avoids amplifying noise on a coarse grid.

**Wake survey.** c_d = (2/c)∫[√(q2/q1) − q2/q1] dy (Jones' method), with q2(y) = P_rake(y) − P_static,freestream (the wake's static pressure is assumed recovered to the freestream value, the standard simplification for this method). The physical spacing between the rake's 20 tubes — needed to convert tube index into real inches of y — is **not** given in Table 1 (which only gives the rake's center position and angle per condition); it was found in a separately supplied dimensioned drawing (Figure 4) and used directly as a wake-normal coordinate (the rake is pre-rotated per condition to already align with the local flow-normal direction, per the supplementary procedure text).

**Stitching the two α=20° rake positions.** At the stalled 20° condition the wake had grown too wide for one rake position, so two overlapping positions (2.00 in apart, per Table 1) were recorded. Rather than guess which direction "positive transverse movement" shifts the rake, both possible relative directions were tried and the one that minimized the RMS disagreement between the two measurements in their physically-overlapping region was kept (RMS ≈ 0.03 in q2/q1 for the correct direction vs. ≈1.1 for the wrong one — an unambiguous result).

## 4. Results

### 4.1 Lift curve, C_l vs α

![Cl vs alpha](figures/Cl_vs_alpha.png)

C_l rises linearly from −0.37 (α=−5°) to a peak of **1.32 at α=10°**, then *falls* at α=15° (1.29) and α=20° (1.18) — the classic post-stall lift rollover. This independently confirms stall occurs between α=10° and 15°.

### 4.2 Drag and moment vs. lift

![Cd and Cm_ac vs Cl](figures/Cd_Cmac_vs_Cl.png)

C_d (both methods) is lowest near C_l ≈ 0.2–0.9 and rises sharply once stalled. C_m,ac stays small and nearly constant (−0.02 to −0.02) across the three lowest, pre-stall angles — exactly the defining property of the aerodynamic center — then becomes markedly more negative (nose-down) at α=15° (−0.14) and 20° (−0.17). This nose-down pitching-moment break at stall is a well-documented real effect for cambered airfoils (the rear loading collapses as separation moves forward), not a computational artifact.

### 4.3 Comparison with NACA Report 610

The original NACA Report 610 tabulated data for the 43012A was **not available** in the materials provided, so no specific numbers from it are quoted here — stating that plainly is preferable to fabricating a comparison. Qualitatively, the measured C_Lmax ≈ 1.32 near α ≈ 10°–12°, a small and nearly α-independent C_m,ac pre-stall, and a mildly negative zero-lift angle (C_l=0 falls between α=−5° and 0°, consistent with positive camber) are all in line with typical published behavior for cambered NACA 4-digit-series sections at comparable Reynolds number. Confirming this against the actual Report 610 tables is recommended before treating it as validated.

### 4.4 Pressure coefficient distributions and flow separation

![Cp distributions](figures/Cp_distributions.png)

The upper-surface suction peak grows from α=−5° through α=10° (peak C_p ≈ −4.3 at α=10°), then **shrinks and flattens** at α=15° and 20° — the upper surface at α=20° stays nearly flat (C_p ≈ −1 to −0.9) over most of the chord instead of continuing to recover toward the trailing edge, the textbook signature of separated flow. A simple quantitative proxy for this — the standard deviation of upper-surface C_p over the aft half of the chord (x/c > 0.5), which drops sharply once the curve goes flat — tracks the visual read exactly:

| α (deg) | −5 | 0 | 5 | 10 | 15 | 20 |
|---|---|---|---|---|---|---|
| std(C_p, x/c>0.5) | 0.046 | 0.106 | 0.164 | **0.186** | 0.078 | 0.034 |

The proxy peaks at α=10° (fully attached, strongest pressure recovery) and collapses at 15° and especially 20° — **separation is identified as significant by α=15° and fully established by α=20°**, consistent with §4.1's lift rollover and with needing two rake positions to capture the α=20° wake (§4.6).

### 4.5 Wake-survey drag vs. surface-pressure drag

The wake survey gives the **total profile drag** (skin friction + pressure/form drag); the surface-pressure integration gives **form (pressure) drag only**, since no skin-friction data is available from pressure taps alone. The wake-survey C_d exceeds the pressure-only C_d at every single angle tested, exactly as theory requires:

| α (deg) | −5 | 0 | 5 | 10 | 15 | 20 |
|---|---|---|---|---|---|---|
| C_d, wake survey | 0.195 | 0.104 | 0.121 | 0.129 | 0.211 | 0.818 |
| C_d, surface pressure | 0.034 | 0.016 | 0.019 | 0.024 | 0.188 | 0.304 |
| ratio (wake / pressure) | 5.7× | 6.6× | 6.5× | 5.4× | 1.12× | 2.7× |

Pre-stall (α ≤ 10°), skin friction dominates the total profile drag — pressure drag is only 15–20% of it. At incipient stall (α=15°) the two nearly converge (1.12×), because separation makes *pressure* (form) drag rise sharply as a fraction of the total. At deep stall (α=20°) the gap reopens sharply (2.7×): the wake-survey method captures the full, now-enormous momentum deficit of a massively separated wake, while the surface-pressure integration — built from only 32 discrete taps — likely under-resolves how extreme the real separated pressure field has become.

**One pre-stall value worth flagging rather than quietly accepting:** C_d (wake) at α=−5° (0.195) is higher than at 0°, 5°, or even 10° — breaking the otherwise-smooth pre-stall trend. Since this positively-cambered airfoil's zero-lift angle sits between −5° and 0° (C_l crosses zero in that range, §4.1), α=−5° is operating furthest from this airfoil's efficient range of any pre-stall point tested, on the "wrong side" of camber-favorable loading — a higher friction/pressure-gradient penalty there is plausible, but it is reported here as an observation to corroborate (e.g. with a finer α sweep below 0°), not as a settled explanation.

### 4.6 Wake velocity-ratio profiles

![Wake profiles](figures/wake_profiles.png)

For α=−5° through 15°, the wake is a normal, narrow turbulent-wake deficit (velocity ratio dipping to ≈0.71–0.85 within about ±4 inches of the rake center). At **α=20°, the wake is dramatically different**: the velocity ratio is clamped to 0 (plotted, not hidden) over a roughly 7-inch-wide span, because the time-averaged dynamic pressure measured there is actually **negative** relative to the freestream static reference — a direct signature of a large, time-averaged reversed-flow region in the deeply separated wake. This is reported as an observation, not smoothed over.

### 4.7 Reynolds number

Using the measured freestream q1, the barometric pressure, and each condition's own test-section temperature (ideal gas law + Sutherland's viscosity law, the same method used in Lab 5), **Re_c ≈ 821,000–837,000** across the six conditions, drifting down by about 2% over the session as the tunnel/test-section air warmed from 106 °F to 115 °F (see Discussion). The corresponding freestream velocity, V ≈ 156–157 ft/s ≈ 107 mph, falls comfortably within the tunnel's quoted 0–180 mph range — a good independent consistency check on the unit conversions, the same type of check used in Lab 5.

## 5. Discussion

**Stall mechanism.** Three independent pieces of evidence — the C_l-vs-α rollover past 10° (§4.1), the collapsing aft-upper-surface C_p variation (§4.4), and the wake needing two rake positions and showing reversed mean flow at α=20° (§4.6) — all triangulate on the same conclusion: this airfoil stalls between α=10° and 15°, with α=20° deep into a fully separated regime. No single one of these is assumed; each comes from an independently measured channel.

**Session heating.** The test-section temperature rose steadily and monotonically from 106.3 °F (α=−5°, first run) to 115.0 °F (α=20° second rake position, last run) while the barometric pressure reading was taken only once (29.41 in Hg, reused for every condition per the one-time "read the barometer" procedure step). This is consistent with ordinary tunnel/motor heating over a test session, not a data error, and was accounted for by using each condition's own measured temperature (not a single global value) in the Reynolds number calculation.

**Wind-off validity check.** A separate q=0 (wind-off) sheet exists in the data; every channel reads ≈0 (max |0.0005| psi) with no flow present, confirming the pressure-transducer chain has negligible zero-offset drift and needs no zero-correction tare (unlike the force-balance tare needed in Lab 5).

## 6. Conclusion

The surface-pressure and wake-survey methods tell a single, internally consistent story: the NACA 43012A climbs a normal lift curve to C_Lmax ≈ 1.32 near α=10°, then stalls, with the pressure distribution, wake width, and even wake flow direction all independently confirming the stall onset and its severity by α=20°. The wake-survey drag exceeds the pressure-only drag at every angle, as theory requires, with their ratio itself telling a physically meaningful story about how skin friction vs. form drag trade off through stall. Two independently written data-reduction pipelines (MATLAB and Python), reading the same raw Scanivalve file, agree to 6 significant figures on every reported quantity — including a real bug (a row/column vector-orientation mismatch in the α=20° rake-stitch search) that the cross-check itself exposed and that was fixed before this report was finalized. The main open item is a direct numerical comparison against the actual NACA Report 610 tables, which were not available in the materials provided.

---

## References

1. Anderson, J. D., Jr. (2017). *Fundamentals of aerodynamics* (6th ed.). McGraw-Hill.
2. Jacobs, E. N., Pinkerton, R. M., & Greenberg, H. (1937). *Tests of related forward-camber airfoils in the variable-density wind tunnel.* NACA Report 610.
3. Katz, J., & Plotkin, A. (1991). *Low-speed aerodynamics: From wing theory to panel methods.* McGraw-Hill.
4. Kuethe, A. M., & Chow, C.-Y. (1986). *Foundations of aerodynamics: Bases of aerodynamic design* (4th ed.). John Wiley & Sons.
5. Rae, W. H., Jr., & Pope, A. (1984). *Low-speed wind tunnel testing* (2nd ed.). John Wiley & Sons.
6. Schlichting, H. (1979). *Boundary layer theory* (7th ed.). McGraw-Hill Book Company.
7. Liu, X. (2001). *A study of wake development and structure in constant pressure gradients* [Ph.D. dissertation]. University of Notre Dame.
