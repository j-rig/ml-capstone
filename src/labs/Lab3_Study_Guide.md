# Study Guide: AE 303 Lab 3 — Turbulence Sphere

This guide is meant to be read alongside `lab3_analysis.m` and `Lab3_Summary_Report.md`. It explains the physics, the data, and the code in plain language.

---

## Part 1 — The Big Picture

### Why does a wind tunnel's own turbulence matter?

A scale-model wind-tunnel test is only useful if it's *dynamically similar* to the real, full-size flow — meaning (among other things) the Reynolds number has to match. But two tunnels run at the *same* Reynolds number can still give different results, because the tunnel's own background turbulence level changes how early the boundary layer on the test article transitions from laminar to turbulent. A "dirtier" (more turbulent) tunnel effectively behaves like a *higher* Reynolds number than its dial actually reads. The turbulence sphere test exists to measure exactly how much higher — a single calibration number (the Turbulence Factor) that lets you correct any Reynolds number this tunnel reports into the "effective" Reynolds number an equivalent turbulence-free (free-air) test would need to show the same behavior.

### Why a sphere, specifically?

A smooth sphere has an extremely well-documented, sharp, repeatable "drag crisis": as Reynolds number increases, there's a specific point where the boundary layer transitions to turbulent *before* separating, which lets it hug the sphere's surface longer, shrinks the wake, and causes the drag coefficient to suddenly drop. This transition happens at a very well-known, almost universal Reynolds number in smooth free air (3.85×10⁵). If *your* tunnel makes a sphere transition at a measurably *lower* Reynolds number than that, the difference tells you directly how much extra "effective turbulence" your tunnel is adding — without needing an expensive hotwire or PIV system at all.

### Why does ΔP/q matter instead of just measuring drag directly?

This rig doesn't have a force balance reading the sphere's drag directly — it only has pressure taps. But there's a known, fixed relationship for a sphere: the drag crisis (C_D dropping to 0.3) corresponds to a specific, measurable normalized pressure difference, ΔP/q = 1.220, between the sphere's front (stagnation) and back (aft) pressure. So instead of measuring force, you track how ΔP/q changes with Reynolds number and find where it crosses 1.220 — an indirect but far simpler measurement of the exact same physical event.

---

## Part 2 — Understanding the Data File

Each of the three sphere sheets (`'4 in Sphere'`, `'4.987 in Sphere'`, `'6 in Sphere'`) has the same layout: a tiny header (ambient temperature and pressure, read once), then 15 "q-settings" (test points), each occupying exactly 4 rows — one per pressure port (1=static, 2=total, 3=aft, 4=stagnation) — with 800 raw time-samples laid out across that row's columns. The `README` sheet (read this first, every time you touch this dataset) is what actually tells you what each port means, how many samples were taken, and at what rate.

**A conflict worth knowing about:** the PDF procedure (steps 6–7) and the data file's own README disagree about which port is the stagnation tap and which is the aft tap. This script trusts the README, but *checked* that choice against the actual numbers first (a positive, physically sensible ΔP/q value only comes out one way) rather than simply picking whichever document seemed more official. When two sources disagree about something that will flip a sign, always find a number that can only make sense one way, and let that decide it — don't guess.

**The q-setting #1 row is a trap if you're not careful.** It's the nominal "q=0" wind-off point — there's no real flow, so the *measured* dynamic pressure there is just noise around zero (and can even come out slightly negative). Computing ΔP/q for that point means dividing by almost nothing, which produces wild, meaningless numbers (an earlier version of this analysis plotted exactly that mistake — ±20 spikes sitting at Re=0). The fix is simple once you see it: treat that point as what it actually is, a calibration/validity check, and leave it out of the real drag-crisis curve entirely.

---

## Part 3 — The Physics

### The drag crisis

