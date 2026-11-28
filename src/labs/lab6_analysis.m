%% ========================================================================
%  AE 303 - LAB 6: ROUND JET PIV MEASUREMENT (EduPIV)
%
%  This script is written as a TEACHING TOOL as well as a working data
%  reduction program. If you have never used MATLAB before, read the
%  comments -- they explain not only WHAT each line does but WHY it is
%  there, and they call out basic MATLAB syntax as it is introduced.
%
%  WHAT THIS SCRIPT DOES (high level):
%    1. Loads the 300 raw PIV vector-field .csv files (one per time step,
%       150 Hz -> 2.0 s of data) exported by Dantec DynamicStudio.
%    2. Builds the measurement grid, non-dimensionalized by the nozzle
%       exit diameter D, and masks out flagged ("bad") vectors.
%    3. Computes the time-averaged (mean) velocity field and, from the
%       instantaneous fluctuations about that mean, the Reynolds normal
%       stresses (u'^2, v'^2) and Reynolds shear stress (u'v').
%    4. Computes the instantaneous out-of-plane vorticity at every time
%       step and time-averages it to get the mean vorticity field.
%    5. Plots everything the lab report asks for (contour maps over the
%       full field of view, plus streamwise profiles at selected
%       stations).
%
%  Companion documents (same folder):
%    - Lab6_Summary_Report.md   : the written lab report (numbers below
%                                  are reproduced and discussed there)
%    - Lab6_Study_Guide.md      : plain-language walkthrough of the
%                                  theory, the data, and this code
%
%  MATLAB BASICS USED THROUGHOUT THIS SCRIPT (read this once):
%    - A "%" starts a comment; MATLAB ignores everything after it.
%    - A "%%" starts a new "cell" / section (Editor shows a divider);
%      purely organizational, has no effect on how the code runs.
%    - MATLAB's basic data type is the MATRIX. Operations with a DOT in
%      front (.*  ./  .^) are ELEMENT-WISE, applied to every entry
%      independently.
%    - A(:,:,k) means "every row, every column, of PAGE k" of a 3-D
%      array -- here, page k is the k-th PIV snapshot in time.
%    - 'omitnan' tells MATLAB's statistics functions (mean, max, ...) to
%      skip NaN ("Not a Number") entries instead of propagating them.
%
%  IMPORTANT ASSUMPTION (stated explicitly, not buried in code -- also
%  called out in the Summary Report):
%    The lab manual does not label which in-plane image axis is the
%    STREAMWISE (downstream) direction and which is CROSS-STREAM. From
%    the Equipment/Procedure sections: the nozzle is mounted HORIZONTAL
%    and the camera looks PERPENDICULAR to the (vertical) tank wall. That
%    means the camera's horizontal image axis lines up with the jet's
%    horizontal shooting direction, and its vertical image axis is
%    transverse to the jet. The raw column named "x" in the .csv files is
%    therefore taken as STREAMWISE (downstream distance from the nozzle
%    exit) and "y" as CROSS-STREAM.
% =========================================================================

clear;      % wipe all variables from the workspace (start clean)
clc;        % clear the Command Window text
close all;  % close any open figure windows from a previous run

%% ------------------------------------------------------------------------
%  SECTION 1: EQUIPMENT AND TEST-CONDITION CONSTANTS
%  (taken directly from the Lab 6 instruction sheet, "Equipment" Table 1
%  and the "Procedure" section)
% -------------------------------------------------------------------------

D_mm = 50;              % nozzle exit diameter, D,                 [mm]
D    = D_mm / 1000;      % same, in meters,                          [m]

fs = 150;                % camera trigger (sampling) rate,          [Hz]
N  = 300;                 % number of PIV snapshots (2.0 s of data)

winsize = [119, 74];      % vector-grid size: [n_x, n_y] (Width, Height
                           % from the .csv "GridSize" header)

data_dir = fullfile('EduPIV_Lab_Data');
file_pattern = 'EduPIV_lab.62tbxosb.%06d.csv';

