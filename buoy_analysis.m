%% BUOY_ANALYSIS.m
%  Stability and sensitivity analysis for the deployment buoy submodule.
%  
%  Reference: Enclosure Subsystem - Surface Buoy Submodule
%  Geometry: extracted from Buoy_Design.step using cross-section sampling.
%  Author: hllale010
%  Date:   May 2026
%
%  Run this whole script as-is. Requires buoy_profile.dat in the same folder.
%  
%  Outputs:
%    Figure 1: Buoy profile and waterline visualisation
%    Figure 2: GZ curve (righting arm vs heel angle)
%    Figure 3: Sensitivity sweep on electronics mass (freeboard, GM)
%    Figure 4: Sensitivity sweep on water density (fresh -> sea)
%    Figure 5: Sensitivity sweep on electronics CG location
%
%  All dimensions in mm, masses in g, forces in N.
%  ============================================================================

clear; clc; close all;

%% =====================  Constants  =====================
g     = 9.81;     % m/s^2
rho_sw = 1025;    % kg/m^3, seawater
rho_fw = 1000;    % kg/m^3, fresh water

%% =====================  Load buoy profile  =====================
% buoy_profile.dat is a 2-column file: z (mm), r (mm)
% Generated from the STEP file by axial slicing.

data = load('buoy_profile.dat');
z_prof = data(:,1);
r_prof = data(:,2);

% Smooth out the top lid recess for cleaner analysis.
% Above z=144 mm the profile has a step (lid sits inside the rim).
% This is well above the waterline (~100 mm) so we cap r=75 mm for the
% topmost 5 mm. Doesn't affect float/stability up to ~50 deg heel.
r_prof(z_prof >= 144) = 75.0;

H_buoy = max(z_prof);   % overall height (mm)

%% =====================  System mass breakdown  =====================
% From Prusa slicer (actual printed weights at planned settings):
m_PLA_stem    =  94.50;   % "electronic compartment" - inner stem cylinder
m_PLA_float   = 102.78;   % "float" - outer shell/donut
m_PLA_inlid   =  22.26;   % inner lid (electronics access)
m_PLA_outlid  =  52.67;   % outer lid

% Foam in outer ring: ~552 cm^3 internal volume @ ~30 kg/m^3 (pool-noodle PE)
V_foam_cm3 = 552;
rho_foam   = 30e-6;       % g/mm^3 = kg/m^3 * 1e-6  (30 kg/m^3)
m_foam     = V_foam_cm3 * 1e3 * rho_foam;   % ~16.6 g

% Electronics payload (group estimate -- refine when known)
m_electronics = 400.0;

% Vertical CG locations of each component (mm from bottom of buoy)
% These are best estimates of where each piece's CG sits.
z_PLA_stem   = 38;       % stem extends z=0 to 76, CG mid-stem
z_PLA_float  = 110;      % outer shell mass mostly in cap (z=80 to 144)
z_PLA_inlid  = 145;
z_PLA_outlid = 144;
z_foam       = 105;      % centroid of outer ring fill
z_electronics_default = 25;  % mounted LOW in inner cavity

% Build component table
component_names = {'PLA stem','PLA float','PLA inner lid','PLA outer lid', ...
                   'Foam','Electronics'};
m_components_g  = [m_PLA_stem, m_PLA_float, m_PLA_inlid, m_PLA_outlid, ...
                   m_foam, m_electronics];
z_components    = [z_PLA_stem, z_PLA_float, z_PLA_inlid, z_PLA_outlid, ...
                   z_foam, z_electronics_default];

m_total_g = sum(m_components_g);
z_G       = sum(m_components_g .* z_components) / m_total_g;

fprintf('==============================================================\n');
fprintf(' SYSTEM MASS BREAKDOWN\n');
fprintf('==============================================================\n');
for k = 1:length(component_names)
    fprintf('  %-20s : %7.2f g  @  z = %5.1f mm\n', ...
        component_names{k}, m_components_g(k), z_components(k));
end
fprintf('  ----------------------------------------------------------\n');
fprintf('  TOTAL                : %7.2f g\n', m_total_g);
fprintf('  CG height z_G        : %7.2f mm\n', z_G);
fprintf('\n');

