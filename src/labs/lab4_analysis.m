%% ========================================================================
%  AE 303 - LAB 4: NACA 43012A AIRFOIL -- SURFACE PRESSURE & WAKE SURVEY
%
%  This script is written as a TEACHING TOOL as well as a working data
%  reduction program. If you have never used MATLAB before, read the
%  comments -- they explain not only WHAT each line does but WHY it is
%  there, and they call out basic MATLAB syntax as it is introduced.
%
%  WHAT THIS SCRIPT DOES (high level):
%    1. For each angle of attack tested, reads the 32 surface-pressure
%       ports and the 20 wake-rake pitot ports (plus a dedicated
%       freestream Static/Total reference pair) from the Scanivalve
%       data, time-averaging each channel's ~4000 raw samples.
%    2. Reduces the 32 surface pressures to Cp distributions, then
%       integrates those into normal/axial force and leading-edge
%       moment coefficients (c_n, c_a, c_mLE), and from there into
%       c_l, c_d (pressure/"form" drag only), and c_m about the
%       aerodynamic center.
%    3. Independently estimates the PROFILE (total) drag coefficient
%       from the wake-rake momentum-deficit survey (Jones' method),
%       including stitching together the two overlapping rake positions
%       taken at the stalled alpha = 20 deg condition.
%    4. Computes the test Reynolds number for each condition.
%    5. Plots everything the lab report asks for.
%
%  Companion documents (same folder):
%    - Lab4_Summary_Report.md   : the written lab report
%    - Lab4_Study_Guide.md      : plain-language walkthrough of the
%                                  theory, the data, and this code
%
%  IMPORTANT ASSUMPTIONS (stated explicitly, not just baked into the
%  code -- also called out in the Summary Report):
%
%  (a) GEOMETRY: the Equipment section states span b = 32 in, which
%      exactly matches the tunnel's 32-inch test-section HEIGHT (a
%      full-span 2-D model, the standard way to approximate 2-D flow).
%      Table 2's own caption instead says "Span = 24 in". Since 32 in is
%      independently corroborated by the tunnel geometry and 24 in is
%      not corroborated anywhere else, b = 32 in is used here and the
%      discrepancy is flagged in the report rather than silently
%      resolved.
%
%  (b) LEADING/TRAILING EDGE: the upper-surface ports (17-32) only run
%      from x/c = 0 to 0.9 -- there is no upper-surface port between 90%
%      chord and the trailing edge. Likewise the lower-surface ports
%      (1-16) start at x/c = 0.015, not exactly at the leading edge.
%      Upper and lower surfaces physically meet at one true point at
%      each end, so: port 17 (x/c=0, the leading edge) is reused as the
%      lower surface's leading-edge point, and port 16 (x/c=1, the
%      trailing edge) is reused as the upper surface's trailing-edge
%      point, before integrating either surface.
%
%  (c) WAKE RAKE SPACING: the manual's Table 1 gives the rake's CENTER
%      location and ANGLE per test condition, but not the physical
%      spacing between its 20 tubes -- that spacing was only found in a
%      separately-supplied dimensioned drawing (Figure 4), which gives a
%      symmetric spacing pattern (verified against the drawing's own
%      stated totals, see Section 1 below) of 2.00, 1.00, then fifteen
%      0.50 in gaps, then 1.00, 2.00 in, spanning the rake's full 13.50
%      in tube-to-tube length.
%
%  (d) WAKE-NORMAL COORDINATE: the rake is explicitly pre-rotated (per
%      Table 1's angle setting, procedure confirmed in the supplementary
%      material) to align its own tube-array axis with the local
%      wake-normal direction at each test condition. The physical
%      spacing ALONG the rake is therefore used directly as the
%      cross-wake integration coordinate y, with no further trigonometric
%      projection.
%
%  (e) FREESTREAM REFERENCE (q1): the supplementary material explicitly
%      notes that even the rake's own outermost tube (port 33) reads
%      slightly below the true freestream dynamic pressure. The
%      dedicated "Static"/"Total" reference channels (recorded
%      separately from the 52 numbered ports) are used for q1 instead.
% =========================================================================

