%% ========================================================================
%  AE 303 - LAB 2: TEST SECTION FLOW UNIFORMITY CHARACTERIZATION
%
%  This script is written as a TEACHING TOOL as well as a working data
%  reduction program. If you have never used MATLAB before, read the
%  comments -- they explain not only WHAT each line does but WHY it is
%  there, and they call out basic MATLAB syntax as it is introduced.
%
%  WHAT THIS SCRIPT DOES (high level):
%    1. For each of the three tunnel settings (0, 2, 5 in H2O), reads the
%       35-tube pitot rake (34 total-pressure tubes + 1 local static
%       tube, #7) plus the separate inlet static/total reference pair
%       (ports 61/62), each sampled 600 times at 10 Hz (60 s).
%    2. Reduces every rake tube's dynamic pressure, then the spatially-
%       averaged dynamic pressure/velocity over the measurement plane
%       (Eq. 1-8 of the lab manual).
%    3. Computes the unit Reynolds number at each real tunnel speed.
%    4. Maps the 34 individual tube velocities onto their actual (X,Z)
%       rake positions and produces a 2-D contour map, to visualize how
%       uniform (or not) the test-section flow actually is.
%    5. Runs the manual's specified convergence test (Eq. 9-10, 0.005%
%       threshold) on the time-averaging, and reports how many of the
%       600 samples were actually needed to reach it.
%
%  Companion documents (same folder):
%    - Lab2_Summary_Report.md   : the written lab report
%    - Lab2_Study_Guide.md      : plain-language walkthrough of the
%                                  theory, the data, and this code
%
%  NOT AVAILABLE IN THE SUPPLIED MATERIALS (flagged, not silently
%  skipped): the manual's Report requirement #3 says to "follow the
%  instructions in the file 'Lab2_Data Analysis Suggestion'" -- no such
%  file was included with the PDFs or the data file. This script instead
%  follows the manual's own fully-specified Eqs. (1)-(10), which are
%  sufficient to satisfy every item in the Report requirements list.
%
%  ASSUMPTION, stated explicitly (also called out in the Summary
%  Report): Note #5 in the data file says pressures are gauge and
%  "you must find and perform calculations with absolute pressure."
%  The dynamic pressure q = P0 - Ps does not actually need this (the
%  constant atmospheric offset cancels in the subtraction); where it DOES
%  matter is the ideal-gas density calculation, so the local absolute
%  static pressure (ambient barometric + the rake's own local gauge
%  static reading, port #7) is used for rho, rather than just the raw
%  barometric reading alone.
% =========================================================================

clear; clc; close all;

xlsfile = 'Lab 2 Data Fall 2026.xlsx';

%% ------------------------------------------------------------------------
%  SECTION 1: PORT GEOMETRY AND CONSTANTS
%  (Table 1 / Figure 1 of the lab manual, transcribed and cross-checked:
%  the 1.5 in vs 3 in tick spacing in Figure 1's sketch matches Table 1's
%  listed X positions exactly -- tight 1.5 in spacing only immediately
%  around the center cross point, 3 in spacing elsewhere.)
% -------------------------------------------------------------------------

% columns: [port, X (in), Z (in)]; function (total/static) handled below
port_geom = [ ...
     1, -19.5,   0;    2, -16.5,   0;    3, -13.5,   0;    4, -10.5,   0;
     5,  -7.5,   0;    6,  -4.5,   0;    7,  -1.5,   0;    8,   0.0,   0;
     9,   1.5,   0;   10,   4.5,   0;   11,   7.5,   0;   12,  10.5,   0;
    13,  13.5,   0;   14,  16.5,   0;   15,  19.5,   0;
    16,  -7.5,  13.5; 17,  -7.5,  10.5; 18,  -7.5,   7.5; 19,  -7.5,   4.5;
    20,  -7.5,   1.5; 21,  -7.5,  -1.5; 22,  -7.5,  -4.5; 23,  -7.5,  -7.5;
    24,  -7.5, -10.5; 25,  -7.5, -13.5;
    26,   7.5,  13.5; 27,   7.5,  10.5; 28,   7.5,   7.5; 29,   7.5,   4.5;
    30,   7.5,   1.5; 31,   7.5,  -1.5; 32,   7.5,  -4.5; 33,   7.5,  -7.5;
    34,   7.5, -10.5; 35,   7.5, -13.5];

static_port = 7;                                   % local static reference
total_ports = setdiff(port_geom(:,1), static_port);  % the other 34 tubes

sheets = {'0 in H20 Test', '2 in H20 Test', '5 in H20 Test'};
n_sheets = numel(sheets);
n_samp = 600;   % verified against the data file's own row count (600 "Sample N" rows)

Rspec = 1716.49;   % ft-lbf/(slug-R)
mu0 = 3.737e-7;    % lbf-s/ft^2, reference viscosity at T0
T0  = 518.67;      % R (59 degF)
Ssuth = 198.72;    % R

conv_threshold_pct = 0.005;   % required convergence threshold

%% ------------------------------------------------------------------------
%  SECTION 2: READ EACH TUNNEL SETTING
% -------------------------------------------------------------------------
%  Each sheet: row 1 = ambient pressure/temp + wind-tunnel temperature;
%  row 2 = port-number header (jumps straight from port 35 to ports 61,
%  62 -- verified directly, columns 2-36 = ports 1-35, columns 37-38 =
%  ports 61-62); rows 3-602 = the 600 raw time samples.
% -------------------------------------------------------------------------

tun = struct('name', {}, 'Pamb_inHg', {}, 'Ttunnel_F', {}, 'samples', {}, 'q_series', {});

for s = 1:n_sheets
    name = sheets{s};
    hdr = readmatrix(xlsfile, 'Sheet', name, 'Range', 'G1:G1');
    Pamb_inHg = hdr;
    Ttunnel_F = readmatrix(xlsfile, 'Sheet', name, 'Range', 'P1:P1');

    % All 37 port columns (1-35, 61, 62), all 600 samples, in one shot.
    raw = readmatrix(xlsfile, 'Sheet', name, 'Range', 'B3:AL602');   % 600 x 37

    tun(s).name = name;
    tun(s).Pamb_inHg = Pamb_inHg;
    tun(s).Ttunnel_F = Ttunnel_F;
    tun(s).samples = raw;   % column j = port j for j=1..35, col36=port61, col37=port62

    fprintf('Read %-16s P_amb=%.2f inHg, T_tunnel=%.2f degF\n', name, Pamb_inHg, Ttunnel_F);
end
fprintf('\n');

%% ------------------------------------------------------------------------
%  SECTION 3: DYNAMIC PRESSURE, DENSITY, AND SPATIALLY-AVERAGED VELOCITY
% -------------------------------------------------------------------------

for s = 1:n_sheets
    raw = tun(s).samples;
    Ps_series = raw(:, static_port);           % port 7's own time series, [psi]

    % q_k(t_i) = p_k(t_i) - p_s(t_i), THEN time-average (Eq. 4-5) -- for a
    % plain mean this is algebraically identical to time-averaging each
    % port first and subtracting, since mean(A-B) = mean(A)-mean(B).
    q_series = raw(:, total_ports) - Ps_series;   % 600 x 34, [psi]
    q_k = mean(q_series, 1)';                      % 34 x 1, time-averaged, [psi]

    q_hat = mean(q_k);                             % Eq. 7: spatially averaged, [psi]

    % --- Local absolute static pressure for the ideal-gas density calc
    % (assumption stated in the header comments above) ---
    Ps_mean_psi = mean(Ps_series);
    P_abs_psf = tun(s).Pamb_inHg * 70.726 + Ps_mean_psi * 144;
    T_R = tun(s).Ttunnel_F + 459.67;
    rho = P_abs_psf / (Rspec * T_R);               % slug/ft^3
    mu = mu0 * (T_R/T0)^1.5 * (T0+Ssuth) / (T_R+Ssuth);

    q_hat_psf = q_hat * 144;
    V_hat = sqrt(2*max(q_hat_psf,0) / rho);         % Eq. 8, [ft/s]
    ReL = rho * V_hat / mu;                          % Eq. 3, unit Re, [1/ft]

    % --- Individual tube velocities, for the contour map ---
    V_k = sqrt(2*max(q_k*144,0) / rho);             % Eq. 6, [ft/s], 34 x 1

    % --- Inlet reference pair (ports 61,62), independent cross-check ---
    q_inlet = mean(raw(:,37)) - mean(raw(:,36));    % col37=port62(total), col36=port61(static)

    tun(s).q_k = q_k; tun(s).q_hat = q_hat; tun(s).rho = rho; tun(s).mu = mu;
    tun(s).V_hat = V_hat; tun(s).ReL = ReL; tun(s).V_k = V_k; tun(s).q_inlet = q_inlet;
end

fprintf('--- Spatially-averaged dynamic pressure, velocity, unit Re ---\n');
for s = 1:n_sheets
    fprintf('%-16s q_hat=%+.6f psi  V_hat=%7.3f ft/s  ReL=%.2e /ft  (rake q_hat vs inlet q: %.6f vs %.6f psi)\n', ...
        tun(s).name, tun(s).q_hat, tun(s).V_hat, tun(s).ReL, tun(s).q_hat, tun(s).q_inlet);
end
fprintf('\n');

%% ------------------------------------------------------------------------
%  SECTION 4: CONVERGENCE TEST (Eq. 9-10, threshold = 0.005%)
% -------------------------------------------------------------------------
%  Run on the SPATIALLY-AVERAGED dynamic pressure's running time-average
%  (i.e. q_hat recomputed using only the first N samples, N = 1..600),
%  for the two REAL tunnel speeds. "Converged" means 5 CONSECUTIVE N
%  values with percentage convergence below the threshold, exactly as
%  the manual's own worked example describes.
% -------------------------------------------------------------------------

for s = 1:n_sheets
    raw = tun(s).samples;
    Ps_series = raw(:, static_port);
    q_series = raw(:, total_ports) - Ps_series;      % 600 x 34
    qhat_series = mean(q_series, 2);                  % 600 x 1, spatial average at each sample

    running_mean = cumsum(qhat_series) ./ (1:n_samp)';   % Eq. 10, x_N for N=1..600
    pct_conv = abs(diff(running_mean) ./ running_mean(1:end-1)) * 100;   % Eq. 9, length 599

    % find smallest N such that pct_conv(N), pct_conv(N+1), ..., pct_conv(N+4)
    % are ALL below threshold (5 consecutive values)
    below = pct_conv < conv_threshold_pct;
    N_converged = NaN;
    for i = 1:(numel(below)-4)
        if all(below(i:i+4))
            N_converged = i + 1;   % +1: pct_conv(i) compares running_mean(i) and (i+1)
            break;
        end
    end

    tun(s).running_mean = running_mean;
    tun(s).pct_conv = pct_conv;
    tun(s).N_converged = N_converged;

    if isnan(N_converged)
        fprintf('%-16s did NOT reach %.3f%% convergence (5 consecutive) within %d samples\n', ...
            tun(s).name, conv_threshold_pct, n_samp);
    else
        fprintf('%-16s converged (5 consecutive points < %.3f%%) at N = %d samples\n', ...
            tun(s).name, conv_threshold_pct, N_converged);
    end
end
fprintf('\n');

%% ------------------------------------------------------------------------
%  SECTION 5: PLOTS
% -------------------------------------------------------------------------

figures_dir = fullfile(pwd, 'figures');
if ~exist(figures_dir, 'dir')
    mkdir(figures_dir);
end

X = port_geom(ismember(port_geom(:,1), total_ports), 2);
Z = port_geom(ismember(port_geom(:,1), total_ports), 3);

% --- Plot 1: 2-D velocity contour maps, 2 and 5 in H2O settings ---
figure('Name','Velocity contour maps', 'Position', [100 100 1100 480]);
for s = 2:n_sheets   % skip the 0 in H2O (wind-off) setting -- no real flow to map
    subplot(1,2,s-1);
    [Xg, Zg] = meshgrid(linspace(min(X),max(X),100), linspace(min(Z),max(Z),100));
    F = scatteredInterpolant(X, Z, tun(s).V_k, 'linear', 'none');
    Vg = F(Xg, Zg);
    contourf(Xg, Zg, Vg, 15, 'LineStyle','none'); hold on;
    plot(X, Z, 'k.', 'MarkerSize', 10);
    colorbar; axis equal tight;
    xlabel('X (in)'); ylabel('Z (in)');
    title(sprintf('%s: V (ft/s)', tun(s).name));
end
exportgraphics(gcf, fullfile(figures_dir,'velocity_contours.png'), 'Resolution', 150);

% --- Plot 2: convergence test, running mean and percentage convergence ---
figure('Name','Convergence test', 'Position', [100 100 1100 480]);
for s = 2:n_sheets
    subplot(1,2,s-1);
    semilogy(2:n_samp, tun(s).pct_conv, '-b'); hold on;
    yline(conv_threshold_pct, 'r--', sprintf('%.3f%% threshold', conv_threshold_pct));
    if ~isnan(tun(s).N_converged)
        xline(tun(s).N_converged, 'k:', sprintf('N=%d', tun(s).N_converged));
    end
    xlabel('Number of samples, N'); ylabel('Percentage convergence (%)');
    title(sprintf('%s', tun(s).name)); grid on;
end
exportgraphics(gcf, fullfile(figures_dir,'convergence_test.png'), 'Resolution', 150);

fprintf('All plots generated. Script complete.\n');

%% ------------------------------------------------------------------------
%  SECTION 6: SAVE KEY NUMBERS FOR THE INDEPENDENT PYTHON CROSS-CHECK
% -------------------------------------------------------------------------

fid = fopen('matlab_check_values.txt', 'w');
for s = 1:n_sheets
    fprintf(fid, '%s: q_hat=%.10g V_hat=%.10g ReL=%.10g N_converged=%g\n', ...
        strrep(tun(s).name,' ','_'), tun(s).q_hat, tun(s).V_hat, tun(s).ReL, tun(s).N_converged);
end
fclose(fid);
fprintf('Check values written to matlab_check_values.txt\n');
