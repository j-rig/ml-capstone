"""
AE 303 - LAB 6: ROUND JET PIV MEASUREMENT
INDEPENDENT PYTHON CROSS-CHECK OF lab6_analysis.m

WHY THIS FILE EXISTS
---------------------
lab6_analysis.m (in this same folder) is the "official" MATLAB data-reduction
script for the lab report. Before trusting its numbers, it is good practice
to re-derive the same result a SECOND, INDEPENDENT way, using different
software, reading the SAME raw .csv files directly (not any MATLAB
intermediate output). If a totally separate tool lands on the same numbers,
that is strong evidence the data reduction (not just the code) is correct --
it rules out a tool-specific indexing/formula bug reproducing by luck.

This script performs the EXACT same calculation as lab6_analysis.m:
  1. Read all 300 raw PIV vector-field .csv files
  2. Mask flagged ("bad") vectors as NaN
  3. Compute the time-averaged mean velocity field and the turbulent
     fluctuations about it
  4. Compute the Reynolds normal/shear stresses and the (time-averaged)
     out-of-plane vorticity
  5. Print a handful of key numbers side-by-side with what lab6_analysis.m
     reported at the same grid point, so a mismatch is obvious at a glance.

HOW TO RUN THIS
-----------------
From a terminal, in this folder:
    pip install --break-system-packages numpy   (only needed once)
    python3 lab6_verification.py

PYTHON / NUMPY BASICS USED THROUGHOUT (read once if you're new to Python):
  - Indexing starts at 0 in Python (not 1, like MATLAB). array[0] is the
    FIRST element.
  - A NumPy array axis is like a MATLAB array dimension. np.gradient(f, dx,
    dy) on a 2-D array f returns [df/d(axis0), df/d(axis1)] IN THAT ORDER --
    simpler than MATLAB's gradient(), which names its outputs by COLUMN
    (axis1) first, then ROW (axis0).
"""

import glob
import os
import numpy as np

# =============================================================================
# SECTION 1: TEST-CONDITION CONSTANTS
# (identical constants to lab6_analysis.m Section 1)
# =============================================================================

D_mm = 50.0          # nozzle exit diameter, D   [mm]
N = 300               # number of PIV snapshots (2.0 s of data)
winsize = (119, 74)    # (n_x, n_y) vector grid size
n_header_lines = 6     # 5 metadata lines + 1 column-header line

data_dir = "EduPIV_Lab_Data"
file_pattern = os.path.join(data_dir, "EduPIV_lab.62tbxosb.{:06d}.csv")

print("--- Test setup ---")
print(f"Nozzle diameter D = {D_mm:.1f} mm")
print(f"Sampling: N = {N} snapshots\n")

# =============================================================================
# SECTION 2: READ AND PARSE THE RAW PIV VECTOR FIELDS
# =============================================================================
# Column layout (0-based, Python convention):
#   0:x_idx 1:y_idx 2:x(pix) 3:y(pix) 4:x(mm) 5:y(mm)
#   6:U(pix) 7:V(pix) 8:U(m/s) 9:V(m/s) 10:Status
#
# order='F' (Fortran / column-major) reshape fills the FIRST axis fastest,
# matching the grid's x_idx-fastest row order in the raw file -- same
# layout convention used in lab6_analysis.m's reshape(). This puts the
# STREAMWISE (x) index on axis 0 and the CROSS-STREAM (y) index on axis 1.
# =============================================================================

u = np.full((N,) + winsize, np.nan)   # streamwise velocity,  [m/s]
v = np.full((N,) + winsize, np.nan)   # cross-stream velocity, [m/s]
X_mm = Y_mm = None

for k in range(N):
    if (k + 1) % 50 == 0:
        print(f"Reading snapshot {k+1} of {N}")
    raw = np.genfromtxt(file_pattern.format(k), delimiter=",", skip_header=n_header_lines)

    u_k = raw[:, 8].reshape(winsize, order="F")
    v_k = raw[:, 9].reshape(winsize, order="F")
    status_k = raw[:, 10].reshape(winsize, order="F")

    bad = status_k != 0
    u_k[bad] = np.nan
    v_k[bad] = np.nan

    u[k] = u_k
    v[k] = v_k

    if k == 0:
        X_mm = raw[:, 4].reshape(winsize, order="F")
        Y_mm = raw[:, 5].reshape(winsize, order="F")

print(f"Done reading {N} snapshots.\n")

