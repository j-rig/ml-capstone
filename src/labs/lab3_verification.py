"""
AE 303 - LAB 3: TURBULENCE SPHERE -- INDEPENDENT PYTHON CROSS-CHECK

WHY THIS FILE EXISTS
---------------------
lab3_analysis.m (in this same folder) is the "official" MATLAB data-reduction
script for the lab report. Before trusting its numbers, it is good practice
to re-derive the same result a SECOND, INDEPENDENT way, reading the SAME raw
.xlsx file directly. If a totally separate tool lands on the same numbers,
that is strong evidence the data reduction (not just the code) is correct.

HOW TO RUN THIS
-----------------
From a terminal, in this folder:
    pip install --break-system-packages openpyxl numpy scipy   (once)
    python3 lab3_verification.py

PYTHON / NUMPY BASICS USED THROUGHOUT (read once if new to Python):
  - Indexing starts at 0 in Python, 1 in MATLAB/Excel.
  - np.interp(xq, x, fp) requires x to be INCREASING; MATLAB's interp1 does
    not have that restriction, which is why the ratio array gets sorted
    (and reversed) before either tool looks up the critical Re crossing.
"""

import numpy as np
import openpyxl

xlsfile = "Lab 3 Data_Fall_2026.xlsx"
wb = openpyxl.load_workbook(xlsfile, data_only=True, read_only=True)

# =============================================================================
# SECTION 1: CONSTANTS (identical to lab3_analysis.m Section 1 -- see that
# script's header comments for the port-assignment discrepancy and the
# Figure-2-digitization assumption this reuses)
# =============================================================================

sphere_names = ["4 in Sphere", "4.987 in Sphere", "6 in Sphere"]
D_in = [4.0, 4.987, 6.0]

ratio_critical = 1.220
Re_c_freeair = 3.85e5

TF_digitized = np.array([1.0, 1.2, 1.4, 1.6, 1.8, 2.0, 2.2, 2.4, 2.6, 2.8, 3.0])
pctTurb_digitized = np.array([0.0, 0.22, 0.45, 0.65, 0.85, 1.05, 1.30, 1.55, 1.78, 2.05, 2.35])

n_q, n_samp = 15, 800
Rspec, mu0, T0, Ssuth = 1716.49, 3.737e-7, 518.67, 198.72

# =============================================================================
# SECTION 2: READ AND REDUCE EACH SPHERE'S DATA
# =============================================================================
# Port map (per the data file's own README, verified against the numbers --
# see the .m script): port 1=static, port 2=total, port 4=stagnation,
# port 3=aft (4-hole averaged).

sph = {}
for name, D in zip(sphere_names, D_in):
    ws = wb[name]
    Tamb_F = ws.cell(row=1, column=3).value    # row 1 = "T_amb (deg F)"
    Pamb_inHg = ws.cell(row=2, column=3).value  # row 2 = "P_amb (in Hg)"

    q_meas = np.zeros(n_q); dP = np.zeros(n_q); T_test = np.zeros(n_q)
    for i in range(n_q):
        row0 = 7 + i * 4   # first of this q-setting's 4 port rows (1-indexed Excel row)
        T_test[i] = ws.cell(row=row0, column=3).value

        P = np.zeros(4)
        for p in range(4):
            r = row0 + p
            samples = [c.value for c in next(ws.iter_rows(min_row=r, max_row=r, min_col=5, max_col=804))]
            P[p] = np.nanmean(np.array(samples, dtype=float))

        q_meas[i] = P[1] - P[0]   # total - static
        dP[i] = P[3] - P[2]       # stagnation - aft

    print(f"{name:16s} wind-off check: q_meas={q_meas[0]:.6f} psi, dP={dP[0]:.6f} psi")

    # Drop the q-setting #1 (nominal q=0) wind-off calibration point --
    # same treatment as lab3_analysis.m, for the same reason (dividing by
    # a near-zero measured q makes the ratio meaningless there).
    q_meas, dP, T_test = q_meas[1:], dP[1:], T_test[1:]

    ratio = dP / q_meas
    T_R = T_test + 459.67
    P_psf = Pamb_inHg * 70.726
    rho = P_psf / (Rspec * T_R)
    q_psf = q_meas * 144
    V = np.sqrt(2 * q_psf / rho)
    mu = mu0 * (T_R / T0) ** 1.5 * (T0 + Ssuth) / (T_R + Ssuth)
    Re = rho * V * (D / 12) / mu

    sph[name] = dict(D=D, Tamb_F=Tamb_F, Pamb_inHg=Pamb_inHg, ratio=ratio, Re=Re)
    print(f"{name:16s} D={D:.3f} in, T_amb={Tamb_F:.1f} degF, P_amb={Pamb_inHg:.2f} inHg")
print()

# =============================================================================
# SECTION 3: CRITICAL REYNOLDS NUMBER PER SPHERE
# =============================================================================

for name in sphere_names:
    d = sph[name]
    order = np.argsort(d["ratio"])          # ascending ratio...
    ratio_sorted = d["ratio"][order]
    Re_sorted = d["Re"][order]
    # np.interp requires an INCREASING x array; ratio is naturally
    # decreasing with Re, so sorting ascending-by-ratio also reverses Re.
    d["Re_critical"] = np.interp(ratio_critical, ratio_sorted, Re_sorted)

Re_critical_all = np.array([sph[n]["Re_critical"] for n in sphere_names])
Re_tunnel = Re_critical_all.mean()
TF = Re_c_freeair / Re_tunnel

print("--- Critical Reynolds number per sphere ---")
for name in sphere_names:
    print(f"{name:16s} Re_critical = {sph[name]['Re_critical']:.0f}")
print(f"Averaged tunnel Re_critical (Re_tunnel) = {Re_tunnel:.0f}")
print(f"Turbulence Factor, TF = {TF:.4f}\n")

pct_turb = np.interp(TF, TF_digitized, pctTurb_digitized)
print(f"--- Estimated turbulence intensity --- TF={TF:.4f} -> {pct_turb:.2f}%\n")

# =============================================================================
# SECTION 4: SIDE-BY-SIDE COMPARISON WITH lab3_analysis.m's OUTPUT
# =============================================================================
# Typed in from matlab_check_values.txt, written by lab3_analysis.m's own run.

matlab_vals = {
    "4 in Sphere":     254103.7011,
    "4.987 in Sphere": 285839.2411,
    "6 in Sphere":     276905.0074,
}
matlab_Re_tunnel = 272282.6499
matlab_TF = 1.413971842
matlab_pct_turb = 0.4648151844

print("--- Cross-check against lab3_analysis.m output ---")
for name, mval in matlab_vals.items():
    pval = sph[name]["Re_critical"]
    ok = abs(pval - mval) <= 0.01 * mval
    print(f"{name:16s} Re_critical  Python={pval:12.4f}  MATLAB={mval:12.4f}  {'OK' if ok else '*** CHECK ***'}")

for label, pval, mval in [
    ("Re_tunnel", Re_tunnel, matlab_Re_tunnel),
    ("TF", TF, matlab_TF),
    ("pct_turb", pct_turb, matlab_pct_turb),
]:
    ok = abs(pval - mval) <= 0.01 * abs(mval)
    print(f"{label:16s}              Python={pval:12.4f}  MATLAB={mval:12.4f}  {'OK' if ok else '*** CHECK ***'}")
