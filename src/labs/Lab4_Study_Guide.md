# Study Guide: AE 303 Lab 4 — NACA 43012A Airfoil, Pressure & Wake Survey

This guide is meant to be read alongside `lab4_analysis.m` and `Lab4_Summary_Report.md`. It explains the physics, the data, and the code in plain language.

---

## Part 1 — The Big Picture

### What is this experiment actually measuring?

Two completely different physical measurements, on the same airfoil, at the same angles of attack, meant to be compared against each other:

1. **32 pressure taps on the airfoil's own surface** (16 on top, 16 on the bottom) measure the local static pressure at each point. Integrating that pressure distribution around the airfoil gives you the *forces* the airfoil is experiencing (lift, drag, moment) — but only the part of drag caused by pressure differences (**form/pressure drag**). Pressure taps can't feel the thin, sticky boundary-layer friction at all.
2. **A 20-tube pitot rake planted in the airfoil's wake**, well downstream of the trailing edge, measures how much the flow has *slowed down* passing the airfoil. A slower wake means momentum was taken out of the flow by the airfoil — by both skin friction AND pressure drag combined. This gives the **total (profile) drag**, the quantity a force balance would also report.

Comparing the two tells you how much of the airfoil's drag is "friction" versus "pressure" — you cannot get that split any other way from this equipment.

### Why does the wake rake need to be repositioned and re-angled for every angle of attack?

As the airfoil's angle of attack increases, its wake doesn't just get wider — it gets pushed off to one side (downwash deflects it) and the local flow direction right behind the trailing edge tilts too. If the rake stayed fixed, pointing straight at the tunnel centerline, a big chunk of the wake could miss the rake's limited ±6.75-inch coverage entirely, or the rake's own tubes (which only sense flow along their own axis well) could end up misaligned with the actual local flow direction. So for every angle of attack, the rake is both **translated** (recentered on wherever the wake has moved to) and **rotated** (realigned with the local flow direction) before taking data.

### Why did this experiment need to record the wake TWICE at α=20°?

At α=20° the airfoil is deep into stall. A stalled wake is dramatically wider than a healthy, attached-flow wake (you can see this directly in `wake_profiles.png` — the α=20° curve spans roughly twice the y-range of any other angle). The rake's 20 tubes, spread over only 13.5 inches, couldn't see the *whole* stalled wake from one position, so two overlapping rake positions (2 inches apart) were recorded and then digitally stitched together in software.

---

## Part 2 — Understanding the Data File

`Lab_4_Data_Fall_2026.xlsx` has one sheet per test condition (e.g. `'q=5 AoA=10'`), plus small reference sheets (`locations`, `AOA`, `temperature`) and a wind-off `'q=0 AoA=0'` validity-check sheet. Each condition sheet has:

- A small header block: ambient pressure/temperature (rows 1–2), the angle of attack and test-section temperature for that specific run (row 7).
- A 54-row × 4,000-column data block (rows 9–62): row 9 is a dedicated freestream **Static** reference channel, row 10 a dedicated freestream **Total** reference channel, and rows 11–62 are ports **1 through 52** — ports 1–16 are the lower airfoil surface, 17–32 the upper airfoil surface, and 33–52 the wake rake's 20 tubes. Every channel was scanned 4,000 times (confirmed directly from the sheet's own column headers, which run from "Sample 1" to "Sample 4000" and then stop) — each one of those columns is one time-sample, and the "measurement" for a channel is the time-average across all 4,000.

**A real gotcha found while building this:** the AoA cell (row 7) holds a plain number like `15` for most sheets — but for the two α=20° sheets, it holds the *text* `"20 (1)"` / `"20 (2)"` instead. A numeric reader (MATLAB's `readmatrix`, Python's array cast) can't parse that as a number and silently returns `NaN`. Both scripts instead parse α straight out of the *sheet name*, which is unambiguous for every sheet. This is a good general lesson: when a value comes out as unexpectedly `NaN`, check whether the *source cell* actually contains a number at all before assuming your formula is wrong.

### The wake rake's physical geometry — information that had to be tracked down

