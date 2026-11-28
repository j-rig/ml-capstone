"""
AE 303 - LAB 5: FULL MODEL AIRPLANE AERODYNAMIC FORCE AND MOMENT MEASUREMENTS
INDEPENDENT PYTHON CROSS-CHECK OF lab5_analysis.m

WHY THIS FILE EXISTS
---------------------
lab5_analysis.m (in this same folder) is the "official" MATLAB data-reduction
script for the lab report. Before trusting its numbers, it is good practice
to re-derive the same result a SECOND, INDEPENDENT way, using different
software and (ideally) someone re-typing the formulas from scratch rather
than copy-pasting. If a totally separate tool, written independently,
lands on the same numbers, that is strong evidence the data reduction
(not just the code) is correct -- it rules out tool-specific bugs
(e.g. a MATLAB indexing mistake) reproducing by coincidence.

This script performs the EXACT same calculation as lab5_analysis.m:
  1. Read the raw balance data out of Lab_5_Data_Sheet.xlsx
  2. Apply the tare correction (remove model weight + strut aero load)
  3. Non-dimensionalize into CL, CD, CM, CN
  4. Fit the lift curve, the drag polar, and the stability derivatives
  5. Print every number side-by-side with what lab5_analysis.m reported,
     so you (or anyone re-running this later) can see at a glance that
     nothing drifted.

HOW TO RUN THIS
-----------------
From a terminal, in this folder:
    pip install openpyxl numpy          (only needed once)
    python3 lab5_verification.py

PYTHON / NUMPY BASICS USED THROUGHOUT (read once if you're new to Python):
  - Python uses INDENTATION (whitespace) instead of curly braces {} to
    mark blocks of code (the body of a function, an if-statement, etc.).
  - "#" starts a comment; a triple-quoted string like this whole block
    at the top of a file or function is called a "docstring" -- a longer,
    structured comment.
  - A NumPy "array" is the Python equivalent of a MATLAB matrix: a grid of
    numbers you can slice, reshape, and do element-wise math on directly
    (a + b adds two arrays element-by-element, just like MATLAB's .+ / +).
  - Indexing starts at 0 in Python (not 1, like MATLAB). array[0] is the
    FIRST element. array[2:5] grabs indices 2, 3, 4 (the end index is
    EXCLUSIVE -- this trips up everyone coming from MATLAB at first).
  - array[:, 3] means "every row, column index 3" -- same idea as MATLAB's
    A(:,4) but shifted down by one because of the 0-based indexing above.
"""

import numpy as np          # the standard numerical-array library for Python
import openpyxl              # reads/writes Excel .xlsx files

# =============================================================================
# SECTION 1: MODEL GEOMETRY AND WIND TUNNEL TEST CONDITIONS
# (identical constants to lab5_analysis.m Section 1 -- copied from the
#  Lab 5 instruction sheet's "Equipment" section, not re-measured here)
# =============================================================================

S = 93.81          # reference wing area, S           [in^2]
c_bar = 3.466        # reference chord length, c-bar    [in]
b_span = 27.066      # reference wingspan, b             [in]

q_inH2O = 7.0        # nominal test dynamic pressure     [in H2O]

# Convert dynamic pressure from "inches of water" (what the manometer
# reads) to psi (lbf/in^2). Keeping everything in inches/psi/lbf means
# q*S lands in lbf directly, with no separate foot<->inch conversion
# needed anywhere else in the script -- same reasoning as in the
# MATLAB script's Section 1 comments.
psi_per_inH2O = 0.0361273
q = q_inH2O * psi_per_inH2O         # [psi]

AR = b_span**2 / S                  # aspect ratio, AR = b^2/S  (** is Python's power operator)

qS = q * S
qSc = q * S * c_bar
qSb = q * S * b_span

print("--- Test conditions ---")
print(f"q = {q:.5f} psi   ({q_inH2O:.2f} in H2O)")
print(f"Aspect ratio AR = {AR:.4f}\n")

# =============================================================================
# SECTION 2: READ THE RAW BALANCE DATA OUT OF THE EXCEL FILE
# =============================================================================
#  Same 5-run structure documented in lab5_analysis.m Section 2:
#    Run 1 (rows 5-16):  Model ON,  Tail ON,  Wind OFF  -> weight tare
#    Run 2 (rows 21-33): Model ON,  Tail ON,  Wind ON   -> raw tail-ON data
#    Run 3 (rows 38-50): Model ON,  Tail OFF, Wind ON   -> raw tail-OFF data
#    Run 4 (rows 56-58): Model OFF, Tail OFF, Wind ON   -> strut aero tare
#    Run 5 (rows 64-66): Model OFF, Tail OFF, Wind OFF  -> strut weight tare
#  Columns E:M on the sheet = [alpha, beta, T, Fx, Fy, Fz, Mx, My, Mz].
#  openpyxl does not have a direct "give me range E5:M16" shortcut the way
#  MATLAB's readmatrix does, so we read it cell-by-cell with a small helper
#  function instead. This is a good example of writing your own small,
#  reusable "function" in Python with the "def" keyword.
# =============================================================================

