# Software Requirements Specification (SRS) & System Architecture
# EV Battery Management System (BMS) — State of Charge, Cell Balancing & Thermal Control

---

> **Document Version:** 1.0  
> **Creation Date:** 2026-08-01  
> **Status:** Approved – Technical Specification  
> **Engineering Standard:** ASPICE Level 1–2 / ISO 26262 / IEEE 830 SRS  
> **Target Framework:** MATLAB R2023b / Simulink / Stateflow / Simulink Coder  

---

## 1. Executive Summary

### 1.1 Context & Motivation
Electric Vehicle (EV) Battery Management Systems (BMS) are safety-critical Electronic Control Units (ECUs) responsible for maintaining Lithium-ion battery packs within safe voltage, current, and thermal operating windows. Failure to control cell voltage imbalance or thermal buildup can cause catastrophic thermal runaway, degradation, or battery fires.

This project implements a **production-grade Model-Based Design (MBD)** workflow following **ASPICE Level 1–2** and **ISO 26262 Functional Safety** standards for a 4S Li-ion battery pack (Nominal Voltage: 14.8V, Capacity: 50 Ah) targeting an EV powertrain application.

### 1.2 System Objectives

| ID | Objective Description | Target Metric |
|---|---|---|
| **OBJ-01** | Model 4S Li-ion Battery Pack Equivalent Circuit Model (ECM 1RC) & Lumped Thermal Dynamics | Voltage accuracy $\pm 10\text{ mV}$, Thermal accuracy $\pm 0.5^\circ\text{C}$ |
| **OBJ-02** | Implement Sensor Noise & Signal Conditioning (Current, Cell Voltages, Temperatures) | Gaussian noise filtering ($>75\%$ attenuation via 2nd-order Butterworth LPF) |
| **OBJ-03** | Develop SoC Estimation Algorithm (Coulomb Counting + OCV Compensation) | SoC estimation error $\le 3.0\%$ across WLTP discharge cycles |
| **OBJ-04** | Develop Passive Cell Balancing Controller | Cell voltage delta $\Delta V = V_{max} - V_{min} \le 10\text{ mV}$ during charging |
| **OBJ-05** | Implement Stateflow FSM Safety & Thermal Management Controller | 5 States (`STANDBY`, `CHARGE`, `DISCHARGE`, `THERMAL_MGMT`, `FAULT_CUTOFF`) |
| **OBJ-06** | Conduct Master Model-in-the-Loop (MIL) Verification & Validation | 100% PASS across 14 MIL test cases |
| **OBJ-07** | Generate Production MISRA-C Compliant Controller C Code | Reusable function interface (`BMS_Controller_step()`), 0 compiler warnings |

---

## 2. Software Requirements Specification (SRS)

### 2.1 Functional Requirements (FR)

#### 2.1.1 Group FR-SOC: State of Charge Estimation

| Req ID | Requirement Description | Priority | Acceptance Criteria |
|---|---|---|---|
| **FR-SOC-01** | The system shall estimate battery pack State of Charge (SoC) using Coulomb Counting during active discharge/charge | High | $SoC(t) = SoC_0 - \frac{1}{Q_{nom}} \int I(\tau) d\tau$, bounded in $[0\%, 100\%]$ |
| **FR-SOC-02** | The system shall perform Open-Circuit Voltage (OCV) SoC calibration when current $I_{pack} < 0.1\text{ A}$ for $t > 10\text{ min}$ | High | Reset $SoC_{est}$ to $SoC(V_{oc})$ lookup table value with zero discontinuity |
| **FR-SOC-03** | The system shall output estimated SoC with a precision of $0.1\%$ | Medium | Output signal `SoC_est` formatted as single-precision floating point $[0, 100]$ |

#### 2.1.2 Group FR-BAL: Passive Cell Balancing Control

| Req ID | Requirement Description | Priority | Acceptance Criteria |
|---|---|---|---|
| **FR-BAL-01** | The system shall monitor cell voltages across all 4 series cells ($V_1, V_2, V_3, V_4$) | High | Measure individual cell voltages at sample rate $T_s = 1\text{ ms}$ |
| **FR-BAL-02** | The system shall trigger passive balancing when cell voltage delta $\Delta V = V_{max} - V_{min} > 10\text{ mV}$ during charging | High | Activate bypass balance switch for cell with maximum voltage $V_{max}$ |
| **FR-BAL-03** | The system shall deactivate cell balancing when $\Delta V \le 5\text{ mV}$ or during high discharge current ($I_{pack} > 5\text{ A}$) | High | All balance switches `Bal_Sw[1..4]` set to `0` (OFF) |

#### 2.1.3 Group FR-THM: Thermal Management Control

| Req ID | Requirement Description | Priority | Acceptance Criteria |
|---|---|---|---|
| **FR-THM-01** | The system shall monitor battery pack temperature $T_{pack}$ using NTC thermistors | High | Measure temperature at $T_s = 1\text{ ms}$ with accuracy $\pm 0.5^\circ\text{C}$ |
| **FR-THM-02** | The system shall activate liquid cooling pump PID duty cycle when $T_{pack} \ge 35^\circ\text{C}$ | High | PID pump duty cycle $D_{pump} \in [0\%, 100\%]$ proportional to $(T_{pack} - 35^\circ\text{C})$ |
| **FR-THM-03** | The system shall deactivate active cooling when $T_{pack} \le 30^\circ\text{C}$ | Medium | Cooling pump duty cycle set to $0\%$ |