Table 1 in the lab manual tells you where the rake's *center* sits and what *angle* it's rotated to, for each test condition — but not the spacing between its own 20 tubes, which you need to turn "tube number" into an actual distance in inches. That spacing was only found in a separate dimensioned engineering drawing (Figure 4), which shows a **symmetric, non-uniform** pattern: wide 2.00-inch and 1.00-inch gaps near each end of the rake (where the two end tubes are deliberately kept outside the wake, to sample pure freestream for comparison), with the middle sixteen tubes packed closely at a uniform 0.50 inches to finely resolve the actual velocity-deficit profile. This was **verified**, not assumed: the gap sequence (2.00, 1.00, fifteen×0.50, 1.00, 2.00) sums to exactly 13.50 inches, matching the drawing's own stated overall tube-to-tube length — if it hadn't matched, that would have been a sign of a misread dimension.

---

## Part 3 — The Aerodynamics Concepts

### Pressure coefficient, C_p

C_p = (P_local − P_freestream) / q_freestream — a dimensionless way of expressing "how different is the local pressure from the undisturbed flow, relative to the dynamic pressure available to create that difference." A large *negative* C_p means strong suction (low pressure); a positive C_p means higher-than-freestream pressure. Airfoils generating lift always show a negative-C_p (suction) region on the upper surface.

### Why extend the Cp arrays with a shared leading/trailing-edge point?

The physical airfoil surface is one continuous loop — the upper and lower surfaces meet at exactly one leading-edge point and exactly one trailing-edge point. But the port layout happens to put a tap exactly at the leading edge only on the *upper* surface list (port 17) and exactly at the trailing edge only on the *lower* surface list (port 16). Reusing those two real measurements to "complete" the other surface's integration range is not a guess about the pressure value — it is the one true, shared physical point, measured once and used twice.

### Jones' wake-survey method for profile drag

