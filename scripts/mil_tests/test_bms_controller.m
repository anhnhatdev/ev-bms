% =========================================================================
% EV BMS — Master Controller Subsystem Automated Unit Test Suite
% File: scripts/mil_tests/test_bms_controller.m
% Targets: TC-BMS-CTRL-01, 02, 03, 04
% =========================================================================

clearvars; clc;
fprintf('=========================================================\n');
fprintf('=== Executing BMS Master Controller Unit Test Suite   ===\n');
fprintf('=========================================================\n\n');

script_dir = fileparts(mfilename('fullpath'));
proj_root = fullfile(script_dir, '..', '..');
cd(proj_root);

run(fullfile('scripts', 'utils', 'init_bms_params.m'));
addpath(fullfile('scripts', 'utils'));

script_dir = fileparts(mfilename('fullpath'));
proj_root = fullfile(script_dir, '..', '..');

model_name = 'bms_controller';
model_file = fullfile(proj_root, 'models', 'controller', [model_name '.slx']);
if exist(model_file, 'file')
    if ~bdIsLoaded(model_name)
        open_system(model_file);
    end
end

%% --- TC-BMS-CTRL-01: Coulomb Counting SoC Tracking ---
fprintf('---------------------------------------------------------\n');
fprintf('Running TC-BMS-CTRL-01: SoC Estimation & Discharge Tracking...\n');

clear bms_controller_fcn;
% Simulate 50A discharge for 360 seconds (0.1 Hours = 5 Ah = 10% SoC drop)
for k = 1:360000
    [hv, bal, duty, soc, st] = bms_controller_fcn([4.0;4.0;4.0;4.0], 50.0, 30.0, Ts);
end

fprintf('   [TC-BMS-CTRL-01] Initial SoC: 80.0%% vs Estimated SoC after 5Ah discharge: %.2f%%\n', soc);

if abs(soc - 70.0) < 0.50 && hv == 1.0 && st == 3
    fprintf('   -> TC-BMS-CTRL-01 PASSED! (Coulomb counting tracks discharge accurately)\n');
    pass1 = true;
else
    fprintf('   -> TC-BMS-CTRL-01 FAILED!\n');
    pass1 = false;
end

%% --- TC-BMS-CTRL-02: Passive Cell Balancing Activation ---
fprintf('\n---------------------------------------------------------\n');
fprintf('Running TC-BMS-CTRL-02: Passive Cell Balancing Trigger...\n');

clear bms_controller_fcn;
% Unbalanced cells: Cell 1..3 = 4.05V, Cell 4 = 4.08V (Delta V = 30mV > 10mV)
[hv2, bal2, duty2, soc2, st2] = bms_controller_fcn([4.05; 4.05; 4.05; 4.08], 0.0, 30.0, Ts);

fprintf('   [TC-BMS-CTRL-02] Balancing Switches: [%d %d %d %d] (Target Cell 4 = ON)\n', ...
    bal2(1), bal2(2), bal2(3), bal2(4));

if bal2(4) == 1.0 && bal2(1) == 0.0
    fprintf('   -> TC-BMS-CTRL-02 PASSED! (Passive balancer activates bypass switch for cell 4)\n');
    pass2 = true;
else
    fprintf('   -> TC-BMS-CTRL-02 FAILED!\n');
    pass2 = false;
end

%% --- TC-BMS-CTRL-03: Thermal Management PID Duty Cycle ---
fprintf('\n---------------------------------------------------------\n');
fprintf('Running TC-BMS-CTRL-03: Thermal Management Liquid Cooling...\n');

clear bms_controller_fcn;
% Elevated temperature 40 degC (> 35 degC threshold)
for k = 1:1000
    [hv3, bal3, duty3, soc3, st3] = bms_controller_fcn([4.0;4.0;4.0;4.0], 10.0, 40.0, Ts);
end

fprintf('   [TC-BMS-CTRL-03] Pack Temp: 40 degC -> Chiller Pump Duty Cycle: %.1f%% (State ID: %.0f)\n', ...
    duty3, st3);

if duty3 > 50.0 && st3 == 4
    fprintf('   -> TC-BMS-CTRL-03 PASSED! (PID controller activates liquid cooling pump)\n');
    pass3 = true;
else
    fprintf('   -> TC-BMS-CTRL-03 FAILED!\n');
    pass3 = false;
end

%% --- TC-BMS-CTRL-04: Safety Over-Temperature Fault Cutoff ---
fprintf('\n---------------------------------------------------------\n');
fprintf('Running TC-BMS-CTRL-04: Over-Temperature Safety Fault Cutoff...\n');

clear bms_controller_fcn;
% Over-temperature 65 degC (> 60 degC safety fault cutoff limit)
[hv4, bal4, duty4, soc4, st4] = bms_controller_fcn([4.0;4.0;4.0;4.0], 10.0, 65.0, Ts);

fprintf('   [TC-BMS-CTRL-04] Pack Temp 65 degC -> HV Relay: %.0f (0=OPEN/CUTOFF), State ID: %.0f (5=FAULT)\n', ...
    hv4, st4);

if hv4 == 0.0 && st4 == 5
    fprintf('   -> TC-BMS-CTRL-04 PASSED! (Safety FSM opens HV Relay immediately on fault)\n');
    pass4 = true;
else
    fprintf('   -> TC-BMS-CTRL-04 FAILED!\n');
    pass4 = false;
end

fprintf('\n=========================================================\n');
if pass1 && pass2 && pass3 && pass4
    fprintf('>>> BMS MASTER CONTROLLER UNIT TESTS: ALL PASSED! <<<\n');
else
    fprintf('>>> BMS MASTER CONTROLLER UNIT TESTS: FAILED! <<<\n');
end
fprintf('=========================================================\n');
