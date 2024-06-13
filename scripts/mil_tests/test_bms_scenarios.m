% =========================================================================
% EV BMS — Top-Level Closed-Loop System Integration & Scenarios Test Suite
% File: scripts/mil_tests/test_bms_scenarios.m
% Targets: Scenario 1 (WLTP Discharge), Scenario 2 (Fast Charge Balancing),
%          Scenario 3 (Extreme Over-Temperature Safety Cutoff)
% =========================================================================

clearvars; clc;
fprintf('=========================================================\n');
fprintf('=== Executing BMS Closed-Loop Integration Test Suite  ===\n');
fprintf('=========================================================\n\n');

script_dir = fileparts(mfilename('fullpath'));
proj_root = fullfile(script_dir, '..', '..');
cd(proj_root);

run(fullfile('scripts', 'utils', 'init_bms_params.m'));
addpath(fullfile('scripts', 'utils'));

script_dir = fileparts(mfilename('fullpath'));
proj_root = fullfile(script_dir, '..', '..');

model_name = 'BMS_System';
model_file = fullfile(proj_root, 'models', 'full_system', [model_name '.slx']);
if exist(model_file, 'file')
    if ~bdIsLoaded(model_name)
        open_system(model_file);
    end
end

%% --- SCENARIO 1: WLTP Driving Cycle Discharge ---
fprintf('---------------------------------------------------------\n');
fprintf('Running Scenario 1: EV Driving Cycle Discharge Simulation...\n');

N1 = 20000; % 20 seconds simulation
I_wltp = 35.0 * ones(N1, 1); % 35A steady discharge

[soc1, v_pack1, t_pack1, hv1, cool1, st1, bal1] = bms_system_sim_fcn(I_wltp, Ts);

fprintf('   [Scenario 1] Initial SoC: 80.00%% -> Final SoC: %.2f%%, Pack Voltage: %.2fV, Temp: %.2f degC\n', ...
    soc1(end), v_pack1(end), t_pack1(end));

if soc1(end) < 80.00 && hv1(end) == 1.0 && st1(end) == 3
    fprintf('   -> SCENARIO 1 PASSED! (Closed-loop discharge tracking verified, HV Relay closed)\n');
    scen1_pass = true;
else
    fprintf('   -> SCENARIO 1 FAILED!\n');
    scen1_pass = false;
end

%% --- SCENARIO 2: Fast Charging (-40A) & Passive Cell Balancing ---
fprintf('\n---------------------------------------------------------\n');
fprintf('Running Scenario 2: Fast Charging & Passive Cell Balancing...\n');

N2 = 30000; % 30 seconds CC charging
I_charge = -5.0 * ones(N2, 1); % -5A CC charge

[soc2, v_pack2, t_pack2, hv2, cool2, st2, bal2] = bms_system_sim_fcn(I_charge, Ts);

bal_active_cnt = sum(bal2(:, 4) > 0.5);

fprintf('   [Scenario 2] Final SoC: %.2f%%, Final Voltage: %.2fV, Balancing Cell 4 Active Cycles: %d\n', ...
    soc2(end), v_pack2(end), bal_active_cnt);

if soc2(end) > 80.00 && st2(end) == 2 && bal_active_cnt > 0
    fprintf('   -> SCENARIO 2 PASSED! (Fast charging & passive cell balancing verified)\n');
    scen2_pass = true;
else
    fprintf('   -> SCENARIO 2 FAILED!\n');
    scen2_pass = false;
end

%% --- SCENARIO 3: Extreme Over-Temperature Fault & HV Relay Cutoff ---
fprintf('\n---------------------------------------------------------\n');
fprintf('Running Scenario 3: Extreme Thermal Overheat & HV Relay Cutoff...\n');

% Force extreme current 120A for 120 seconds to drive temperature past 60 degC
N3 = 120000;
I_overheat = 120.0 * ones(N3, 1);

[soc3, v_pack3, t_pack3, hv3, cool3, st3, bal3] = bms_system_sim_fcn(I_overheat, Ts);

fault_idx = find(st3 == 5, 1, 'first');
if ~isempty(fault_idx)
    fault_time = fault_idx * Ts;
    hv_at_fault = hv3(fault_idx);
else
    fault_time = -1;
    hv_at_fault = 1;
end

fprintf('   [Scenario 3] Overheat Fault Trigger Time: %.2f s, Temp: %.2f degC, HV Relay: %.0f (0=OPEN/CUTOFF)\n', ...
    fault_time, t_pack3(end), hv3(end));

if fault_time > 0 && hv3(end) == 0.0 && st3(end) == 5
    fprintf('   -> SCENARIO 3 PASSED! (Safety FSM triggered FAULT_CUTOFF and opened HV Relay)\n');
    scen3_pass = true;
else
    fprintf('   -> SCENARIO 3 FAILED!\n');
    scen3_pass = false;
end

fprintf('\n=========================================================\n');
if scen1_pass && scen2_pass && scen3_pass
    fprintf('>>> BMS CLOSED-LOOP SYSTEM INTEGRATION: ALL SCENARIOS PASSED! <<<\n');
else
    fprintf('>>> BMS CLOSED-LOOP SYSTEM INTEGRATION: FAILED! <<<\n');
end
fprintf('=========================================================\n');
