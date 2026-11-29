"""
AE 303 - LAB 1: UNCERTAINTY ANALYSIS -- INDEPENDENT PYTHON CROSS-CHECK

WHY THIS FILE EXISTS
---------------------
lab1_analysis.m (in this same folder) is the "official" MATLAB data-reduction
script for the lab report. Before trusting its numbers, it is good practice
to re-derive the same result a SECOND, INDEPENDENT way, reading the SAME
transcribed raw-data CSV directly.

HOW TO RUN THIS
-----------------
From a terminal, in this folder:
    pip install --break-system-packages numpy scipy   (once)
    python3 lab1_verification.py
"""

import csv
import numpy as np
from scipy import stats

R_air = 287.058
rho_Hg = 13595
g_std = 9.80665
lat_SD = 32.7157

res_P_inHg = 0.01
res_T_degF = 0.1
conf_level = 0.95

grav_lat_rows = np.array([30, 32, 34, 36])
grav_read_cols = np.array([28, 29, 30])
grav_table = np.array([
    [0.038, 0.040, 0.041],
    [0.034, 0.035, 0.036],
    [0.029, 0.030, 0.031],
    [0.024, 0.025, 0.026],
])

temp_T_rows = np.array([80, 82, 84, 86])
temp_read_cols = np.array([28, 29, 30, 31])
temp_table = np.array([
    [0.130, 0.135, 0.139, 0.144],
    [0.135, 0.140, 0.145, 0.149],
    [0.140, 0.145, 0.150, 0.155],
    [0.145, 0.150, 0.155, 0.161],
])

# Collapse the gravity table to a 1-D function of reading, at the fixed
# San Diego latitude (same simplification as the MATLAB script).
grav_at_SD = np.array([np.interp(lat_SD, grav_lat_rows, grav_table[:, j]) for j in range(3)])


def temp_corr_2d(reading, temp):
    """Bilinear interpolation on the temperature-correction table."""
    # interpolate across reading for each of the 4 temp rows, then across temp
    row_vals = [np.interp(reading, temp_read_cols, temp_table[i, :]) for i in range(4)]
    return np.interp(temp, temp_T_rows, row_vals)


# =============================================================================
# READ RAW DATA
# =============================================================================

groups = {}
with open("lab1_raw_data.csv") as f:
    for row in csv.DictReader(f):
        g = int(row["group"])
        groups.setdefault(g, {"P": [], "T": []})
        groups[g]["P"].append(float(row["barometer_inHg"]))
        groups[g]["T"].append(float(row["thermometer_F"]))

results = {}
for g, d in sorted(groups.items()):
    P_raw = np.array(d["P"])
    T_raw = np.array(d["T"])
    n = len(P_raw)

    grav_corr = np.interp(P_raw, grav_read_cols, grav_at_SD)
    temp_corr = np.array([temp_corr_2d(p, t) for p, t in zip(P_raw, T_raw)])
    P_corr = P_raw - grav_corr - temp_corr

    nu = n - 1
    t_val = stats.t.ppf(1 - (1 - conf_level) / 2, nu)

    P_bar, S_P = P_corr.mean(), P_corr.std(ddof=1)
    S_Pbar = S_P / np.sqrt(n)
    T_bar, S_T = T_raw.mean(), T_raw.std(ddof=1)
    S_Tbar = S_T / np.sqrt(n)

    P_bar_Pa = rho_Hg * g_std * (P_bar * 0.0254)
    T_bar_K = (T_bar - 32) * 5 / 9 + 273.15
    rho_bar = P_bar_Pa / (R_air * T_bar_K)

    dP_Pa_per_inHg = rho_Hg * g_std * 0.0254
    dT_K_per_degF = 5 / 9
    drho_dP = 1 / (R_air * T_bar_K)
    drho_dT = -P_bar_Pa / (R_air * T_bar_K ** 2)

    dP_onetime_Pa = t_val * S_P * dP_Pa_per_inHg
    dT_onetime_K = t_val * S_T * dT_K_per_degF
    drho_onetime = np.sqrt((drho_dP * dP_onetime_Pa) ** 2 + (drho_dT * dT_onetime_K) ** 2)

    dP_ensavg_Pa = t_val * S_Pbar * dP_Pa_per_inHg
    dT_ensavg_K = t_val * S_Tbar * dT_K_per_degF
    drho_ensavg = np.sqrt((drho_dP * dP_ensavg_Pa) ** 2 + (drho_dT * dT_ensavg_K) ** 2)

    results[g] = dict(n=n, P_bar=P_bar, S_P=S_P, T_bar=T_bar, S_T=S_T,
                        rho_bar=rho_bar, drho_onetime=drho_onetime, drho_ensavg=drho_ensavg)
    print(f"Group {g} (n={n:2d}): T={T_bar:.2f}+/-{t_val*S_T:.3f} degF  "
          f"P_corr={P_bar:.5f}+/-{t_val*S_P:.4f} inHg  rho={rho_bar:.5f}+/-{drho_onetime:.5f} kg/m^3")
print()

# =============================================================================
# SIDE-BY-SIDE COMPARISON WITH lab1_analysis.m's OUTPUT
# Typed in from matlab_check_values.txt, written by lab1_analysis.m's own run.
# =============================================================================

matlab_vals = {
    1: dict(P_bar=29.42081969, S_P=0.05193340646, T_bar=82.06666667, S_T=0.1322875656,
            rho_bar=1.15319564, drho_onetime=0.004738833326, drho_ensavg=0.001579611109),
    2: dict(P_bar=29.44231808, S_P=0.01079294109, T_bar=81.88888889, S_T=0.5158595847,
            rho_bar=1.15441714, drho_onetime=0.002717059179, drho_ensavg=0.000905686393),
    3: dict(P_bar=29.41198798, S_P=0.04916771534, T_bar=81.54545455, S_T=0.3587858313,
            rho_bar=1.153959707, drho_onetime=0.004623853422, drho_ensavg=0.001394144262),
}

print("--- Cross-check against lab1_analysis.m output ---")
for g in sorted(results):
    r, m = results[g], matlab_vals[g]
    for key in ["P_bar", "S_P", "T_bar", "S_T", "rho_bar", "drho_onetime", "drho_ensavg"]:
        pval, mval = r[key], m[key]
        tol = max(1e-8, 0.01 * abs(mval))
        ok = abs(pval - mval) <= tol
        print(f"Group {g} {key:14s} Python={pval:14.8g}  MATLAB={mval:14.8g}  {'OK' if ok else '*** CHECK ***'}")
