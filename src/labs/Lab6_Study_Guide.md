# Study Guide: AE 303 Lab 6 — Round Jet PIV Measurement

This guide is meant to be read alongside `lab6_analysis.m` and `Lab6_Summary_Report.md`. It explains the physics, the data, and the code in plain language, aimed at someone who has never used PIV data (or maybe even MATLAB) before.

---

## Part 1 — The Big Picture

### What is this experiment actually doing?

A round jet of water (seeded with tiny tracer particles) shoots out of a 5 cm nozzle into a still tank. A laser/LED sheet lights up a thin (~4 mm) slice through the jet, and a camera photographs that slice 150 times per second. By comparing where each tiny particle is in one photo vs. the next, a computer (DynamicStudio) works out the local velocity at hundreds of points in the image — this is **Particle Image Velocimetry (PIV)**. Instead of measuring velocity at one point at a time (like a pitot tube or hot-wire would), PIV measures an entire 2-D velocity *field* at once, repeated many times, which is exactly what you need to study turbulence (which is inherently a field of fluctuating, spatially-correlated motion, not a single number).

### Why do we need 300 snapshots instead of just one?

A turbulent flow's velocity at any point is constantly fluctuating. A single snapshot shows you *an* instantaneous velocity field, but not the *underlying statistics* (the mean flow, how big the fluctuations are, how momentum is being transported). The lab manual's "ergodic" assumption says: if you average over enough time (here, 2 seconds = 300 snapshots), that time-average converges to the same answer you'd get by averaging over many repeated experiments — so one long time-record is a legitimate way to estimate the mean flow and its statistics.

### What are "Reynolds stresses" and why do they matter?

Split the instantaneous velocity into a mean part and a fluctuating part: `u = Ū + u′`. The **Reynolds stresses** are time-averages of products of these fluctuations: `u′²`, `v′²` (normal stresses) and `u′v′` (shear stress). Physically, `u′v′` represents the extra momentum transport caused by turbulent eddies carrying momentum across the flow — it behaves like an *extra* shear stress on top of the fluid's molecular viscosity, and it's usually the dominant mechanism by which a turbulent jet spreads and loses speed. Large Reynolds stresses in a region mean "a lot of turbulent mixing is happening here" — which is exactly why they show up concentrated in the shear layers in this lab's results, not in the quiet core or the quiet ambient fluid.

### What is vorticity, intuitively?

Vorticity measures local *spin* in the fluid — literally, twice the average angular velocity of a tiny fluid parcel at that point. For a 2-D velocity field with components (u, v) in the (x, y) plane, the only nonzero component is `ω_z = ∂v/∂x − ∂u/∂y`. In a shear layer, the velocity on one side is faster than the other, which makes fluid parcels straddling the layer rotate — so vorticity piles up exactly where the velocity gradient is steepest, i.e. right in the shear layers. That's why the vorticity map in this lab looks like two thin bands sitting right on top of the Reynolds-stress bands.

---

## Part 2 — Understanding the Data File

Each of the 300 `.csv` files is one snapshot. The first 5 lines are metadata (`>>*HEADER*<<`, `FileID`, `Version`, `GridSize`, `>>*DATA*<<`), then one line of column names, then exactly 119×74 = 8806 data rows — one row per vector-grid point. The columns are:

```
x, y, x(pix), y(pix), x(mm), y(mm), U(pix), V(pix), U(m/s), V(m/s), Status
```

