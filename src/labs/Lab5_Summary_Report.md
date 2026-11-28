# AE 303 — Lab 5 Summary Report
## Full Model Airplane Aerodynamic Force and Moment Measurements

**Model:** DC-6B wind-tunnel scale model
**Facility:** San Diego State University low-speed subsonic wind tunnel
**Balance:** 6-component strain-gauge external force balance

---

## 1. Objective

1. Measure the major aerodynamic characteristics (lift, drag, pitching moment, yawing moment) of a full airplane model using a wind-tunnel force balance.
2. Use those measurements to evaluate the airplane's performance (lift curve, drag polar, L/D) and its static stability (longitudinal and directional), with and without the horizontal/vertical tail installed, and compare the results to the theory from AE 301.

## 2. Equipment and Test Conditions

| Quantity | Symbol | Value |
|---|---|---|
| Reference area | S | 93.81 in² |
| Reference chord | c̄ | 3.466 in |
| Reference span | b | 27.066 in |
| Aspect ratio | AR = b²/S | 7.809 |
| Test dynamic pressure | q | 7 in H₂O = 0.2529 psi |
| Balance limits | Lift / Drag / Side | 150 / 50 / 100 lb |
| Balance limits | Pitch / Roll / Yaw | 1000 / 1000 / 1000 lb-in |

The balance has negligible cross-axis interaction (<1%) for combined loads up to ~75% of its rated limit, so each channel (Fx, Fy, Fz, Mx, My, Mz) can be treated as an independent measurement.

**Sign conventions** (from the data sheet):

| Channel | Meaning | Positive direction |
|---|---|---|
| Fx | Drag | Downstream |
| Fy | Side force | Out the right wing |
| Fz | Lift | Up |
| Mx | Rolling moment | Banks the plane right |
| My | Pitching moment | Pitches the nose up |
| Mz | Yawing moment | Turns the nose toward the left wing |

## 3. Test Matrix

Five runs were recorded, exactly as specified in the lab procedure:

| Run | Model | Tail | Wind | α sweep (deg) | β sweep (deg) |
|---|---|---|---|---|---|
| 1 | On | On | **Off** | −6,−4,−2,0,2,4,6,8,10,15 | 0,5,10 (@ α=0) |
| 2 | On | On | **On** | same | same |
| 3 | On | **Off** | On | same | same |
| 4 | **Off** | Off | On | 0 only | 0,5,10 |
| 5 | **Off** | Off | Off | 0 only | 0,5,10 |

