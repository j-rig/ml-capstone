%% ========================================================================
%  AE 303 - LAB 5: FULL MODEL AIRPLANE AERODYNAMIC FORCE AND MOMENT
%  MEASUREMENTS
%
%  This script is written as a TEACHING TOOL as well as a working data
%  reduction program. If you have never used MATLAB before, read the
%  comments -- they explain not only WHAT each line does but WHY it is
%  there, and they call out basic MATLAB syntax as it is introduced.
%
%  WHAT THIS SCRIPT DOES (high level):
%    1. Loads the raw balance data recorded in Lab_5_Data_Sheet.xlsx
%    2. Removes ("tares out") the weight of the model and the
%       aerodynamic load on the bare support strut, leaving only the
%       aerodynamic force/moment that the AIRPLANE itself produces.
%    3. Converts the tared forces/moments into non-dimensional
%       aerodynamic coefficients (CL, CD, CM, CN).
%    4. Extracts the engineering numbers the lab asks for: lift slope,
%       zero-lift angle of attack, CLmax/stall angle, the drag polar
%       (CD0, K, Oswald efficiency e), best L/D, and the static
%       longitudinal/directional stability derivatives dCM/dalpha and
%       dCN/dbeta, each with the tail ON and the tail OFF.
%    5. Plots everything the lab report asks for.
%
%  Companion documents (same folder):
%    - Lab5_Summary_Report.md   : the written lab report (numbers below
%                                  are reproduced and discussed there)
%    - Lab5_Study_Guide.md      : plain-language walkthrough of the
%                                  theory, the data, and this code
%
%  MATLAB BASICS USED THROUGHOUT THIS SCRIPT (read this once):
%    - A "%" starts a comment; MATLAB ignores everything after it.
%    - A "%%" starts a new "cell" / section (Editor shows a divider);
%      purely organizational, has no effect on how the code runs.
%    - "a = 5;"   assigns 5 to variable a. The trailing ";" SUPPRESSES
%      printing the result to the Command Window. Leave off the ";" if
%      you want MATLAB to echo the value (useful for debugging).
%    - MATLAB's basic data type is the MATRIX (a 2-D array of numbers).
%      A single number is just a 1x1 matrix. A column of 10 numbers is
%      a 10x1 matrix. Operations like "+", "-", "./" , ".^" done with a
%      DOT in front (.*  ./  .^) are ELEMENT-WISE, i.e. applied to every
%      entry of the matrix independently -- this is how we process an
%      entire sweep of alpha values in one line instead of a loop.
%    - Indexing uses PARENTHESES and starts at 1 (not 0): v(1) is the
%      first element of vector v. v(2:4) grabs elements 2 through 4.
%      A(:,3) means "all rows, column 3" of matrix A.
% =========================================================================

clear;      % wipe all variables from the workspace (start clean)
clc;        % clear the Command Window text
close all;  % close any open figure windows from a previous run

%% ------------------------------------------------------------------------
%  SECTION 1: MODEL GEOMETRY AND WIND TUNNEL TEST CONDITIONS
%  (taken directly from the Lab 5 instruction sheet, "Equipment" section)
% -------------------------------------------------------------------------

% Reference quantities for the DC-6B wind tunnel model. Keeping these as
% named variables (instead of typing the numbers everywhere) means the
% whole script is instantly reusable for a different model/test.
S     = 93.81;      % reference (wing planform) area, S,       [in^2]
c_bar = 3.466;       % reference chord length, c-bar,           [in]
b     = 27.066;      % reference wingspan, b,                   [in]

% Free-stream dynamic pressure the tunnel operator held constant during
% the run, as read on the water manometer. Units are "inches of water."
q_inH2O = 7.0;        % nominal test dynamic pressure, q,        [in H2O]