clear; clc; close all;

xlsfile = 'Lab_4_Data_Fall_2026.xlsx';

%% ------------------------------------------------------------------------
%  SECTION 1: GEOMETRY, PORT LOCATIONS, AND RAKE CONSTANTS
% -------------------------------------------------------------------------

c = 12;        % chord length, [in]
b = 32;        % span, [in] -- see assumption (a) above
x_ac = 0.238;  % aerodynamic center location, x_ac/c
y_ac = 0.07;   % aerodynamic center location, y_ac/c
AR = b / c;    % aspect ratio (reported for context; this is a 2-D test)

% Surface pressure port locations, read directly from the workbook's
% 'locations' sheet (NOT hand-copied from the PDF table) so the script
% stays correct if the data file is ever updated.
loc_upper_raw = readmatrix(xlsfile, 'Sheet', 'locations', 'Range', 'A3:C18');  % port, x/c, y/c
loc_lower_raw = readmatrix(xlsfile, 'Sheet', 'locations', 'Range', 'D3:F18');  % port, x/c, y/c

xu = loc_upper_raw(:,2);  yu = loc_upper_raw(:,3);   % upper surface, ports 17-32, x/c=0 -> 0.9
xl = loc_lower_raw(:,2);  yl = loc_lower_raw(:,3);   % lower surface, ports 1-16,  x/c=0.015 -> 1.0

% --- Assumption (b): extend each surface with the shared LE/TE point ---
% Upper surface is missing a trailing-edge point -> append lower's TE
% (port 16: x/c=1, y/c=0), which is a real measurement at the one
% physical point where both surfaces meet.
xu_ext = [xu; 1];      yu_ext = [yu; 0];
% Lower surface is missing a leading-edge point -> prepend upper's LE
% (port 17: x/c=0, y/c=0), the real measurement at the other shared point.
xl_ext = [0; xl];      yl_ext = [0; yl];

% --- Wake rake geometry (assumption c) ---
% Gap sequence along the rake, tube 33 (one end) to tube 52 (other end),
% from Figure 4's dimensioned drawing: 2.00, 1.00, then fifteen 0.50 in
% gaps, then 1.00, 2.00 -- a symmetric pattern (19 gaps total, spanning
% 2.00+1.00+15*0.50+1.00+2.00 = 13.50 in, exactly matching the drawing's
% stated overall tube-to-tube span).
gaps = [2.00, 1.00, 0.50*ones(1,15), 1.00, 2.00];
s_rake = [0, cumsum(gaps)];           % position along rake axis, port 33 -> 52, [in]
y_rake = s_rake - s_rake(end)/2;       % re-centered on the rake's own geometric middle, [in]
rake_ports = 33:52;

fprintf('--- Rake geometry check ---\n');
fprintf('Total tube-to-tube span = %.2f in (drawing states 13.50 in)\n', s_rake(end));
fprintf('Rake is %s about its center (symmetry check)\n\n', ...
    ternary(max(abs(s_rake + fliplr(s_rake) - s_rake(end))) < 1e-9, 'SYMMETRIC', 'NOT symmetric'));

% Table 1 (rake center "Transverse Movement" per test condition, inches)
% -- only needed to stitch the two overlapping rake positions taken at
% the stalled alpha = 20 deg condition (Section 5).
transverse_20_1 = 1.00;   % in, position 6 ("AoA=20 (1)")
transverse_20_2 = 3.00;   % in, position 7 ("AoA=20 (2)")