Run 1 provides the **weight tare** (used for both tail-on and tail-off reduction, since no tail-off/wind-off run was taken — removing the tail changes the model's weight negligibly). Runs 4 and 5 provide the **support-strut aerodynamic tare**, measured only at α = 0 (β swept); per the data sheet's note, the rear strut's length change with α is negligible, so the β = 0 strut tare is reused for every α in the sweep.

## 4. Data Reduction Method

For each force/moment channel F (Fx, Fy, Fz, Mx, My, Mz), the aerodynamic load due to the airplane alone is

```
F = [F(model on, wind on) − F(model on, wind off)] − [F(model off, wind on) − F(model off, wind off)]
```

The first bracket removes the dead weight of the model/strut (which is sensed by the balance even with no wind, and changes with α/β as the model tips). The second bracket is the aerodynamic load picked up by the bare support strut; subtracting it leaves only the load on the airplane itself. A full derivation is given in **Appendix A**.

This was applied twice — once using Run 2 (tail on) and once using Run 3 (tail off) — against the same Run 1 weight tare and Run 4/5 strut tare. The resulting coefficients are:

```
C_L = Fz / (qS)         C_D = Fx / (qS)
C_M = My / (qS c̄)       C_N = Mz / (qSb)
```

All data reduction and plotting was performed by `lab5_analysis.m` (included alongside this report), which reads `Lab_5_Data_Sheet.xlsx` directly — no numbers were hand-copied. **A data anomaly was noted** in Run 3 at α = 2°: the recorded Fy value is identical to Fx (3.011 lb for both), which is almost certainly a data-entry/copy error in the source sheet rather than a real measurement. This does not affect any of the CL/CD/CM/CN results below (none of which use Fy), but it would corrupt a side-force-vs-alpha study if one were done, and is flagged here for completeness.

## 5. Results

### 5.1 Lift curve, C_L vs α (Requirement 2)

![CL vs alpha](figures/CL_vs_alpha.png)

Both configurations show a classic lift curve: an extended linear range, a rounded peak, and a sharp drop past stall.

- **Lift-curve slope** (fit over the linear range, α = −6° to 6°, tail on): **dC_L/dα = 0.0644 /deg = 3.69 /rad**
- **Zero-lift angle of attack:** **α₀ = −4.68°**
- **C_Lmax = 0.654 at α_stall = 6°** (tail on)

The tail-off curve sits slightly below the tail-on curve pre-stall (the tail is trimmed to add a small amount of positive lift here) and stalls at a noticeably lower C_Lmax (≈0.58 vs 0.65), consistent with the tail's download/trim changing the effective angle at which the wing separates.

### 5.2 Pitching moment, C_M vs α, tail on/off (Requirement 3)

![CM vs alpha](figures/CM_vs_alpha.png)

- **Tail ON:** dC_M/dα = **−0.0321 /deg** → **longitudinally stable**
- **Tail OFF:** dC_M/dα = **+0.00758 /deg** → **longitudinally unstable**

This is the textbook result: the horizontal tail supplies essentially all of the restoring pitching moment. With the tail removed, the wing+fuselage alone has a positive (destabilizing) CM slope, exactly as predicted by basic longitudinal static stability theory (the wing/fuselage aerodynamic center typically sits ahead of the CG; the tail moves the stick-fixed neutral point aft of the CG).

### 5.3 Yawing moment, C_N vs β, tail on/off (Requirement 4)

![CN vs beta](figures/CN_vs_beta.png)

- **Tail ON:** dC_N/dβ = **+0.00226 /deg** → **directionally unstable** by the stated criterion (CN must *decrease* with β to be stable, directly analogous to the pitch criterion)
- **Tail OFF:** dC_N/dβ = **−0.00080 /deg** → **directionally stable**

This result is **counter-intuitive** — normally the vertical tail/fin is the dominant source of weathercock stability, so removing it should hurt directional stability, not help it. We discuss this explicitly in Section 6.

### 5.4 Drag, C_D vs α and the drag polar (Requirement 5)

![CD vs alpha](figures/CD_vs_alpha.png)
![Drag polar](figures/drag_polar.png)

C_D rises slowly pre-stall and then sharply after stall as the flow separates. The drag polar (C_L vs C_D) was fit only over the **pre-stall, attached-flow points** (α ≤ 6°, 0.2 ≤ C_L ≤ 0.8 as specified in the lab manual):

```
C_D = C_D,0 + K C_L²,   C_D,0 = 0.0313,   K = 0.0473
```

(Points at α = 8°, 10°, 15° were excluded even though a couple of their C_L values numerically fall inside [0.2, 0.8], because those points are already past stall — their drag is dominated by flow separation, not induced drag, and including them visibly distorts the fit.)

### 5.5 Oswald efficiency factor (Requirement 6)

From the fitted K: **K = 1/(πe·AR) → e_fit = 0.861**
Raymer's empirical formula for a straight-wing aircraft: **e_Raymer = 1.78(1 − 0.045·AR^0.68) − 0.64 = 0.816**

The two values agree to within 5.5%, which is good agreement given the small number of data points available for the fit (4 points) and the measurement wobble in the data.

### 5.6 Maximum lift-to-drag ratio (Requirement 7)

- **From the raw data:** (L/D)max = **12.48** at α = 4° (C_L = 0.572) — essentially tied with α = 6° (L/D = 12.45)
- **From the fitted drag polar** (analytic optimum at C_L* = √(C_D,0/K) = 0.814): (L/D)max = **12.99**

The fitted-polar optimum C_L* = 0.814 is *larger* than the measured C_Lmax = 0.654 — i.e., the airplane stalls before it can ever fly at its theoretical best-L/D condition. The practical, "as-tested" answer (≈12.5, around α = 4–6°) is therefore the more meaningful number for this airplane.

### 5.7 Zero-lift angle of attack and lift slope (Requirement 8)

Already reported in 5.1: **α₀ = −4.68°, dC_L/dα = 3.69 /rad**. This is noticeably below thin-airfoil theory's 2π ≈ 6.28/rad, even after correcting for finite-AR downwash (which would predict ≈5.0/rad for AR = 7.8). The difference is typical for a full-airplane configuration, where fuselage interference, the nacelles, the tail's own lift contribution, and the model's relatively low test Reynolds number (see 5.9) all reduce the effective lift-curve slope relative to an isolated 2-D airfoil.

### 5.8 C_Lmax and stalling angle of attack (Requirement 9)

Already reported in 5.1: **C_Lmax = 0.654 at α_stall = 6°** (tail on). The drop past stall is abrupt (C_L falls from 0.654 to 0.638 to 0.552 across α = 6°→8°→10°), consistent with a fairly sharp (not gentle) stall for this configuration.

### 5.9 Longitudinal and directional stability (Requirements 10–11)

Covered in 5.2 and 5.3 above:

| | dC_M/dα (/deg) | Longitudinal | dC_N/dβ (/deg) | Directional |
|---|---|---|---|---|
| Tail ON | −0.0321 | **Stable** | +0.00226 | Unstable |
| Tail OFF | +0.00758 | Unstable | −0.00080 | **Stable** |

## 6. Discussion

**Longitudinal stability** behaves exactly as theory predicts: the tail is what makes this airplane pitch-stable. Without it, dC_M/dα flips sign and the configuration is unstable — a wing-alone (or wing+fuselage) configuration is essentially never stable on its own because its aerodynamic center sits ahead of the center of gravity.

**Directional stability**, however, came out backwards from the usual expectation, and this is worth discussing rather than glossing over, per the lab manual's request to flag anything significant. Three points are relevant:

1. **The effect is real, not just noise.** The README notes the balance has roughly ±1.5 lb-in of "wobble" on the moment channels. The tared yawing moments at β = 5° and 10° are 7.2–14.7 lb-in (tail on) and 3.3–6.4 lb-in (tail off) — several times larger than the quoted wobble — and both curves are smooth and monotonic across all three β points, not scattered. So this isn't simply measurement noise.
2. **Only three β points were tested, all at α = 0.** A 3-point straight-line fit cannot reveal non-linearity, and the behavior at other angles of attack (where the tail could be partially blanketed by wing/fuselage wake) was never tested. Directional stability derivatives are also usually the smallest, hardest-to-measure quantities on this kind of balance (the C_N values here are two orders of magnitude smaller than C_L), so they are the most sensitive to any small asymmetry or residual tare error.
3. **A plausible physical mechanism:** if "tail off" on this model means removing a *combined* tail unit (horizontal stabilizer + vertical fin as one piece, common on scale models), then the fuselage/wing combination alone can sometimes be weakly directionally stabilizing (particularly if there is wing sweep, dihedral-coupling, or a favorable fuselage planform), while *adding* the tail assembly could, at this particular sideslip range, introduce destabilizing sidewash/interference between the horizontal stabilizer and the vertical fin (the horizontal tail can locally reduce the effective sweep/area the fin sees at sideslip). Confirming this would require isolating the vertical fin's own contribution, which this test matrix did not do (only "tail on" vs. "fully off" were tested, not "vertical fin only").

The honest conclusion is: **by this test and the lab's stated stability criterion, the tail-on configuration is directionally unstable about α = 0° and tail-off is stable — an unexpected but data-supported result that should be corroborated with additional β points and, ideally, a vertical-fin-only configuration before being treated as a general design conclusion.**

**Oswald efficiency and L/D:** the close agreement (0.861 fit vs. 0.816 Raymer) is reassuring evidence that the tare correction and coefficient reduction were done correctly — if the tare had been applied incorrectly, C_D,0 would likely be biased and e would come out unphysical (e > 1 or strongly negative), which it did not.

**Reynolds number:** Using the air temperature actually recorded during the Run 2 (tail-on, wind-on) sweep (mean 96.9°F = 556.6 R) and the ambient pressure logged for that run (30.06 in Hg), the ideal-gas density is ρ ≈ 0.00223 slug/ft³. Converting the 7-in-H₂O dynamic pressure gives a free-stream velocity of **V ≈ 181 ft/s ≈ 123 mph** — sensibly within the tunnel's quoted 0–180 mph range, which is a good consistency check on the unit conversions. Using Sutherland's law for the viscosity of air at this temperature (μ ≈ 3.95×10⁻⁷ lbf·s/ft²) gives a **chord Reynolds number of Re_c ≈ 2.95 × 10⁵**. This is a fairly low Reynolds number (well below the ~10⁶ range where most full-scale airfoil data is taken), which is consistent with the lower-than-theoretical lift-curve slope and C_Lmax discussed in Sections 5.7–5.8: laminar separation and transition effects are more significant at this Re.

## 7. Conclusion

The tared, non-dimensionalized balance data reproduce the standard aerodynamic and stability trends expected of a full airplane model: a well-behaved lift curve with a stall near α = 6°, a drag polar consistent with an Oswald efficiency near 0.86 (close to Raymer's 0.82 estimate for this aspect ratio), a best L/D near 12.5, and a horizontal tail that is unambiguously responsible for this airplane's longitudinal pitch stability. The one surprising result — a sign reversal in the directional stability derivative between tail-on and tail-off — does not fit the usual intuition that a tail improves yaw stability, and is flagged for further investigation rather than quietly reported as settled.

---

## Appendix A — Proof of the Tare Equation

**Claim:**
```
F = [F(model on, wind on) − F(model on, wind off)] − [F(model off, wind on) − F(model off, wind off)]
```
equals the true aerodynamic force (or moment) acting on the airplane model alone.

**Proof.** Whatever the balance reads is the sum of two physically distinct contributions along any one channel: (1) the aerodynamic load produced by air flowing over whatever hardware is attached to the balance, and (2) the component of the installed hardware's **weight** that projects onto that balance axis at the current (α, β) orientation. The weight term depends only on which hardware is attached and on (α, β) — **not** on whether the tunnel fan is running — because gravity does not care about airflow.

Let A_m(α,β) be the aerodynamic load on the model+strut assembly, A_s(α,β) the aerodynamic load on the bare strut alone, and W_m(α,β), W_s(α,β) the corresponding weight components. Then:

- Model on, wind on:  F(model on, wind on) = A_m(α,β) + W_m(α,β)
- Model on, wind off: F(model on, wind off) = 0 + W_m(α,β)   (no airflow ⇒ no aerodynamic load)

Subtracting removes the weight term exactly, since it is identical in both lines:
```
F(model on, wind on) − F(model on, wind off) = A_m(α,β)
```
This isolates the aerodynamic load on the **model + strut together** — it still includes the strut's own aerodynamic contribution, which is not part of the airplane.

Likewise, with the model removed:

- Model off, wind on:  F(model off, wind on) = A_s(α,β) + W_s(α,β)
- Model off, wind off: F(model off, wind off) = 0 + W_s(α,β)

```
F(model off, wind on) − F(model off, wind off) = A_s(α,β)
```
which isolates the aerodynamic load on the **bare strut alone**.

Subtracting the second result from the first,
```
[F(model on,wind on) − F(model on,wind off)] − [F(model off,wind on) − F(model off,wind off)]
   = A_m(α,β) − A_s(α,β)
```
Since A_m(α,β) is the aerodynamic load on "model + strut" and A_s(α,β) is the aerodynamic load on "strut alone" — under the standard wind-tunnel tare assumption that the strut's local aerodynamic environment (and hence its own load) is unchanged by the presence of the model sitting on it — the difference A_m − A_s is exactly the aerodynamic load attributable to the **airplane model by itself**, with the strut's contribution canceled. This is the quantity F defined in the lab's theory section. ∎

---

## References

1. Anderson, J. D., Jr. (2017). *Fundamentals of Aerodynamics* (6th ed.). McGraw-Hill.
2. Jacobs, E. N., Pinkerton, R. M., & Greenberg, H. (1937). *Tests of related forward-camber airfoils in the variable-density wind tunnel.* NACA Report 610.
3. Katz, J., & Plotkin, A. (1991). *Low-speed aerodynamics: From wing theory to panel methods.* McGraw-Hill.
4. Kuethe, A. M., & Chow, C.-Y. (1986). *Foundations of aerodynamics: Bases of aerodynamic design* (4th ed.). John Wiley & Sons.
5. Rae, W. H., Jr., & Pope, A. (1984). *Low-speed wind tunnel testing* (2nd ed.). John Wiley & Sons.
6. Schlichting, H. (1979). *Boundary layer theory* (7th ed.). McGraw-Hill.
7. Raymer, D. P. *Aircraft Design: A Conceptual Approach* — empirical Oswald efficiency factor formula for straight-wing aircraft.
