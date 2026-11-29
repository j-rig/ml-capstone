# AE 303 — Lab 1 Summary Report
## Manometer Reading and Uncertainty Analysis

**Course:** AE 303, Tuesday Class — 3 groups (ensembles), San Diego (32.7157° N, 117.1611° W)
**Instruments:** Mercury barometer with Vernier scale (0.01 in Hg resolution), thermometer

---

## 1. Objective

Learn to measure atmospheric pressure and room temperature correctly; apply the latitude and temperature corrections to a barometer reading; compute the sample mean, sample standard deviation S_x, and standard deviation of the means S_x̄; characterize one-time-sample and ensemble-average measurement uncertainty for both directly-measured quantities and a derived variable (room air density); determine measurement resolution and the resulting significant digits; and run a convergence test on the group statistics.

**Scope of this report, stated explicitly:** the manual frames the lab as being "conducted in groups (ensembles)" — each group is its own independent dataset. Three groups' handwritten readings were available (Group 1, n=9; Group 2, n=9; Group 3, n=11, which includes this report's author). All three are analyzed independently below and compared, rather than picking just one.

## 2. Data Source and Transcription

There is no digital data file for this lab — the only source is a scanned, handwritten class data sheet. Readings were transcribed into `lab1_raw_data.csv` (included alongside this report, the Appendix "raw data in tables"). Two entries had ambiguous handwriting; both were resolved using that same row's independently-recorded millimeter reading as a cross-check (dividing the mm value by 25.4 and confirming it lands close to the ambiguous inch entry, rather than guessing). Student names were intentionally not carried into any output file or code.

**Not available in the supplied materials, flagged rather than guessed:**
- The manual's Theory section says only "See lecture notes," which were not provided. The confidence level for the Student's-t uncertainty bounds is therefore not stated anywhere in the supplied PDFs; **95% confidence** is used throughout (the standard default in experimental uncertainty analysis), confirmed as the appropriate choice for this report.
- The thermometer's measurement resolution is not given as an instrument spec anywhere (only the barometer's 0.01 in Hg Vernier resolution is stated explicitly); **0.1 °F** is used, inferred from the finest decimal place actually recorded on the data sheet.

## 3. Data Reduction Method

**Corrections applied** (both subtractive for this dataset, per the two reference correction tables):
- **Latitude/gravity correction**: San Diego's latitude (32.7157°N) and each reading were bilinearly interpolated on the Table 2 gravity-correction chart (transcribed subset: latitude rows 30–36°, reading columns 28–30 in, which comfortably bracket this dataset). Average correction across all readings: **≈0.0338 in Hg**, subtracted (latitude < 45°, where the table specifies subtraction).
- **Temperature correction**: each reading and its paired room temperature were bilinearly interpolated on the Table 1 temperature-correction chart (transcribed subset: temperature rows 80–86 °F, reading columns 28–31 in). Average correction: **≈0.142–0.143 in Hg**, subtracted (all temperature corrections are subtractive per that table).
- **Unit conversion to Pa**: the corrected reading h (in Hg → m) was converted via P = ρ_Hg·g·h, using the *standard* mercury density (13,595 kg/m³ at 0 °C) and *standard* gravity (9.80665 m/s²) — valid specifically because the latitude and temperature corrections already reduce the reading to what it would read *at* standard gravity and standard temperature.
- **Density**: ρ = P/(R·T) (ideal gas law), R = 287.058 J/(kg·K), T converted to Kelvin.
- **Error propagation** to ρ used the standard root-sum-square of partial derivatives, δρ = √[(∂ρ/∂P·δP)² + (∂ρ/∂T·δT)²], applied once with δP, δT from S_x (one-time-sample, Table 1) and once from S_x̄ (ensemble average, Table 2).

An independent Python re-implementation, `lab1_verification.py`, re-derives every number from the same raw CSV and matches MATLAB exactly on all three groups.

## 4. Results

### Table 1 — One-time-sample uncertainty (95% confidence, t·S_x)

| Group (n) | T [°F] | P before corrections [in Hg] | P after corrections [in Hg] | P after corrections [Pa] | ρ [kg/m³] |
|---|---|---|---|---|---|
| 1 (9) | 82.1 ± 0.31 | 29.598 ± 0.121 | 29.4208 ± 0.1198 | 99,630 ± 406 | 1.1532 ± 0.0047 |
| 2 (9) | 81.9 ± 1.19 | 29.619 ± 0.024 | 29.4423 ± 0.0249 | 99,702 ± 84 | 1.1544 ± 0.0027 |
| 3 (11) | 81.5 ± 0.80 | 29.588 ± 0.111 | 29.4120 ± 0.1096 | 99,600 ± 371 | 1.1540 ± 0.0046 |