%% ------------------------------------------------------------------------
%  SECTION 2: READ EACH TEST CONDITION
% -------------------------------------------------------------------------
%  Each condition's sheet has a 54-row x 4000-column pressure-sample
%  block (rows 9-62: Static, Total, then ports 1-52; columns B-EWW: the
%  4000 samples actually recorded -- verified directly from the sheet's
%  own "Sample 4000" header, not assumed). Everything is read with an
%  EXPLICIT range (both the row and column ends), the same "don't let
%  the tool guess the extent" rule used for the Excel data in Lab 5.
% -------------------------------------------------------------------------

sheets = {'q=5 AoA=-5', 'q=5 AoA=0', 'q=5 AoA=5', 'q=5 AoA=10', ...
          'q=5 AoA=15', 'q=5 AoA=20 (1)', 'q=5 AoA=20 (2)'};
n_cond = numel(sheets);

cond = struct('name', {}, 'alpha', {}, 'Pamb_inHg', {}, 'Tamb_F', {}, ...
              'Temp_F', {}, 'Static', {}, 'Total', {}, 'port', {});

for k = 1:n_cond
    s = sheets{k};
    hdr = readmatrix(xlsfile, 'Sheet', s, 'Range', 'C1:E7');  % small header block
    % hdr rows correspond to sheet rows 1-7; columns correspond to C,D,E
    Pamb_inHg = hdr(1,2);     % cell D1
    Tamb_F    = hdr(2,2);     % cell D2
    Temp_F    = hdr(7,3);     % cell E7

    % Cell C7 normally holds a plain numeric AoA, but for the two
    % stalled alpha=20 sub-positions it holds the TEXT "20 (1)"/"20 (2)"
    % instead (verified directly against the sheet), which readmatrix
    % can't parse as a number (-> NaN). Both are 20 deg by construction
    % (same angle, two rake positions), so pull alpha from the sheet
    % name itself rather than guess around the text.
    alpha = sscanf(s, 'q=5 AoA=%f');

    raw = readmatrix(xlsfile, 'Sheet', s, 'Range', 'B9:EWW62');  % 54 x 4000, [psi]
    chmean = mean(raw, 2, 'omitnan');   % time-average every channel

    cond(k).name = s;
    cond(k).alpha = alpha;
    cond(k).Pamb_inHg = Pamb_inHg;
    cond(k).Tamb_F = Tamb_F;
    cond(k).Temp_F = Temp_F;
    cond(k).Static = chmean(1);
    cond(k).Total  = chmean(2);
    cond(k).port   = chmean(3:end);   % 52 x 1, ports 1-52 in order

    fprintf('Read %-16s alpha=%5.1f deg, Temp=%6.2f degF, Pamb=%.2f inHg\n', ...
        s, alpha, Temp_F, Pamb_inHg);
end
fprintf('\n');

%% ------------------------------------------------------------------------
%  SECTION 3: WIND-OFF VALIDITY CHECK
% -------------------------------------------------------------------------
%  A separate "q=0 AoA=0" (wind-off) sheet was recorded. If the pressure
%  transducer chain had any meaningful zero-offset drift, it would show
%  up here as a systematic nonzero reading with no flow present.
% -------------------------------------------------------------------------

hdr0 = readmatrix(xlsfile, 'Sheet', 'q=0 AoA=0', 'Range', 'C1:E7');
raw0 = readmatrix(xlsfile, 'Sheet', 'q=0 AoA=0', 'Range', 'B9:EWW62');
chmean0 = mean(raw0, 2, 'omitnan');

fprintf('--- Wind-off (q=0) validity check ---\n');
fprintf('Static = %.6f psi, Total = %.6f psi, max|port| = %.6f psi\n', ...
    chmean0(1), chmean0(2), max(abs(chmean0(3:end))));
fprintf('(All should be ~0; confirms negligible transducer zero-offset.)\n\n');

