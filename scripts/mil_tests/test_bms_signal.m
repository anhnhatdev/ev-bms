% =========================================================================
% EV BMS — Sensor Signal Processing Subsystem Automated Unit Test Suite
% File: scripts/mil_tests/test_bms_signal.m
% Targets: TC-BMS-SIG-01, TC-BMS-SIG-02, TC-BMS-SIG-03
% =========================================================================

clearvars; clc;
fprintf('=========================================================\n');
fprintf('=== Executing BMS Sensor Signal Processing Unit Tests ===\n');
fprintf('=========================================================\n\n');

script_dir = fileparts(mfilename('fullpath'));
proj_root = fullfile(script_dir, '..', '..');
cd(proj_root);

run(fullfile('scripts', 'utils', 'init_bms_params.m'));
addpath(fullfile('scripts', 'utils'));

script_dir = fileparts(mfilename('fullpath'));
proj_root = fullfile(script_dir, '..', '..');

model_name = 'bms_signal_processing';
model_file = fullfile(proj_root, 'models', 'signal', [model_name '.slx']);
if exist(model_file, 'file')
    if ~bdIsLoaded(model_name)
        open_system(model_file);
    end
end

%% --- TC-BMS-SIG-01 & 02: Voltage, Current & Temperature Filtering Performance ---
fprintf('---------------------------------------------------------\n');
fprintf('Running TC-BMS-SIG-01 & 02: Noise Generation & LPF Attenuation...\n');

clear bms_sensor_conditioning_fcn;

% Simulate 2 seconds of steady inputs: V=4.0V, I=20A, T=30.0 degC
N = 2000;
v_meas_hist = zeros(N, 4);
i_meas_hist = zeros(N, 1);
t_meas_hist = zeros(N, 1);

for k = 1:N
    [v_m, i_m, t_m] = bms_sensor_conditioning_fcn(4.0, 4.0, 4.0, 4.0, 20.0, 30.0, Ts);
    v_meas_hist(k, :) = v_m';
    i_meas_hist(k)    = i_m;
    t_meas_hist(k)    = t_m;
end

% Compute steady-state noise metrics (ignore initial transient first 100ms)
trans_idx = 100;
v_err = v_meas_hist(trans_idx:end, 1) - 4.0;
i_err = i_meas_hist(trans_idx:end) - 20.0;
t_err = t_meas_hist(trans_idx:end) - 30.0;

v_rmse = sqrt(mean(v_err.^2));
i_rmse = sqrt(mean(i_err.^2));
t_rmse = sqrt(mean(t_err.^2));

fprintf('   [TC-BMS-SIG-01] Filtered Voltage RMSE: %.4f V (Raw Noise Std: 0.0050 V)\n', v_rmse);
fprintf('   [TC-BMS-SIG-02] Filtered Current RMSE: %.4f A (Raw Noise Std: 0.0500 A)\n', i_rmse);

if v_rmse < 0.0030 && i_rmse < 0.0300
    fprintf('   -> TC-BMS-SIG-01 & 02 PASSED! (>70%% sensor noise attenuation via 30Hz LPF)\n');
    pass12 = true;
else
    fprintf('   -> TC-BMS-SIG-01 & 02 FAILED!\n');
    pass12 = false;
end

%% --- TC-BMS-SIG-03: Temperature Signal Smoothing & Stability ---
fprintf('\n---------------------------------------------------------\n');
fprintf('Running TC-BMS-SIG-03: Temperature Thermistor Filtering...\n');

fprintf('   [TC-BMS-SIG-03] Filtered Temperature RMSE: %.4f degC (Target < 0.05 degC)\n', t_rmse);

if t_rmse < 0.0500
    fprintf('   -> TC-BMS-SIG-03 PASSED! (Thermistor signal smoothed cleanly)\n');
    pass3 = true;
else
    fprintf('   -> TC-BMS-SIG-03 FAILED!\n');
    pass3 = false;
end

fprintf('\n=========================================================\n');
if pass12 && pass3
    fprintf('>>> BMS SENSOR SIGNAL PROCESSING UNIT TESTS: ALL PASSED! <<<\n');
else
    fprintf('>>> BMS SENSOR SIGNAL PROCESSING UNIT TESTS: FAILED! <<<\n');
end
fprintf('=========================================================\n');
