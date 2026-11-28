# Study Guide: AE 303 Lab 2 — Test Section Flow Uniformity

This guide is meant to be read alongside `lab2_analysis.m` and `Lab2_Summary_Report.md`. It explains the physics, the data, and the code in plain language.

---

## Part 1 — The Big Picture

### Why would a wind tunnel's flow NOT be uniform?

It's tempting to assume a wind tunnel just produces one clean, identical velocity everywhere in its test section — but real tunnels fall short of that ideal. The air has to turn corners, pass through a fan, settle through screens and a contraction, and develop boundary layers along every wall it touches on the way to the test section. Any imperfection in that journey (uneven screens, a slightly asymmetric fan, insufficient flow-straightening) can leave the "free stream" with small but real spatial variations in speed. Before trusting any other measurement made in this tunnel, it's worth knowing exactly how uniform (or not) its flow actually is — that's this entire lab's purpose.

### How does a pitot tube measure velocity, and why do you need a SEPARATE static-pressure reading?

A simple pitot (total-pressure) tube facing into the flow reads the *total* pressure, p₀ — the pressure you'd get if you brought the flow to a complete stop at that point. Bernoulli's equation (Eq. 1) says p₀ = pₛ + ½ρV², i.e., total pressure = static pressure + dynamic pressure. A pitot tube by itself can't separate those two pieces — you also need pₛ, the plain static pressure the air would have at that point if it weren't being brought to a stop. That's exactly why tube #7 in this rake is wired differently (it measures static pressure, not total) — subtracting it from every other tube's total-pressure reading isolates the dynamic pressure, q = p₀ − pₛ, at each of the other 34 locations.

### Why is ONE static-pressure tube (#7) good enough for the WHOLE rake?