%% ------------------------------------------------------------------------
%  SECTION 4: SURFACE-PRESSURE COEFFICIENTS
% -------------------------------------------------------------------------
%  Cp_i = (P_i - P_static,freestream) / q1 ,  q1 = P_total,freestream - P_static,freestream
%  then (per the manual's reduced equations, since no skin-friction data
%  is available from surface pressure alone):
%    c_n = int(Cp_l) d(x/c) - int(Cp_u) d(x/c)
%    c_a = int(Cp_u) d(y_u/c) - int(Cp_l) d(y_l/c)      [see note below]
%    c_mLE = [int(Cp_u * x/c) d(x/c) - int(Cp_l * x/c) d(x/c)]
%            + int(Cp_u * y_u/c) d(y_u/c) - int(Cp_l * y_l/c) d(y_l/c)
%  NOTE: the manual writes c_a and c_mLE's second/third terms with a
%  (dy/dx) factor multiplying d(x/c). Since (dy/dx) d(x/c) = d(y/c) (a
%  plain change of integration variable), those terms are integrated
%  directly against y/c here -- avoiding a separately-estimated,
%  noise-sensitive finite-difference slope on a coarse 16-point surface.
% -------------------------------------------------------------------------

for k = 1:n_cond
    P = cond(k).port;
    Pstat = cond(k).Static;
    q1 = cond(k).Total - cond(k).Static;

    Cp_u = (P(17:32) - Pstat) / q1;   % ports 17-32
    Cp_l = (P(1:16)  - Pstat) / q1;   % ports 1-16

    % extend with the shared LE/TE point (assumption b)
    Cp_u_ext = [Cp_u; Cp_l(end)];   % append lower's TE value
    Cp_l_ext = [Cp_u(1); Cp_l];     % prepend upper's LE value

    c_n = trapz(xl_ext, Cp_l_ext) - trapz(xu_ext, Cp_u_ext);
    c_a = trapz(yu_ext, Cp_u_ext) - trapz(yl_ext, Cp_l_ext);
    c_mLE = (trapz(xu_ext, Cp_u_ext.*xu_ext) - trapz(xl_ext, Cp_l_ext.*xl_ext)) ...
          + trapz(yu_ext, Cp_u_ext.*yu_ext) - trapz(yl_ext, Cp_l_ext.*yl_ext);

    alpha_rad = cond(k).alpha * pi/180;
    c_l = c_n*cos(alpha_rad) - c_a*sin(alpha_rad);
    c_d_p = c_n*sin(alpha_rad) + c_a*cos(alpha_rad);
    c_m_ac = c_mLE + c_l*x_ac*cos(alpha_rad) - c_d_p*y_ac*cos(alpha_rad) ...
                   + c_l*y_ac*sin(alpha_rad) + c_d_p*x_ac*sin(alpha_rad);

    cond(k).q1 = q1;
    cond(k).Cp_u = Cp_u; cond(k).Cp_l = Cp_l;
    cond(k).c_n = c_n; cond(k).c_a = c_a; cond(k).c_mLE = c_mLE;
    cond(k).c_l = c_l; cond(k).c_d_p = c_d_p; cond(k).c_m_ac = c_m_ac;
end

fprintf('--- Surface-pressure coefficients ---\n');
fprintf('%8s %8s %8s %8s %8s %8s %8s\n', 'alpha','q1(psi)','c_l','c_d_p','c_mLE','c_m_ac','c_n');
for k = 1:n_cond
    fprintf('%8.1f %8.4f %8.4f %8.4f %8.4f %8.4f %8.4f\n', cond(k).alpha, cond(k).q1, ...
        cond(k).c_l, cond(k).c_d_p, cond(k).c_mLE, cond(k).c_m_ac, cond(k).c_n);
end
fprintf('\n');