% Each .csv has 5 metadata lines, then 1 column-header line, then exactly
% winsize(1)*winsize(2) = 8806 numeric data rows. We skip those 6 header
% lines EXPLICITLY (NumHeaderLines) rather than relying on readmatrix to
% auto-detect where the numbers start -- the same "don't let MATLAB guess
% the range" rule used for the Excel data in Lab 5.
n_header_lines = 6;
L = winsize(1) * winsize(2);   % number of grid points per snapshot, 8806

fprintf('--- Test setup ---\n');
fprintf('Nozzle diameter D = %.1f mm\n', D_mm);
fprintf('Sampling: N = %d snapshots at fs = %d Hz (%.2f s of data)\n\n', ...
         N, fs, N/fs);

%% ------------------------------------------------------------------------
%  SECTION 2: READ AND PARSE THE RAW PIV VECTOR FIELDS
% -------------------------------------------------------------------------
%  Column layout of each .csv (verified by inspection before writing this
%  script -- see header row "x,y,x (pix)[pix],y (pix)[pix],x (mm)[mm],
%  y (mm)[mm],U pix[pix],V pix[pix],U[m/s],V[m/s],Status"):
%     1:x_idx  2:y_idx  3:x(pix) 4:y(pix) 5:x(mm) 6:y(mm)
%     7:U(pix) 8:V(pix) 9:U(m/s) 10:V(m/s) 11:Status
%  Status ~= 0 flags a vector DynamicStudio considers unreliable; those
%  are replaced with NaN below, exactly as the instructor-provided
%  ImportData_EduPIV.m script does.
%
%  Grid layout within a snapshot: column 1 ("x_idx") cycles fastest
%  (0..118, i.e. 119 values) before column 2 ("y_idx") advances, so the
%  grid point order is x-fastest, y-slowest. Reshaping column-major into
%  an [119 x 74] matrix therefore puts the STREAMWISE (x) index on
%  dimension 1 and the CROSS-STREAM (y) index on dimension 2.
% -------------------------------------------------------------------------

u = nan(winsize(1), winsize(2), N);   % streamwise velocity,  [m/s]
v = nan(winsize(1), winsize(2), N);   % cross-stream velocity, [m/s]
X_mm = [];  Y_mm = [];                 % filled in on the first snapshot

for k = 1:N
    if mod(k,50) == 0
        fprintf('Reading snapshot %d of %d\n', k, N);
    end
    file = fullfile(data_dir, sprintf(file_pattern, k-1));
    raw  = readmatrix(file, 'NumHeaderLines', n_header_lines);   % L x 11

    % reshape(column, nrows, ncols) fills down the first dimension first,
    % which matches the x-fastest ordering confirmed above.
    u_k = reshape(raw(:,9),  winsize(1), winsize(2));
    v_k = reshape(raw(:,10), winsize(1), winsize(2));
    status_k = reshape(raw(:,11), winsize(1), winsize(2));

    bad = status_k ~= 0;
    u_k(bad) = NaN;
    v_k(bad) = NaN;

    u(:,:,k) = u_k;
    v(:,:,k) = v_k;

    if k == 1
        X_mm = reshape(raw(:,5), winsize(1), winsize(2));   % grid is fixed
        Y_mm = reshape(raw(:,6), winsize(1), winsize(2));   % across all snapshots
    end
end
fprintf('Done reading %d snapshots.\n\n', N);

% --- Verify the grid: constant spacing, and matches the assumed layout
dx_mm = mean(diff(unique(X_mm(:))));
dy_mm = mean(diff(unique(Y_mm(:))));
fprintf('--- Grid check ---\n');
fprintf('Unique x grid points: %d (expect %d)\n', numel(unique(X_mm(:))), winsize(1));
fprintf('Unique y grid points: %d (expect %d)\n', numel(unique(Y_mm(:))), winsize(2));
fprintf('Grid spacing: dx = %.5f mm, dy = %.5f mm (should match, uniform grid)\n', dx_mm, dy_mm);

frac_bad = mean(isnan(u(:)));
fprintf('Fraction of vectors flagged bad (NaN) over all %d snapshots: %.2f%%\n\n', N, 100*frac_bad);

% --- Non-dimensional coordinates, per report requirement #5 ---
Xd = X_mm / D_mm;   % x / D
Yd = Y_mm / D_mm;   % y / D

%% ------------------------------------------------------------------------
%  SECTION 3: TIME-AVERAGED MEAN FLOW AND FLUCTUATIONS
% -------------------------------------------------------------------------
%  The lab manual's "ergodic flow" note says a 2-second sample is enough
%  for the time average to represent the true (converged) mean flow. The
%  mean is taken over the 3rd (time) dimension, skipping NaNs so that a
%  flagged vector at one time step doesn't knock out that whole grid
%  point's statistics for every other time step.
% -------------------------------------------------------------------------

Ubar = mean(u, 3, 'omitnan');   % time-averaged streamwise velocity,  [m/s]
Vbar = mean(v, 3, 'omitnan');   % time-averaged cross-stream velocity, [m/s]

% Fluctuating components: u' = u - Ubar, v' = v - Vbar, at every time
% step. Ubar/Vbar are [119x74]; MATLAB automatically "broadcasts" them
% against the [119x74xN] arrays u, v (implicit expansion along dim 3).
up = u - Ubar;
vp = v - Vbar;

%% ------------------------------------------------------------------------
%  SECTION 4: REYNOLDS NORMAL AND SHEAR STRESSES
% -------------------------------------------------------------------------
%  Reynolds normal stresses:   u'^2 ,  v'^2   (time-averaged)
%  Reynolds shear stress:      u'v'            (time-averaged)
%  These are exactly the turbulence statistics report requirement #3 and
%  #4 ask for.
% -------------------------------------------------------------------------

uu = mean(up.^2, 3, 'omitnan');   % Reynolds normal stress, u'^2, [m^2/s^2]
vv = mean(vp.^2, 3, 'omitnan');   % Reynolds normal stress, v'^2, [m^2/s^2]
uv = mean(up.*vp, 3, 'omitnan');  % Reynolds shear stress,  u'v', [m^2/s^2]

%% ------------------------------------------------------------------------
%  SECTION 5: VORTICITY
% -------------------------------------------------------------------------
%  Out-of-plane vorticity:  omega_z = dv/dx - du/dy
%
%  ASSUMPTION (stated explicitly, also noted in the Summary Report): the
%  manual does not say whether the requested "vorticity magnitude
%  distribution" should come from the mean velocity field or be a time
%  average of the INSTANTANEOUS vorticity. We compute it the same way as
%  the Reynolds stresses above -- instantaneous vorticity at every time
%  step, then time-averaged -- for methodological consistency with
%  Section 4.
%
%  MATLAB's gradient(F, hx, hy) convention: for a matrix F, the FIRST
%  output is the derivative along F's 2nd dimension (columns), using
%  spacing hx; the SECOND output is along F's 1st dimension (rows), using
%  spacing hy. Our arrays store x (streamwise) on dimension 1 and y
%  (cross-stream) on dimension 2 -- the OPPOSITE of MATLAB's naming -- so
%  we must swap which output we call "d/dx" and which we call "d/dy".
%  We verify this with a self-check below using the X grid itself (whose
%  true gradient we already know) before trusting it on real velocity
%  data.
% -------------------------------------------------------------------------

dx_m = dx_mm / 1000;   % grid spacing, meters
dy_m = dy_mm / 1000;

[dXdy_check, dXdx_check] = gradient(X_mm, dy_mm, dx_mm);
fprintf('--- Vorticity orientation self-check (expect ~1 and ~0) ---\n');
fprintf('d(X)/dx (should be ~1): %.4f\n', median(dXdx_check(:), 'omitnan'));
fprintf('d(X)/dy (should be ~0): %.4f\n\n', median(dXdy_check(:), 'omitnan'));

omega_z = nan(winsize(1), winsize(2), N);
for k = 1:N
    [dv_dy, dv_dx] = gradient(v(:,:,k), dy_m, dx_m);
    [du_dy, du_dx] = gradient(u(:,:,k), dy_m, dx_m);
    omega_z(:,:,k) = dv_dx - du_dy;   % [1/s]
end

omega_bar = mean(omega_z, 3, 'omitnan');    % time-averaged vorticity, [1/s]
omega_mag = abs(omega_bar);                  % "vorticity magnitude" (planar flow
                                               % only has a z-component, so its
                                               % magnitude is simply |omega_z|)

%% ------------------------------------------------------------------------
%  SECTION 6: STREAMWISE PROFILE STATIONS
% -------------------------------------------------------------------------
%  Report requirement #6 asks for the streamwise variation of the mean
%  velocity and turbulence statistics "at selected streamwise locations."
%  The field of view only spans x/D = 0 to ~0.27 (a close-up just
%  downstream of the nozzle exit, not the whole jet), so the 5 stations
%  below are spread across that available range, inset slightly from the
%  very first/last grid columns to avoid one-sided-difference edge
%  effects in the vorticity field.
% -------------------------------------------------------------------------

station_idx = round(linspace(5, winsize(1)-4, 5));   % 5 streamwise stations
fprintf('--- Selected streamwise stations ---\n');
for s = station_idx
    fprintf('  x/D = %.4f\n', Xd(s,1));
end
fprintf('\n');

%% ------------------------------------------------------------------------
%  SECTION 7: PLOTS
% -------------------------------------------------------------------------
%  Each figure is saved to disk as a PNG file (folder "figures/") using
%  exportgraphics, so the plots can be viewed/inserted into the report
%  without having to re-run MATLAB.
% -------------------------------------------------------------------------

% NOTE: exportgraphics (unlike mkdir) does not reliably resolve RELATIVE
% paths in headless/-batch MATLAB sessions -- it can fail with "No such
% file or directory" even though the folder exists. Building an absolute
% path with fullfile(pwd, ...) avoids that.
figures_dir = fullfile(pwd, 'figures');
if ~exist(figures_dir, 'dir')
    mkdir(figures_dir);
end

% --- Plot 1 (Req. #2): time-averaged u-velocity contour map -------------
figure('Name','Mean u-velocity');
contourf(Xd, Yd, Ubar, 20, 'LineStyle', 'none');
colorbar; axis equal tight; colormap(parula);
xlabel('x / D'); ylabel('y / D');
title('Time-Averaged Streamwise Velocity, U (m/s)');
exportgraphics(gcf, fullfile(figures_dir,'mean_u_contour.png'), 'Resolution', 150);

% --- Plot 2 (Req. #3): Reynolds normal stress contours, u'^2 and v'^2 ---
figure('Name','Reynolds normal stresses');
subplot(1,2,1);
contourf(Xd, Yd, uu, 20, 'LineStyle', 'none');
colorbar; axis equal tight;
xlabel('x / D'); ylabel('y / D'); title("u'^2 (m^2/s^2)");
subplot(1,2,2);
contourf(Xd, Yd, vv, 20, 'LineStyle', 'none');
colorbar; axis equal tight;
xlabel('x / D'); ylabel('y / D'); title("v'^2 (m^2/s^2)");
sgtitle('Reynolds Normal Stresses');
exportgraphics(gcf, fullfile(figures_dir,'reynolds_normal_stress.png'), 'Resolution', 150);

% --- Plot 3 (Req. #4): Reynolds shear stress contour, u'v' --------------
figure('Name','Reynolds shear stress');
contourf(Xd, Yd, uv, 20, 'LineStyle', 'none');
colorbar; axis equal tight;
xlabel('x / D'); ylabel('y / D');
title("Reynolds Shear Stress, u'v' (m^2/s^2)");
exportgraphics(gcf, fullfile(figures_dir,'reynolds_shear_stress.png'), 'Resolution', 150);

% --- Plot 4 (Req. #5): vorticity magnitude distribution -----------------
figure('Name','Vorticity magnitude');
contourf(Xd, Yd, omega_mag, 20, 'LineStyle', 'none');
colorbar; axis equal tight;
xlabel('x / D'); ylabel('y / D');
title('Mean Vorticity Magnitude, |\omega_z| (1/s)');
exportgraphics(gcf, fullfile(figures_dir,'vorticity_magnitude.png'), 'Resolution', 150);

% --- Plot 5 (Req. #6): streamwise variation of profiles -----------------
colors = lines(numel(station_idx));
legend_labels = arrayfun(@(s) sprintf('x/D = %.3f', Xd(s,1)), station_idx, 'UniformOutput', false);

figure('Name','Streamwise variation of profiles', 'Position', [100 100 1100 700]);

subplot(2,2,1); hold on;
for i = 1:numel(station_idx)
    s = station_idx(i);
    plot(Yd(s,:), Ubar(s,:), '-', 'Color', colors(i,:), 'LineWidth', 1.5);
end
xlabel('y / D'); ylabel('U (m/s)'); title('Mean Velocity Profiles'); grid on;

subplot(2,2,2); hold on;
for i = 1:numel(station_idx)
    s = station_idx(i);
    plot(Yd(s,:), uu(s,:), '-', 'Color', colors(i,:), 'LineWidth', 1.5);
    plot(Yd(s,:), vv(s,:), '--', 'Color', colors(i,:), 'LineWidth', 1.5);
end
xlabel('y / D'); ylabel("Reynolds normal stress (m^2/s^2)");
title("u'^2 (solid), v'^2 (dashed)"); grid on;

subplot(2,2,3); hold on;
for i = 1:numel(station_idx)
    s = station_idx(i);
    plot(Yd(s,:), uv(s,:), '-', 'Color', colors(i,:), 'LineWidth', 1.5);
end
xlabel('y / D'); ylabel("u'v' (m^2/s^2)"); title('Reynolds Shear Stress Profiles'); grid on;

subplot(2,2,4); hold on;
for i = 1:numel(station_idx)
    s = station_idx(i);
    plot(Yd(s,:), omega_bar(s,:), '-', 'Color', colors(i,:), 'LineWidth', 1.5);
end
xlabel('y / D'); ylabel('\omega_z (1/s)'); title('Vorticity Profiles'); grid on;
legend(legend_labels, 'Location', 'eastoutside');

sgtitle('Streamwise Variation of Flow Statistics');
exportgraphics(gcf, fullfile(figures_dir,'streamwise_profiles.png'), 'Resolution', 150);

fprintf('All plots generated. Script complete.\n');

%% ------------------------------------------------------------------------
%  SECTION 8: SAVE KEY NUMBERS FOR THE INDEPENDENT PYTHON CROSS-CHECK
% -------------------------------------------------------------------------
%  A handful of scalar numbers (not full fields) are written out so the
%  independent Python re-derivation (lab6_verification.py) can diff
%  against them without needing to parse MATLAB's own binary formats.
% -------------------------------------------------------------------------

check_point = [60, 37];    % an arbitrary interior grid point (row, col)
fid = fopen('matlab_check_values.txt', 'w');
fprintf(fid, 'check_point_row=%d\n', check_point(1));
fprintf(fid, 'check_point_col=%d\n', check_point(2));
fprintf(fid, 'Ubar=%.10g\n', Ubar(check_point(1), check_point(2)));
fprintf(fid, 'Vbar=%.10g\n', Vbar(check_point(1), check_point(2)));
fprintf(fid, 'uu=%.10g\n', uu(check_point(1), check_point(2)));
fprintf(fid, 'vv=%.10g\n', vv(check_point(1), check_point(2)));
fprintf(fid, 'uv=%.10g\n', uv(check_point(1), check_point(2)));
fprintf(fid, 'omega_bar=%.10g\n', omega_bar(check_point(1), check_point(2)));
fprintf(fid, 'frac_bad=%.10g\n', frac_bad);
fprintf(fid, 'dx_mm=%.10g\n', dx_mm);
fprintf(fid, 'dy_mm=%.10g\n', dy_mm);
fclose(fid);
fprintf('Check values for Python cross-check written to matlab_check_values.txt\n');
