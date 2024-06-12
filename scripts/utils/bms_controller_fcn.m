function [HV_Relay_State, Bal_switches, Cooling_duty, SoC_est, State_id] = bms_controller_fcn(V_cells_meas, I_pack_meas, T_pack_meas, Ts)
% =========================================================================
% EV BMS — Master Controller Function (SoC, Cell Balancer, Thermal PID, FSM)
% File: scripts/utils/bms_controller_fcn.m
% =========================================================================

persistent soc_integral pid_integral prev_error fsm_state ocv_timer;

if isempty(soc_integral)
    soc_integral = 0.80 * 50.0 * 3600.0; % Initial SoC = 80% (50Ah = 180,000 As)
    pid_integral = 0.0;
    prev_error = 0.0;
    fsm_state = 1; % 1 = STANDBY
    ocv_timer = 0.0;
end

Q_nom_As = 50.0 * 3600.0;
T_amb = 25.0;

%% 1. SoC Estimator (Coulomb Counting + OCV Rest Calibration)
if abs(I_pack_meas) < 0.1
    ocv_timer = ocv_timer + Ts;
    if ocv_timer > 600.0 % 10 mins rest -> OCV Calibration
        V_avg = mean(V_cells_meas);
        SoC_lut = [0.0, 0.05, 0.10, 0.20, 0.30, 0.40, 0.50, 0.60, 0.70, 0.80, 0.90, 0.95, 1.00];
        OCV_lut = [3.00, 3.25, 3.45, 3.60, 3.65, 3.70, 3.75, 3.82, 3.90, 4.02, 4.15, 4.20, 4.25];
        soc_ocv = interp1(OCV_lut, SoC_lut, V_avg, 'linear', 'extrap');
        soc_integral = soc_ocv * Q_nom_As;
    end
else
    ocv_timer = 0.0;
    soc_integral = soc_integral - (I_pack_meas * Ts);
end

soc_frac = max(0.0, min(1.0, soc_integral / Q_nom_As));
SoC_est = soc_frac * 100.0; % Percentage [0..100%]

%% 2. Passive Cell Balancing Algorithm
Bal_switches = zeros(4,1);
v_max = max(V_cells_meas);
v_min = min(V_cells_meas);
delta_v = v_max - v_min;

% Trigger balancing when Delta V > 10mV and V_max > 4.0V
if delta_v > 0.010 && v_max >= 4.00 && I_pack_meas < 5.0
    [~, max_idx] = max(V_cells_meas);
    Bal_switches(max_idx) = 1.0;
end

%% 3. Thermal Management PID Controller
T_target = 30.0;
err_temp = T_pack_meas - T_target;

if T_pack_meas >= 35.0
    pid_integral = max(-50.0, min(50.0, pid_integral + err_temp * Ts));
    deriv = (err_temp - prev_error) / Ts;
    duty_raw = (10.0 * err_temp) + (0.50 * pid_integral) + (0.10 * deriv);
    Cooling_duty = max(0.0, min(100.0, duty_raw));
else
    pid_integral = 0.0;
    Cooling_duty = 0.0;
end
prev_error = err_temp;

%% 4. Stateflow FSM Safety & State Transitions
% Check Safety Fault Conditions
has_over_temp  = T_pack_meas > 60.0;
has_over_volt  = any(V_cells_meas > 4.25);
has_under_volt = any(V_cells_meas < 2.80);
has_over_curr  = abs(I_pack_meas) > 150.0;

if has_over_temp || has_over_volt || has_under_volt || has_over_curr
    fsm_state = 5; % FAULT_CUTOFF
else
    if fsm_state == 5
        % Stay in FAULT_CUTOFF until reset
    elseif T_pack_meas >= 35.0
        fsm_state = 4; % THERMAL_MGMT
    elseif I_pack_meas < -0.5
        fsm_state = 2; % CHARGING
    elseif I_pack_meas > 0.5
        fsm_state = 3; % DISCHARGING
    else
        fsm_state = 1; % STANDBY
    end
end

% High-Voltage Relay Output: 1 = CLOSED (Normal), 0 = OPEN (Fault Cutoff)
if fsm_state == 5
    HV_Relay_State = 0.0; % OPEN / CUTOFF
else
    HV_Relay_State = 1.0; % CLOSED / NORMAL
end

State_id = double(fsm_state);
end
