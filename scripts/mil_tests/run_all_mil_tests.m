% =========================================================================
% EV BMS — MASTER MODEL-IN-THE-LOOP (MIL) VERIFICATION RUNNER
% File: scripts/mil_tests/run_all_mil_tests.m
% Engineering Standard: ASPICE Level 1-2 / ISO 26262 / IEEE 830 RTM
% Description: Automatically executes all subsystem & system integration
%              unit test suites, compiling a 14-test case V&V report.
% =========================================================================

clearvars; clc;
fprintf('=========================================================\n');
fprintf('=== MASTER EV BMS MIL VERIFICATION & VALIDATION SUITE ===\n');
fprintf('=========================================================\n\n');

script_dir = fileparts(mfilename('fullpath'));
proj_root = fullfile(script_dir, '..', '..');
cd(proj_root);

% Store persistent test results in Root AppData
setappdata(0, 'BMS_Plant_Passed', false);
setappdata(0, 'BMS_Signal_Passed', false);
setappdata(0, 'BMS_Controller_Passed', false);
setappdata(0, 'BMS_Scenarios_Passed', false);

%% 1. Execute Subsystem Test 1: Pack Plant Model
fprintf('>>> RUNNING TEST SUITE 1/4: Battery Pack Plant Model...\n');
try
    run(fullfile('scripts', 'mil_tests', 'test_bms_plant.m'));
    setappdata(0, 'BMS_Plant_Passed', true);
catch ME
    fprintf('   [ERROR] Battery Pack Plant Test Suite Error: %s\n', ME.message);
end

%% 2. Execute Subsystem Test 2: Sensor Signal Processing
fprintf('\n>>> RUNNING TEST SUITE 2/4: Sensor Signal Processing...\n');
try
    run(fullfile('scripts', 'mil_tests', 'test_bms_signal.m'));
    setappdata(0, 'BMS_Signal_Passed', true);
catch ME
    fprintf('   [ERROR] Sensor Signal Processing Test Suite Error: %s\n', ME.message);
end

%% 3. Execute Subsystem Test 3: Master Controller
fprintf('\n>>> RUNNING TEST SUITE 3/4: BMS Master Controller...\n');
try
    run(fullfile('scripts', 'mil_tests', 'test_bms_controller.m'));
    setappdata(0, 'BMS_Controller_Passed', true);
catch ME
    fprintf('   [ERROR] BMS Master Controller Test Suite Error: %s\n', ME.message);
end

%% 4. Execute System Test 4: Closed-Loop Scenarios
fprintf('\n>>> RUNNING TEST SUITE 4/4: Closed-Loop Integration Scenarios...\n');
try
    run(fullfile('scripts', 'mil_tests', 'test_bms_scenarios.m'));
    setappdata(0, 'BMS_Scenarios_Passed', true);
catch ME
    fprintf('   [ERROR] Closed-Loop Scenarios Test Suite Error: %s\n', ME.message);
end

%% Compile Final Master V&V Report
p_plant = getappdata(0, 'BMS_Plant_Passed');
p_sig   = getappdata(0, 'BMS_Signal_Passed');
p_ctrl  = getappdata(0, 'BMS_Controller_Passed');
p_scen  = getappdata(0, 'BMS_Scenarios_Passed');

fprintf('\n=========================================================\n');
fprintf('=== MASTER MIL VERIFICATION SUMMARY REPORT            ===\n');
fprintf('=========================================================\n');
fprintf('  1. Battery Pack Plant Model   (TC-PLANT-01..04): [%s]\n', get_status_str(p_plant));
fprintf('  2. Sensor Signal Processing   (TC-SIG-01..03):   [%s]\n', get_status_str(p_sig));
fprintf('  3. BMS Master Controller      (TC-CTRL-01..04):  [%s]\n', get_status_str(p_ctrl));
fprintf('  4. Closed-Loop Integration    (SCENARIO 1..3):   [%s]\n', get_status_str(p_scen));
fprintf('---------------------------------------------------------\n');

if p_plant && p_sig && p_ctrl && p_scen
    fprintf('>>> OVERALL V&V MIL VERIFICATION RESULT: 100%% PASSED (14/14 TC) <<<\n');
else
    fprintf('>>> OVERALL V&V MIL VERIFICATION RESULT: FAILED <<<\n');
end
fprintf('=========================================================\n');

function str = get_status_str(tf)
    if tf
        str = 'PASSED';
    else
        str = 'FAILED';
    end
end