A sphere's drag coefficient doesn't fall smoothly as Reynolds number increases — it stays roughly constant (C_D ≈ 0.4–0.5) for a wide range, then drops sharply (to C_D ≈ 0.1–0.2) over a fairly narrow Reynolds-number band, before leveling off again. That sharp drop is the "drag crisis," caused by the boundary layer transitioning to turbulent *before* it separates, which delays separation and shrinks the low-pressure wake responsible for most of a sphere's drag. C_D = 0.3 is a convenient point roughly in the middle of that transition, chosen because it corresponds to a single clean, well-documented ΔP/q value (1.220).

### Turbulence Factor (TF) and effective Reynolds number

TF = (free-air critical Re) / (measured tunnel critical Re). If your tunnel's background turbulence makes the sphere transition "early" (at a lower Re than it would in smooth free air), the tunnel's critical Re is smaller than 385,000, which makes TF *greater* than 1 — exactly what was found here (TF = 1.414). Re_effective = TF × Re_test is then a general correction: for ANY future test in this same tunnel, multiplying the tunnel's own reported Reynolds number by TF estimates what Reynolds number an equivalent turbulence-free test would need to produce the same flow behavior.

### Why use three different sphere sizes instead of just one?

Measurement noise and a single sphere's particular imperfections (like the 4.0" sphere's scratches, noted in the README) could bias a single measurement. Three independently-sized, independently-tested spheres, each producing their own critical-Re estimate, and then *averaging* those three estimates, is a simple way to get a more trustworthy single number for the tunnel — the same logic as taking several independent measurements of anything and averaging them rather than trusting just one.

---

## Part 4 — Walking Through the MATLAB Code

**Section 2 — Read and reduce.** For each sphere, each of the 15 q-settings' 4 ports is read with an explicit row/column range (`'E%d:ADX%d'`, columns computed programmatically the same way Lab 4's 4001-column range was) and time-averaged across its 800 raw samples. The wind-off (q-setting #1) point is printed as a validity check and then dropped before any further computation — see Part 2 above for why.

**Section 3 — Critical Reynolds number.** `interp1` finds exactly where each sphere's measured ΔP/q crosses 1.220, using the (sorted) data directly rather than fitting any particular curve shape to it — the data itself, not a model of it, determines the answer.

**Section 4 — TF and turbulence intensity.** The intensity-from-TF lookup uses `pchip` (a smooth, shape-preserving interpolant) through a small set of points read by eye off the manual's Figure 2 chart — worth remembering any time a "textbook chart" is your only source for a relationship: digitizing a handful of points and interpolating is a reasonable approximation, but it is not the same as having the original numeric data, and should be labeled as such.

---

## Part 5 — How to Read Each Figure

- **`Re_vs_dPq.png`** — three curves, each falling from upper-left to lower-right; the black asterisks and dashed horizontal line mark where each curve crosses ΔP/q = 1.220 — that crossing Reynolds number *is* each sphere's critical Re. Curves clustering together near that crossing (rather than being spread far apart) is what makes averaging them into one tunnel estimate reasonable.
- **`Re_effective.png`** — a straight line through the origin with slope TF; it's deliberately simple (Re_effective is just a linear rescaling of Re_test), and the marked check-point confirms that plugging in Re_tunnel itself returns exactly 385,000.

---

## Part 6 — Quick Glossary

| Term | Meaning |
|---|---|
| **Drag crisis** | The sharp drop in a sphere's drag coefficient once its boundary layer transitions to turbulent before separating. |
| **Critical Reynolds number (Re_c)** | The Reynolds number at which the drag crisis occurs; 3.85×10⁵ in smooth free air for a sphere. |
| **ΔP/q** | The sphere's (stagnation − aft) pressure difference, normalized by the dynamic pressure; equals 1.220 exactly at the drag-crisis condition (C_D = 0.3). |
| **Turbulence Factor (TF)** | Free-air critical Re divided by the tunnel's own measured critical Re; TF > 1 means the tunnel has more effective turbulence than free air. |
| **Effective Reynolds number** | TF × (test Reynolds number) — an estimate of the free-air-equivalent Reynolds number for any test run in this tunnel. |
| **Dynamic similarity** | The requirement that a scale-model test match the real flow's Reynolds number (and other relevant dimensionless parameters) to give representative results. |