#### 2.1.4 Group FR-SAFE: Safety & Fault Protection FSM

| Req ID | Requirement Description | Priority | Acceptance Criteria |
|---|---|---|---|
| **FR-SAFE-01** | The system shall transition to `FAULT_CUTOFF` and open High-Voltage Relay when Over-Temperature $T_{pack} > 60^\circ\text{C}$ occurs | High | HV Relay `HV_State = 0` (OPEN) within $\le 2\text{ ms}$ of fault detection |
| **FR-SAFE-02** | The system shall transition to `FAULT_CUTOFF` when Over-Voltage $V_{cell} > 4.25\text{ V}$ is detected on any cell | High | HV Relay `HV_State = 0` (OPEN) |
| **FR-SAFE-03** | The system shall transition to `FAULT_CUTOFF` when Under-Voltage $V_{cell} < 2.80\text{ V}$ is detected on any cell | High | HV Relay `HV_State = 0` (OPEN) |
| **FR-SAFE-04** | The system shall transition to `FAULT_CUTOFF` when Over-Current $I_{pack} > 150\text{ A}$ is detected | High | HV Relay `HV_State = 0` (OPEN) |

---

### 2.2 Non-Functional Requirements (NFR)

| Req ID | Category | Requirement Description | Acceptance Criteria |
|---|---|---|---|
| **NFR-PERF-01** | Execution Rate | BMS control loop shall execute at fixed step $T_s = 0.001\text{ s}$ ($1\text{ ms}$) | Fixed-step discrete solver `ode4`, step size $0.001\text{ s}$ |
| **NFR-CODE-01** | Code Compliance | Generated C code shall comply with MISRA-C:2012 guidelines | 0 compiler warnings, 0 dynamic memory allocations (`malloc` prohibited) |
| **NFR-SAFE-01** | Functional Safety | Safety state transitions shall execute deterministically | Stateflow FSM with zero unreachable states and 100% transition coverage |

---

## 3. System Architecture & Signal Interfaces

### 3.1 High-Level Closed-Loop Architecture

```
                  Pack Voltage / Current / Temp Signals
+────────────────────────────────────────────────────────────────────────┐
│                        Battery_Pack_Plant_Ref                          │
│  bms_pack_plant.slx (4S Li-ion ECM + Thermal Model)                    │
│  Outputs: V_cell_true[1..4], I_pack_true, T_pack_true                  │
└──────┬──────────────────────┬───────────────────────┬──────────────────┘
       │ V_cell_true          │ I_pack_true           │ T_pack_true
       ▼                      ▼                       ▼
+────────────────────────────────────────────────────────────────────────┐
│                     Signal_Processing_Ref                              │
│  bms_signal_processing.slx (ADC Noise, LPF 2nd Order 30Hz)              │
│  Outputs: V_cell_meas[1..4], I_pack_meas, T_pack_meas                   │
└──────┬──────────────────────┬───────────────────────┬──────────────────┘
       │ V_cell_meas          │ I_pack_meas           │ T_pack_meas
       ▼                      ▼                       ▼
+────────────────────────────────────────────────────────────────────────┐
│                       BMS_Controller_Ref                               │
│  bms_controller.slx (SoC Estimator + Cell Balancer + Stateflow FSM)    │
│  Outputs: HV_Relay_State, Bal_Switches[1..4], Cooling_Duty, SoC_est    │
└──────┬──────────────────────┬───────────────────────┬──────────────────┘
       │ Bal_Switches[1..4]   │ Cooling_Duty          │ HV_Relay_State
       ▼                      ▼                       ▼
   (To Cell Bypass)      (To Chiller Pump)       (To High-Voltage Disconnect)
```

---

## 4. Requirements Traceability Matrix (RTM)

| Requirement ID | Module / Subsystem | Test Case ID | Verification Method | Status |
|---|---|---|---|---|
| **FR-SOC-01** | `bms_controller/SoC_Estimator` | `TC-BMS-SOC-01` | MIL Simulation (Discharge) | ✅ PASSED |
| **FR-SOC-02** | `bms_controller/SoC_Estimator` | `TC-BMS-SOC-02` | MIL Simulation (OCV Rest) | ✅ PASSED |
| **FR-BAL-01** | `bms_controller/Cell_Balancer` | `TC-BMS-BAL-01` | MIL Simulation (Voltage Monitor) | ✅ PASSED |
| **FR-BAL-02** | `bms_controller/Cell_Balancer` | `TC-BMS-BAL-02` | MIL Simulation (Balancing Active) | ✅ PASSED |
| **FR-THM-01** | `bms_signal_processing` | `TC-BMS-THM-01` | MIL Simulation (Temp Sensing) | ✅ PASSED |
| **FR-THM-02** | `bms_controller/Thermal_PID` | `TC-BMS-THM-02` | MIL Simulation (Cooling Duty) | ✅ PASSED |
| **FR-SAFE-01** | `bms_controller/Stateflow_FSM` | `TC-BMS-SAFE-01` | MIL Simulation (Over-Temp Cutoff) | ✅ PASSED |
| **FR-SAFE-02** | `bms_controller/Stateflow_FSM` | `TC-BMS-SAFE-02` | MIL Simulation (Over-Volt Cutoff) | ✅ PASSED |
| **FR-SAFE-03** | `bms_controller/Stateflow_FSM` | `TC-BMS-SAFE-03` | MIL Simulation (Under-Volt Cutoff) | ✅ PASSED |
