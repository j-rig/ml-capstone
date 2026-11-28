"""
AE 303 - LAB 2: TEST SECTION FLOW UNIFORMITY -- INDEPENDENT PYTHON CROSS-CHECK

WHY THIS FILE EXISTS
---------------------
lab2_analysis.m (in this same folder) is the "official" MATLAB data-reduction
script for the lab report. Before trusting its numbers, it is good practice
to re-derive the same result a SECOND, INDEPENDENT way, reading the SAME raw
.xlsx file directly.

HOW TO RUN THIS
-----------------
From a terminal, in this folder:
    pip install --break-system-packages openpyxl numpy   (once)
    python3 lab2_verification.py
"""

import numpy as np
import openpyxl

xlsfile = "Lab 2 Data Fall 2026.xlsx"
wb = openpyxl.load_workbook(xlsfile, data_only=True, read_only=True)

sheets = ["0 in H20 Test", "2 in H20 Test", "5 in H20 Test"]
n_samp = 600
static_port = 7              # 1-indexed port number
total_ports = [p for p in range(1, 36) if p != static_port]   # 34 tubes

Rspec, mu0, T0, Ssuth = 1716.49, 3.737e-7, 518.67, 198.72
conv_threshold_pct = 0.005

tun = {}
for name in sheets:
    ws = wb[name]
    Pamb_inHg = ws.cell(row=1, column=7).value
    Ttunnel_F = ws.cell(row=1, column=16).value

    rows = list(ws.iter_rows(min_row=3, max_row=602, min_col=2, max_col=38, values_only=True))
    raw = np.array(rows, dtype=float)   # 600 x 37; col idx j (0-based) = port (j+1) for j<35, then port61, port62

    print(f"Read {name:16s} P_amb={Pamb_inHg:.2f} inHg, T_tunnel={Ttunnel_F:.2f} degF")
    tun[name] = dict(Pamb_inHg=Pamb_inHg, Ttunnel_F=Ttunnel_F, raw=raw)
print()

for name in sheets:
    d = tun[name]
    raw = d["raw"]
    Ps_series = raw[:, static_port - 1]                       # port 7, 0-indexed col 6
    total_cols = [p - 1 for p in total_ports]                  # 0-indexed columns for ports 1-6,8-35
    q_series = raw[:, total_cols] - Ps_series[:, None]          # 600 x 34
    q_k = q_series.mean(axis=0)                                  # 34,
    q_hat = q_k.mean()

    Ps_mean_psi = Ps_series.mean()
    P_abs_psf = d["Pamb_inHg"] * 70.726 + Ps_mean_psi * 144
    T_R = d["Ttunnel_F"] + 459.67
    rho = P_abs_psf / (Rspec * T_R)
    mu = mu0 * (T_R / T0) ** 1.5 * (T0 + Ssuth) / (T_R + Ssuth)

    q_hat_psf = q_hat * 144
    V_hat = np.sqrt(2 * max(q_hat_psf, 0) / rho)
    ReL = rho * V_hat / mu

    q_inlet = raw[:, 36].mean() - raw[:, 35].mean()   # col 36 (0-idx)=port62 total, col35=port61 static

    # --- Convergence test ---
    qhat_series = q_series.mean(axis=1)   # 600,  spatial average at each sample
    running_mean = np.cumsum(qhat_series) / np.arange(1, n_samp + 1)
    pct_conv = np.abs(np.diff(running_mean) / running_mean[:-1]) * 100

    below = pct_conv < conv_threshold_pct
    N_converged = None
    for i in range(len(below) - 4):
        if below[i:i+5].all():
            N_converged = i + 2   # +1 for the same offset as MATLAB, +1 for 0->1-indexing
            break

    d.update(q_hat=q_hat, V_hat=V_hat, ReL=ReL, q_inlet=q_inlet, N_converged=N_converged)
    nc_str = "NaN" if N_converged is None else str(N_converged)
    print(f"{name:16s} q_hat={q_hat:+.6f} psi  V_hat={V_hat:7.3f} ft/s  ReL={ReL:.2e} /ft  "
          f"(rake vs inlet q: {q_hat:.6f} vs {q_inlet:.6f})  N_converged={nc_str}")
print()

# =============================================================================
# SIDE-BY-SIDE COMPARISON WITH lab2_analysis.m's OUTPUT
# Typed in from matlab_check_values.txt, written by lab2_analysis.m's own run.
# =============================================================================

matlab_vals = {
    "0 in H20 Test": dict(q_hat=-0.0001234393137, V_hat=0.0,          ReL=0.0,            N_converged=None),
    "2 in H20 Test": dict(q_hat=0.07350163833,    V_hat=97.03266404,  ReL=564441.5303,    N_converged=19),
    "5 in H20 Test": dict(q_hat=0.1848422353,     V_hat=154.8638933,  ReL=881341.5071,    N_converged=34),
}

print("--- Cross-check against lab2_analysis.m output ---")
for name in sheets:
    d, m = tun[name], matlab_vals[name]
    for key in ["q_hat", "V_hat", "ReL"]:
        pval, mval = d[key], m[key]
        tol = max(1e-8, 0.01 * abs(mval))
        ok = abs(pval - mval) <= tol
        print(f"{name:16s} {key:6s} Python={pval:14.6g}  MATLAB={mval:14.6g}  {'OK' if ok else '*** CHECK ***'}")
    ok_n = d["N_converged"] == m["N_converged"]
    print(f"{name:16s} {'N_conv':6s} Python={str(d['N_converged']):>14s}  MATLAB={str(m['N_converged']):>14s}  {'OK' if ok_n else '*** CHECK ***'}")