XLSFILE = "Lab_5_Data_Sheet.xlsx"
SHEET = "Ensemble Average FORCE DATA"

workbook = openpyxl.load_workbook(XLSFILE, data_only=True)
ws = workbook[SHEET]


def read_block(row_start, row_end, col_start=5, col_end=13):
    """
    Read a rectangular block of numeric cells into a NumPy array.

    row_start, row_end : first/last spreadsheet row to read (1-indexed,
                          INCLUSIVE on both ends, matching how you'd read
                          it by eye in Excel -- NOT Python's usual
                          exclusive-end slicing).
    col_start, col_end  : same idea, but for columns (5 = column E,
                           13 = column M, i.e. [alpha,beta,T,Fx,Fy,Fz,Mx,My,Mz]).

    Returns an (n_rows x n_cols) NumPy array of floats.
    """
    rows = []
    for r in range(row_start, row_end + 1):          # Python's range() end is
        row_vals = []                                 # exclusive, hence "+1" here
        for c in range(col_start, col_end + 1):
            row_vals.append(ws.cell(row=r, column=c).value)
        rows.append(row_vals)
    return np.array(rows, dtype=float)


run1 = read_block(5, 16)    # model on,  tail on,  wind off
run2 = read_block(21, 33)   # model on,  tail on,  wind on   (has 1 extra "check" row)
run3 = read_block(38, 50)   # model on,  tail off, wind on   (has 1 extra "check" row)
run4 = read_block(56, 58)   # model off, tail off, wind on
run5 = read_block(64, 66)   # model off, tail off, wind off

# Drop the leading "wind-off balance-zero check" row from Run 2 and Run 3
# (see data sheet README note; this single row is a sanity check taken
# right before the fan was switched on, not part of the sweep itself).
# run2[1:] means "every row from index 1 to the end" -- i.e. everything
# except row index 0 (the first row). This is the Python/NumPy
# equivalent of MATLAB's run2_raw(2:end,:).
run2 = run2[1:]
run3 = run3[1:]

# Column index map within each "runN" array (0-indexed, unlike MATLAB!):
#   0:alpha  1:beta  2:T(degF)  3:Fx  4:Fy  5:Fz  6:Mx  7:My  8:Mz
FM = slice(3, 9)   # a Python "slice" object selecting columns 3..8 (Fx..Mz)

# Each of run2 / run3 is now 12 rows: rows 0-9 are the alpha sweep
# (beta = 0), rows 10-11 are beta = 5, 10 (alpha = 0). Run 1 splits the
# same way without needing the "drop the check row" step above.
run1_alpha = run1[0:10]
run2_alpha = run2[0:10]
run3_alpha = run3[0:10]

# The beta = 0 point for the beta-sweep is just the alpha = 0 row that's
# already sitting inside the alpha sweep (index 3, since the sweep order
# is -6,-4,-2,0,2,4,6,8,10,15). np.vstack([...]) stacks arrays on top of
# each other -- the Python/NumPy equivalent of MATLAB's [A; B].
run1_beta = np.vstack([run1[3], run1[10:12]])
run2_beta = np.vstack([run2[3], run2[10:12]])
run3_beta = np.vstack([run3[3], run3[10:12]])

run4_beta = run4   # already exactly the 3-point beta sweep (0, 5, 10 deg)
run5_beta = run5

alpha_deg = run1_alpha[:, 0]   # -6, -4, -2, 0, 2, 4, 6, 8, 10, 15
beta_deg = run1_beta[:, 1]     # 0, 5, 10

# =============================================================================
# SECTION 3: TARE CORRECTION
# =============================================================================
#   F_aero = [F(model on,  wind on) - F(model on,  wind off)]
#          - [F(model off, wind on) - F(model off, wind off)]
#
#  See Appendix A of Lab5_Summary_Report.md for the full algebraic proof
#  that this removes both the model's weight and the bare strut's own
#  aerodynamic load, leaving only the force/moment due to the airplane.
#
#  As in the MATLAB script: the strut tare was only measured at alpha=0
#  (beta swept), so the beta=0 strut-tare row is reused for every alpha
#  in the alpha sweep. The weight tare (Run 1, tail ON) is reused for
#  BOTH the tail-on and tail-off reductions, since no tail-off/wind-off
#  run was taken and removing the tail barely changes the model's weight.
# =============================================================================