### Table 2 — Ensemble-average uncertainty (95% confidence, t·S_x̄)

| Group (n) | T [°F] | P after corrections [in Hg] | P after corrections [Pa] | ρ [kg/m³] |
|---|---|---|---|---|
| 1 (9) | 82.1 ± 0.102 | 29.4208 ± 0.0399 | 99,630 ± 135 | 1.1532 ± 0.00158 |
| 2 (9) | 81.9 ± 0.397 | 29.4423 ± 0.0083 | 99,702 ± 28 | 1.1544 ± 0.00091 |
| 3 (11) | 81.5 ± 0.241 | 29.4120 ± 0.0330 | 99,600 ± 112 | 1.1540 ± 0.00139 |

### Table 3 — Resolution

| | T [°F] | P [in Hg] | P [mm Hg] | ρ [kg/m³] |
|---|---|---|---|---|
| Resolution | 0.1 (inferred) | 0.01 (stated, Vernier) | 0.254 | 4.46×10⁻⁴ |

The derived density's resolution (≈4×10⁻⁴ kg/m³) indicates ρ should be reported to about 4 significant figures (e.g. 1.153 kg/m³) — reporting more digits than this would imply a precision the instruments cannot actually support.

### Convergence test

![Convergence comparison](figures/convergence_comparison.png)

All three groups' running means settle into a stable plateau by about N=5–7 of their own group's readings, though — with ensemble sizes of only 9–11 — this is necessarily a small-sample illustration of the *concept* of convergence, not a statistically robust claim. **The most striking, genuinely informative result is the difference in S_x between groups**: Group 2's sample standard deviation settles around 0.01–0.015 in Hg, roughly 4–5× tighter than Groups 1 and 3 (which settle around 0.045–0.055 in Hg) — visible directly in the middle panel. Group 2's students evidently read the barometer's Vernier scale far more consistently with each other than Groups 1 or 3 did.

### Cross-group comparison

![Group comparison](figures/group_comparison.png)

All three groups' 95% one-time-sample confidence intervals for the corrected pressure overlap each other substantially — exactly what should happen, since all three groups were measuring the same real atmospheric pressure at essentially the same time and place. Group 2's much narrower interval (±0.025 in Hg vs. ±0.11–0.12 in Hg for Groups 1 and 3) reflects its much tighter S_x, not a fundamentally different measurement.

**An inverse pattern on temperature, worth noting rather than ignoring:** Group 2 is the *tightest* group on pressure but the *loosest* on temperature (±1.19 °F one-time, vs. ±0.31–0.80 °F for Groups 1/3) — the opposite ranking. This suggests reading consistency is a function of the specific instrument/technique for each measurement, not a single "good group vs. bad group" story.

## 5. Discussion

**Why both corrections turned out to matter.** The combined latitude + temperature correction (≈0.176 in Hg total) is roughly 3–5× larger than the typical one-time-sample pressure uncertainty from human reading variation alone (≈0.02–0.12 in Hg) — skipping either correction would have shifted the reported atmospheric pressure far more than any amount of careful reading technique could fix.

**One-time-sample vs. ensemble-average uncertainty.** Table 2's uncertainties are uniformly ≈3× tighter than Table 1's (√9 ≈ 3, √11 ≈ 3.3, matching 1/√n exactly, as the S_x̄ = S_x/√n definition requires) — a direct, numerical demonstration of *why* averaging multiple independent readings is valuable: the ensemble average is a meaningfully more precise estimate of the true atmospheric pressure than any single student's one-time reading, even though every individual reading has the same underlying instrument resolution.

## 6. Conclusion

All three independently-read groups' corrected atmospheric pressure estimates (29.41–29.44 in Hg, 99,600–99,700 Pa) agree with each other within their respective 95% confidence intervals, and the resulting room air densities (≈1.153–1.154 kg/m³) match the ideal-gas-law expectation closely. The convergence and cross-group comparison plots both show Group 2 achieved substantially more consistent pressure readings than Groups 1 or 3, while being less consistent on temperature — a genuine, data-driven finding rather than an assumption. Two independently written data-reduction pipelines (MATLAB and Python), reading the same transcribed CSV, agree exactly on every reported number for all three groups. The two open items, both flagged rather than guessed around, are the unstated confidence level (resolved here as 95%, the standard default) and the thermometer's unstated resolution spec (inferred as 0.1 °F from the data sheet's own recorded precision).

---

## Useful Constants (from the lab manual)

- Specific gas constant for air, R = 287.058 J·kg⁻¹·K⁻¹
- Density of mercury at 0 °C, ρ_Hg = 13,595 kg/m³
- Standard gravitational acceleration, g = 9.80665 N/kg
- San Diego: 32.7157° N, 117.1611° W
