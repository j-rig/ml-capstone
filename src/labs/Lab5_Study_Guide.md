# Study Guide: AE 303 Lab 5 — Full Model Airplane Force & Moment Measurements

This guide is meant to be read *alongside* `Lab5_Summary_Report.md` and `lab5_analysis.m`. It explains, in plain language, **why** each step exists — not just what the numbers turned out to be. If you can explain every section of this guide in your own words, you understand the lab.

---

## Part 1 — The Big Picture

### What is this experiment actually doing?

You bolt a small model airplane onto a metal strut, stick the strut into a 6-axis force sensor (the "balance"), and blow air past it. The balance spits out 6 numbers: three forces (drag, side force, lift) and three moments (roll, pitch, yaw). From those 6 numbers, measured at many angles, you reconstruct how a *real* airplane at *real* scale would fly: how much lift it makes, how much drag it costs, whether it's naturally stable, where it stalls.

### Why can't you just read the forces straight off the balance?

Two contaminating effects are baked into every reading:

1. **Gravity.** The model has weight. As you tilt it (change angle of attack α, or sideslip angle β), the component of that weight along each balance axis changes — the balance can't tell "the wind pushed me" from "gravity is now pulling more along this axis because I'm tilted." This shows up even with the wind tunnel fan **off**.
2. **The support hardware.** The strut holding the model up is itself sitting in the airflow and makes its own (unwanted) aerodynamic force, added on top of the airplane's.

So before any of the balance numbers mean anything, you must subtract out (1) the weight effect and (2) the strut's own aerodynamic contribution. This subtraction is called a **tare correction**, and it's the first real "data reduction" step in the code. See Part 4 below and Appendix A of the report for exactly how the algebra works.

### Why convert forces into "coefficients" (C_L, C_D, C_M, C_N)?

A raw lift force of "9.9 lb" tells you nothing by itself — it depends on how fast the air was moving, how big the wing is, how dense the air was that day. **Coefficients strip all of that out** so you're left with a number that describes the *shape* of the airplane, independent of test conditions:

```
C_L = Lift / (q·S)     where q = dynamic pressure = ½ρV²,  S = wing reference area
```

Divide by `q·S` and the units of speed, density, and size all cancel. Two different wind tunnels, testing the same airplane shape at different speeds, should get the *same* C_L at the same angle of attack. That's the whole point: coefficients are what let you compare today's data to NACA reports from the 1930s, or to a full-scale flight test.

The same idea applies to moments, except you also divide by a length (chord c̄ for pitching moment, span b for yawing moment) because a moment = force × distance, so you need an extra length in the denominator to fully non-dimensionalize it:

```
C_M = Pitching moment / (q·S·c̄)        C_N = Yawing moment / (q·S·b)
```

---

## Part 2 — Understanding the Data File

Open `Lab_5_Data_Sheet.xlsx` and look at the **README** tab first — it defines the sign conventions (which direction counts as "positive" for each channel) and flags two important caveats the lab wants you to handle:

- You *must* tare-correct the data (raw numbers are not usable as-is).
- The balance has measurement "wobble" of about ±0.2 lb on forces and ±1.5 lb-in on moments — i.e. don't over-interpret a tiny difference between two readings; it might just be noise.

The **"Ensemble Average FORCE DATA"** tab has 5 stacked mini-tables, one per "Run" from the lab's procedure page:

| Run | What's physically attached | What this run is for |
|---|---|---|
| 1 | Model + tail, **fan off** | Measures the model's *weight* signature across every α, β (the "weight tare") |
| 2 | Model + tail, **fan on** | The real tail-ON aerodynamic data, still contaminated by weight + strut load |
| 3 | Model, tail removed, **fan on** | The real tail-OFF aerodynamic data |
| 4 | Just the bare strut, **fan on** | Measures the strut's own *aerodynamic* load (the "strut tare") |
| 5 | Just the bare strut, **fan off** | Measures the strut's own *weight* signature |

Each mini-table has columns `a` (angle of attack α, degrees), `b` (sideslip β, degrees), `T` (test-section air temperature that run), and then `Fx, Fy, Fz, Mx, My, Mz` — the six raw balance channels in pounds (force) or pound-inches (moment). There is also a block of "Root Mean Square Deviation" columns further to the right — these tell you the *scatter* in each channel across the 1000 individual samples that were averaged together to make each row (a measure of how noisy/repeatable that specific point was). The code does not need these for the required calculations, but they are there if you want to add error bars.

