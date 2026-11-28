"""
AE 303 - LAB 4: NACA 43012A AIRFOIL -- INDEPENDENT PYTHON CROSS-CHECK

WHY THIS FILE EXISTS
---------------------
lab4_analysis.m (in this same folder) is the "official" MATLAB data-reduction
script for the lab report. Before trusting its numbers, it is good practice
to re-derive the same result a SECOND, INDEPENDENT way, reading the SAME raw
.xlsx file directly (not any MATLAB intermediate output). If a totally
separate tool lands on the same numbers, that is strong evidence the data
reduction (not just the code) is correct -- it rules out a tool-specific
indexing/sign-convention bug reproducing by luck. This script caught exactly
one such bug during development of the MATLAB side (a row/column vector
orientation mismatch in the alpha=20 rake-stitch search); re-deriving
everything independently here is what exposed it.

HOW TO RUN THIS
-----------------
From a terminal, in this folder:
    pip install --break-system-packages openpyxl numpy   (only needed once)
    python3 lab4_verification.py

PYTHON / NUMPY BASICS USED THROUGHOUT (read once if new to Python):
  - Indexing starts at 0 in Python, 1 in MATLAB/Excel. A port's position
    in a 0-based NumPy array is (Excel row number) - 1.
  - trapz(y, x) integrates y with respect to x (note the ARGUMENT
    ORDER is y-then-x, the opposite of MATLAB's trapz(x, y)).
"""

import re
import numpy as np
import openpyxl

# NumPy renamed trapz -> trapezoid in 2.0; alias it so this runs on either.
trapz = np.trapezoid if hasattr(np, "trapezoid") else np.trapz

xlsfile = "Lab_4_Data_Fall_2026.xlsx"
wb = openpyxl.load_workbook(xlsfile, data_only=True, read_only=True)

# =============================================================================
# SECTION 1: GEOMETRY, PORT LOCATIONS, AND RAKE CONSTANTS
# (identical constants/assumptions to lab4_analysis.m Section 1 -- see that
#  script's header comments for the full justification of each assumption)
# =============================================================================

c = 12.0       # chord, [in]
b = 32.0       # span, [in] (Equipment section value; see assumption (a) in the .m file)
x_ac = 0.238
y_ac = 0.07

ws_loc = wb["locations"]
loc_rows = list(ws_loc.iter_rows(min_row=3, max_row=18, max_col=6, values_only=True))
loc_arr = np.array(loc_rows, dtype=float)
xu, yu = loc_arr[:, 1], loc_arr[:, 2]   # upper surface, ports 17-32
xl, yl = loc_arr[:, 4], loc_arr[:, 5]   # lower surface, ports 1-16

# Shared leading/trailing-edge point, reused on both surfaces (assumption b)
xu_ext, yu_ext = np.append(xu, 1.0), np.append(yu, 0.0)
xl_ext, yl_ext = np.insert(xl, 0, 0.0), np.insert(yl, 0, 0.0)

# Wake rake tube spacing, from Figure 4's dimensioned drawing (assumption c)
gaps = [2.00, 1.00] + [0.50] * 15 + [1.00, 2.00]
s_rake = np.concatenate([[0.0], np.cumsum(gaps)])
y_rake = s_rake - s_rake[-1] / 2.0   # re-centered on the rake's own middle

transverse_20_1 = 1.00
transverse_20_2 = 3.00

print(f"Rake tube-to-tube span = {s_rake[-1]:.2f} in (drawing states 13.50 in)\n")

# =============================================================================
# SECTION 2: READ EACH TEST CONDITION
# =============================================================================

sheets = ["q=5 AoA=-5", "q=5 AoA=0", "q=5 AoA=5", "q=5 AoA=10",
          "q=5 AoA=15", "q=5 AoA=20 (1)", "q=5 AoA=20 (2)"]

cond = {}
for s in sheets:
    ws = wb[s]
    Pamb_inHg = ws.cell(row=1, column=4).value
    Temp_F = ws.cell(row=7, column=5).value
    # Cell C7 holds plain numbers except for the two alpha=20 sub-positions,
    # where it holds the TEXT "20 (1)"/"20 (2)" -- parse alpha from the
    # sheet name itself instead, same fix as in lab4_analysis.m.
    alpha = float(re.search(r"AoA=(-?\d+)", s).group(1))

    rows = list(ws.iter_rows(min_row=9, max_row=62, min_col=2, max_col=4001, values_only=True))
    raw = np.array(rows, dtype=float)          # 54 x 4000
    chmean = np.nanmean(raw, axis=1)            # time-average every channel

    cond[s] = dict(alpha=alpha, Pamb_inHg=Pamb_inHg, Temp_F=Temp_F,
                    Static=chmean[0], Total=chmean[1], port=chmean[2:])
    print(f"Read {s:16s} alpha={alpha:5.1f} deg, Temp={Temp_F:6.2f} degF")