- `x`, `y` (the first two columns) are just **integer grid indices** (0–118 and 0–73) — not physical positions.
- `x(mm)`, `y(mm)` are the **actual physical position** of that grid point, already calibrated from pixels to millimeters.
- `U(m/s)`, `V(m/s)` are the measured streamwise/cross-stream velocity components.
- `Status` is 0 for a "good" vector and nonzero for one DynamicStudio flags as unreliable (about 1.1% of all vectors here) — those get replaced with `NaN` ("Not a Number", MATLAB/Python's placeholder for missing data) rather than being guessed at.

**Grid ordering matters.** Within a file, the grid-index column cycles 0→118 fastest (119 rows), then the y-index advances by one and x cycles again. That means if you read the 8806 rows in order and reshape them into a 119×74 matrix "down the columns first" (MATLAB's default `reshape`, or NumPy's `order='F'`), you get a matrix where moving along the first dimension moves you through x (streamwise), and moving along the second dimension moves you through y (cross-stream) — exactly the convention both `lab6_analysis.m` and `lab6_verification.py` use.

**Why "x is streamwise" is an assumption, not a label in the file.** The raw file just calls the two in-plane directions `x` and `y`; it doesn't say which one is "downstream." We inferred it from the experimental setup (horizontal nozzle, camera looking perpendicular to the tank wall → the camera's horizontal axis is the jet's horizontal shooting direction) and then *checked* it: in the results, the two turbulent bands clearly spread apart as `x` increases — and spreading-with-downstream-distance is something only the *streamwise* coordinate can show. If we had the axes backwards, that spreading pattern wouldn't appear this way.

---

## Part 3 — Walking Through the MATLAB Code

**Section 1 — Constants.** Nozzle diameter `D`, sample rate, snapshot count, and the known 119×74 grid size, all named instead of hard-coded inline so the script is self-documenting.

**Section 2 — Read & parse.** Loops over the 300 files, reading each with `readmatrix(..., 'NumHeaderLines', 6)` — explicitly telling MATLAB to skip exactly the 5 metadata lines + 1 column-header line, rather than hoping it auto-detects the right starting row. Reshapes each column into a 119×74 grid, replaces `Status ~= 0` vectors with `NaN`, and stacks all 300 snapshots into one `[119 x 74 x 300]` 3-D array (`u`, `v`). A grid self-check immediately follows: it verifies there really are 119 unique x-values and 74 unique y-values with *uniform* spacing (not assumed, measured from the data).

**Section 3 — Mean flow & fluctuations.** `mean(u, 3, 'omitnan')` averages across the 3rd (time) dimension, skipping NaNs, to get the mean velocity field `Ubar`/`Vbar`. Subtracting that mean from every snapshot (`u - Ubar`, using MATLAB's automatic broadcasting of a `[119x74]` matrix against a `[119x74x300]` array) gives the fluctuating components `up`, `vp`.

**Section 4 — Reynolds stresses.** Simple time-averages of `up.^2`, `vp.^2`, and `up.*vp`.

**Section 5 — Vorticity.** This is the trickiest part of the script, and it's worth understanding *why*: MATLAB's `gradient(F, hx, hy)` function names its two outputs by **column** direction first, **row** direction second — but our arrays store x (streamwise) on the row dimension and y (cross-stream) on the column dimension, the *opposite* of gradient's naming. Get this backwards and your vorticity's x- and y-derivatives would be silently swapped. Rather than trust the naming, the script runs gradient on the X-coordinate grid itself first — since we already *know* the answer should be `∂X/∂x ≈ 1` and `∂X/∂y ≈ 0` — and prints the result as a sanity check before ever applying the same call to real velocity data. (NumPy's `np.gradient`, used in the Python cross-check, does NOT have this naming quirk — its outputs follow axis order directly — which is itself a nice illustration of why you re-derive things independently instead of just porting code line-by-line.)

**Section 6 — Streamwise stations.** Picks 5 evenly-spaced x-grid columns (inset slightly from the very first/last column, since a one-sided finite difference at the absolute edge is less accurate) to extract y-profiles from later.

**Section 7 — Plots.** One contour map each for mean u, the two normal stresses (side-by-side subplot), shear stress, and vorticity magnitude; one multi-panel figure overlaying the 5 streamwise stations' profiles. A practical gotcha surfaced while building this: `exportgraphics` can fail with a confusing "No such file or directory" error for a *relative* path like `'figures/plot.png'` when running MATLAB headlessly (`-batch` mode) — even though the folder genuinely exists and `mkdir` succeeded. Building an absolute path with `fullfile(pwd, 'figures', ...)` fixed it. If you hit this error with your own script, that's the first thing to check.

**Section 8 — Check values.** Writes a handful of scalar numbers (at one arbitrary interior grid point) to a small text file, which the independent Python script reads and compares against — this is how the two pipelines' outputs get checked against each other without needing to parse MATLAB's own internal formats from Python.

---

## Part 4 — How to Read Each Figure

- **`mean_u_contour.png`** — warm/bright colors (yellow) = fast-moving jet core; dark blue = quiescent water. The two dark bands above and below the bright core are the shear layers; notice they get farther apart moving right (downstream) — that spreading *is* the jet entraining surrounding fluid.
- **`reynolds_normal_stress.png`** — two side-by-side maps. Bright spots show where velocity *fluctuates* the most (turbulence intensity), which sits right on top of the shear layers, not in the smooth core or the still ambient fluid.
- **`reynolds_shear_stress.png`** — notice it's **negative in the bottom band, positive in the top band** (opposite colors). That sign flip is not noise — it directly reflects the mean-velocity gradient flipping sign between the two shear layers (one is "speeding up into the core," the other "slowing down out of it").
- **`vorticity_magnitude.png`** — same two-band shape as the stress maps, since vorticity and shear both come from the same velocity gradient. This map looks grainier/speckled than the others — that's expected, because computing a spatial derivative amplifies small measurement errors in a way that a simple average does not.
- **`streamwise_profiles.png`** — each color is one downstream (x/D) station. Watch how the profiles change color-to-color: the mean-velocity "shoulders" round off, and the stress/vorticity peaks get shorter but wider, as you move to stations farther downstream (legend on the vorticity panel).

---

## Part 5 — Quick Glossary

| Term | Meaning |
|---|---|
| **PIV** | Particle Image Velocimetry — measuring a velocity *field* by tracking seeded tracer particles between two closely-timed photographs. |
| **Streamwise / cross-stream** | Along the direction of flow travel (here, `x`) vs. transverse to it (here, `y`). |
| **Time-averaged (mean) flow** | The velocity field you'd get by averaging out the turbulent fluctuations — the "steady" part of an inherently unsteady flow. |
| **Fluctuation (u′, v′)** | Instantaneous velocity minus the mean velocity at that point: the turbulent, unsteady part. |
| **Reynolds normal stress (u′², v′²)** | Time-average of the squared velocity fluctuation — a measure of turbulence intensity in that direction. |
| **Reynolds shear stress (u′v′)** | Time-average of the product of the two fluctuation components — represents turbulent momentum transport across the flow. |
| **Vorticity (ω_z)** | Local fluid rotation rate; concentrated wherever the velocity gradient (shear) is steepest. |
| **Shear layer** | The thin region at the edge of a jet where velocity changes rapidly from the jet's speed to the ambient fluid's speed; the primary site of turbulence production. |
| **Ergodic** | The assumption that a flow's time-average (from one long record) equals its ensemble-average (from many repeated short experiments) — justifies using a single 2-second time series to estimate turbulence statistics. |
| **NaN** | "Not a Number" — the placeholder value used for a PIV vector flagged as unreliable, so it's excluded from averages rather than treated as a real (wrong) velocity. |
