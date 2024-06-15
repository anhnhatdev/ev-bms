% =========================================================================
% EV Battery Management System (BMS) — Parameter Initialization Script
% File: scripts/utils/init_bms_params.m
% Target: 4S Li-ion Battery Pack (14.8V Nominal, 50 Ah Capacity)
% =========================================================================

clearvars; clc;
fprintf('Initializing EV BMS System Parameters...\n');

%% 1. Simulation & Solver Parameters
Ts = 0.001;               % Fundamental control step time [s] (1 ms = 1000 Hz)
T_sim = 100.0;            % Default simulation duration [s]

%% 2. 4S Li-ion Battery Pack Parameters (NMC / LFP Cell Model)
Num_Cells = 4;            % 4 Series Cells (4S Configuration)
Nominal_Capacity_Ah = 50.0; % Nominal Cell Capacity [Ah]
Nominal_Capacity_As = Nominal_Capacity_Ah * 3600.0; % Capacity in Ampere-seconds [As]

% Cell Voltage Thresholds [V]
V_cell_nominal = 3.70;    % Nominal Cell Voltage [V] (4S = 14.8 V)
V_cell_max     = 4.25;    % Over-Voltage Fault Threshold [V]
V_cell_min     = 2.80;    % Under-Voltage Fault Threshold [V]
V_cell_bal_on  = 4.10;    % Minimum cell voltage to allow passive balancing [V]
Delta_V_bal_th = 0.010;   % Voltage imbalance threshold to activate balancing (10 mV)

%% 3. Equivalent Circuit Model (ECM 1RC) Cell Parameters
R0_cell = 0.015;          % Internal Ohmic resistance [Ohm]
R1_cell = 0.010;          % Polarization resistance [Ohm]
C1_cell = 1000.0;         % Polarization capacitance [Farad]
R_balance = 10.0;         % Passive balancing bypass resistor [Ohm] (I_bal ~0.4A at 4V)

%% 4. OCV-SoC Lookup Table (Li-ion Cell Characteristics)
% OCV curve vs SoC from 0% to 100%
SoC_lut_points = [0.0, 0.05, 0.10, 0.20, 0.30, 0.40, 0.50, 0.60, 0.70, 0.80, 0.90, 0.95, 1.00];
OCV_lut_points = [3.00, 3.25, 3.45, 3.60, 3.65, 3.70, 3.75, 3.82, 3.90, 4.02, 4.15, 4.20, 4.25];

%% 5. Pack Thermal Model Parameters
Mass_cell = 1.20;         % Cell mass [kg] (Pack mass ~ 4.8 kg)
C_thermal = 850.0;        % Specific heat capacity [J / (kg * K)]
Cp_pack   = Mass_cell * Num_Cells * C_thermal; % Total thermal mass [J/K] (~4080 J/K)

R_th_ambient = 2.0;       % Thermal resistance to ambient air [K/W]
T_ambient    = 25.0;      % Ambient temperature [degC]
T_max_fault  = 60.0;      % Over-temperature safety fault threshold [degC]
T_cool_on    = 35.0;      % Active cooling activation threshold [degC]

Q_cool_max   = 150.0;     % Maximum active liquid cooling capacity [Watts]

%% 6. Sensor Processing Parameters
Noise_Voltage_Std = 0.005;% Voltage sensor noise standard deviation [V] (5 mV)
Noise_Current_Std = 0.05; % Current sensor noise standard deviation [A] (50 mA)
Noise_Temp_Std    = 0.10; % Temperature sensor noise standard deviation [degC]

% Low-Pass Filter Design (Butterworth 2nd Order, Cutoff = 30 Hz)
fc = 30.0;
wc = 2 * pi * fc;
[LPF_b, LPF_a] = butter(2, fc / (1/(2*Ts)), 'low');

%% 7. Controller Parameters & Initial States
SoC_initial = 0.80;       % Default initial SoC (80%)
Initial_Cell_Voltages = [4.02, 4.02, 4.02, 4.02]; % Balanced pack initial voltages [V]

% Thermal PID Controller Gains
PID_Thm_Kp = 10.0;
PID_Thm_Ki = 0.50;
PID_Thm_Kd = 0.10;

fprintf('EV BMS System Parameters (4S 14.8V, 50Ah Pack) loaded successfully.\n');