% ---- Unit conversion note (read this if you are unsure about units) ----
% The balance reports forces in POUNDS (lbf) and moments in POUND-INCHES
% (lbf-in). To get a dimensionless coefficient such as C_L = L/(q*S) the
% units of q*S must come out in lbf. If we convert q to PSI (lbf/in^2)
% and keep S in in^2, then q*S is automatically in lbf -- no need to
% juggle feet vs. inches anywhere else in the script. That is why we
% convert q from "inches of water" straight to psi below.
%
% 1 inch of water = 0.0361273 psi (standard conversion, water at the
% temperature that gives maximum density -- the same factor used by
% every wind-tunnel manometer scale).
psi_per_inH2O = 0.0361273;
q = q_inH2O * psi_per_inH2O;      % dynamic pressure, q,  [lbf/in^2 = psi]

% Convenience products that appear in every coefficient formula. We
% compute them once here instead of re-typing "q*S" fifty times below.
qS  = q * S;            % [lbf]      -- normalizes forces (CL, CD)
qSc = q * S * c_bar;     % [lbf-in]   -- normalizes pitching moment (CM)
qSb = q * S * b;         % [lbf-in]   -- normalizes yawing moment (CN)

% Aspect ratio, AR = b^2 / S, needed for the Oswald efficiency factor.
AR = b^2 / S;

fprintf('--- Test conditions ---\n');
fprintf('q = %.5f psi   (%.2f in H2O)\n', q, q_inH2O);
fprintf('Aspect ratio AR = %.4f\n\n', AR);

%% ------------------------------------------------------------------------
%  SECTION 2: READ THE RAW BALANCE DATA FROM THE EXCEL FILE
% -------------------------------------------------------------------------
%  The data sheet has FIVE blocks (one per "Run" in the lab procedure
%  table), each a little table of:
%     columns E:M  =  alpha(deg), beta(deg), T(degF), Fx, Fy, Fz,
%                      Mx, My, Mz        (forces in lbf, moments in lbf-in)
%  stacked on the sheet "Ensemble Average FORCE DATA". We read each
%  block with READMATRIX, telling it exactly which spreadsheet cells to
%  grab (found by opening the file and looking at the layout).
%
%  Run 1: Model ON,  Tail ON,  Wind OFF   -> weight tare (alpha & beta sweep)
%  Run 2: Model ON,  Tail ON,  Wind ON    -> raw tail-ON aero data
%  Run 3: Model ON,  Tail OFF, Wind ON    -> raw tail-OFF aero data
%  Run 4: Model OFF, Tail OFF, Wind ON    -> strut aero tare (beta sweep only)
%  Run 5: Model OFF, Tail OFF, Wind OFF   -> strut weight tare (beta sweep only)
%
%  (Run 2 and Run 3 each have one extra leading row that is a "wind off"
%  balance-zero check recorded at alpha=0, beta=0; we discard that row --
%  it is a sanity check, not sweep data, and Run 1 already gives us the
%  full wind-off tare curve.)
% -------------------------------------------------------------------------

xlsfile = 'Lab_5_Data_Sheet.xlsx';
sheet   = 'Ensemble Average FORCE DATA';

% readmatrix(file, 'Sheet', sheetname, 'Range', 'A1:B2') reads exactly the
% rectangular block of cells you specify, as a plain numeric matrix.
run1_raw = readmatrix(xlsfile, 'Sheet', sheet, 'Range', 'E5:M16');   % 10 alpha rows + beta=5,10
run2_raw = readmatrix(xlsfile, 'Sheet', sheet, 'Range', 'E21:M33');  % check row + 10 alpha + beta=5,10
run3_raw = readmatrix(xlsfile, 'Sheet', sheet, 'Range', 'E38:M50');  % check row + 10 alpha + beta=5,10
run4_raw = readmatrix(xlsfile, 'Sheet', sheet, 'Range', 'E56:M58');  % beta = 0, 5, 10 @ alpha=0
run5_raw = readmatrix(xlsfile, 'Sheet', sheet, 'Range', 'E64:M66');  % beta = 0, 5, 10 @ alpha=0

