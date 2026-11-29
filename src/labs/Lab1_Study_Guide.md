# Study Guide: AE 303 Lab 1 — Manometer Reading and Uncertainty Analysis

This guide is meant to be read alongside `lab1_analysis.m` and `Lab1_Summary_Report.md`. It explains the statistics, the corrections, and the code in plain language.

---

## Part 1 — The Big Picture

### Why is "just read the barometer" itself the whole experiment?

Every other lab in this series measures something aerodynamically interesting — lift, drag, a wake, a jet. This lab measures something that should, in principle, be a single fixed number (the room's atmospheric pressure and temperature at one moment) using the simplest possible instruments. That's the point: with no model, no wind, and no exotic physics in the way, *every* bit of spread you see across readings is purely due to human measurement technique and instrument limitations — the cleanest possible setting to learn what "measurement uncertainty" actually means before applying those same ideas to more complicated experiments later in the course.

### Why does the SAME physical quantity get measured by many different people?

One person's single reading can't tell you anything about how *repeatable* that reading is — you'd have no way to know if it was a lucky, unusually accurate reading or a biased one. Having everyone in a group read the *same* barometer at essentially the same time turns one measurement into a whole small statistical sample: the spread across everyone's readings (the sample standard deviation, S_x) is a direct, empirical measurement of how much human/instrument variability is baked into any one reading.

### Why correct the barometer reading at all?

A mercury barometer's reading literally depends on the local strength of gravity and the mercury's own temperature (both change the physical height of the mercury column for the exact same true atmospheric pressure). Two correctly-used barometers in different cities, or the same barometer on a hot day vs. a cold day, would disagree about atmospheric pressure purely from these physical effects — even with zero human error. The latitude and temperature corrections convert a raw reading into what the barometer *would* have read under standard reference conditions (standard gravity, 0 °C), making it a meaningful, comparable measurement of true atmospheric pressure.

---

## Part 2 — Understanding the Data

**There's no spreadsheet in this lab — just a scanned, handwritten page.** Three groups each filled out a paper data sheet; each row is one student's reading. Transcribing handwriting is itself error-prone, and this dataset had two genuinely ambiguous entries. The fix used here is a nice general technique: the data sheet recorded *two* versions of the same barometer reading (inches and millimeters) for every row. Where the inches column was hard to read, converting the (clearer) millimeter value by dividing by 25.4 gave an independent check on what the inches value had to be — a good habit any time a dataset gives you the same fact twice in different forms.

**Why no student names appear anywhere in this project's outputs.** The raw data file and every generated report/code file deliberately keep only the numeric readings, not who took them — there's no analytical reason to publish classmates' names in a derived statistics report, even when working from your own coursework.

---

## Part 3 — The Statistics and Physics

### Sample mean, sample standard deviation, and standard deviation of the means

For a set of N readings x₁...x_N:
- **Sample mean**, x̄ = (1/N)Σxᵢ — your best single estimate of the true value.
- **Sample standard deviation**, S_x — how spread out the *individual* readings are around that mean. This describes the instrument/human-reading variability of *one* reading.
- **Standard deviation of the means**, S_x̄ = S_x/√N — how uncertain the *average* of all N readings is. This shrinks as N grows, which is exactly why averaging more readings gives you a better estimate of the true value than trusting just one reading.

### One-time-sample uncertainty vs. ensemble-average uncertainty

If you were handed just ONE student's single reading with no context, the most honest uncertainty you could quote on it is based on S_x (how much any individual reading in this group tends to vary) — that's Table 1. But if you're reporting the *group's average* reading, the relevant uncertainty is based on S_x̄ (how much the average itself would wobble if you repeated the whole group's measurement session) — that's Table 2, and it's always tighter (by a factor of √N) because averaging genuinely cancels out some of the random human-reading noise.

### Student's t and why it (not a fixed number like 1.96) is used here

For a *large* number of samples, a 95% confidence interval uses the familiar z-value of 1.96. For a *small* sample (here, only 9–11 readings), the sample standard deviation S_x is itself a somewhat noisy estimate of the true spread — Student's t-distribution accounts for that extra uncertainty by using a slightly wider multiplier than 1.96 (here, t ≈ 2.23–2.31), which shrinks toward 1.96 as the sample size grows. Using t instead of a fixed z is the correct, standard practice specifically *because* these ensembles are small.

### Error propagation: going from pressure+temperature uncertainty to density uncertainty

Density isn't measured directly — it's *calculated* from pressure and temperature via the ideal gas law, ρ = P/(RT). If P and T each have their own uncertainty, that uncertainty flows through the formula into ρ's own uncertainty. The standard way to combine two independent sources of uncertainty is the "root-sum-square" of each one's effect: δρ = √[(∂ρ/∂P · δP)² + (∂ρ/∂T · δT)²] — in words, "how much would ρ change for a small nudge in P alone, squared, plus how much would ρ change for a small nudge in T alone, squared, then take the square root of that sum." This is exactly the kind of calculation you'll reuse any time a reported result is computed from several measured quantities, not measured directly itself.

### Resolution and significant digits

A barometer with 0.01-in-Hg resolution simply *cannot* distinguish between, say, 29.420 and 29.423 in Hg — reporting pressure to three decimal places would be claiming false precision. The same logic applies to a *derived* quantity like density: propagate the instruments' resolution limits through the same ρ = P/(RT) formula (the same error-propagation math as above, just using "resolution" instead of "statistical uncertainty" as the small delta), and the result tells you how many digits of ρ are actually meaningful to report.

---

## Part 4 — Walking Through the MATLAB Code

**Section 1 — Correction tables.** Only small, bracketing subsets of the two published correction charts were transcribed (not the entire tables) — just enough to comfortably cover this dataset's actual range of readings, temperatures, and the one fixed latitude needed. Since the latitude is the *same* for every single reading (it's a property of San Diego, not of any individual measurement), the gravity table is collapsed to a simple 1-D curve (correction vs. reading) once, up front, rather than re-doing a full 2-D interpolation for every data point — a small simplification that's worth noticing: look for the parts of a calculation that don't actually change across your dataset, and do them once.

**Section 3 — Error propagation.** Notice the uncertainty calculation is done *twice* with the exact same formula — once using S_x (→ Table 1) and once using S_x̄ (→ Table 2) — rather than as two separately-derived calculations. Recognizing when two "different" requirements are really the same formula applied to two different inputs keeps code (and understanding) simpler.

**Section 4 — Convergence test.** This is a convergence test over *ensemble size* (how many students' readings are included), not over *time*, unlike the convergence tests in some of the other labs in this series — the same underlying idea (does a running statistic stabilize as you include more data?) applied to a different kind of "more data."

---

## Part 5 — How to Read Each Figure

- **`convergence_comparison.png`** — three panels (running mean, running S_x, running S_x̄), one line per group. Watch especially the middle panel: Group 2's line sitting consistently far below Groups 1 and 3 is the clearest visual evidence that Group 2's students read the barometer more consistently with each other.
- **`group_comparison.png`** — three error bars, one per group. Overlapping error bars across all three groups is the "everything's consistent" result; a dramatically shorter error bar (Group 2) just means that group's spread (S_x) was smaller, not that its mean value is somehow more "correct."

---

## Part 6 — Quick Glossary

| Term | Meaning |
|---|---|
| **Ensemble** | A set of independent readings of the same quantity, taken by a group, used to characterize the quantity's measurement uncertainty. |
| **Sample mean (x̄)** | The average of a set of readings. |
| **Sample standard deviation (S_x)** | How spread out individual readings are around the mean. |
| **Standard deviation of the means (S_x̄)** | S_x/√N; how uncertain the mean itself is. |
| **One-time-sample uncertainty** | The uncertainty you'd quote on a single reading, based on S_x. |
| **Ensemble-average uncertainty** | The (tighter) uncertainty on the average of all N readings, based on S_x̄. |
| **Student's t** | A confidence-interval multiplier that is wider than the normal-distribution value for small sample sizes, correctly accounting for the extra uncertainty in a small sample's own standard deviation. |
| **Error propagation** | Combining the uncertainties of several measured inputs into the uncertainty of a quantity calculated from them. |
| **Resolution** | The smallest change an instrument can actually detect/display; limits how many significant digits a result can honestly be reported to. |