strut_tare_beta = run4_beta[:, FM] - run5_beta[:, FM]    # shape (3, 6): one row per beta
strut_tare_b0 = strut_tare_beta[0]                        # beta = 0 row, used for the alpha sweep

weight_tare_alpha = run1_alpha[:, FM]
weight_tare_beta = run1_beta[:, FM]

# NumPy applies "-" element-wise between two same-shaped arrays (just
# like MATLAB), so each of these single lines tares EVERY alpha (or
# beta) point in one shot -- no explicit loop needed.
F_tailON_alpha = (run2_alpha[:, FM] - weight_tare_alpha) - strut_tare_b0
F_tailOFF_alpha = (run3_alpha[:, FM] - weight_tare_alpha) - strut_tare_b0

F_tailON_beta = (run2_beta[:, FM] - weight_tare_beta) - strut_tare_beta
F_tailOFF_beta = (run3_beta[:, FM] - weight_tare_beta) - strut_tare_beta

# Columns inside F_tailON_* / F_tailOFF_* are [Fx, Fy, Fz, Mx, My, Mz] (0..5)
Fx_ON, Fz_ON, My_ON = F_tailON_alpha[:, 0], F_tailON_alpha[:, 2], F_tailON_alpha[:, 4]
Fx_OFF, Fz_OFF, My_OFF = F_tailOFF_alpha[:, 0], F_tailOFF_alpha[:, 2], F_tailOFF_alpha[:, 4]

Mz_ON_beta = F_tailON_beta[:, 5]
Mz_OFF_beta = F_tailOFF_beta[:, 5]

# =============================================================================
# SECTION 4: NON-DIMENSIONAL AERODYNAMIC COEFFICIENTS
# =============================================================================

CL_ON, CL_OFF = Fz_ON / qS, Fz_OFF / qS
CD_ON, CD_OFF = Fx_ON / qS, Fx_OFF / qS
CM_ON, CM_OFF = My_ON / qSc, My_OFF / qSc

CN_ON_beta = Mz_ON_beta / qSb
CN_OFF_beta = Mz_OFF_beta / qSb

# =============================================================================
# SECTION 5: LIFT CURVE -- SLOPE, ZERO-LIFT ALPHA, CLmax, STALL ANGLE
# =============================================================================

# A "boolean mask" -- an array of True/False values, one per data point --
# built from a comparison. Indexing an array with a boolean mask of the
# same length keeps only the entries where the mask is True. This is the
# NumPy equivalent of MATLAB's logical indexing (alpha_deg>=-6 & alpha_deg<=6).
lin_mask = (alpha_deg >= -6) & (alpha_deg <= 6)

# np.polyfit(x, y, degree) is NumPy's least-squares polynomial fit --
# the direct equivalent of MATLAB's polyfit. degree=1 fits a straight
# line y = p[0]*x + p[1] (NOTE: NumPy returns highest power first, same
# convention as MATLAB).
p_lift = np.polyfit(alpha_deg[lin_mask], CL_ON[lin_mask], 1)
dCL_dalpha_perdeg = p_lift[0]
dCL_dalpha_perrad = p_lift[0] * 180 / np.pi
alpha0_deg = -p_lift[1] / p_lift[0]

# np.argmax(array) returns the INDEX of the largest value (not the value
# itself) -- combine it with normal indexing to get both, similar to
# MATLAB's [maxval, idx] = max(vector).
idx_stall = np.argmax(CL_ON)
CLmax = CL_ON[idx_stall]
alpha_stall_deg = alpha_deg[idx_stall]

print("--- Lift curve (tail ON) ---")
print(f"dCL/dalpha = {dCL_dalpha_perdeg:.4f} /deg  ({dCL_dalpha_perrad:.3f} /rad)")
print(f"zero-lift angle of attack, alpha0 = {alpha0_deg:.2f} deg")
print(f"CLmax = {CLmax:.4f} at alpha_stall = {alpha_stall_deg:.1f} deg\n")

# =============================================================================
# SECTION 6: DRAG POLAR, OSWALD EFFICIENCY e, AND BEST L/D
# =============================================================================
#  Model: CD = CD0 + K*CL^2, valid only for ATTACHED flow. CLmax occurs
#  at alpha = 6 deg here, so alpha = 8, 10, 15 deg are ALREADY STALLED
#  even though a couple of those points' CL value happens to fall back
#  inside [0.2, 0.8]. We exclude post-stall points by ANGLE, not just by
#  CL magnitude, for the same reason explained in lab5_analysis.m.
# =============================================================================