print()

# =============================================================================
# SECTION 3: SURFACE-PRESSURE COEFFICIENTS
# =============================================================================

for s in sheets:
    d = cond[s]
    P, Pstat = d["port"], d["Static"]
    q1 = d["Total"] - d["Static"]

    Cp_u = (P[16:32] - Pstat) / q1   # ports 17-32 (0-based 16:32)
    Cp_l = (P[0:16] - Pstat) / q1    # ports 1-16  (0-based 0:16)

    Cp_u_ext = np.append(Cp_u, Cp_l[-1])
    Cp_l_ext = np.insert(Cp_l, 0, Cp_u[0])

    c_n = trapz(Cp_l_ext, xl_ext) - trapz(Cp_u_ext, xu_ext)
    c_a = trapz(Cp_u_ext, yu_ext) - trapz(Cp_l_ext, yl_ext)
    c_mLE = (trapz(Cp_u_ext * xu_ext, xu_ext) - trapz(Cp_l_ext * xl_ext, xl_ext)) \
          + trapz(Cp_u_ext * yu_ext, yu_ext) - trapz(Cp_l_ext * yl_ext, yl_ext)

    a = np.radians(d["alpha"])
    c_l = c_n * np.cos(a) - c_a * np.sin(a)
    c_d_p = c_n * np.sin(a) + c_a * np.cos(a)
    c_m_ac = c_mLE + c_l * x_ac * np.cos(a) - c_d_p * y_ac * np.cos(a) \
                   + c_l * y_ac * np.sin(a) + c_d_p * x_ac * np.sin(a)

    d.update(q1=q1, Cp_u=Cp_u, Cp_l=Cp_l, c_n=c_n, c_a=c_a, c_mLE=c_mLE,
              c_l=c_l, c_d_p=c_d_p, c_m_ac=c_m_ac)

print("--- Surface-pressure coefficients ---")
for s in sheets:
    d = cond[s]
    print(f"alpha={d['alpha']:5.1f}  c_l={d['c_l']:8.4f}  c_d_p={d['c_d_p']:8.4f}  "
          f"c_mLE={d['c_mLE']:8.4f}  c_m_ac={d['c_m_ac']:8.4f}")
print()

# =============================================================================
# SECTION 4: WAKE-SURVEY PROFILE DRAG (JONES' METHOD)
# =============================================================================

for s in sheets:
    if "20 (" in s:
        continue
    d = cond[s]
    q2 = d["port"][32:52] - d["Static"]   # ports 33-52 (0-based 32:52)
    ratio = q2 / d["q1"]
    integrand = np.sqrt(np.maximum(ratio, 0)) - ratio
    d["y_wake"] = y_rake
    d["ratio_wake"] = ratio
    d["c_d_wake"] = (2 / c) * trapz(integrand, y_rake)

# --- Stitch the two alpha=20 rake positions ---
d1, d2 = cond["q=5 AoA=20 (1)"], cond["q=5 AoA=20 (2)"]
ratio1 = (d1["port"][32:52] - d1["Static"]) / d1["q1"]
ratio2 = (d2["port"][32:52] - d2["Static"]) / d2["q1"]

shift_mag = transverse_20_2 - transverse_20_1
best_rms, best_sign = np.inf, 1
for sgn in (-1, 1):
    y2 = y_rake + sgn * shift_mag
    common = (y2 >= y_rake.min()) & (y2 <= y_rake.max())
    if not np.any(common):
        continue
    interp2to1 = np.interp(y2[common], y_rake, ratio1)
    rms_diff = np.sqrt(np.mean((interp2to1 - ratio2[common]) ** 2))
    assert np.isscalar(rms_diff) or rms_diff.shape == (), "rms_diff should be scalar"
    if rms_diff < best_rms:
        best_rms, best_sign = rms_diff, sgn

print(f"--- Alpha=20 rake-stitch sign check --- best_sign={best_sign:+d} (overlap RMS={best_rms:.4f})\n")