%% =====================  Required submerged volume  =====================
V_req_mm3 = (m_total_g/1000) / rho_sw * 1e9;   % mm^3
V_req_cm3 = V_req_mm3 / 1000;

%% ============  Section 1: Upright equilibrium  ============
fprintf('==============================================================\n');
fprintf(' SECTION 1: UPRIGHT EQUILIBRIUM\n');
fprintf('==============================================================\n');

z_w_upright = find_waterline(0, V_req_mm3, z_prof, r_prof);
[V_sub_0, x_cb_0, z_cb_0] = submerged_geometry(0, z_w_upright, z_prof, r_prof);
freeboard_0 = H_buoy - z_w_upright;

% Metacentric quantities at upright
R_wl  = interp1(z_prof, r_prof, z_w_upright);
I_wl  = pi * R_wl^4 / 4;          % waterplane moment of inertia
BM_0  = I_wl / V_sub_0;
BG_0  = z_G - z_cb_0;
GM_0  = BM_0 - BG_0;

fprintf('  Waterline height z_w    : %7.2f mm\n', z_w_upright);
fprintf('  Freeboard               : %7.2f mm\n', freeboard_0);
fprintf('  Submerged volume V_sub  : %7.2f cm^3 (target %.2f)\n', ...
    V_sub_0/1000, V_req_cm3);
fprintf('  Submerged fraction      : %7.1f %%\n', V_sub_0/(pi*max(r_prof)^2*H_buoy)*100);
fprintf('  Centre of buoyancy z_CB : %7.2f mm\n', z_cb_0);
fprintf('  CG above CB? (BG)       : %7.2f mm  %s\n', BG_0, ...
    ternary(BG_0<0, '(CG BELOW CB - pendulum-stable)', '(CG above CB)'));
fprintf('  Waterplane radius R_wl  : %7.2f mm\n', R_wl);
fprintf('  Metacentric radius BM   : %7.2f mm\n', BM_0);
fprintf('  Metacentric height GM   : %7.2f mm  %s\n', GM_0, ...
    ternary(GM_0>0, '(STABLE)', '(UNSTABLE)'));
fprintf('  Max buoyancy F_b        : %7.3f N\n', rho_sw*g*V_req_mm3*1e-9 * V_sub_0/V_req_mm3 );
fprintf('  Max buoyancy at full submersion: %.3f N (%.0f g lift)\n', ...
    rho_sw*g*sum(pi*r_prof.^2)*1e-9*mean(diff(z_prof)), ...
    rho_sw*sum(pi*r_prof.^2)*mean(diff(z_prof))*1e-6);
fprintf('\n');

%% ============  Section 2: GZ curve  ============
fprintf('==============================================================\n');
fprintf(' SECTION 2: GZ CURVE (righting arm vs heel angle)\n');
fprintf('==============================================================\n');

heel_deg = 0:2:70;
GZ      = zeros(size(heel_deg));
z_w_arr = zeros(size(heel_deg));

for k = 1:length(heel_deg)
    theta = deg2rad(heel_deg(k));
    z_w_k = find_waterline(theta, V_req_mm3, z_prof, r_prof);
    [~, x_cb_k, z_cb_k] = submerged_geometry(theta, z_w_k, z_prof, r_prof);
    % World-frame x of B and G:
    Gx_world = z_G   * sin(theta);
    Bx_world = x_cb_k*cos(theta) + z_cb_k*sin(theta);
    GZ(k)      = Bx_world - Gx_world;
    z_w_arr(k) = z_w_k;
end

% Small-angle slope -> GM check
GM_smallangle = (GZ(2)-GZ(1)) / deg2rad(heel_deg(2)-heel_deg(1));
fprintf('  GM from upright analysis: %.2f mm\n', GM_0);
fprintf('  GM from GZ-slope (small): %.2f mm  (should match)\n', GM_smallangle);

% Max GZ and angle of vanishing stability
[GZmax, idxmax] = max(GZ);
fprintf('  Max GZ          : %.2f mm at %d deg heel\n', GZmax, heel_deg(idxmax));