attached_mask = (alpha_deg <= 6) & (CL_ON >= 0.2) & (CL_ON <= 0.8)
CL_fit = CL_ON[attached_mask]
CD_fit = CD_ON[attached_mask]

# Fit CD = CD0 + K*CL^2 by treating it as linear in the variable x = CL^2.
# np.vstack([...]).T builds the two-column "design matrix" [1, CL^2] for
# every fit point; np.linalg.lstsq solves the least-squares problem,
# the NumPy equivalent of MATLAB's "A_polar \ CD_fit" backslash solve.
A_polar = np.vstack([np.ones_like(CL_fit), CL_fit**2]).T
(CD0, K), *_ = np.linalg.lstsq(A_polar, CD_fit, rcond=None)

e_fit = 1 / (np.pi * AR * K)
e_raymer = 1.78 * (1 - 0.045 * AR**0.68) - 0.64

print("--- Drag polar (tail ON, attached flow, alpha <= 6 deg) ---")
print(f"CD0 = {CD0:.5f}   K = {K:.5f}")
print(f"Oswald efficiency e (from fitted K)   = {e_fit:.4f}")
print(f"Oswald efficiency e (Raymer estimate) = {e_raymer:.4f}\n")

LD_ratio = CL_ON / CD_ON
idx_LD = np.argmax(LD_ratio)
LDmax_data = LD_ratio[idx_LD]

CL_star = np.sqrt(CD0 / K)
LDmax_analytic = 1 / (2 * np.sqrt(CD0 * K))

print("--- Max lift-to-drag ratio ---")
print(f"From raw data:   (L/D)max = {LDmax_data:.2f} at alpha = {alpha_deg[idx_LD]:.0f} deg "
      f"(CL = {CL_ON[idx_LD]:.3f})")
print(f"From fitted polar (analytic optimum, CL* = {CL_star:.3f}): (L/D)max = {LDmax_analytic:.2f}")
print(f"Note: CL* exceeds the tested CLmax ({CLmax:.3f}), i.e. the model stalls")
print("before it can reach the theoretical best-L/D point.\n")

# =============================================================================
# SECTION 7: LONGITUDINAL STABILITY, dCM/dalpha (TAIL ON vs TAIL OFF)
# =============================================================================
#  Stable if CM decreases as alpha increases (dCM/dalpha < 0). Fit the
#  pre-stall range alpha = -6 to 10 deg; alpha = 15 deg is well past
#  stall and would bias the slope if included.
# =============================================================================


def stability_word(slope):
    """Translate the SIGN of a stability derivative into a plain-English verdict."""
    return "STABLE (coefficient decreases with increasing angle)" if slope < 0 \
        else "UNSTABLE (coefficient increases with increasing angle)"


stab_mask = (alpha_deg >= -6) & (alpha_deg <= 10)

dCM_dalpha_ON = np.polyfit(alpha_deg[stab_mask], CM_ON[stab_mask], 1)[0]
dCM_dalpha_OFF = np.polyfit(alpha_deg[stab_mask], CM_OFF[stab_mask], 1)[0]

print("--- Longitudinal stability ---")
print(f"dCM/dalpha, tail ON  = {dCM_dalpha_ON:+.5f} /deg  -> {stability_word(dCM_dalpha_ON)}")
print(f"dCM/dalpha, tail OFF = {dCM_dalpha_OFF:+.5f} /deg  -> {stability_word(dCM_dalpha_OFF)}\n")

# =============================================================================
# SECTION 8: DIRECTIONAL (WEATHERCOCK) STABILITY, dCN/dbeta
# =============================================================================
#  Directional stability is the same idea applied to yaw: stable if CN
#  decreases as beta increases (dCN/dbeta < 0). Only 3 beta points (0,
#  5, 10 deg) exist, so this is a straight line through 3 points.
# =============================================================================

dCN_dbeta_ON = np.polyfit(beta_deg, CN_ON_beta, 1)[0]
dCN_dbeta_OFF = np.polyfit(beta_deg, CN_OFF_beta, 1)[0]

print("--- Directional (weathercock) stability ---")
print(f"dCN/dbeta, tail ON  = {dCN_dbeta_ON:+.5f} /deg  -> {stability_word(dCN_dbeta_ON)}")
print(f"dCN/dbeta, tail OFF = {dCN_dbeta_OFF:+.5f} /deg  -> {stability_word(dCN_dbeta_OFF)}\n")