# --- Verify the grid: constant spacing ---
dx_mm = np.mean(np.diff(np.unique(X_mm)))
dy_mm = np.mean(np.diff(np.unique(Y_mm)))
print("--- Grid check ---")
print(f"Unique x grid points: {len(np.unique(X_mm))} (expect {winsize[0]})")
print(f"Unique y grid points: {len(np.unique(Y_mm))} (expect {winsize[1]})")
print(f"Grid spacing: dx = {dx_mm:.5f} mm, dy = {dy_mm:.5f} mm\n")

frac_bad = np.mean(np.isnan(u))
print(f"Fraction of vectors flagged bad (NaN): {100*frac_bad:.2f}%\n")

# =============================================================================
# SECTION 3: TIME-AVERAGED MEAN FLOW AND FLUCTUATIONS
# =============================================================================

Ubar = np.nanmean(u, axis=0)   # [119 x 74], time-averaged streamwise velocity
Vbar = np.nanmean(v, axis=0)

up = u - Ubar   # broadcasts Ubar [119x74] against u [300x119x74]
vp = v - Vbar

# =============================================================================
# SECTION 4: REYNOLDS NORMAL AND SHEAR STRESSES
# =============================================================================

uu = np.nanmean(up**2, axis=0)     # Reynolds normal stress, u'^2, [m^2/s^2]
vv = np.nanmean(vp**2, axis=0)     # Reynolds normal stress, v'^2, [m^2/s^2]
uv = np.nanmean(up * vp, axis=0)   # Reynolds shear stress,  u'v', [m^2/s^2]

# =============================================================================
# SECTION 5: VORTICITY  (omega_z = dv/dx - du/dy)
# =============================================================================
# Self-check first, exactly as in the MATLAB script: differentiate the X
# grid itself (known answer: dX/dx = 1, dX/dy = 0) before trusting the
# same gradient call on real velocity data.

dx_m = dx_mm / 1000.0
dy_m = dy_mm / 1000.0

dX_dx_check, dX_dy_check = np.gradient(X_mm, dx_mm, dy_mm)   # mm-based spacing to match X_mm's own units
print("--- Vorticity orientation self-check (expect ~1 and ~0) ---")
print(f"d(X)/dx (should be ~1): {np.nanmedian(dX_dx_check):.4f}")
print(f"d(X)/dy (should be ~0): {np.nanmedian(dX_dy_check):.4f}\n")

omega_z = np.full((N,) + winsize, np.nan)
for k in range(N):
    dv_dx, dv_dy = np.gradient(v[k], dx_m, dy_m)
    du_dx, du_dy = np.gradient(u[k], dx_m, dy_m)
    omega_z[k] = dv_dx - du_dy

omega_bar = np.nanmean(omega_z, axis=0)   # time-averaged vorticity, [1/s]

# =============================================================================
# SECTION 6: SIDE-BY-SIDE COMPARISON WITH lab6_analysis.m's OUTPUT
# =============================================================================
# These "MATLAB" values are typed in from matlab_check_values.txt, written
# by lab6_analysis.m's own run (same grid point: MATLAB row=60, col=37,
# 1-indexed -> Python row=59, col=36, 0-indexed).
# =============================================================================

r, c = 59, 36   # 0-indexed equivalent of MATLAB's (60, 37)

checks = [
    ("Ubar (m/s)", Ubar[r, c], 0.03528477694),
    ("Vbar (m/s)", Vbar[r, c], 6.523450721e-06),
    ("u'^2 (m^2/s^2)", uu[r, c], 1.263611685e-05),
    ("v'^2 (m^2/s^2)", vv[r, c], 1.089850702e-05),
    ("u'v' (m^2/s^2)", uv[r, c], -2.392080552e-07),
    ("omega_bar (1/s)", omega_bar[r, c], 1.095690244),
    ("frac_bad", frac_bad, 0.01086342645),
    ("dx (mm)", dx_mm, 0.112079763),
    ("dy (mm)", dy_mm, 0.1120797606),
]

print("--- Cross-check against lab6_analysis.m output (grid point row=60,col=37) ---")
print(f"{'Quantity':20s} {'Python':>16s} {'MATLAB':>16s}  {'Match?'}")
for name, py_val, mat_val in checks:
    # "Close enough" = within 1% of the MATLAB value, or within a small
    # absolute tolerance for quantities that are themselves near zero
    # (e.g. Vbar, u'v') where a relative tolerance is meaningless.
    tol = max(1e-6, 0.01 * abs(mat_val))
    ok = abs(py_val - mat_val) <= tol
    print(f"{name:20s} {py_val:16.6g} {mat_val:16.6g}  {'OK' if ok else '*** CHECK ***'}")