y1 = y_rake
y2 = y_rake + best_sign * shift_mag
y_combined = np.concatenate([y1, y2])
ratio_combined = np.concatenate([ratio1, ratio2])
order = np.argsort(y_combined)
y_sorted, ratio_sorted = y_combined[order], ratio_combined[order]
integrand20 = np.sqrt(np.maximum(ratio_sorted, 0)) - ratio_sorted
c_d_wake_20 = (2 / c) * trapz(integrand20, y_sorted)
d1["c_d_wake"] = c_d_wake_20

print("--- Wake-survey drag coefficients ---")
for s in sheets:
    if "20 (2)" in s:
        continue
    print(f"alpha={cond[s]['alpha']:5.1f}  c_d_wake={cond[s]['c_d_wake']:.5f}  c_d_p={cond[s]['c_d_p']:.5f}")
print()

# =============================================================================
# SECTION 5: REYNOLDS NUMBER
# =============================================================================

Rspec, mu0, T0, Ssuth = 1716.49, 3.737e-7, 518.67, 198.72

for s in sheets:
    d = cond[s]
    T_R = d["Temp_F"] + 459.67
    P_psf = d["Pamb_inHg"] * 70.726
    rho = P_psf / (Rspec * T_R)
    q1_psf = d["q1"] * 144
    V = np.sqrt(2 * q1_psf / rho)
    mu = mu0 * (T_R / T0) ** 1.5 * (T0 + Ssuth) / (T_R + Ssuth)
    Re_c = rho * V * (c / 12) / mu
    d.update(rho=rho, V=V, Re_c=Re_c)

print("--- Reynolds number ---")
for s in sheets:
    d = cond[s]
    print(f"{s:16s} alpha={d['alpha']:5.1f}  V={d['V']:6.1f} ft/s  Re_c={d['Re_c']:.0f}")
print()

# =============================================================================
# SECTION 6: SIDE-BY-SIDE COMPARISON WITH lab4_analysis.m's OUTPUT
# =============================================================================
# These "MATLAB" values are typed in from matlab_check_values.txt, written
# by lab4_analysis.m's own run.
# =============================================================================

matlab_vals = {
    "q=5 AoA=-5":     dict(q1=0.181481748,  c_l=-0.3666092881, c_d_p=0.03408517014, c_mLE=0.062331698,   c_m_ac=-0.02543655475, c_d_wake=0.1949549259, Re_c=837085.0257),
    "q=5 AoA=0":       dict(q1=0.1814138723, c_l=0.2209197552,  c_d_p=0.0159357743,  c_mLE=-0.07051564071, c_m_ac=-0.01905224318, c_d_wake=0.104348126,  Re_c=833902.3466),
    "q=5 AoA=5":       dict(q1=0.1814267455, c_l=0.8570366507,  c_d_p=0.01872046345, c_mLE=-0.2291355209,  c_m_ac=-0.02162541288, c_d_wake=0.1213250848, Re_c=831514.956),
    "q=5 AoA=10":      dict(q1=0.181412108,  c_l=1.323884298,   c_d_p=0.02387999555, c_mLE=-0.3331146282,  c_m_ac=-0.007383985019,c_d_wake=0.1287138221, Re_c=828907.7899),
    "q=5 AoA=15":      dict(q1=0.1813898223, c_l=1.291841665,   c_d_p=0.1876471149,  c_mLE=-0.4583160096,  c_m_ac=-0.1390582171,  c_d_wake=0.2111348057, Re_c=826060.5313),
    "q=5 AoA=20 (1)":  dict(q1=0.1814257563, c_l=1.183640516,   c_d_p=0.3035770853,  c_mLE=-0.4678587525,  c_m_ac=-0.1700606887,  c_d_wake=0.8191066808, Re_c=823188.6531),
}

print("--- Cross-check against lab4_analysis.m output ---")
print(f"{'Condition':16s} {'Quantity':8s} {'Python':>14s} {'MATLAB':>14s}  {'Match?'}")
for s, mvals in matlab_vals.items():
    d = cond[s]
    for key, mval in mvals.items():
        pval = d[key]
        tol = max(1e-6, 0.01 * abs(mval))
        ok = abs(pval - mval) <= tol
        print(f"{s:16s} {key:8s} {pval:14.6g} {mval:14.6g}  {'OK' if ok else '*** CHECK ***'}")