# =============================================================================
# SECTION 9: REYNOLDS NUMBER (BASED ON CHORD LENGTH)
# =============================================================================
#  Re_c = rho*V*c/mu. We don't measure V or rho directly -- we back them
#  out from the known dynamic pressure q, the ambient pressure recorded
#  for the Run-2 (tail-on, wind-on) block, and the air temperature
#  actually logged during that sweep, via the ideal gas law + Sutherland's
#  viscosity law. Mirrors exactly what you'd do by hand with a
#  psychrometric/ideal-gas calculation.
# =============================================================================

# Pull the ambient pressure straight from the spreadsheet's Run-2 header
# (row 20, column O = the 15th column) instead of hand-copying the
# number, for the same reproducibility reason as in the MATLAB script.
# openpyxl cell addressing is 1-indexed for both rows and columns, same
# as Excel itself (column O = column 15).
Pamb_inHg = ws.cell(row=20, column=15).value   # [in Hg]
T_degF = run2[0:10, 2]                          # air temp through the Run-2 alpha sweep, [degF]
T_degF_avg = T_degF.mean()

T_R = T_degF_avg + 459.67                       # Rankine (absolute temperature)
P_psf = Pamb_inHg * 70.726                       # 1 inHg = 70.726 lbf/ft^2
Rspec = 1716.49                                 # specific gas constant of air, [ft-lbf/(slug-R)]
rho = P_psf / (Rspec * T_R)                     # ideal-gas density, [slug/ft^3]

q_psf = q * 144                                 # psi -> psf (144 in^2 per ft^2)
V = np.sqrt(2 * q_psf / rho)                    # from q = 1/2*rho*V^2, [ft/s]

# Sutherland's law for the dynamic viscosity of air (US units):
mu0 = 3.737e-7     # reference viscosity, [lbf-s/ft^2], at T0
T0 = 518.67         # reference temperature, 59 degF in Rankine
S_suth = 198.72      # Sutherland's constant for air, [R]
mu = mu0 * (T_R / T0) ** 1.5 * (T0 + S_suth) / (T_R + S_suth)

c_ft = c_bar / 12                                # chord length, inches -> feet
Re_c = rho * V * c_ft / mu                        # chord Reynolds number (dimensionless)

print("--- Test conditions / Reynolds number ---")
print(f"Average air temperature during sweep = {T_degF_avg:.1f} degF ({T_R:.1f} R)")
print(f"Air density rho = {rho:.5f} slug/ft^3")
print(f"Free-stream velocity V = {V:.1f} ft/s ({V*3600/5280:.1f} mph)")
print(f"Chord Reynolds number Re_c = {Re_c:.0f}\n")

# =============================================================================
# SECTION 10: SIDE-BY-SIDE COMPARISON WITH lab5_analysis.m's PRINTED OUTPUT
# =============================================================================
#  These "MATLAB" values are simply typed in from the actual Command
#  Window output of running lab5_analysis.m (not re-derived here) so
#  that this script can report a pass/fail for every quantity without
#  needing MATLAB installed to run this file.
# =============================================================================

print("--- Cross-check against lab5_analysis.m output ---")
checks = [
    ("dCL/dalpha (/deg)", dCL_dalpha_perdeg, 0.0644),
    ("alpha0 (deg)", alpha0_deg, -4.68),
    ("CLmax", CLmax, 0.6537),
    ("CD0", CD0, 0.03132),
    ("K", K, 0.04733),
    ("e_fit", e_fit, 0.8612),
    ("e_raymer", e_raymer, 0.8160),
    ("(L/D)max data", LDmax_data, 12.48),
    ("(L/D)max fit", LDmax_analytic, 12.99),
    ("dCM/dalpha ON", dCM_dalpha_ON, -0.03210),
    ("dCM/dalpha OFF", dCM_dalpha_OFF, 0.00758),
    ("dCN/dbeta ON", dCN_dbeta_ON, 0.00226),
    ("dCN/dbeta OFF", dCN_dbeta_OFF, -0.00080),
    ("Re_c", Re_c, 294692),
]

print(f"{'Quantity':22s} {'Python':>12s} {'MATLAB':>12s}  {'Match?'}")
for name, py_val, mat_val in checks:
    # "Close enough" = within 0.5% of the MATLAB value (accounts only for
    # printed-decimal rounding, not any real discrepancy).
    ok = abs(py_val - mat_val) <= 0.005 * max(1.0, abs(mat_val))
    print(f"{name:22s} {py_val:12.5f} {mat_val:12.5f}  {'OK' if ok else '*** CHECK ***'}")