zero_idx = find(GZ(idxmax:end) < 0, 1) + idxmax - 1;
if isempty(zero_idx)
    fprintf('  Vanishing stability: NOT REACHED within 0-70 deg sweep\n');
    fprintf('    -> Buoy is extremely capsize-resistant.\n');
else
    a1 = heel_deg(zero_idx-1); a2 = heel_deg(zero_idx);
    g1 = GZ(zero_idx-1);       g2 = GZ(zero_idx);
    angle_vanish = a1 + (0-g1)/(g2-g1)*(a2-a1);
    fprintf('  Angle of vanishing stability: %.1f deg\n', angle_vanish);
end
fprintf('\n');

%% ============  Section 3: Sensitivity on electronics mass  ============
fprintf('==============================================================\n');
fprintf(' SECTION 3: SENSITIVITY -- ELECTRONICS MASS\n');
fprintf('==============================================================\n');
fprintf('  Sweeping electronics mass 100..800 g (default 400 g)\n');

m_elec_sweep = 100:50:800;
freeboard_sweep = zeros(size(m_elec_sweep));
GM_sweep       = zeros(size(m_elec_sweep));

for k = 1:length(m_elec_sweep)
    m_e = m_elec_sweep(k);
    m_tot_k = m_total_g - m_electronics + m_e;
    z_G_k = (sum(m_components_g(1:end-1).*z_components(1:end-1)) + ...
             m_e*z_electronics_default) / m_tot_k;
    V_req_k = (m_tot_k/1000) / rho_sw * 1e9;
    z_w_k = find_waterline(0, V_req_k, z_prof, r_prof);
    [V_sub_k, ~, z_cb_k] = submerged_geometry(0, z_w_k, z_prof, r_prof);
    R_wl_k = interp1(z_prof, r_prof, z_w_k);
    BM_k = (pi*R_wl_k^4/4) / V_sub_k;
    GM_k = BM_k - (z_G_k - z_cb_k);
    freeboard_sweep(k) = H_buoy - z_w_k;
    GM_sweep(k)       = GM_k;
end

% Print a few key points
for m_check = [200 400 600 800]
    [~, ki] = min(abs(m_elec_sweep - m_check));
    fprintf('  m_electronics = %3d g:  freeboard = %5.2f mm,  GM = %6.2f mm\n', ...
        m_elec_sweep(ki), freeboard_sweep(ki), GM_sweep(ki));
end
fprintf('\n');

%% ============  Section 4: Sensitivity on water density  ============
fprintf('==============================================================\n');
fprintf(' SECTION 4: SENSITIVITY -- WATER DENSITY (fresh vs sea)\n');
fprintf('==============================================================\n');

rho_sweep = linspace(1000, 1030, 31);   % kg/m^3
freeboard_rho = zeros(size(rho_sweep));
GM_rho        = zeros(size(rho_sweep));

for k = 1:length(rho_sweep)
    rho_k = rho_sweep(k);
    V_req_k = (m_total_g/1000) / rho_k * 1e9;
    z_w_k = find_waterline(0, V_req_k, z_prof, r_prof);
    [V_sub_k, ~, z_cb_k] = submerged_geometry(0, z_w_k, z_prof, r_prof);
    R_wl_k = interp1(z_prof, r_prof, z_w_k);
    BM_k = (pi*R_wl_k^4/4) / V_sub_k;
    GM_k = BM_k - (z_G - z_cb_k);
    freeboard_rho(k) = H_buoy - z_w_k;
    GM_rho(k)       = GM_k;
end

fprintf('  Fresh water (1000): freeboard = %.2f mm,  GM = %.2f mm\n', ...
    freeboard_rho(1), GM_rho(1));
fprintf('  Sea water  (1025):  freeboard = %.2f mm,  GM = %.2f mm\n', ...
    interp1(rho_sweep, freeboard_rho, 1025), interp1(rho_sweep, GM_rho, 1025));
fprintf('\n');

%% ============  Section 5: Sensitivity on electronics CG location  ============
fprintf('==============================================================\n');
fprintf(' SECTION 5: SENSITIVITY -- ELECTRONICS CG LOCATION\n');
fprintf('==============================================================\n');
fprintf('  Sweeping electronics CG height 10..140 mm (default 25 mm)\n');