% Each "_raw" matrix has columns, in order:
%   1:alpha  2:beta  3:T(degF)  4:Fx  5:Fy  6:Fz  7:Mx  8:My  9:Mz
% We will refer to columns 4:9 ("the force/moment block") a lot, so
% define a small helper index for readability.
FM = 4:9;   % column indices of [Fx Fy Fz Mx My Mz] within a "_raw" block

% Drop the leading "wind-off check" row from Run 2 and Run 3 (row 1 of
% each block). MATLAB row-removal is done by just re-indexing starting
% at row 2: A(2:end, :) means "all rows from 2 to the last one, every column".
run2_raw = run2_raw(2:end, :);
run3_raw = run3_raw(2:end, :);

% Now each of run2_raw / run3_raw is 12 rows: rows 1-10 are the alpha
% sweep (beta = 0), rows 11-12 are beta = 5 and beta = 10 (alpha = 0).
% Split them into an "alpha sweep" piece and a "beta sweep" piece.
% Run 1 only has the alpha sweep from row 1-10 plus beta=5,10 at rows 11-12
% as well (no leading check row to begin with), so it splits the same way.

alpha_sweep_rows = 1:10;   % rows holding the alpha = -6...15 (deg), beta=0 data
beta_extra_rows  = 11:12;  % rows holding beta = 5, 10 (deg),   alpha=0 data

run1_alpha = run1_raw(alpha_sweep_rows, :);
run2_alpha = run2_raw(alpha_sweep_rows, :);
run3_alpha = run3_raw(alpha_sweep_rows, :);

% For the BETA sweep we need three points: beta = 0, 5, 10 (all at
% alpha = 0). The beta=0 point is simply the alpha=0 row that is
% already sitting inside the alpha sweep (row 4 of the 10, since the
% sweep order is -6,-4,-2,0,2,4,6,8,10,15). We "vertically stack" that
% row on top of the two extra beta=5,10 rows using square brackets --
% in MATLAB, [A; B] stacks matrices/rows A and B on top of each other.
alpha0_row_idx = 4;   % position of alpha = 0 within the 10-point sweep

run1_beta = [run1_raw(alpha0_row_idx, :); run1_raw(beta_extra_rows, :)];
run2_beta = [run2_raw(alpha0_row_idx, :); run2_raw(beta_extra_rows, :)];
run3_beta = [run3_raw(alpha0_row_idx, :); run3_raw(beta_extra_rows, :)];

% Run 4 and Run 5 are already exactly the 3-point beta sweep (0,5,10 deg).
run4_beta = run4_raw;
run5_beta = run5_raw;

% The independent variables we will plot against:
alpha_deg = run1_alpha(:, 1);   % column vector, -6:...:15 (deg)
beta_deg  = run1_beta(:, 2);    % column vector, 0, 5, 10 (deg)

%% ------------------------------------------------------------------------
%  SECTION 3: TARE CORRECTION
% -------------------------------------------------------------------------
%  The balance reads TOTAL force, which includes things we do NOT want:
%    - the dead weight of the model (and, for the alpha/beta sweep, how
%      that weight projects onto each balance axis as the model tips)
%    - the aerodynamic load blown onto the bare support strut
%  The lab manual's tare equation removes both:
%
%     F_aero = [F(model on, wind on)  - F(model on,  wind off)]
%            - [F(model off, wind on) - F(model off, wind off)]
%             \_____________________/   \______________________/
%               removes model WEIGHT       removes STRUT's own
%               (first bracket)             weight, leaving only the
%                                            strut's AERO load (2nd
%                                            bracket), which is then
%                                            subtracted off too.
%
%  A full algebraic proof that this equation is correct is given in the
%  Appendix of Lab5_Summary_Report.md.
%
%  Practical note: this lab only measured "model off" (Runs 4 & 5) at
%  alpha = 0 (see Data Sheet note #3: the rear-strut length barely
%  changes with alpha, so its aerodynamic load is assumed independent
%  of alpha and we reuse the beta=0 strut-tare value for every alpha in
%  the sweep). "Model on, wind off" was likewise only measured with the
%  TAIL ON (Run 1) -- we use that single weight-tare curve for BOTH the
%  tail-on and tail-off reductions, since removing the tail changes the
%  model's weight by a negligible amount.
% -------------------------------------------------------------------------

