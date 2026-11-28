%% ========================================================================
%  AE 303 - LAB 3: WIND TUNNEL FREE-STREAM TURBULENCE MEASUREMENT
%  USING A TURBULENCE SPHERE
%
%  This script is written as a TEACHING TOOL as well as a working data
%  reduction program. If you have never used MATLAB before, read the
%  comments -- they explain not only WHAT each line does but WHY it is
%  there, and they call out basic MATLAB syntax as it is introduced.
%
%  WHAT THIS SCRIPT DOES (high level):
%    1. For each of the three turbulence spheres (4.0", 4.987", 6.0"),
%       reads 15 dynamic-pressure test points, each with 800 raw samples
%       on 4 pressure ports, and time-averages every channel.
%    2. Reduces those pressures to the normalized pressure difference
%       deltaP/q and the test Reynolds number at every point.
%    3. Finds each sphere's CRITICAL Reynolds number -- where deltaP/q
%       crosses 1.220, the signature of the sphere drag crisis.
%    4. Averages the three spheres' critical Re into one tunnel
%       estimate, from which the Turbulence Factor (TF) and the
%       effective Reynolds number are computed.
%    5. Estimates the tunnel's free-stream turbulence intensity (%) from
%       TF, using the manual's reference chart (Figure 2).
%
%  Companion documents (same folder):
%    - Lab3_Summary_Report.md   : the written lab report
%    - Lab3_Study_Guide.md      : plain-language walkthrough of the
%                                  theory, the data, and this code
%
%  THIS LAB'S MANUAL HAS NO NUMBERED "REQUIREMENT FOR YOUR REPORT" LIST
%  (unlike Labs 4-6) -- the deliverables below were extracted from the
%  manual's own "Representative Results" narrative paragraph instead,
%  and are treated as the checklist: (a) Re vs deltaP/q per sphere with
%  Re_critical marked, (b) the averaged tunnel Re_critical, (c) TF,
%  (d) Re_effective, (e) an estimated turbulence intensity.
%
%  IMPORTANT ASSUMPTIONS / DISCREPANCY (stated explicitly, not buried in
%  code -- also called out in the Summary Report):
%
%  (a) PORT ASSIGNMENT CONFLICT: the PDF procedure's steps 6-7 say port 3
%      is the stagnation tap and port 4 is the (4-hole-averaged) aft tap.
%      The data file's own README says the OPPOSITE: port 4 = forward
%      (stagnation), port 3 = rear/aft. These cannot both be right. The
%      README's assignment was verified directly against the numbers: at
%      a representative test point, Port4-Port3 gives a POSITIVE
%      deltaP/q around 1.27, matching the manual's own Figure 1 (which
%      shows deltaP/q starting around 1.3-1.4 at low Re) -- the opposite
%      assignment would flip the sign. The README's port assignment
%      (port 4 = stagnation, port 3 = aft) is used here, verified rather
%      than assumed from either document alone.
%
%  (b) BAROMETER CORRECTION: PDF step 15 says "apply the corrections to
%      the barometric pressure" without specifying which correction
%      table (e.g. temperature/gravity corrections for a mercury
%      barometer). No such table was supplied, so the raw P_amb reading
%      is used as-is; this is a simplification, flagged rather than
%      silently assumed exact.
%
%  (c) FIGURE 2 DIGITIZATION: the turbulence-intensity-vs-TF curve
%      (Barlow, Rae & Pope, 1999) is supplied only as a scanned chart
%      image, not a formula or table. A handful of points were read
%      directly off its gridlines and a smooth monotonic curve fit
%      through them; this is an approximation of the published chart,
%      not the exact source data.
% =========================================================================

clear; clc; close all;

xlsfile = 'Lab 3 Data_Fall_2026.xlsx';

%% ------------------------------------------------------------------------
%  SECTION 1: CONSTANTS
% -------------------------------------------------------------------------

sphere_names = {'4 in Sphere', '4.987 in Sphere', '6 in Sphere'};
D_in = [4.0, 4.987, 6.0];        % sphere diameters, [in]
n_sph = numel(D_in);

ratio_critical = 1.220;           % deltaP/q at the drag crisis (C_D = 0.3)
Re_c_freeair = 3.85e5;            % free-air critical Re for a smooth sphere

% Figure 2 digitization (assumption c): points read off the chart's own
% gridlines. Used with a monotonic (pchip) interpolant, not a formula.
TF_digitized   = [1.0, 1.2, 1.4, 1.6, 1.8, 2.0, 2.2, 2.4, 2.6, 2.8, 3.0];
pctTurb_digitized = [0.0, 0.22, 0.45, 0.65, 0.85, 1.05, 1.30, 1.55, 1.78, 2.05, 2.35];