One gotcha found while building this analysis: Runs 2 and 3 each have **one extra row at the very top** that is a "wind-off" sanity check (the operator zeroing the balance right before turning the fan on) — not part of the actual sweep. The code explicitly skips this row (`run2_raw(2:end,:)`); if you forget, your very first alpha point gets silently corrupted.

---

## Part 3 — The Aerodynamics Concepts, One at a Time

### Lift curve (C_L vs. α)

Over a range of small angles, lift rises almost perfectly linearly with angle of attack — this is the **lift-curve slope**, dC_L/dα. Two landmark numbers come off this curve:

- **Zero-lift angle of attack, α₀**: where the (extrapolated) straight line crosses C_L = 0. For a cambered wing this is usually a small negative angle (the wing still makes some lift even pointed slightly "nose down" relative to the airflow), which is exactly what we found (−4.68°).
- **C_Lmax and the stall angle**: eventually the flow can no longer stay attached to the top of the wing, lift stops increasing and then drops — that peak point is C_Lmax, and the angle where it happens is the **stalling angle of attack**.

### Drag polar (C_D vs. C_L²) and the Oswald efficiency factor, e

For an un-stalled wing, drag has two pieces:
```
C_D = C_D,0 + K·C_L²
```
`C_D,0` ("zero-lift drag" or "parasite drag") is the drag you'd have even at zero lift — skin friction, pressure drag from the fuselage shape, etc. `K·C_L²` is the extra drag that *comes from making lift* — mostly **induced drag**, the penalty you pay for generating the trailing vortices that come off any finite wing. `K` depends on the aspect ratio (`AR = b²/S`, how long and skinny the wing is) and on the **Oswald efficiency factor, e** — a single number, between 0 and 1, that captures "how close to an ideal (elliptical lift distribution) wing is this one, in practice":
```
K = 1 / (π·e·AR)
```
A perfectly elliptical wing has e = 1 (the theoretical best case); real airplanes with straight, tapered wings typically land around e ≈ 0.7–0.85. We fit `K` from the data, then solved that same formula backwards to get `e`, and checked it against Raymer's empirical formula (a curve-fit to many real airplanes) — the fact that both methods agreed closely (0.861 vs 0.816) is a good sign that the whole reduction pipeline (tare correction → coefficients → fit) was done correctly.

**Important subtlety we had to handle:** the quadratic drag-polar formula above is **only valid while the flow is attached** (pre-stall). Past stall, drag shoots up for a completely different reason (flow separation), and if you blindly fit the formula to *all* your data points — including stalled ones — you get garbage. We specifically restricted the fit to points **before the stall angle**, even though a couple of post-stall points happened to have a C_L value that numerically fell inside the lab's suggested [0.2, 0.8] window. This is a classic "filter by physics, not just by the number" lesson.

### Best lift-to-drag ratio, (L/D)max

L/D is basically "how far can this airplane glide per unit of altitude lost," and it's the standard proxy for aerodynamic efficiency. With calculus, you can show that for the C_D = C_D,0 + K·C_L² model, L/D is maximized at:
```
C_L* = sqrt(C_D,0 / K)         (L/D)max = 1 / (2·sqrt(C_D,0·K))
```
We computed this *and* just looked for the best L/D among the actual measured points — and found the theoretical optimum C_L* (0.814) is **higher than the C_Lmax the wing can actually reach (0.654)** before stalling. In plain English: this particular airplane configuration stalls before it ever gets to fly at its "ideal" efficiency point, so the honest answer for a pilot is the best L/D *actually achievable*, around α = 4–6°.

### Static stability — what "dC_M/dα < 0" really means

Imagine the airplane gets bumped slightly nose-up by a gust. If that makes the pitching moment become *more* nose-down (negative), the airplane naturally rotates back toward where it started — that's a **restoring** moment, and the airplane is statically stable. Mathematically, that means CM must *decrease* as α increases: a negative slope, dC_M/dα < 0. If instead CM increases with α, a nose-up bump creates an even *more* nose-up moment — the disturbance grows instead of dying out, which is instability.

The lab text tells you directional (yaw) stability works by the exact same logic, just swapping "pitching moment vs. angle of attack" for "yawing moment vs. sideslip angle": stable requires dC_N/dβ < 0.

### Why the tail matters so much

A plain wing (or wing + fuselage, no tail) almost always has its aerodynamic center ahead of the center of gravity, which by itself gives a *positive* (destabilizing) dC_M/dα. The horizontal tail sits far behind the CG and, properly sized, shifts the whole airplane's effective aerodynamic center *behind* the CG — flipping the slope negative and making the airplane stable. That's exactly what the data shows (tail on: −0.032/deg, stable; tail off: +0.0076/deg, unstable) — and it's one of the cleanest, most textbook-perfect results in this whole lab.

