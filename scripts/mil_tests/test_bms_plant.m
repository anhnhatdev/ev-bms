% =========================================================================
% EV BMS — Battery Pack Plant Model Automated Unit Test Suite
% File: scripts/mil_tests/test_bms_plant.m
% Targets: TC-BMS-PLANT-01, 02, 03, 04
% =========================================================================

clearvars; clc;
fprintf('=========================================================\n');
fprintf('=== Executing BMS Pack Plant Model Unit Test Suite    ===\n');
fprintf('=========================================================\n\n');

script_dir = fileparts(mfilename('fullpath'));
proj_root = fullfile(script_dir, '..', '..');
cd(proj_root);

run(fullfile('scripts', 'utils', 'init_bms_params.m'));
addpath(fullfile('scripts', 'utils'));

%% --- TC-BMS-PLANT-01: OCV Voltage at Rest (I_load = 0A) ---
fprintf('---------------------------------------------------------\n');
fprintf('Running TC-BMS-PLANT-01: Rest State Cell Voltages (I = 0A)...\n');

clear bms_cell_ecm; % Clear persistent variables
[V_c1, I_t1, T_t1, SoC1] = bms_cell_ecm(0.0, [0;0;0;0], 0.0, Ts);

fprintf('   [TC-BMS-PLANT-01] Initial Cell Voltages: V1=%.3fV, V4=%.3fV (SoC4=%.0f%%)\n', ...
    V_c1(1), V_c1(4), SoC1(4)*100);

if abs(V_c1(1) - 4.02) < 0.02 && abs(V_c1(4) - 4.05) < 0.03
    fprintf('   -> TC-BMS-PLANT-01 PASSED! (OCV voltages match expected SoC lookup curve)\n');
    pass1 = true;
else
    fprintf('   -> TC-BMS-PLANT-01 FAILED!\n');
    pass1 = false;
end

%% --- TC-BMS-PLANT-02: 50A High Discharge Voltage Drop & Thermal Heat ---
fprintf('\n---------------------------------------------------------\n');
fprintf('Running TC-BMS-PLANT-02: 50A Discharge Voltage Drop & Heating...\n');

clear bms_cell_ecm;
T_initial = 25.0;
for k = 1:5000 % Simulate 5 seconds of 50A discharge
    [V_c2, I_t2, T_t2, SoC2] = bms_cell_ecm(50.0, [0;0;0;0], 0.0, Ts);
end

v_drop_expected = 50.0 * 0.015; % I*R0 = 0.75V drop
dT_measured = T_t2 - T_initial;

fprintf('   [TC-BMS-PLANT-02] V_cell under 50A: %.3f V (Drop ~%.2f V), Temp Rise: +%.2f degC\n', ...
    V_c2(1), 4.02 - V_c2(1), dT_measured);

if V_c2(1) < 3.35 && dT_measured > 0.10
    fprintf('   -> TC-BMS-PLANT-02 PASSED! (IR drop and Joule heating match ECM physics)\n');
    pass2 = true;
else
    fprintf('   -> TC-BMS-PLANT-02 FAILED!\n');
    pass2 = false;
end

%% --- TC-BMS-PLANT-03: Active Liquid Cooling Power Test ---
fprintf('\n---------------------------------------------------------\n');
fprintf('Running TC-BMS-PLANT-03: Active Cooling Suppression Test...\n');

clear bms_cell_ecm;
% Run 1: No cooling
for k = 1:5000
    [~, ~, T_no_cool, ~] = bms_cell_ecm(40.0, [0;0;0;0], 0.0, Ts);
end

clear bms_cell_ecm;
% Run 2: 100% active cooling
for k = 1:5000
    [~, ~, T_with_cool, ~] = bms_cell_ecm(40.0, [0;0;0;0], 100.0, Ts);
end

fprintf('   [TC-BMS-PLANT-03] Temp without cooling: %.2f degC vs with 100%% cooling: %.2f degC\n', ...
    T_no_cool, T_with_cool);

if T_with_cool < T_no_cool - 0.15
    fprintf('   -> TC-BMS-PLANT-03 PASSED! (Liquid cooling suppresses thermal buildup)\n');
    pass3 = true;
else
    fprintf('   -> TC-BMS-PLANT-03 FAILED!\n');
    pass3 = false;
end

%% --- TC-BMS-PLANT-04: Passive Balancing Bypass Resistor Discharge ---
fprintf('\n---------------------------------------------------------\n');
fprintf('Running TC-BMS-PLANT-04: Passive Cell Balancing Discharge...\n');

clear bms_cell_ecm;
% Turn ON balancing switch for Cell 4 only
for k = 1:10000 % 10 seconds balancing
    [~, ~, ~, SoC4] = bms_cell_ecm(0.0, [0; 0; 0; 1], 0.0, Ts);
end

fprintf('   [TC-BMS-PLANT-04] Cell 1 SoC: %.4f vs Cell 4 SoC after balancing: %.4f\n', ...
    SoC4(1), SoC4(4));

if SoC4(4) < 0.8200 % Cell 4 SoC discharged via bypass resistor
    fprintf('   -> TC-BMS-PLANT-04 PASSED! (Bypass resistor successfully discharges unbalanced cell)\n');
    pass4 = true;
else
    fprintf('   -> TC-BMS-PLANT-04 FAILED!\n');
    pass4 = false;
end

fprintf('\n=========================================================\n');
if pass1 && pass2 && pass3 && pass4
    fprintf('>>> BMS PACK PLANT UNIT TESTS: ALL PASSED! <<<\n');
else
    fprintf('>>> BMS PACK PLANT UNIT TESTS: FAILED! <<<\n');
end
fprintf('=========================================================\n');