% --- Strut ("model off") tare, a function of beta only ---
% run4_beta/run5_beta columns FM = [Fx Fy Fz Mx My Mz]
strut_tare_beta = run4_beta(:, FM) - run5_beta(:, FM);   % 3x6, one row per beta

% The alpha-sweep was run entirely at beta = 0, so the strut tare that
% applies to every alpha point is simply row 1 (beta = 0) of the table
% above. strut_tare_beta(1,:) means "row 1, every column".
strut_tare_b0 = strut_tare_beta(1, :);   % 1x6 row vector

% --- Weight ("wind off") tare, from Run 1, used for BOTH configurations ---
weight_tare_alpha = run1_alpha(:, FM);   % 10x6, one row per alpha
weight_tare_beta  = run1_beta(:, FM);    % 3x6,  one row per beta

% --- Apply the full tare equation ---
% Because MATLAB applies "-" element-wise to matrices of the same size,
% these single lines correct EVERY alpha (or beta) point at once --
% no for-loop needed.
F_tailON_alpha  = (run2_alpha(:, FM) - weight_tare_alpha) - strut_tare_b0;
F_tailOFF_alpha = (run3_alpha(:, FM) - weight_tare_alpha) - strut_tare_b0;

F_tailON_beta   = (run2_beta(:, FM) - weight_tare_beta) - strut_tare_beta;
F_tailOFF_beta  = (run3_beta(:, FM) - weight_tare_beta) - strut_tare_beta;

% Pull out individual force/moment columns by name for clarity further
% down (column order inside F is [Fx Fy Fz Mx My Mz], see FM above).
Fx_ON  = F_tailON_alpha(:,1);  Fz_ON  = F_tailON_alpha(:,3);  My_ON  = F_tailON_alpha(:,5);
Fx_OFF = F_tailOFF_alpha(:,1); Fz_OFF = F_tailOFF_alpha(:,3); My_OFF = F_tailOFF_alpha(:,5);

Mz_ON_beta  = F_tailON_beta(:,6);
Mz_OFF_beta = F_tailOFF_beta(:,6);