The directional (yaw) result came out the *opposite* of that simple intuition (tail-off looked "stable," tail-on looked "unstable") — which is flagged and discussed at length in Section 6 of the report. The takeaway for you as a student: **don't force a result to match what you expect from theory.** Report what the tared data actually says, and reason carefully about whether the anomaly is real (check it against the stated measurement noise, check if the trend is monotonic/smooth, think about what physically could cause it) before either explaining it or flagging it as something that needs more testing. We did the latter here.

### Reynolds number — why it's reported at all

Reynolds number, Re = ρVc̄/μ, is the single number that tells you "how similar is this flow, physics-wise, to some other flow" — two airfoils at the same Re behave the same way regardless of their actual size or speed, which is the whole justification for testing small models in wind tunnels instead of building full airplanes. Our test ran at Re_c ≈ 2.95×10⁵ (based on chord), which is low compared to a real airplane in flight (usually 10⁶–10⁷). At low Re, boundary layers are more likely to separate and the lift-curve slope/C_Lmax tend to come out lower than idealized theory predicts — which is consistent with what we measured (lift slope of 3.69/rad vs. theory's ~5/rad for this aspect ratio).

---

## Part 4 — Walking Through the MATLAB Code

Open `lab5_analysis.m` side-by-side with this section. The script is organized into 10 numbered sections; each one maps to a concept above.

**Section 1 (geometry/constants).** Just typing in the numbers from the lab handout (S, c̄, b, q). The one non-obvious move is converting q from "inches of water" (what the manometer reads) into **psi** rather than the more common psf (pounds per square foot). Reason: forces are in pounds and areas in in², so `q [psi] × S [in²]` comes out directly in pounds — no separate foot/inch conversion needed anywhere else in the coefficient formulas. Small unit choices like this save you from unit-conversion bugs later.

**Section 2 (reading the Excel file).** Uses `readmatrix(file, 'Sheet', name, 'Range', 'E5:M16')` — MATLAB's function for pulling a rectangular block of cells out of a spreadsheet as a plain matrix of numbers. **Gotcha we actually hit while building this:** if you give `readmatrix` a *single* cell reference like `'O20'` (no colon), it doesn't read just that one cell — it auto-expands to the entire contiguous block of data around it, silently handing you back a huge matrix instead of one number. The fix is to always write the range as `'O20:O20'`, explicitly pinning both corners even when they're the same cell. This bit us when pulling the ambient pressure value and is worth remembering for your own work.

**Section 2, continued (splitting the data).** Once the raw block is in MATLAB, we use plain row-indexing (`A(1:10,:)`, `A(11:12,:)`) to separate the "angle of attack sweep" rows from the "sideslip sweep" rows, and `[A; B]` (semicolon = "stack vertically") to reassemble the three β points (β=0 is reused from inside the α sweep; β=5,10 come from two extra rows).

**Section 3 (tare correction).** This is where the physics from Part 1 becomes one line of MATLAB per configuration:
```matlab
F_tailON_alpha = (run2_alpha(:, FM) - weight_tare_alpha) - strut_tare_b0;
```
Notice there's no loop over each angle of attack — `run2_alpha(:, FM)` and `weight_tare_alpha` are both 10-row matrices (one row per α), and MATLAB's `-` operator subtracts them **element-by-element, row by row, automatically**. This "do it to the whole array at once" style (called *vectorization*) is the single most important MATLAB habit to build — if you ever find yourself writing a `for` loop to do simple arithmetic on a list of numbers in MATLAB, there's almost always a vectorized one-liner instead.

**Section 4 (coefficients).** Just the formulas from Part 1, again applied to whole columns at once (`CL_ON = Fz_ON / qS;` divides every entry of the `Fz_ON` vector by the scalar `qS` in one shot).

**Section 5 (lift curve fit).** `polyfit(x, y, 1)` is MATLAB's linear-regression function: it fits the straight line `y = p(1)*x + p(2)` that best matches your data points in a least-squares sense (the standard "minimize the sum of squared vertical errors" fit you'd do by hand with calculus — `polyfit` just automates it, and can do higher-degree polynomials too by changing that last argument). We only feed it the pre-stall points (`alpha_deg >= -6 & alpha_deg <= 6` — a *logical mask*: this expression produces a vector of `true`/`false` values, and indexing a vector with that mask, e.g. `CL_ON(lin_mask)`, keeps only the entries where the mask is `true`). `[maxval, idx] = max(vector)` is a handy MATLAB pattern: it returns both the largest value *and* the position where it occurs, letting us grab C_Lmax and its corresponding α in one line.

