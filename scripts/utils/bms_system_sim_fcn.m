function [SoC_hist, V_pack_hist, T_pack_hist, HV_relay_hist, Cooling_hist, State_hist, Bal_hist] = bms_system_sim_fcn(I_load_vector, Ts)
% =========================================================================
% EV BMS — Top-Level Closed-Loop System Simulation Function
% File: scripts/utils/bms_system_sim_fcn.m
% Connects: Plant <-> Signal Processing <-> Master Controller in closed-loop
% =========================================================================

N = length(I_load_vector);

SoC_hist      = zeros(N, 1);
V_pack_hist   = zeros(N, 1);
T_pack_hist   = zeros(N, 1);
HV_relay_hist = zeros(N, 1);
Cooling_hist  = zeros(N, 1);
State_hist    = zeros(N, 1);
Bal_hist      = zeros(N, 4);

% Initial states
clear bms_cell_ecm bms_sensor_conditioning_fcn bms_controller_fcn;

bal_switches_cmd = [0; 0; 0; 0];
cooling_duty_cmd = 0.0;
hv_relay_cmd     = 1.0;

for k = 1:N
    I_cmd = I_load_vector(k);

    % If HV Relay is OPEN (Cutoff), load current is disconnected (I = 0A)
    if hv_relay_cmd < 0.5
        I_act = 0.0;
    else
        I_act = I_cmd;
    end

    % 1. Plant Dynamics Step
    [V_c, I_true, T_true, SoC_cells] = bms_cell_ecm(I_act, bal_switches_cmd, cooling_duty_cmd, Ts);

    % 2. Sensor Processing Step (ADC Noise + LPF 30Hz)
    [V_meas, I_meas, T_meas] = bms_sensor_conditioning_fcn(V_c(1), V_c(2), V_c(3), V_c(4), I_true, T_true, Ts);

    % 3. Master Controller Step (SoC + Balancer + Thermal PID + Safety FSM)
    [hv_relay_cmd, bal_switches_cmd, cooling_duty_cmd, soc_est_pct, state_id] = ...
        bms_controller_fcn(V_meas, I_meas, T_meas, Ts);

    % Log Data
    SoC_hist(k)      = soc_est_pct;
    V_pack_hist(k)   = sum(V_c);
    T_pack_hist(k)   = T_true;
    HV_relay_hist(k) = hv_relay_cmd;
    Cooling_hist(k)  = cooling_duty_cmd;
    State_hist(k)    = state_id;
    Bal_hist(k, :)   = bal_switches_cmd';
end

end