%% ------------------------------------------------------------------------
%  SECTION 4: NON-DIMENSIONAL AERODYNAMIC COEFFICIENTS
% -------------------------------------------------------------------------
%   C_L = Fz / (q S)         lift coefficient
%   C_D = Fx / (q S)         drag coefficient
%   C_M = My / (q S c_bar)   pitching-moment coefficient
%   C_N = Mz / (q S b)       yawing-moment coefficient
% (directly from the lab's "Theory" section)
% -------------------------------------------------------------------------

CL_ON  = Fz_ON  / qS;     CL_OFF  = Fz_OFF  / qS;
CD_ON  = Fx_ON  / qS;     CD_OFF  = Fx_OFF  / qS;
CM_ON  = My_ON  / qSc;    CM_OFF  = My_OFF  / qSc;

CN_ON_beta  = Mz_ON_beta  / qSb;
CN_OFF_beta = Mz_OFF_beta / qSb;

%% ------------------------------------------------------------------------
%  SECTION 5: LIFT CURVE -- SLOPE, ZERO-LIFT ALPHA, CLmax, STALL ANGLE
% -------------------------------------------------------------------------

% The lift curve is only a STRAIGHT LINE before the wing starts to
% stall. From the data, CL keeps rising smoothly from alpha=-6 to +6 deg
% and then falls off -> stall happens between 6 and 8 deg. We fit the
% line using only the pre-stall points, alpha = -6...6 deg.
lin_mask = (alpha_deg >= -6) & (alpha_deg <= 6);   % logical ("true/false") mask

% polyfit(x, y, n) finds the coefficients of the best-fit polynomial of
% degree n (in a least-squares sense). n=1 means a straight line
% y = p(1)*x + p(2). This is the standard MATLAB way to do linear
% regression without writing the normal-equations algebra yourself.
p_lift = polyfit(alpha_deg(lin_mask), CL_ON(lin_mask), 1);

dCL_dalpha_perdeg = p_lift(1);                 % lift-curve slope, [1/deg]
dCL_dalpha_perrad = p_lift(1) * 180/pi;         % same slope, [1/rad]
alpha0_deg        = -p_lift(2) / p_lift(1);     % where the fitted line crosses CL = 0

% CLmax and the stalling angle of attack: simply the largest measured
% CL value and the alpha at which it occurs. [maxval, idx] = max(vector)
% returns both the VALUE and its INDEX (position) in one call.
[CLmax, idx_stall] = max(CL_ON);
alpha_stall_deg    = alpha_deg(idx_stall);

fprintf('--- Lift curve (tail ON) ---\n');
fprintf('dCL/dalpha = %.4f /deg  (%.3f /rad)\n', dCL_dalpha_perdeg, dCL_dalpha_perrad);
fprintf('zero-lift angle of attack, alpha0 = %.2f deg\n', alpha0_deg);
fprintf('CLmax = %.4f at alpha_stall = %.1f deg\n\n', CLmax, alpha_stall_deg);

%% ------------------------------------------------------------------------
%  SECTION 6: DRAG POLAR, OSWALD EFFICIENCY e, AND BEST L/D
% -------------------------------------------------------------------------
%  Model:  C_D = C_D0 + K * C_L^2 ,     K = 1 / (pi * e * AR)
%  valid only for ATTACHED flow, which the lab says corresponds roughly
%  to 0.2 <= CL <= 0.8. In this data set CLmax = 0.65 occurs at alpha =
%  6 deg, so alpha = 8, 10, 15 deg are ALREADY STALLED even though a
%  couple of those points' CL value happens to fall back inside
%  [0.2, 0.8]. Stalled-flow drag is not of the form K*CL^2 (it is
%  dominated by flow separation, not induced drag), so we must exclude
%  those points by ANGLE, not just by CL magnitude.
% -------------------------------------------------------------------------

attached_mask = (alpha_deg <= 6) & (CL_ON >= 0.2) & (CL_ON <= 0.8);

CL_fit = CL_ON(attached_mask);
CD_fit = CD_ON(attached_mask);

% We want to fit CD = CD0 + K*CL^2, i.e. CD is linear in the variable
% x = CL^2. Build the two "design matrix" columns by hand ([ones, x])
% and solve the least-squares problem with the backslash operator "\",
% which is MATLAB's general-purpose "solve this linear system" command.
A_polar   = [ones(size(CL_fit)), CL_fit.^2];
polar_fit = A_polar \ CD_fit;     % returns [CD0; K]
CD0 = polar_fit(1);
K   = polar_fit(2);

e_fit     = 1 / (pi * AR * K);                       % back out Oswald e from the fit
e_raymer  = 1.78*(1 - 0.045*AR^0.68) - 0.64;          % Raymer's empirical formula

fprintf('--- Drag polar (tail ON, attached flow, alpha <= 6 deg) ---\n');
fprintf('CD0 = %.5f   K = %.5f\n', CD0, K);
fprintf('Oswald efficiency e (from fitted K)   = %.4f\n', e_fit);
fprintf('Oswald efficiency e (Raymer estimate) = %.4f\n\n', e_raymer);

% Best lift-to-drag ratio two ways:
%  (a) directly from the measured points (the honest, "as tested" answer)
%  (b) analytically from the fitted parabola, where calculus shows the
%      optimum occurs at CL* = sqrt(CD0/K), giving
%      (L/D)max = 1 / (2*sqrt(CD0*K))
LD_ratio = CL_ON ./ CD_ON;
[LDmax_data, idx_LD] = max(LD_ratio);

CL_star      = sqrt(CD0 / K);
LDmax_analytic = 1 / (2*sqrt(CD0*K));

fprintf('--- Max lift-to-drag ratio ---\n');
fprintf('From raw data:   (L/D)max = %.2f at alpha = %.0f deg (CL = %.3f)\n', ...
         LDmax_data, alpha_deg(idx_LD), CL_ON(idx_LD));
fprintf('From fitted polar (analytic optimum, CL* = %.3f): (L/D)max = %.2f\n', ...
         CL_star, LDmax_analytic);
fprintf('Note: CL* exceeds the tested CLmax (%.3f), i.e. the model stalls\n', CLmax);
fprintf('before it can reach the theoretical best-L/D point.\n\n');

%% ------------------------------------------------------------------------
%  SECTION 7: LONGITUDINAL STABILITY, dCM/dalpha (TAIL ON vs TAIL OFF)
% -------------------------------------------------------------------------
%  Per the lab theory: the airplane has longitudinal (pitch) static
%  stability if CM decreases as alpha increases, i.e. dCM/dalpha < 0.
%  We fit the pre-stall, quasi-linear part of the curve (alpha = -6 to
%  10 deg; alpha = 15 deg is well past stall and would bias the slope).
% -------------------------------------------------------------------------

stab_mask = (alpha_deg >= -6) & (alpha_deg <= 10);

p_CM_ON  = polyfit(alpha_deg(stab_mask), CM_ON(stab_mask), 1);
p_CM_OFF = polyfit(alpha_deg(stab_mask), CM_OFF(stab_mask), 1);

dCM_dalpha_ON  = p_CM_ON(1);
dCM_dalpha_OFF = p_CM_OFF(1);

fprintf('--- Longitudinal stability ---\n');
fprintf('dCM/dalpha, tail ON  = %+.5f /deg  -> %s\n', dCM_dalpha_ON, stability_word(dCM_dalpha_ON));
fprintf('dCM/dalpha, tail OFF = %+.5f /deg  -> %s\n\n', dCM_dalpha_OFF, stability_word(dCM_dalpha_OFF));

%% ------------------------------------------------------------------------
%  SECTION 8: DIRECTIONAL (WEATHERCOCK) STABILITY, dCN/dbeta
% -------------------------------------------------------------------------
%  The lab states directional stability is achieved "similarly" to
%  pitch, i.e. the airplane is directionally stable if CN decreases as
%  beta increases (dCN/dbeta < 0), the exact yaw-axis analog of the
%  pitch criterion above. Only 3 beta points (0, 5, 10 deg) were taken,
%  so the "fit" is a straight line through 3 points.
% -------------------------------------------------------------------------

p_CN_ON  = polyfit(beta_deg, CN_ON_beta, 1);
p_CN_OFF = polyfit(beta_deg, CN_OFF_beta, 1);

dCN_dbeta_ON  = p_CN_ON(1);
dCN_dbeta_OFF = p_CN_OFF(1);

fprintf('--- Directional (weathercock) stability ---\n');
fprintf('dCN/dbeta, tail ON  = %+.5f /deg  -> %s\n', dCN_dbeta_ON, stability_word(dCN_dbeta_ON));
fprintf('dCN/dbeta, tail OFF = %+.5f /deg  -> %s\n\n', dCN_dbeta_OFF, stability_word(dCN_dbeta_OFF));

%% ------------------------------------------------------------------------
%  SECTION 9: REYNOLDS NUMBER (BASED ON CHORD LENGTH)
% -------------------------------------------------------------------------
%  Re_c = rho * V * c / mu
%  We don't measure V or rho directly -- we back them out from:
%    - the dynamic pressure q (known, held fixed by the tunnel operator)
%    - the ambient pressure and the air temperature actually recorded
%      during the Run-2 (tail-on, wind-on) sweep, via the ideal gas law
%    - Sutherland's law for the viscosity of air at that temperature
%  This mirrors exactly what you would do by hand with a psychrometric/
%  ideal-gas calculation; the lab manual asks you to report this number.
% -------------------------------------------------------------------------

% Pull the ambient barometric pressure straight from the Run-2 header
% block on the spreadsheet (row 20, column O) instead of hand-copying
% the number -- keeps the script reproducible if the data sheet changes.
% NOTE: readmatrix needs an explicit "start:end" range even for a single
% cell -- 'O20' alone makes it auto-expand to the whole contiguous data
% block around that cell, which would silently hand us a big matrix
% instead of one number. 'O20:O20' pins it to exactly that one cell.
Pamb_inHg = readmatrix(xlsfile, 'Sheet', sheet, 'Range', 'O20:O20');   % [in Hg]
T_degF    = run2_raw(alpha_sweep_rows, 3);  % measured air temp through the sweep, [deg F]
T_degF_avg = mean(T_degF);

T_R   = T_degF_avg + 459.67;            % Rankine (absolute temperature)
P_psf = Pamb_inHg * 70.726;              % 1 inHg = 70.726 lbf/ft^2
Rspec = 1716.49;                        % specific gas constant of air, [ft-lbf/(slug-R)]
rho   = P_psf / (Rspec * T_R);          % ideal-gas density, [slug/ft^3]

q_psf = q * 144;                        % psi -> psf (144 in^2 per ft^2)
V     = sqrt(2*q_psf/rho);              % from q = 1/2 * rho * V^2, [ft/s]

% Sutherland's law for the dynamic viscosity of air (US units):
mu0  = 3.737e-7;   % reference viscosity, [lbf-s/ft^2], at T0
T0   = 518.67;     % reference temperature, 59 degF in Rankine
Ssuth = 198.72;     % Sutherland's constant for air, [R]
mu   = mu0 * (T_R/T0)^1.5 * (T0 + Ssuth) / (T_R + Ssuth);

c_ft  = c_bar / 12;                     % chord length, inches -> feet
Re_c  = rho * V * c_ft / mu;            % chord Reynolds number (dimensionless)

fprintf('--- Test conditions / Reynolds number ---\n');
fprintf('Average air temperature during sweep = %.1f degF (%.1f R)\n', T_degF_avg, T_R);
fprintf('Air density rho = %.5f slug/ft^3\n', rho);
fprintf('Free-stream velocity V = %.1f ft/s (%.1f mph)\n', V, V*3600/5280);
fprintf('Chord Reynolds number Re_c = %.0f\n\n', Re_c);

%% ------------------------------------------------------------------------
%  SECTION 10: PLOTS
% -------------------------------------------------------------------------
%  figure            opens a new, blank figure window
%  plot(x, y, 'style') draws the data; the 3rd argument sets markers/
%                       line color, e.g. 'o-b' = circles joined by a
%                       solid blue line, 'sr' = red squares only
%  hold on / hold off   lets you draw several curves on the SAME axes
%  xlabel/ylabel/title/legend/grid are self-explanatory formatting calls
%
%  Each figure is also saved to disk as a PNG file (folder "figures/")
%  using exportgraphics, so the plots can be viewed/inserted into the
%  report without having to re-run MATLAB. mkdir makes the folder if it
%  does not already exist (the "if ~exist(...)" guard stops MATLAB from
%  printing a warning if you run the script a second time).
% -------------------------------------------------------------------------

if ~exist('figures', 'dir')
    mkdir('figures');
end

% --- Plot 1: CL vs alpha (tail ON and tail OFF for comparison) ----------
figure('Name','CL vs alpha');
plot(alpha_deg, CL_ON, 'o-b', 'LineWidth', 1.5, 'MarkerFaceColor','b'); hold on;
plot(alpha_deg, CL_OFF, 's--r', 'LineWidth', 1.5, 'MarkerFaceColor','r');
yline(0,'k:'); xline(0,'k:');
xlabel('Angle of attack, \alpha (deg)');
ylabel('Lift coefficient, C_L');
title('Lift Curve: C_L vs \alpha');
legend('Tail ON','Tail OFF','Location','best');
grid on; hold off;
exportgraphics(gcf, fullfile('figures','CL_vs_alpha.png'), 'Resolution', 150);

% --- Plot 2: CM vs alpha, tail ON and tail OFF ---------------------------
figure('Name','CM vs alpha');
plot(alpha_deg, CM_ON, 'o-b', 'LineWidth', 1.5, 'MarkerFaceColor','b'); hold on;
plot(alpha_deg, CM_OFF, 's--r', 'LineWidth', 1.5, 'MarkerFaceColor','r');
yline(0,'k:');
xlabel('Angle of attack, \alpha (deg)');
ylabel('Pitching-moment coefficient, C_M');
title('C_M vs \alpha (tail ON vs tail OFF)');
legend('Tail ON','Tail OFF','Location','best');
grid on; hold off;
exportgraphics(gcf, fullfile('figures','CM_vs_alpha.png'), 'Resolution', 150);

% --- Plot 3: CN vs beta, tail ON and tail OFF ----------------------------
figure('Name','CN vs beta');
plot(beta_deg, CN_ON_beta, 'o-b', 'LineWidth', 1.5, 'MarkerFaceColor','b'); hold on;
plot(beta_deg, CN_OFF_beta, 's--r', 'LineWidth', 1.5, 'MarkerFaceColor','r');
yline(0,'k:');
xlabel('Sideslip angle, \beta (deg)');
ylabel('Yawing-moment coefficient, C_N');
title('C_N vs \beta (tail ON vs tail OFF)');
legend('Tail ON','Tail OFF','Location','best');
grid on; hold off;
exportgraphics(gcf, fullfile('figures','CN_vs_beta.png'), 'Resolution', 150);

% --- Plot 4: CD vs alpha (tail ON) --------------------------------------
figure('Name','CD vs alpha');
plot(alpha_deg, CD_ON, 'o-b', 'LineWidth', 1.5, 'MarkerFaceColor','b');
xlabel('Angle of attack, \alpha (deg)');
ylabel('Drag coefficient, C_D');
title('C_D vs \alpha (tail ON)');
grid on;
exportgraphics(gcf, fullfile('figures','CD_vs_alpha.png'), 'Resolution', 150);

% --- Plot 5: Drag polar, CL vs CD, with the fitted parabola -------------
figure('Name','Drag polar');
plot(CD_ON, CL_ON, 'o-b', 'LineWidth', 1.5, 'MarkerFaceColor','b'); hold on;

% Draw the fitted parabola CD0 + K*CL^2 as a smooth curve over the range
% of CL actually used in the fit, using "linspace" to generate 100
% evenly-spaced points between the min and max CL in that range.
CL_smooth = linspace(min(CL_fit), max(CL_fit), 100);
CD_smooth = CD0 + K*CL_smooth.^2;
plot(CD_smooth, CL_smooth, '-k', 'LineWidth', 1.5);

plot(CD0, 0, 'kx', 'MarkerSize', 10, 'LineWidth', 2);  % mark CD0 on the CL=0 axis
xlabel('Drag coefficient, C_D');
ylabel('Lift coefficient, C_L');
title('Drag Polar: C_L vs C_D (tail ON)');
legend('Measured data','Parabolic fit (attached flow)','C_{D,0}','Location','best');
grid on; hold off;
exportgraphics(gcf, fullfile('figures','drag_polar.png'), 'Resolution', 150);

fprintf('All plots generated. Script complete.\n');

%% ------------------------------------------------------------------------
%  LOCAL FUNCTION: translate the sign of a stability derivative into words
% -------------------------------------------------------------------------
%  MATLAB lets you define small helper "local functions" at the bottom
%  of a script file (this became possible in MATLAB R2016b+). They work
%  just like normal functions but only exist inside this file.
% -------------------------------------------------------------------------
function word = stability_word(slope)
    if slope < 0
        word = 'STABLE (coefficient decreases with increasing angle)';
    else
        word = 'UNSTABLE (coefficient increases with increasing angle)';
    end
end
