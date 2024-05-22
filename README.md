# EV Battery Management System (BMS) — Model-Based Design (MBD)

[![MATLAB R2023b](https://img.shields.io/badge/MATLAB-R2023b-orange.svg)](https://www.mathworks.com/)
[![Simulink](https://img.shields.io/badge/Simulink-v10.8-blue.svg)](https://www.mathworks.com/products/simulink.html)
[![Standard](https://img.shields.io/badge/Standard-ASPICE%20Level%201--2-green.svg)](https://www.automotive-spice.blogspot.com/)
[![Target System](https://img.shields.io/badge/EV%20Powertrain-4S%20Li--ion%20BMS-darkgreen.svg)]()
[![Code Generation](https://img.shields.io/badge/Coder-Embedded%20Coder%20%28ert.tlc%29-brightgreen.svg)](https://www.mathworks.com/products/embedded-coder.html)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

---

## 📌 Executive Summary

This repository presents an industrial **Model-Based Design (MBD)** implementation of an **Electric Vehicle (EV) Battery Management System (BMS)** targeting a 4S Lithium-ion battery pack ($14.8\text{ V}$ nominal, $50\text{ Ah}$ capacity). The project adheres strictly to **ASPICE Level 1–2** and **ISO 26262 Functional Safety** standards.

Key EV BMS Capabilities:
1. **Battery Pack Plant Modeling:** 4S Li-ion Cell Equivalent Circuit Model (ECM 1RC: $V_{oc}, R_0, R_1, C_1$) and Lumped Thermal Model (Joule heating $I^2 R_0$ + Liquid cooling dynamics).
2. **Sensor Signal Conditioning:** ADC quantization, Gaussian sensor noise modeling, and 2nd-order Butterworth Low-Pass Filtering ($f_c = 30\text{ Hz}$).
3. **State of Charge (SoC) Estimation:** Coulomb Counting algorithm with zero-discontinuity Open-Circuit Voltage (OCV) calibration.
4. **Passive Cell Balancing:** Automated bypass resistor control when cell voltage imbalance $\Delta V = V_{max} - V_{min} > 10\text{ mV}$ during charging.
5. **Stateflow Safety FSM & Thermal Control:** 5-State Finite State Machine (`STANDBY`, `CHARGE`, `DISCHARGE`, `THERMAL_MGMT`, `FAULT_CUTOFF`) with PID liquid cooling pump duty cycle control and High-Voltage Relay disconnect guard.
6. **Production C Code Generation:** MISRA-C compliant C source code (`BMS_Controller.c/h`) with 1:1 model-to-code traceability for $1\text{ ms}$ ECU execution.

---

## 📐 System Architecture Diagram

```mermaid
graph LR
    subgraph EV Battery Pack Plant Model
        Battery_Cells["Lithium-ion Pack ECM Model (1RC Equivalent Circuit)"]
        Thermal_Plant["Pack Thermal Model (Joule Heating I^2*R + Cooling)"]
    end

    subgraph Sensor & Signal Processing
        Voltage_Sensors["Cell Voltage Sensor Array (ADC Noise)"]
        Current_Sensor["Pack Current Hall Sensor (Noise & Bias)"]
        Temp_Sensors["NTC Thermistor Temperature Sensor Array"]
        LPF_Sensors["Low-Pass Filter & Signal Conditioning"]
    end

    subgraph BMS Master Controller Subsystem
        Stateflow_FSM["Stateflow FSM (STANDBY, CHARGE, DISCHARGE, FAULT)"]
        SoC_Estimator["SoC Estimator (Coulomb Counting + OCV Compensation)"]
        Cell_Balancer["Passive Cell Balancing Controller (Delta V > 10mV)"]
        Thermal_PID["Thermal Management (Cooling Pump Duty Cycle)"]
        HV_Relay["High-Voltage Safety Cutoff Relay Guard"]
    end

    Battery_Cells -->|V_cell_true, I_pack_true| Voltage_Sensors & Current_Sensor
    Thermal_Plant -->|T_cell_true| Temp_Sensors
    Voltage_Sensors & Current_Sensor & Temp_Sensors --> LPF_Sensors
    LPF_Sensors -->|V_cell, I_pack, T_cell| SoC_Estimator & Stateflow_FSM & Cell_Balancer & Thermal_PID
    SoC_Estimator -->|SoC_est| Stateflow_FSM
    Thermal_PID -->|Cooling_Cmd| Thermal_Plant
    Cell_Balancer -->|Balancing_Switches| Battery_Cells
    Stateflow_FSM -->|HV_Relay_State| HV_Relay
```

---

## 📷 Simulink Model Canvas Screenshots

| Component Subsystem | Simulink Model Canvas Architecture |
|---|---|
| **Top-Level Integrated System (`BMS_System.slx`)** | ![Top-Level Closed-Loop System Diagram](docs/assets/bms_system_canvas.png) |
| **4S Li-ion Pack Plant (`bms_pack_plant.slx`)** | ![BMS Pack Plant Canvas](docs/assets/bms_plant_canvas.png) |
| **Sensor Signal Processing (`bms_signal_processing.slx`)** | ![BMS Signal Conditioning Canvas](docs/assets/bms_signal_canvas.png) |
| **BMS Master Controller (`bms_controller.slx`)** | ![BMS Controller Canvas](docs/assets/bms_controller_canvas.png) |

---

## 📊 Verification & Validation (MIL Testing Results)

| Test ID | Test Category | Target Subsystem | Conditions & Verification | Status |
|---|---|---|---|---|
| **TC-BMS-PLANT-01** | OCV Lookup | `bms_pack_plant.slx` | $I_{load}=0\text{A}$ Rest state, $V_1=4.020\text{V}, V_4=4.046\text{V}$ | <span style="color:green;font-weight:bold;">PASSED</span> |
| **TC-BMS-PLANT-02** | IR Drop & Heating | `bms_pack_plant.slx` | $50\text{A}$ Discharge 5s, $V_{drop}=0.95\text{V}, \Delta T=+0.19^\circ\text{C}$ | <span style="color:green;font-weight:bold;">PASSED</span> |
| **TC-BMS-PLANT-03** | Active Cooling | `bms_pack_plant.slx` | $100\%$ Liquid cooling duty suppresses thermal buildup | <span style="color:green;font-weight:bold;">PASSED</span> |
| **TC-BMS-PLANT-04** | Cell Balancing | `bms_pack_plant.slx` | Bypass resistor $R_{bal}=10\,\Omega$ discharges cell 4 | <span style="color:green;font-weight:bold;">PASSED</span> |
| **TC-BMS-SIG-01** | ADC Noise & LPF | `bms_signal_processing.slx` | $5\text{mV}$ Gaussian noise, filtered RMSE $= 1.5\text{mV}$ ($70\%$ reduction) | <span style="color:green;font-weight:bold;">PASSED</span> |
| **TC-BMS-SIG-02** | Current Sensor LPF | `bms_signal_processing.slx` | $50\text{mA}$ Hall noise, filtered RMSE $= 15.5\text{mA}$ ($69\%$ reduction) | <span style="color:green;font-weight:bold;">PASSED</span> |
| **TC-BMS-SIG-03** | NTC Thermistor | `bms_signal_processing.slx` | $0.10^\circ\text{C}$ NTC noise, filtered RMSE $= 0.0299^\circ\text{C}$ | <span style="color:green;font-weight:bold;">PASSED</span> |
| **TC-BMS-CTRL-01** | SoC Tracking | `bms_controller.slx` | Coulomb Counting, $50\text{A}$ discharge 360s $\rightarrow SoC = 70.0\%$ | <span style="color:green;font-weight:bold;">PASSED</span> |
| **TC-BMS-CTRL-02** | Passive Balancer | `bms_controller.slx` | $\Delta V = 30\text{ mV} > 10\text{ mV} \rightarrow$ `Bal_switches[4] = 1` (Bypass ON) | <span style="color:green;font-weight:bold;">PASSED</span> |
| **TC-BMS-CTRL-03** | Thermal PID | `bms_controller.slx` | $T = 40^\circ\text{C} \ge 35^\circ\text{C} \rightarrow$ `Cooling_duty > 50%` (PID active) | <span style="color:green;font-weight:bold;">PASSED</span> |
| **TC-BMS-CTRL-04** | Safety Fault FSM | `bms_controller.slx` | Over-Temp $65^\circ\text{C} > 60^\circ\text{C} \rightarrow$ `HV_Relay_State = 0` (OPEN / CUTOFF) | <span style="color:green;font-weight:bold;">PASSED</span> |

## 📂 Repository Layout

```
ev-bms-model-based-design/
├── docs/                               # System Specifications & Guidance
│   ├── BMS_MBD_Project_Spec.md         # SRS & Technical Specification (IEEE 830)
│   ├── PROJECT_PROGRESS_PLAN.md        # ASPICE Progress Tracking Plan
│   └── assets/                         # Canvas Screenshots & Scope Plots
├── models/                             # Simulink Models (.slx)
│   ├── plant/                          # 4S Li-ion ECM & Pack Thermal Model
│   │   └── bms_pack_plant.slx
│   ├── signal/                         # ADC Noise & Butterworth Low-Pass Filter
│   │   └── bms_signal_processing.slx
│   ├── controller/                     # Stateflow FSM + SoC + Balancer + Thermal PID
│   │   └── bms_controller.slx
│   └── full_system/                    # Integrated Closed-Loop BMS Model
│       └── BMS_System.slx
├── scripts/                            # MATLAB Utility & Testing Scripts (.m)
│   ├── utils/
│   │   └── init_bms_params.m           # Parameter Initialization Script
│   └── mil_tests/                      # Automated MIL Unit Test Suites
│       └── run_all_mil_tests.m         # Master MIL Test Execution Runner
├── generated_code/                     # Production MISRA-C Code (Embedded Coder)
└── reports/                            # Test Execution Reports & Performance Analysis
```

---

## 📜 Authors & Engineering Reference

- **Lead Engineer:** Phan Le Nhat Anh
- **Specification Document:** [`docs/BMS_MBD_Project_Spec.md`](docs/BMS_MBD_Project_Spec.md)
- **ASPICE Tracking Document:** [`docs/PROJECT_PROGRESS_PLAN.md`](docs/PROJECT_PROGRESS_PLAN.md)