**Section 6 (drag polar fit).** Fitting `C_D = C_D,0 + K·C_L²` is still a *linear* regression — just not in `C_L`, but in the new variable `x = C_L²`. We build that manually: `A_polar = [ones(size(CL_fit)), CL_fit.^2]` creates a two-column matrix (a column of 1's, and a column of C_L² values), and `A_polar \ CD_fit` (MATLAB's backslash operator — "solve this linear system in the least-squares sense") returns the two best-fit coefficients `[C_D,0; K]`. This is the same core idea as `polyfit`, done "by hand" because `polyfit` expects powers of a single x-variable, not powers of y.

**Sections 7–8 (stability derivatives).** Same `polyfit` pattern as Section 5, just applied to CM vs α and CN vs β. A small helper function at the very bottom of the file, `stability_word(slope)`, just turns the numeric sign into the word "STABLE" or "UNSTABLE" for the printed output — this is an example of a MATLAB **local function**: a small, named chunk of reusable logic defined at the bottom of a script file (only usable from within that same file).

**Section 9 (Reynolds number).** A straight implementation of the ideal gas law (`rho = P/(R·T)`) and Sutherland's viscosity law, both standard formulas from your AE 301 (or thermo/fluids) coursework, just re-expressed in MATLAB syntax. `^` is the power operator (and note `.^` with a dot is used instead whenever the base is a *vector* of values rather than a single number — "do this power operation to every entry separately").

**Section 10 (plots).** `figure` opens a new plot window; `plot(x, y, 'o-b')` draws markers+line in a given color/style (the little string codes like `'o-b'` — circle marker, solid line, blue — are a long-standing MATLAB shorthand, documented under `help plot` if you want the full list); `hold on` / `hold off` let you draw a second curve on top of the first instead of replacing it; and `exportgraphics(gcf, 'file.png')` saves whatever figure is currently active (`gcf` = "get current figure") out to a PNG file on disk, which is how the images in the report folder were produced without you needing to run MATLAB yourself.

---

## Part 5 — How to Read Each Figure

- **CL_vs_alpha.png**: x-axis is angle of attack, y-axis is lift coefficient. Look for: where the line is straight (lift-curve slope region), where it bends over (stall), and how far left it would have to extend to hit C_L = 0 (zero-lift angle).
- **CM_vs_alpha.png**: look at the *sign of the slope*, not the absolute values — negative slope = stable, positive = unstable. This is the plot that most directly answers "does the tail do its job?"
- **CN_vs_beta.png**: same idea, for yaw instead of pitch. Only 3 points per line, so it's really just "does the line tilt down (stable) or up (unstable)?"
- **CD_vs_alpha.png**: should be U-shaped-ish but mostly just rising — minimum drag is near α = 0, where lift (and therefore induced drag) is smallest.
- **drag_polar.png**: x-axis drag, y-axis lift (plotted this way, rather than the more "normal" x=independent/y=dependent convention, because that's the traditional way a drag polar is drawn in aerodynamics — it's meant to visually resemble how far right you have to pay in drag to get a given amount of lift). The smooth black parabola is the fitted model; where the blue data peels away from it (top of the curve) is where stall has kicked in and the simple induced-drag model stops applying.

---

## Part 6 — Quick Glossary

| Term | Plain-language meaning |
|---|---|
| Dynamic pressure, q | The "oomph" of the moving air; q = ½ρV². Bigger q = either faster air or denser air (or both). |
| Tare | A baseline measurement you subtract off to remove something you don't want (weight, strut drag) from your reading. |
| Aspect ratio, AR | How long/skinny the wing is: span² / area. High AR = glider-like wing, low AR = stubby wing. |
| Induced drag | Drag that specifically comes from the wingtip vortices created whenever a finite wing makes lift. |
| Oswald efficiency, e | A 0-to-1 "grade" for how close a real wing's induced drag is to the theoretical best case. |
| Aerodynamic center | The point on a wing/airplane where the pitching moment doesn't change with angle of attack. |
| Weathercock stability | Another name for directional (yaw) stability — like a weathervane, a stable airplane naturally points its nose back into the wind. |
| Reynolds number | A single number describing the "character" of a flow (viscous vs. inertia-dominated); used to judge whether small-scale wind tunnel results will scale up to a real airplane. |
| Vectorization (MATLAB) | Writing one line of math that operates on an entire list/array of numbers at once, instead of a loop that processes one number at a time. |
| Logical mask (MATLAB) | A true/false array used to filter another array down to just the entries you want, e.g. `x(x > 0)` keeps only the positive entries of `x`. |
