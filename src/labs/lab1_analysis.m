%% ========================================================================
%  AE 303 - LAB 1: MANOMETER READING AND UNCERTAINTY ANALYSIS
%
%  This script is written as a TEACHING TOOL as well as a working data
%  reduction program. If you have never used MATLAB before, read the
%  comments -- they explain not only WHAT each line does but WHY it is
%  there, and they call out basic MATLAB syntax as it is introduced.
%
%  WHAT THIS SCRIPT DOES (high level):
%    1. For each of the three lab groups, applies the latitude (gravity)
%       and temperature corrections to every student's raw barometer
%       reading, per the two reference correction tables supplied
%       alongside the manual.
%    2. Computes the sample mean, sample standard deviation S_x, and
%       standard deviation of the means S_xbar for both the corrected
%       pressure and the room temperature.
%    3. Propagates those uncertainties into the derived room air density
%       via the ideal gas law, for both a one-time-sample reading and the
%       full ensemble average.
%    4. Determines the measurement resolution of pressure, temperature,
%       and the derived density, to guide how many significant digits to
%       report.
%    5. Runs a convergence test (how do the running mean, S_x, and S_xbar
%       change as more of the group's readings are included?) and
%       compares it across all three groups.
%
%  Companion documents (same folder):
%    - Lab1_Summary_Report.md   : the written lab report
%    - Lab1_Study_Guide.md      : plain-language walkthrough of the
%                                  theory, the data, and this code
%    - lab1_raw_data.csv        : the transcribed raw readings (Appendix)
%
%  DATA SOURCE AND SCOPE, stated explicitly:
%    Unlike every other lab in this series, there is no digital data
%    file here -- the only "data file" is a scanned, HANDWRITTEN class
%    data sheet (3 separate groups, each its own independent ensemble per
%    the manual's own framing: "The lab will be conducted in groups
%    (ensembles)"). The barometer/thermometer readings were transcribed
%    by hand from that scan into lab1_raw_data.csv. Two entries had
%    ambiguous handwriting and were resolved using that same row's
%    (separately recorded) millimeter reading as an independent cross-
%    check (e.g. a reading transcribed ambiguously in inches but whose
%    mm value divided by 25.4 unambiguously confirms the inches value).
%    Student names were intentionally NOT carried into any output file.
%
%  NOT AVAILABLE IN THE SUPPLIED MATERIALS (flagged, not silently
%  assumed): the manual's Theory section says only "See lecture notes,"
%  which were not provided. The confidence level for the Student's-t
%  uncertainty bounds (value +/- t_(v,P)*S) is therefore NOT given
%  anywhere in the supplied PDFs. A 95% confidence level is used here --
%  the overwhelmingly standard default in experimental uncertainty
%  analysis (Coleman & Steele) -- and is stated explicitly as a choice,
%  not implied to be specified by the source material.
%
%  ASSUMPTION: the thermometer's measurement RESOLUTION is likewise not
%  stated as an instrument spec anywhere in the materials (only the
%  barometer's Vernier resolution, 0.01 in Hg, is explicitly given). The
%  thermometer's resolution is taken as 0.1 degF, inferred from the
%  finest decimal place actually recorded on the data sheet, and flagged
%  as an inference rather than a stated instrument spec.
% =========================================================================

clear; clc; close all;

%% ------------------------------------------------------------------------
%  SECTION 1: CONSTANTS AND CORRECTION TABLES
% -------------------------------------------------------------------------

R_air = 287.058;        % J/(kg*K), specific gas constant for air
rho_Hg = 13595;          % kg/m^3, mercury density at 0 degC
g_std = 9.80665;         % m/s^2, standard gravity (at 45 deg latitude)
lat_SD = 32.7157;        % deg N, San Diego latitude

res_P_inHg = 0.01;        % barometer Vernier resolution, given explicitly
res_T_degF = 0.1;         % thermometer resolution, inferred (see header)

conf_level = 0.95;        % 95% confidence -- explicit choice, see header

% --- Gravity (latitude) correction table subset, Table 2, English System
% (Barlow/Rae/Pope-style barometer correction table). Only latitude rows
% 30-36 deg and reading columns 28-30 in are transcribed -- comfortably
% bracketing San Diego's 32.7157 deg latitude and this dataset's actual
% readings (29.5-29.65 in), rather than the full published table.
grav_lat_rows = [30, 32, 34, 36];                 % deg
grav_read_cols = [28, 29, 30];                     % in Hg
grav_table = [ ...
    0.038, 0.040, 0.041;   % lat = 30
    0.034, 0.035, 0.036;   % lat = 32
    0.029, 0.030, 0.031;   % lat = 34
    0.024, 0.025, 0.026];  % lat = 36
% Latitude 0-45 deg: correction is SUBTRACTED (per the table's own header).

% --- Temperature correction table subset, Table 1, English System.
% Only temperature rows 80-86 degF and reading columns 28-31 in are
% transcribed -- comfortably bracketing this dataset's actual room
% temperatures (80.9-83.0 degF) and readings. ALL corrections subtractive.
temp_T_rows = [80, 82, 84, 86];                    % degF
temp_read_cols = [28, 29, 30, 31];                  % in Hg
temp_table = [ ...
    0.130, 0.135, 0.139, 0.144;   % T = 80
    0.135, 0.140, 0.145, 0.149;   % T = 82
    0.140, 0.145, 0.150, 0.155;   % T = 84
    0.145, 0.150, 0.155, 0.161];  % T = 86

% Fixed latitude -> collapse the gravity table to a 1-D function of
% reading only, once, rather than re-interpolating latitude every time.
grav_at_SD = interp1(grav_lat_rows, grav_table, lat_SD, 'linear');  % 1x3

%% ------------------------------------------------------------------------
%  SECTION 2: READ RAW DATA AND APPLY CORRECTIONS
% -------------------------------------------------------------------------

raw = readmatrix('lab1_raw_data.csv', 'NumHeaderLines', 1);   % [group, inHg, degF]
groups = unique(raw(:,1))';
n_groups = numel(groups);

grp = struct('id', {}, 'n', {}, 'P_raw', {}, 'T_raw', {}, 'P_corr', {});

for gi = 1:n_groups
    g = groups(gi);
    rows = raw(raw(:,1)==g, :);
    P_raw = rows(:,2);   % in Hg
    T_raw = rows(:,3);   % degF
    n = numel(P_raw);

    grav_corr = interp1(grav_read_cols, grav_at_SD, P_raw, 'linear', 'extrap');
    temp_corr = interp2(temp_read_cols, temp_T_rows, temp_table, P_raw, T_raw, 'linear');

    P_corr = P_raw - grav_corr - temp_corr;   % both subtractive, see Section 1

    grp(gi).id = g; grp(gi).n = n;
    grp(gi).P_raw = P_raw; grp(gi).T_raw = T_raw; grp(gi).P_corr = P_corr;
end

%% ------------------------------------------------------------------------
%  SECTION 3: SAMPLE STATISTICS, UNCERTAINTY, AND ERROR PROPAGATION
% -------------------------------------------------------------------------
%  rho = P / (R*T); error propagation (first-order Taylor / "root-sum-
%  square" of partial derivatives):
%    delta_rho = sqrt( (drho/dP)^2 * delta_P^2 + (drho/dT)^2 * delta_T^2 )
%             = sqrt( (1/(R*T))^2 * delta_P^2 + (-P/(R*T^2))^2 * delta_T^2 )
% -------------------------------------------------------------------------

for gi = 1:n_groups
    n = grp(gi).n; nu = n - 1;
    t_val = tinv(1 - (1-conf_level)/2, nu);   % two-tailed Student's t

    P_bar = mean(grp(gi).P_corr); S_P = std(grp(gi).P_corr); S_Pbar = S_P/sqrt(n);
    T_bar = mean(grp(gi).T_raw);  S_T = std(grp(gi).T_raw);  S_Tbar = S_T/sqrt(n);

    % --- Convert to SI for the ideal-gas / density calculation ---
    P_bar_Pa = rho_Hg * g_std * (P_bar * 0.0254);     % P = rho_Hg*g*h
    T_bar_K = (T_bar - 32)*5/9 + 273.15;
    rho_bar = P_bar_Pa / (R_air * T_bar_K);

    dP_Pa_per_inHg = rho_Hg * g_std * 0.0254;          % dP/dreading, Pa per inHg
    dT_K_per_degF = 5/9;                                % dT(K)/dT(degF)

    drho_dP = 1 / (R_air * T_bar_K);                     % kg/m^3 per Pa
    drho_dT = -P_bar_Pa / (R_air * T_bar_K^2);           % kg/m^3 per K

    % --- One-time-sample uncertainty (uses S_x) ---
    dP_onetime_Pa = t_val * S_P * dP_Pa_per_inHg;
    dT_onetime_K  = t_val * S_T * dT_K_per_degF;
    drho_onetime = sqrt( (drho_dP*dP_onetime_Pa)^2 + (drho_dT*dT_onetime_K)^2 );

    % --- Ensemble-average uncertainty (uses S_xbar) ---
    dP_ensavg_Pa = t_val * S_Pbar * dP_Pa_per_inHg;
    dT_ensavg_K  = t_val * S_Tbar * dT_K_per_degF;
    drho_ensavg = sqrt( (drho_dP*dP_ensavg_Pa)^2 + (drho_dT*dT_ensavg_K)^2 );

    % --- Resolution propagation (for significant-digit guidance) ---
    res_P_Pa = res_P_inHg * dP_Pa_per_inHg;
    res_T_K = res_T_degF * dT_K_per_degF;
    res_rho = sqrt( (drho_dP*res_P_Pa)^2 + (drho_dT*res_T_K)^2 );

    grp(gi).t_val = t_val; grp(gi).nu = nu;
    grp(gi).P_bar = P_bar; grp(gi).S_P = S_P; grp(gi).S_Pbar = S_Pbar;
    grp(gi).T_bar = T_bar; grp(gi).S_T = S_T; grp(gi).S_Tbar = S_Tbar;
    grp(gi).P_bar_Pa = P_bar_Pa; grp(gi).rho_bar = rho_bar;
    grp(gi).dP_onetime_Pa = dP_onetime_Pa; grp(gi).dT_onetime_K = dT_onetime_K;
    grp(gi).drho_onetime = drho_onetime;
    grp(gi).dP_ensavg_Pa = dP_ensavg_Pa; grp(gi).dT_ensavg_K = dT_ensavg_K;
    grp(gi).drho_ensavg = drho_ensavg;
    grp(gi).res_rho = res_rho;
end

fprintf('--- Table 1: one-time-sample uncertainty (95%% CI) ---\n');
for gi = 1:n_groups
    g = grp(gi);
    fprintf('Group %d (n=%2d): T=%.1f+/-%.2f degF  P_corr=%.4f+/-%.4f inHg  rho=%.5f+/-%.5f kg/m^3\n', ...
        g.id, g.n, g.T_bar, g.t_val*g.S_T, g.P_bar, g.t_val*g.S_P, g.rho_bar, g.drho_onetime);
end
fprintf('\n--- Table 2: ensemble-average uncertainty (95%% CI) ---\n');
for gi = 1:n_groups
    g = grp(gi);
    fprintf('Group %d (n=%2d): T=%.1f+/-%.3f degF  P_corr=%.4f+/-%.4f inHg  rho=%.5f+/-%.5f kg/m^3\n', ...
        g.id, g.n, g.T_bar, g.t_val*g.S_Tbar, g.P_bar, g.t_val*g.S_Pbar, g.rho_bar, g.drho_ensavg);
end
fprintf('\n--- Table 3: resolution ---\n');
fprintf('Barometer: %.3f inHg (%.3f mmHg).  Thermometer: %.2f degF (inferred).  rho: %.2e kg/m^3\n\n', ...
    res_P_inHg, res_P_inHg*25.4, res_T_degF, grp(1).res_rho);

%% ------------------------------------------------------------------------
%  SECTION 4: CONVERGENCE TEST (ensemble size, not time)
% -------------------------------------------------------------------------
%  How do the running mean, S_x, and S_xbar of the CORRECTED PRESSURE
%  change as more of a group's readings are included, in the order
%  recorded on the data sheet? Needs N>=2 for a sample standard
%  deviation to be defined.
% -------------------------------------------------------------------------

for gi = 1:n_groups
    P = grp(gi).P_corr; n = grp(gi).n;
    run_mean = nan(n,1); run_S = nan(n,1); run_Sbar = nan(n,1);
    for N = 2:n
        run_mean(N) = mean(P(1:N));
        run_S(N) = std(P(1:N));
        run_Sbar(N) = run_S(N)/sqrt(N);
    end
    grp(gi).run_mean = run_mean; grp(gi).run_S = run_S; grp(gi).run_Sbar = run_Sbar;
end

%% ------------------------------------------------------------------------
%  SECTION 5: PLOTS
% -------------------------------------------------------------------------

figures_dir = fullfile(pwd, 'figures');
if ~exist(figures_dir, 'dir')
    mkdir(figures_dir);
end

colors = lines(n_groups);
figure('Name','Convergence test comparison', 'Position', [100 100 1300 420]);
labels = {'Running mean, x\_bar\_N (in Hg)', 'Sample std dev, S\_x\_N (in Hg)', 'Std dev of means, S\_xbar\_N (in Hg)'};
fields = {'run_mean','run_S','run_Sbar'};
for p = 1:3
    subplot(1,3,p); hold on;
    for gi = 1:n_groups
        plot(1:grp(gi).n, grp(gi).(fields{p}), 'o-', 'Color', colors(gi,:), ...
            'DisplayName', sprintf('Group %d', grp(gi).id));
    end
    xlabel('Ensemble size, N'); ylabel(labels{p}); grid on;
    if p==1; legend('Location','best'); end
end
sgtitle('Convergence of Corrected Atmospheric Pressure Statistics, by Group');
exportgraphics(gcf, fullfile(figures_dir,'convergence_comparison.png'), 'Resolution', 150);

% --- Cross-group comparison bar chart: corrected pressure with 95% CI ---
figure('Name','Cross-group comparison');
P_means = [grp.P_bar]; P_err = arrayfun(@(g) g.t_val*g.S_P, grp);
errorbar([grp.id], P_means, P_err, 'o', 'LineWidth', 1.5, 'MarkerSize', 8, 'MarkerFaceColor','auto');
xlabel('Group'); ylabel('Corrected atmospheric pressure (in Hg)');
title('Corrected Pressure by Group, 95% One-Time-Sample Uncertainty');
xlim([0.5, n_groups+0.5]); xticks([grp.id]); grid on;
exportgraphics(gcf, fullfile(figures_dir,'group_comparison.png'), 'Resolution', 150);

fprintf('All plots generated. Script complete.\n');

%% ------------------------------------------------------------------------
%  SECTION 6: SAVE KEY NUMBERS FOR THE INDEPENDENT PYTHON CROSS-CHECK
% -------------------------------------------------------------------------

fid = fopen('matlab_check_values.txt', 'w');
for gi = 1:n_groups
    g = grp(gi);
    fprintf(fid, 'Group%d: P_bar=%.10g S_P=%.10g T_bar=%.10g S_T=%.10g rho_bar=%.10g drho_onetime=%.10g drho_ensavg=%.10g\n', ...
        g.id, g.P_bar, g.S_P, g.T_bar, g.S_T, g.rho_bar, g.drho_onetime, g.drho_ensavg);
end
fclose(fid);
fprintf('Check values written to matlab_check_values.txt\n');