In principle, every one of the 35 tubes sits at a slightly different point in the test section and could have its own slightly different static pressure. But the manual states an assumption: the *lateral* static-pressure gradient across the measurement plane is negligible, meaning static pressure barely changes as you move around within this plane (it changes mainly along the tunnel's length, not across its cross-section). That assumption is what lets you use just one static reading for the entire rake instead of needing 35 separate static tubes.

---

## Part 2 — Understanding the Data File

Each of the three sheets (one per tunnel setting: 0, 2, 5 in H₂O) is laid out with **time running down the rows** and **port number running across the columns** — the opposite orientation from some of the other labs' data files, so always check this first rather than assuming a layout from a previous lab carries over. Row 1 holds the ambient pressure/temperature and the tunnel's own test-section temperature; row 2 labels which column is which port number (and jumps straight from port 35 to ports 61 and 62, skipping the unused numbers in between — a detail you'd only catch by actually printing that header row, not by assuming consecutive numbering).

**A file referenced by the manual that simply isn't there.** The Report requirements ask you to follow instructions in a file called "Lab2_Data Analysis Suggestion" — but no such file came with the PDFs or the spreadsheet. This is worth noticing explicitly and saying so in a report, rather than either (a) silently skipping that requirement, or (b) inventing content and presenting it as if it came from a real source you don't actually have. Fortunately, the manual's own Theory section is fully self-contained (Eqs. 1–10 give every formula actually needed), so the substance of that requirement is still achievable.

---

## Part 3 — The Physics and Statistics

### Unit Reynolds number

Re/L = ρV/μ (Eq. 3) is a Reynolds number *per unit length* — it hasn't been multiplied by any particular reference length (like a model's chord), because this lab isn't testing a specific model. It's simply a property of the tunnel's flow condition itself (speed, density, viscosity), useful later for picking a model scale that will land in a particular Reynolds-number range during an actual test.

### What a "contour map" is actually showing here

The 34 rake tubes sit at a sparse, irregular set of points (a horizontal row plus two vertical columns, not a filled rectangular grid). To draw a smooth, continuously-shaded map from only those discrete points, the code first *interpolates* a value at every point of a fine regular grid (MATLAB's `scatteredInterpolant`), then contours that interpolated grid. The actual measurement locations are also plotted as dots on top of the color map — a good habit any time you're looking at an interpolated plot, so you can see at a glance where the real data is and where the plot is just a smooth guess filling in the gaps between data points.

### The convergence test, and the trap in checking it naively

"Percentage convergence" (Eq. 9) compares the running average using N+1 samples against the running average using only N samples. Early on (small N), adding just one more sample can still shift the average noticeably; once N is "large enough" that one more sample barely moves the average, the percentage convergence settles down near zero. The lab manual specifically asks for **5 consecutive** sample counts below the threshold, not just the first one that happens to dip below it — and the actual data shows exactly why: both real-flow convergence plots dip below the 0.005% line several times in the first 100 samples before settling there for good. If you stopped at the very first dip, you'd report a convergence point that's too early and not actually reliable yet.

### Why the wind-off (0 in H₂O) case never "converges"

With the tunnel off, there's no real signal — the measured dynamic pressure is just noise scattered around zero. The percentage-convergence formula divides by the running average itself (Eq. 9's denominator), and dividing by a number that's essentially zero makes even tiny absolute changes look like enormous percentage swings. This isn't a bug in the code; it's a real, instructive limitation of using a *percentage* metric to judge convergence of a quantity that has no genuine nonzero value to converge toward.

---

## Part 4 — Walking Through the MATLAB Code

**Section 2 — Read.** All 37 relevant columns (ports 1–35, 61, 62) and all 600 samples are read in a single `readmatrix` call per sheet, using an explicit range (the same "always give both ends of the range" rule used in every other lab in this series) rather than 37 separate small reads.

**Section 3 — Dynamic pressure and density.** Tube #7's time series is subtracted from each of the other 34 tubes' time series *before* time-averaging (matching Eqs. 4–5's order exactly), even though for a plain mean this gives the identical number as time-averaging first and subtracting after — the code follows the manual's own stated order for clarity, not because the arithmetic requires it.

**Section 4 — Convergence test.** `cumsum(x) ./ (1:N)'` is a compact way to compute the *running* mean at every sample count from 1 to 600 in one vectorized line, instead of a slower explicit loop recomputing the mean from scratch at each N.

**Section 5 — Plots.** `scatteredInterpolant` with `'linear'` interpolation and `'none'` extrapolation (so the contour plot doesn't invent data far outside the rake's actual coverage) turns the 34 irregularly-placed tube velocities into a smooth, readable map.

---

## Part 5 — How to Read Each Figure

- **`velocity_contours.png`** — warmer colors (yellow/orange) = faster; cooler (blue) = slower. The diamond shape of the plot is just the convex hull of the rake's own irregular point layout, not a real test-section boundary. Compare the two panels: a similar-shaped low/high pattern at both speeds is evidence of a real, repeatable flow feature, not noise.
- **`convergence_test.png`** — a log-scale y-axis, since percentage convergence drops by orders of magnitude very quickly. The vertical dotted line marks where the "5 consecutive points below threshold" condition is first satisfied — not simply the first point under the red dashed threshold line.

---

## Part 6 — Quick Glossary

| Term | Meaning |
|---|---|
| **Total pressure (p₀)** | The pressure air would have if brought to a complete, lossless stop; what a simple pitot tube measures. |
| **Static pressure (pₛ)** | The "plain" local pressure of air moving at its actual speed, not stopped. |
| **Dynamic pressure (q)** | p₀ − pₛ = ½ρV²; the pressure difference attributable purely to the flow's motion. |
| **Unit Reynolds number (Re/L)** | ρV/μ; a Reynolds number per unit length, not tied to any particular model's reference length. |
| **Spatial averaging** | Averaging a quantity across different physical locations at one instant/condition (as opposed to time-averaging one location's signal over time). |
| **Convergence (of a time average)** | The point beyond which adding more samples no longer meaningfully changes the running average. |
| **Flow uniformity** | How little a flow's velocity varies from point to point within a given cross-section. |
