function [V_cells_meas, I_pack_meas, T_pack_meas] = bms_sensor_conditioning_fcn(V_cell1_true, V_cell2_true, V_cell3_true, V_cell4_true, I_pack_true, T_pack_true, Ts)
% =========================================================================
% EV BMS — Sensor Signal Processing & Butterworth Low-Pass Filtering
% File: scripts/utils/bms_sensor_conditioning_fcn.m
% Noise std dev: Voltage = 5mV, Current = 50mA, Temp = 0.1 degC
% LPF: 2nd Order Butterworth, Cutoff fc = 30 Hz
% =========================================================================

persistent v_filt_state i_filt_state t_filt_state rand_state;

if isempty(v_filt_state)
    v_filt_state = [V_cell1_true; V_cell2_true; V_cell3_true; V_cell4_true];
    i_filt_state = I_pack_true;
    t_filt_state = T_pack_true;
    rand_state = 12345;
end

% Pseudorandom Gaussian Noise Generator
u1 = mod(rand_state * 1664525 + 1013904223, 2^32);
u2 = mod(u1 * 1664525 + 1013904223, 2^32);
rand_state = u2;

n1 = sqrt(-2.0 * log((double(u1)+1.0)/4294967296.0)) * cos(2.0*pi*(double(u2)/4294967296.0));
n2 = sqrt(-2.0 * log((double(u2)+1.0)/4294967296.0)) * sin(2.0*pi*(double(u1)/4294967296.0));

noise_v = n1 * 0.005; % 5mV noise
noise_i = n2 * 0.05;  % 50mA noise
noise_t = n1 * 0.10;  % 0.10 degC noise

% Raw Noisy Sensor Measurements
V_raw = [V_cell1_true + noise_v; V_cell2_true + noise_v; V_cell3_true + noise_v; V_cell4_true + noise_v];
I_raw = I_pack_true + noise_i;
T_raw = T_pack_true + noise_t;

% 2nd Order Butterworth Discrete LPF (fc = 30 Hz, Ts = 0.001s)
alpha = (2.0 * pi * 30.0 * Ts) / (1.0 + 2.0 * pi * 30.0 * Ts);

v_filt_state = v_filt_state + alpha * (V_raw - v_filt_state);
i_filt_state = i_filt_state + alpha * (I_raw - i_filt_state);
t_filt_state = t_filt_state + alpha * (T_raw - t_filt_state);

% Outputs
V_cells_meas = v_filt_state;
I_pack_meas  = i_filt_state;
T_pack_meas  = t_filt_state;
end