n_q = 15;      % q-settings per sphere
n_samp = 800;  % raw samples per port per q-setting (verified against the
                % data file's own column count, matching the README)

Rspec = 1716.49;   % ft-lbf/(slug-R)
mu0 = 3.737e-7;    % lbf-s/ft^2, reference viscosity at T0
T0  = 518.67;      % R (59 degF)
Ssuth = 198.72;    % R

%% ------------------------------------------------------------------------
%  SECTION 2: READ AND REDUCE EACH SPHERE'S DATA
% -------------------------------------------------------------------------
%  Sheet layout (verified directly, not guessed): row 1 = T_amb, row 2 =
%  P_amb; row 7 onward is 15 blocks of 4 rows (ports 1-4, in that order),
%  one block per q-setting; each row's 800 samples run across columns
%  E:ADX (computed programmatically from the column NUMBER, the same
%  "don't guess a spreadsheet column letter" rule used in Lab 4).
%
%  Port map (per the data file's own README, see assumption (a) above):
%    port 1 = static, port 2 = total       (freestream reference)
%    port 4 = stagnation (forward), port 3 = aft (rear, 4-hole averaged)
% -------------------------------------------------------------------------

sph = struct('name', {}, 'D_in', {}, 'Pamb_inHg', {}, 'Tamb_F', {}, ...
             'q_meas', {}, 'dP', {}, 'ratio', {}, 'T_test', {}, 'Re', {});

for s = 1:n_sph
    name = sphere_names{s};
    hdr = readmatrix(xlsfile, 'Sheet', name, 'Range', 'C1:C2');
    Tamb_F = hdr(1);     % row 1 = "T_amb (deg F)"
    Pamb_inHg = hdr(2);  % row 2 = "P_amb (in Hg)"

    q_meas = zeros(n_q,1); dP = zeros(n_q,1); T_test = zeros(n_q,1);

    for i = 1:n_q
        row0 = 6 + (i-1)*4;   % row just before this q-setting's 4 port-rows
        T_test(i) = readmatrix(xlsfile, 'Sheet', name, ...
            'Range', sprintf('C%d:C%d', row0+1, row0+1));

        P = zeros(4,1);
        for p = 1:4
            samples = readmatrix(xlsfile, 'Sheet', name, ...
                'Range', sprintf('E%d:ADX%d', row0+p, row0+p));
            P(p) = mean(samples, 'omitnan');
        end
        q_meas(i) = P(2) - P(1);   % total - static,  [psi]
        dP(i)     = P(4) - P(3);   % stagnation - aft, [psi]
    end

    % --- Wind-off (q-setting #1, nominal q=0) validity check ---
    % This point is a zero-flow calibration reference, not a real drag
    % data point: dividing by its near-zero measured q makes deltaP/q
    % blow up to meaningless, wildly noisy values (confirmed directly --
    % an early version of this script plotted it and got +/-20 spikes at
    % Re=0). It is reported here as a check and then EXCLUDED from the
    % critical-Re search and plots below, the same treatment given to
    % Lab 4's wind-off sheet.
    fprintf('  wind-off check: q_meas=%.6f psi, dP=%.6f psi (both should be ~0)\n', ...
        q_meas(1), dP(1));
    keep = 2:n_q;
    q_meas = q_meas(keep); dP = dP(keep); T_test = T_test(keep);

    ratio = dP ./ q_meas;

    % --- Reynolds number at every point, using each point's OWN
    % measured temperature (the tunnel warms up over the run -- see
    % Discussion), but a single P_amb reading (read once per sphere) ---
    T_R = T_test + 459.67;
    P_psf = Pamb_inHg * 70.726;
    rho = P_psf ./ (Rspec .* T_R);
    q_psf = q_meas * 144;
    V = sqrt(2*q_psf ./ rho);   % q_meas > 0 for all remaining (real flow) points
    mu = mu0 .* (T_R/T0).^1.5 .* (T0+Ssuth) ./ (T_R+Ssuth);
    Re = rho .* V .* (D_in(s)/12) ./ mu;

    sph(s).name = name; sph(s).D_in = D_in(s);
    sph(s).Pamb_inHg = Pamb_inHg; sph(s).Tamb_F = Tamb_F;
    sph(s).q_meas = q_meas; sph(s).dP = dP; sph(s).ratio = ratio;
    sph(s).T_test = T_test; sph(s).Re = Re;

    fprintf('Read %-16s D=%.3f in, T_amb=%.1f degF, P_amb=%.2f inHg\n', ...
        name, D_in(s), Tamb_F, Pamb_inHg);
end
fprintf('\n');

%% ------------------------------------------------------------------------
%  SECTION 3: CRITICAL REYNOLDS NUMBER PER SPHERE
% -------------------------------------------------------------------------
%  Re_critical is where the measured ratio deltaP/q crosses 1.220. The
%  ratio decreases monotonically through the drag-crisis region (see
%  Figure 1 in the manual); interp1 on the sorted (ratio, Re) pairs finds
%  that crossing directly, without needing to fit any model to the data.
% -------------------------------------------------------------------------

for s = 1:n_sph
    [ratio_sorted, order] = sort(sph(s).ratio, 'descend');   % decreasing ratio
    Re_sorted = sph(s).Re(order);
    % interp1 requires a strictly monotonic sample vector; the ratio is
    % decreasing here, so this is a direct, no-extrapolation lookup.
    sph(s).Re_critical = interp1(ratio_sorted, Re_sorted, ratio_critical);
end

Re_critical_all = [sph.Re_critical];
Re_tunnel = mean(Re_critical_all);
TF = Re_c_freeair / Re_tunnel;

fprintf('--- Critical Reynolds number per sphere ---\n');
for s = 1:n_sph
    fprintf('%-16s Re_critical = %.0f\n', sph(s).name, sph(s).Re_critical);
end
fprintf('Averaged tunnel Re_critical (Re_tunnel) = %.0f\n', Re_tunnel);
fprintf('Turbulence Factor, TF = 385,000 / Re_tunnel = %.4f\n\n', TF);

%% ------------------------------------------------------------------------
%  SECTION 4: EFFECTIVE REYNOLDS NUMBER AND TURBULENCE INTENSITY
% -------------------------------------------------------------------------
%  Re_effective = TF * Re_test is a general correction, applicable to any
%  Reynolds number this SAME tunnel might be run at (not just the
%  critical condition). As a self-consistency check: evaluating it AT
%  Re_test = Re_tunnel trivially returns exactly 385,000 by construction
%  (TF was defined that way) -- reported here as a check, not hidden.
% -------------------------------------------------------------------------

fprintf('--- Self-consistency check ---\n');
fprintf('Re_effective(Re_test = Re_tunnel) = TF * Re_tunnel = %.0f (should be 385,000)\n\n', ...
    TF * Re_tunnel);

pct_turb = interp1(TF_digitized, pctTurb_digitized, TF, 'pchip');
fprintf('--- Estimated free-stream turbulence intensity ---\n');
fprintf('TF = %.4f  ->  turbulence intensity ~= %.2f%% (from digitized Figure 2)\n\n', TF, pct_turb);

%% ------------------------------------------------------------------------
%  SECTION 5: PLOTS
% -------------------------------------------------------------------------

figures_dir = fullfile(pwd, 'figures');
if ~exist(figures_dir, 'dir')
    mkdir(figures_dir);
end

% --- Plot 1: Re vs deltaP/q for all three spheres, with Re_critical marked
figure('Name','Re vs deltaP/q');
colors = lines(n_sph);
hold on;
for s = 1:n_sph
    [Re_sorted2, ord2] = sort(sph(s).Re);
    plot(Re_sorted2, sph(s).ratio(ord2), 'o-', 'Color', colors(s,:), 'LineWidth', 1.5, ...
        'DisplayName', sprintf('D = %.3f in', D_in(s)));
    plot(sph(s).Re_critical, ratio_critical, '*k', 'MarkerSize', 12, 'HandleVisibility','off');
end
yline(ratio_critical, 'k--', 'HandleVisibility','off');
xlabel('Reynolds number, Re'); ylabel('\DeltaP / q');
title('Determination of the Critical Reynolds Number');
legend('Location','best'); grid on;
exportgraphics(gcf, fullfile(figures_dir,'Re_vs_dPq.png'), 'Resolution', 150);

% --- Plot 2: Re_effective vs Re_test, each sphere's own measured range
figure('Name','Re_effective vs Re_test');
hold on;
for s = 1:n_sph
    [Re_sorted3, ord3] = sort(sph(s).Re);
    plot(Re_sorted3, TF*Re_sorted3, 'o-', 'Color', colors(s,:), 'LineWidth', 1.5, ...
        'DisplayName', sprintf('D = %.3f in', D_in(s)));
end
plot(Re_tunnel, TF*Re_tunnel, 'k*', 'MarkerSize', 12, 'DisplayName', 'Re_{tunnel} (check point)');
xlabel('Re_{test}'); ylabel('Re_{effective} = TF \times Re_{test}');
title(sprintf('Effective Reynolds Number Correction (TF = %.3f)', TF));
legend('Location','best'); grid on;
exportgraphics(gcf, fullfile(figures_dir,'Re_effective.png'), 'Resolution', 150);

fprintf('All plots generated. Script complete.\n');

%% ------------------------------------------------------------------------
%  SECTION 6: SAVE KEY NUMBERS FOR THE INDEPENDENT PYTHON CROSS-CHECK
% -------------------------------------------------------------------------

fid = fopen('matlab_check_values.txt', 'w');
for s = 1:n_sph
    fprintf(fid, '%s: Re_critical=%.10g\n', strrep(sph(s).name,' ','_'), sph(s).Re_critical);
end
fprintf(fid, 'Re_tunnel=%.10g\n', Re_tunnel);
fprintf(fid, 'TF=%.10g\n', TF);
fprintf(fid, 'pct_turb=%.10g\n', pct_turb);
fclose(fid);
fprintf('Check values written to matlab_check_values.txt\n');