z_elec_sweep = 10:5:140;
GM_zElec     = zeros(size(z_elec_sweep));
for k = 1:length(z_elec_sweep)
    z_e = z_elec_sweep(k);
    z_G_k = (sum(m_components_g(1:end-1).*z_components(1:end-1)) + ...
             m_electronics*z_e) / m_total_g;
    GM_zElec(k) = BM_0 - (z_G_k - z_cb_0);  % small-angle, geometry unchanged
end

% Find critical z_electronics where GM goes negative
crit_idx = find(GM_zElec < 0, 1);
if isempty(crit_idx)
    fprintf('  Electronics CG can be anywhere in cavity - always stable.\n');
else
    z_crit = interp1(GM_zElec(crit_idx-1:crit_idx), ...
                     z_elec_sweep(crit_idx-1:crit_idx), 0);
    fprintf('  GM crosses zero at z_electronics = %.1f mm\n', z_crit);
    fprintf('  -> Keep electronics CG below this height for stability.\n');
end
fprintf('\n');

%% =====================  PLOTS  =====================

% --- Figure 1: profile + waterline ---
figure('Name','Buoy profile and waterline','Position',[100 100 700 700]);
fill([-r_prof; flipud(r_prof)], [z_prof; flipud(z_prof)], ...
     [0.7 0.7 0.85], 'EdgeColor', 'k', 'LineWidth', 1.2);
hold on;
xlim_v = 100;
% Submerged portion
fill_z = z_prof(z_prof <= z_w_upright);
fill_r = r_prof(z_prof <= z_w_upright);
fill([-fill_r; flipud(fill_r)], [fill_z; flipud(fill_z)], ...
     [0.5 0.7 0.95], 'EdgeColor', 'none', 'FaceAlpha', 0.6);
yline(z_w_upright, 'b-', 'LineWidth', 2);
yline(z_G, 'r--', 'LineWidth', 1.5);
yline(z_cb_0, 'g--', 'LineWidth', 1.5);
text(xlim_v*0.7, z_w_upright+3, sprintf('Waterline = %.1f mm', z_w_upright), 'Color','b');
text(xlim_v*0.7, z_G-3, sprintf('z_G = %.1f mm', z_G), 'Color','r');
text(xlim_v*0.7, z_cb_0+3, sprintf('z_{CB} = %.1f mm', z_cb_0), 'Color',[0 0.5 0]);
xlabel('radial position r (mm)');
ylabel('axial position z (mm)');
title(sprintf('Buoy profile (upright)  -  Freeboard = %.1f mm,  GM = %.1f mm', ...
    freeboard_0, GM_0));
axis equal; grid on;
xlim([-xlim_v xlim_v]); ylim([-5 H_buoy+10]);
saveas(gcf, 'fig1_buoy_profile.png');

% --- Figure 2: GZ curve ---
figure('Name','GZ curve','Position',[120 120 700 500]);
plot(heel_deg, GZ, 'b-', 'LineWidth', 2); hold on;
plot(heel_deg, GZ, 'b.', 'MarkerSize', 12);
yline(0, 'k:');
% small-angle slope reference line
plot([0 30], [0 GM_0*deg2rad(30)], 'r--', 'LineWidth', 1);
xlabel('Heel angle (deg)');
ylabel('Righting arm GZ (mm)');
title(sprintf('GZ curve  -  GM = %.1f mm,  max GZ = %.1f mm at %d deg', ...
    GM_0, GZmax, heel_deg(idxmax)));
legend('GZ(\theta)', '', '0', sprintf('Small-angle: GM\\cdot\\theta'), ...
       'Location','northwest');
grid on;
saveas(gcf, 'fig2_GZ_curve.png');

% --- Figure 3: sensitivity on electronics mass ---
figure('Name','Sensitivity on electronics mass','Position',[140 140 800 500]);
yyaxis left;
plot(m_elec_sweep, freeboard_sweep, 'b-', 'LineWidth', 2);
ylabel('Freeboard (mm)'); ylim([0 80]);
yyaxis right;
plot(m_elec_sweep, GM_sweep, 'r-', 'LineWidth', 2);
ylabel('GM (mm)'); ylim([0 80]);
xlabel('Electronics mass (g)');
title('Sensitivity to electronics payload mass');
xline(400, 'k--', 'baseline (400 g)');
grid on;
saveas(gcf, 'fig3_sensitivity_elec_mass.png');

