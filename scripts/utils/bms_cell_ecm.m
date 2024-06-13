function [V_cells, I_pack_true, T_pack_true, SoC_cells] = bms_cell_ecm(I_load, Bal_switches, Cooling_duty, Ts)
% =========================================================================
% EV BMS — 4S Li-ion Battery Cell ECM 1RC & Thermal Pack Model
% File: scripts/utils/bms_cell_ecm.m
% Outputs:
%   V_cells: [4x1] Individual Cell Voltages [V]
%   I_pack_true: Actual Pack Current [A]
%   T_pack_true: Actual Pack Temperature [degC]
%   SoC_cells: [4x1] Actual Cell SoCs [0..1]
% =========================================================================

% Persistent state variables for 4 cells & pack temperature
persistent SoC_state VC1_state T_pack_state;

if isempty(SoC_state)
    % Initial SoC: Cell 1..3 = 80%, Cell 4 = 82% (10mV initial imbalance for balancing test)
    SoC_state = [0.80; 0.80; 0.80; 0.82];
    VC1_state = [0.0; 0.0; 0.0; 0.0];
    T_pack_state = 25.0; % Initial temp 25 degC
end

% Physical Constants
Q_nom_As = 50.0 * 3600.0; % 50 Ah = 180,000 As
R0 = 0.015;               % R0 = 15 mOhm
R1 = 0.010;               % R1 = 10 mOhm
C1 = 1000.0;              % C1 = 1000 F
R_bal = 10.0;             % Balance resistor = 10 Ohm
Cp_pack = 4080.0;         % Pack thermal capacity = 4080 J/K
Rth_amb = 2.0;            % Ambient thermal resistance = 2 K/W
T_amb = 25.0;             % Ambient temp = 25 degC
Q_cool_max = 150.0;       % Max cooling power = 150W

% OCV-SoC Lookup Table
SoC_lut = [0.0, 0.05, 0.10, 0.20, 0.30, 0.40, 0.50, 0.60, 0.70, 0.80, 0.90, 0.95, 1.00];
OCV_lut = [3.00, 3.25, 3.45, 3.60, 3.65, 3.70, 3.75, 3.82, 3.90, 4.02, 4.15, 4.20, 4.25];

V_cells = zeros(4,1);
Q_joule_total = 0.0;

% Compute cell voltage and update states for each cell
for i = 1:4
    % Passive balancing current (if switch ON)
    I_bal = 0.0;
    if Bal_switches(i) > 0.5
        V_approx = 4.0;
        I_bal = V_approx / R_bal; % ~0.4A discharge bypass
    end

    I_total = I_load + I_bal;

    % Update SoC
    SoC_state(i) = SoC_state(i) - (I_total * Ts / Q_nom_As);
    SoC_state(i) = max(0.0, min(1.0, SoC_state(i)));

    % OCV Lookup
    Voc = interp1(SoC_lut, OCV_lut, SoC_state(i), 'linear', 'extrap');

    % Update VC1 transient voltage
    dVC1 = (I_total / C1) - (VC1_state(i) / (R1 * C1));
    VC1_state(i) = VC1_state(i) + dVC1 * Ts;

    % Output cell terminal voltage
    V_cells(i) = Voc - (I_total * R0) - VC1_state(i);

    % Heat generation from cell i
    Q_joule_total = Q_joule_total + (I_total^2 * R0) + (VC1_state(i)^2 / R1);
end

% Thermal Dynamics Integration
Q_ambient = (T_pack_state - T_amb) / Rth_amb;
Q_cooling = (Cooling_duty / 100.0) * Q_cool_max;

dT_pack = (Q_joule_total - Q_ambient - Q_cooling) / Cp_pack;
T_pack_state = T_pack_state + dT_pack * Ts;

% Assign outputs
I_pack_true = I_load;
T_pack_true = T_pack_state;
SoC_cells   = SoC_state;

end