A slower-moving wake means the airfoil extracted momentum from the flow — and removing momentum from a flow is exactly what a drag force does (Newton's third law, applied to a control volume wrapped around the airfoil). The formula

c_d = (2/c) ∫_wake [√(q2/q1) − q2/q1] dy

comes from writing the drag as the net momentum flux deficit across the wake (see Anderson (2017) or Schlichting (1979) for the full control-volume derivation), expressed in terms of the *dynamic pressure ratio* q2/q1 so that it can be computed directly from pitot-tube readings without ever needing to know the absolute air density or velocity.

### Why does the wake survey's C_d always exceed the pressure-integration C_d?

Because they are measuring genuinely different things. Pressure taps only sense *normal* pressure forces on the surface; they are physically blind to the tangential (friction) force the air exerts as it drags along the surface. The wake, on the other hand, doesn't care *how* momentum was removed from the flow — friction and pressure drag both show up as the same wake velocity deficit. So pressure-integration drag is always a **subset** of wake-survey drag; seeing the opposite would be a red flag that something in the reduction is wrong.

### Why does the aerodynamic center matter for the pitching moment?

By definition, the aerodynamic center is the one point on the chord about which the pitching moment coefficient stays (nearly) constant as angle of attack changes — that's not a coincidence, it's *the definition* of that point, and for a well-behaved, pre-stall, thin airfoil it sits close to the quarter-chord. Seeing C_m,ac stay flat (§4.2 in the report) for the three lowest, pre-stall angles is a direct, data-driven confirmation that x_ac/c = 0.238 really is close to this airfoil's true aerodynamic center; seeing it suddenly change after stall is equally informative — it tells you the airfoil's behavior has fundamentally changed character (separated flow doesn't respect the clean aerodynamic-center theory derived for attached flow).

---

## Part 4 — Walking Through the MATLAB Code

**Section 1 — Constants.** Chord, span (with the Table-2-discrepancy flagged), aerodynamic center, and the port/rake geometry. Port locations are read live from the workbook's own `'locations'` sheet rather than hand-typed from the PDF, so the script stays correct if the data file is ever revised.

**Section 2 — Read each condition.** A loop over the 7 sheets, reading each one's small header block and its full 54×4000 pressure-sample block with an **explicit** row/column range (`'B9:EWW62'`) — column `EWW` is Excel's label for column 4001, found by converting the column *number* to a *letter* programmatically rather than guessing; always double-check an unfamiliar spreadsheet column letter this way rather than counting by eye.

**Section 4 — Surface-pressure coefficients.** This is where the manual's printed formulas (which have a `(dy/dx)` term multiplying `d(x/c)`) get quietly simplified: since `(dy/dx)·d(x/c)` is mathematically just `d(y/c)` (a change of integration variable, not an approximation), the code integrates directly against the known `y/c` values from the port table instead of first estimating a noisy slope from only 16 points per surface.

**Section 5 — Wake survey, and the bug the Python cross-check caught.** The two α=20° rake positions are "stitched" by searching over both possible relative-shift directions and keeping whichever one makes the overlapping region of the two measurements agree best. During development, this search's RMS-agreement calculation initially (silently) computed an N×N matrix of differences instead of an N-element vector — because one array was a row vector and the other a column vector, and MATLAB automatically "broadcasts" mismatched shapes into a larger result instead of raising an error. The symptom was bizarre: a single `fprintf` call printed *ten* garbled lines instead of one clean one, because `fprintf` recycles its format string across every element of a vector argument — once you've seen that failure mode once, you'll recognize it immediately next time. The fix was simply forcing both arrays to the same (row) orientation before subtracting them, with an `assert(isscalar(...))` added right after as a tripwire so the same class of bug can't silently reappear.

**Section 7 — Separation proxy.** A one-line quantitative aid (the standard deviation of the upper-surface C_p over the aft half of the chord) that is meant to *support*, not replace, actually looking at the Cp plot — it's included because "the pressure distribution pattern looks flatter" is a real but fuzzy visual judgment, and having a number that tracks the same conclusion is good practice.

---

## Part 5 — How to Read Each Figure

- **`Cl_vs_alpha.png`** — rises, peaks near α=10°, then falls. The peak and the fall-off *are* the stall point; nothing more needs to be read into it.
- **`Cd_Cmac_vs_Cl.png`** (left) — the wake-survey curve (dashed, red) sits above the pressure-only curve (solid, blue) everywhere; both spike once stalled. (right) — a nearly flat line near the origin for the three lowest-α points, then a sharp downward kink — that kink *is* the stall-induced pitching-moment break discussed in the report.
- **`Cp_distributions.png`** — solid lines are the upper (suction) surface, dashed are the lower (pressure) surface; the y-axis is flipped (more negative C_p plotted higher) to match the standard textbook convention. Watch the solid curves: a tall, sharply-recovering peak means attached flow; a shorter, flatter curve (α=15°, 20°) means separated flow.
- **`wake_profiles.png`** — a narrow dip means a thin, healthy wake; a wide, deep dip hitting exactly 0 (not negative — the plot floors it there on purpose) means a badly separated, partially-reversed-flow wake, which is exactly the α=20° curve.

---

## Part 6 — Quick Glossary

| Term | Meaning |
|---|---|
| **Cp (pressure coefficient)** | Local pressure, non-dimensionalized by the freestream dynamic pressure. |
| **Form / pressure drag** | Drag caused by an imbalance of pressure forces front-to-back on a body; the only drag a pure pressure-tap measurement can see. |
| **Skin friction drag** | Drag caused by the viscous, tangential shear of air dragging along a surface; invisible to pressure taps, but fully included in a wake-survey drag measurement. |
| **Profile (total) drag** | Skin friction drag + form drag combined — what a wake survey (or a force balance) measures. |
| **Wake survey / Jones' method** | Inferring an airfoil's total drag from how much the flow has slowed down in its wake, via a momentum-balance control volume. |
| **Aerodynamic center** | The chordwise point about which the pitching-moment coefficient is (nearly) independent of angle of attack, for attached flow. |
| **Stall** | The angle of attack beyond which the flow separates from the upper surface, causing lift to stop rising (and usually fall) and drag to rise sharply. |
| **Separation** | The boundary layer detaching from the surface instead of following its contour; shows up as a flattened pressure distribution and a widened wake. |
| **Reynolds number (Re_c)** | ρVc/μ — the ratio of inertial to viscous forces, based on chord length; determines which published airfoil data is a fair comparison. |