% --- Figure 4: sensitivity on water density ---
figure('Name','Sensitivity on water density','Position',[160 160 800 500]);
yyaxis left;
plot(rho_sweep, freeboard_rho, 'b-', 'LineWidth', 2);
ylabel('Freeboard (mm)');
yyaxis right;
plot(rho_sweep, GM_rho, 'r-', 'LineWidth', 2);
ylabel('GM (mm)');
xlabel('Water density (kg/m^3)');
title('Sensitivity to water density (fresh = 1000, sea = 1025)');
xline(1000, 'k:', 'fresh');
xline(1025, 'k:', 'sea');
grid on;
saveas(gcf, 'fig4_sensitivity_density.png');

% --- Figure 5: sensitivity on electronics CG location ---
figure('Name','Sensitivity on electronics CG','Position',[180 180 800 500]);
plot(z_elec_sweep, GM_zElec, 'b-', 'LineWidth', 2); hold on;
yline(0, 'r--', 'GM = 0');
xline(z_electronics_default, 'k--', 'baseline (25 mm)');
xlabel('Electronics CG height z_{electronics} (mm)');
ylabel('GM (mm)');
title('Sensitivity to electronics vertical placement');
grid on;
saveas(gcf, 'fig5_sensitivity_elec_z.png');

fprintf('Done. Generated 5 figures (PNG files in working folder).\n');

%% ====================================================================
%% =====================  LOCAL FUNCTIONS  ============================
%% ====================================================================

function [V_sub, x_cb, z_cb] = submerged_geometry(theta, z_w, z_prof, r_prof)
%   Compute submerged volume and centroid of the heeled buoy.
%   theta : heel angle (rad)
%   z_w   : world-frame waterline height (mm)
%   z_prof, r_prof : body's axisymmetric profile (vectors)
%
%   Convention: theta > 0 means body tilts +x_b side down into water.
%   Submerged at body point (x_b, *, z_b) iff
%       -x_b sin(theta) + z_b cos(theta) < z_w
%   i.e., x_b > (z_b cos(theta) - z_w) / sin(theta) = x_cut(z_b)
    
    n = 400;
    z_vec = linspace(0, max(z_prof), n);
    r_vec = interp1(z_prof, r_prof, z_vec, 'linear', 0);
    
    A_sub = zeros(1,n);
    xA    = zeros(1,n);  % x_centroid * A_sub for centroid integration
    
    if abs(theta) < 1e-9
        % upright
        for i = 1:n
            if z_vec(i) < z_w
                A_sub(i) = pi * r_vec(i)^2;
            end
            % x_centroid = 0 by symmetry
        end
    else
        s = sin(theta); c = cos(theta);
        for i = 1:n
            R = r_vec(i);
            if R <= 0, continue; end
            x_cut = (z_vec(i)*c - z_w) / s;
            if x_cut <= -R
                A_sub(i) = pi * R^2;
                % full disk submerged, x_centroid = 0
            elseif x_cut >= R
                A_sub(i) = 0;
            else
                % segment to right of x_cut
                A_seg = R^2 * acos(x_cut/R) - x_cut * sqrt(R^2 - x_cut^2);
                A_sub(i) = A_seg;
                if A_seg > 1e-9
                    x_centroid = (2/3) * (R^2 - x_cut^2)^1.5 / A_seg;
                    xA(i) = x_centroid * A_seg;
                end
            end
        end
    end
    
    V_sub = trapz(z_vec, A_sub);
    if V_sub > 1e-9
        x_cb = trapz(z_vec, xA)         / V_sub;
        z_cb = trapz(z_vec, z_vec .* A_sub) / V_sub;
    else
        x_cb = 0; z_cb = 0;
    end
end

function z_w = find_waterline(theta, V_req, z_prof, r_prof)
%   Find the waterline z_w such that submerged volume equals V_req.
    f = @(zw) submerged_geometry(theta, zw, z_prof, r_prof) - V_req;
    z_w = fzero(f, [-200, 300]);
end

function out = ternary(cond, a, b)
    if cond, out = a; else, out = b; end
end