%% ------------------------------------------------------------------------
%  SECTION 5: WAKE-SURVEY PROFILE DRAG (JONES' METHOD)
% -------------------------------------------------------------------------
%  c_d = (2/c) * integral_wake [ sqrt(q2/q1) - q2/q1 ] dy
%  q2(y) = P_rake_port(y) - P_static,freestream  (pure pitot tubes -- the
%  wake's static pressure is assumed recovered to the freestream value,
%  the standard Jones-method simplification).
% -------------------------------------------------------------------------

for k = 1:n_cond
    if contains(cond(k).name, '20 (')
        continue   % the two alpha=20 sub-positions are stitched separately below
    end
    P = cond(k).port;
    Pstat = cond(k).Static;
    q1 = cond(k).q1;

    q2 = P(rake_ports) - Pstat;   % rake_ports = 33:52
    ratio = q2 / q1;
    integrand = sqrt(max(ratio,0)) - ratio;   % max(...,0) guards a stray negative ratio from sqrt

    cond(k).y_wake = y_rake;
    cond(k).ratio_wake = ratio;
    cond(k).c_d_wake = (2/c) * trapz(y_rake, integrand);
end

% --- Stitch the two alpha=20 rake positions ---
idx1 = find(strcmp(sheets, 'q=5 AoA=20 (1)'));
idx2 = find(strcmp(sheets, 'q=5 AoA=20 (2)'));
% Force both to ROW vectors (matching y_rake's orientation) BEFORE any
% interpolation/subtraction below. cond(k).port is a column vector (it
% comes from mean(raw,2)); without this, a row-vector interp1 output
% minus a column-vector mask subtracts via implicit NxN broadcasting
% instead of elementwise -- a real bug caught by inspecting the output
% (rms_diff silently came out as a 20-element vector instead of a
% scalar, corrupting the fprintf below through format-string recycling).
q2_1 = cond(idx1).port(33:52) - cond(idx1).Static;  ratio1 = (q2_1 / cond(idx1).q1)';
q2_2 = cond(idx2).port(33:52) - cond(idx2).Static;  ratio2 = (q2_2 / cond(idx2).q1)';

% Try both relative-shift signs and keep whichever makes the two
% measurements agree best in their overlapping region (verify, don't
% guess, which direction "transverse movement" is positive in).
shift_mag = transverse_20_2 - transverse_20_1;   % = 2.00 in
best_rms = inf; best_sign = 1;
for sgn = [-1, 1]
    y1 = y_rake;
    y2 = y_rake + sgn*shift_mag;
    common = (y2 >= min(y1)) & (y2 <= max(y1));
    if ~any(common); continue; end
    interp2to1 = interp1(y1, ratio1, y2(common), 'linear');
    rms_diff = sqrt(mean((interp2to1 - ratio2(common)).^2));
    assert(isscalar(rms_diff), 'rms_diff should be scalar -- check vector orientations');
    if rms_diff < best_rms
        best_rms = rms_diff; best_sign = sgn;
    end
end
fprintf('--- Alpha=20 rake-stitch sign check ---\n');
fprintf('Best relative-shift sign = %+d (overlap RMS = %.4f in q2/q1)\n\n', best_sign, best_rms);

y1 = y_rake;
y2 = y_rake + best_sign*shift_mag;
y_combined = [y1, y2];
ratio_combined = [ratio1; ratio2]';
[y_sorted, order] = sort(y_combined);
ratio_sorted = ratio_combined(order);

integrand20 = sqrt(max(ratio_sorted,0)) - ratio_sorted;
c_d_wake_20 = (2/c) * trapz(y_sorted, integrand20);

k20 = idx1;   % report the combined alpha=20 result under the first sub-sheet's slot
cond(k20).y_wake = y_sorted;
cond(k20).ratio_wake = ratio_sorted;
cond(k20).c_d_wake = c_d_wake_20;
cond(idx2).c_d_wake = NaN;   % avoid double-reporting; (1) now holds the stitched result

fprintf('--- Wake-survey drag coefficients ---\n');
for k = 1:n_cond
    if isnan(cond(k).c_d_wake); continue; end
    fprintf('alpha = %5.1f deg:  c_d (wake) = %.5f   c_d (pressure) = %.5f\n', ...
        cond(k).alpha, cond(k).c_d_wake, cond(k).c_d_p);
end
fprintf('\n');

%% ------------------------------------------------------------------------
%  SECTION 6: REYNOLDS NUMBER
% -------------------------------------------------------------------------
%  Re_c = rho*V*c/mu, with V from the measured freestream q1 (not the
%  nominal "q=5 in H2O" label), rho from the ideal gas law using the
%  sheet's own ambient pressure and test-section temperature, and mu
%  from Sutherland's law -- the same approach used in Lab 5.
% -------------------------------------------------------------------------

Rspec = 1716.49;   % ft-lbf/(slug-R)
mu0 = 3.737e-7;    % lbf-s/ft^2, reference viscosity at T0
T0  = 518.67;      % R (59 degF)
Ssuth = 198.72;    % R

for k = 1:n_cond
    T_R = cond(k).Temp_F + 459.67;
    P_psf = cond(k).Pamb_inHg * 70.726;
    rho = P_psf / (Rspec * T_R);          % slug/ft^3
    q1_psf = cond(k).q1 * 144;             % psi -> psf
    V = sqrt(2*q1_psf/rho);                 % ft/s
    mu = mu0 * (T_R/T0)^1.5 * (T0+Ssuth)/(T_R+Ssuth);
    Re_c = rho * V * (c/12) / mu;

    cond(k).rho = rho; cond(k).V = V; cond(k).Re_c = Re_c;
end

fprintf('--- Test conditions / Reynolds number ---\n');
for k = 1:n_cond
    fprintf('%-16s alpha=%5.1f  V=%6.1f ft/s  Re_c=%.0f\n', ...
        cond(k).name, cond(k).alpha, cond(k).V, cond(k).Re_c);
end
fprintf('\n');

%% ------------------------------------------------------------------------
%  SECTION 7: SEPARATION-REGION PROXY
% -------------------------------------------------------------------------
%  Quantitative aid (not a replacement) for visually reading the Cp
%  plots: the standard deviation of the UPPER-surface Cp over the aft
%  half of the chord (x/c > 0.5). Attached flow keeps recovering
%  (changing) pressure toward the trailing edge; separated flow runs
%  nearly flat there, so this value drops sharply once separated.
% -------------------------------------------------------------------------

fprintf('--- Aft-upper-surface Cp variation (separation proxy) ---\n');
aft_mask = xu > 0.5;
for k = 1:n_cond
    if contains(cond(k).name, '20 (2)'); continue; end  % duplicate alpha, skip
    s = std(cond(k).Cp_u(aft_mask));
    fprintf('alpha = %5.1f deg: std(Cp_u, x/c>0.5) = %.4f\n', cond(k).alpha, s);
end
fprintf('\n');

%% ------------------------------------------------------------------------
%  SECTION 8: PLOTS
% -------------------------------------------------------------------------

figures_dir = fullfile(pwd, 'figures');   % absolute path -- exportgraphics needs
if ~exist(figures_dir, 'dir')              % this in headless/-batch MATLAB, see
    mkdir(figures_dir);                     % Lab 6's script for why.
end

plot_alphas = [cond(1:5).alpha, cond(idx1).alpha];   % -5,0,5,10,15,20 (one 20 entry)
plot_idx = [1:5, idx1];

% --- Plot 1: Cl vs alpha ---
figure('Name','Cl vs alpha');
plot(plot_alphas, [cond(plot_idx).c_l], 'o-b', 'LineWidth', 1.5, 'MarkerFaceColor','b');
xlabel('Angle of attack, \alpha (deg)'); ylabel('Lift coefficient, C_l');
title('C_l vs \alpha (NACA 43012A, from surface pressure)'); grid on;
exportgraphics(gcf, fullfile(figures_dir,'Cl_vs_alpha.png'), 'Resolution', 150);

% --- Plot 2: Cd (both methods) and Cm_ac vs Cl ---
figure('Name','Cd and Cm_ac vs Cl', 'Position', [100 100 1000 450]);
cl_vals = [cond(plot_idx).c_l];
subplot(1,2,1);
plot(cl_vals, [cond(plot_idx).c_d_p], 'o-b', 'LineWidth', 1.5); hold on;
plot(cl_vals, [cond(plot_idx).c_d_wake], 's--r', 'LineWidth', 1.5);
xlabel('C_l'); ylabel('C_d'); legend('Pressure (form drag only)','Wake survey (profile drag)','Location','best');
title('C_d vs C_l'); grid on;
subplot(1,2,2);
plot(cl_vals, [cond(plot_idx).c_m_ac], 'o-k', 'LineWidth', 1.5);
xlabel('C_l'); ylabel('C_{m,ac}'); title('C_{m,ac} vs C_l'); grid on;
exportgraphics(gcf, fullfile(figures_dir,'Cd_Cmac_vs_Cl.png'), 'Resolution', 150);

% --- Plot 3: Cp distributions for all alpha ---
figure('Name','Cp distributions', 'Position', [100 100 900 600]);
colors = lines(numel(plot_idx));
hold on;
for i = 1:numel(plot_idx)
    k = plot_idx(i);
    plot(xu, cond(k).Cp_u, '-', 'Color', colors(i,:), 'LineWidth', 1.5);
    plot(xl, cond(k).Cp_l, '--', 'Color', colors(i,:), 'LineWidth', 1.5);
end
set(gca, 'YDir', 'reverse');   % convention: suction (negative Cp) plotted upward
xlabel('x / c'); ylabel('C_p');
title('Pressure Coefficient Distributions (solid=upper, dashed=lower)');
legend(arrayfun(@(a) sprintf('\\alpha=%g^{\\circ}', a), plot_alphas, 'UniformOutput', false), ...
    'Location', 'best');
grid on;
exportgraphics(gcf, fullfile(figures_dir,'Cp_distributions.png'), 'Resolution', 150);

% --- Plot 4: wake velocity-ratio profiles for all alpha ---
figure('Name','Wake profiles');
hold on;
for i = 1:numel(plot_idx)
    k = plot_idx(i);
    plot(cond(k).y_wake, sqrt(max(cond(k).ratio_wake,0)), '-o', 'Color', colors(i,:), 'LineWidth', 1.5, 'MarkerSize',3);
end
xlabel('y, wake-normal rake coordinate (in)'); ylabel('u / U_\infty  = sqrt(q_2/q_1)');
title('Wake Velocity-Ratio Profiles');
legend(arrayfun(@(a) sprintf('\\alpha=%g^{\\circ}', a), plot_alphas, 'UniformOutput', false), ...
    'Location', 'best');
grid on;
exportgraphics(gcf, fullfile(figures_dir,'wake_profiles.png'), 'Resolution', 150);

fprintf('All plots generated. Script complete.\n');

%% ------------------------------------------------------------------------
%  SECTION 9: SAVE KEY NUMBERS FOR THE INDEPENDENT PYTHON CROSS-CHECK
% -------------------------------------------------------------------------

fid = fopen('matlab_check_values.txt', 'w');
for k = [1:5, idx1]
    fprintf(fid, '%s: alpha=%.6g q1=%.10g c_l=%.10g c_d_p=%.10g c_mLE=%.10g c_m_ac=%.10g c_d_wake=%.10g Re_c=%.10g\n', ...
        strrep(cond(k).name,' ','_'), cond(k).alpha, cond(k).q1, cond(k).c_l, cond(k).c_d_p, ...
        cond(k).c_mLE, cond(k).c_m_ac, cond(k).c_d_wake, cond(k).Re_c);
end
fprintf(fid, 'best_stitch_sign=%d\n', best_sign);
fclose(fid);
fprintf('Check values written to matlab_check_values.txt\n');

%% ------------------------------------------------------------------------
%  LOCAL FUNCTION
% -------------------------------------------------------------------------
function out = ternary(cond_, a, b)
    if cond_
        out = a;
    else
        out = b;
    end
end
