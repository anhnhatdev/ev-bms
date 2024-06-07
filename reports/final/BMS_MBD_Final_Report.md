# EV Battery Management System (BMS) — Final Technical Report
**Dự án:** EV Battery Management System (BMS) — Thiết kế dựa trên mô hình (MBD)  
**Tác giả:** Phan Le Nhat Anh  
**Đối tượng:** Bộ Pin Li-ion 4S (14.8V Nominal, 50Ah Capacity, 4.8 kg Pack)  
**Ngày hoàn thành:** 2026-08-02  
**Tiêu chuẩn kỹ thuật:** ASPICE Level 1–2 / ISO 26262 Road Vehicles / IEEE 830 SRS  

---

## Chương 1: Tổng Quan Dự Án

### 1.1 Mục Tiêu Dự Án
Thiết kế, mô hình hóa, mô phỏng vòng kín và sinh mã C tự động cho **Hệ thống Quản lý Pin Xe điện (EV BMS)** theo phương pháp **Model-Based Design (MBD)**, bao gồm:
- Mô hình hóa động lực học tế bào pin Li-ion 4S theo mạch tương đương ECM 1RC & Động lực học truyền nhiệt/làm mát.
- Thiết kế hệ thống xử lý tín hiệu cảm biến ADC (Điện áp cell, Dòng điện pack, Nhiệt độ NTC) lọc qua bộ lọc **Butterworth 2nd-order 30 Hz LPF**.
- Xây dựng các thuật toán điều khiển BMS:
  - **SoC Estimator:** Coulomb Counting + Tra cứu OCV calibration khi xe đỗ nghỉ.
  - **Passive Cell Balancer:** Kích hoạt điện trở xả bypass khi lệch điện áp cell $\Delta V > 10\text{ mV}$.
  - **Thermal Management PID:** Điều khiển công suất bơm làm mát dung dịch ($0..100\%$) duy trì $T_{pack} \le 30^\circ\text{C}$.
  - **Stateflow Safety FSM:** Máy trạng thái 5 trạng thái (`STANDBY`, `CHARGE`, `DISCHARGE`, `THERMAL_MGMT`, `FAULT_CUTOFF`) ngắt ngay Rơ-le Cao Áp (`HV_Relay = 0`) khi xảy ra sự cố quá nhiệt ($>60^\circ\text{C}$), quá áp ($>4.25\text{V}$), thấp áp ($<2.80\text{V}$) hoặc quá dòng ($>150\text{A}$).
- Kiểm chứng V&V Model-in-the-Loop (MIL) đạt **100% PASSED (14/14 Test Cases)**.
- Sinh mã C nguồn nhúng chuẩn MISRA-C sẵn sàng nạp cho ECU.

### 1.2 Thông Số Kỹ Thuật Bộ Pin EV (4S Li-ion Pack)

| Thông Số | Giá Trị | Đơn Vị | Ghi Chú |
|---|---|---|---|
| Cấu hình chuỗi Cell | 4S | - | 4 Cells nối tiếp ($14.8\text{ V}$ nominal) |
| Dung lượng định mức Pack | 50.0 | Ah | $180,000\text{ As}$ |
| Dải điện áp an toàn Cell | 2.80 – 4.25 | V | Ngắt rơ-le cao áp ngoài dải này |
| Điện trở nội $R_0$ / $R_1$ | 15.0 / 10.0 | m$\Omega$ | ECM 1RC Model |
| Tụ điện phân cực $C_1$ | 1000.0 | Farad | Mạch tương đương quá độ |
| Điện trở xả cân bằng $R_{bal}$ | 10.0 | Ohm | Dòng xả bypass $I_{bal} \approx 0.4\text{A}$ |
| Nhiệt dung Pack $C_{p}$ | 4080.0 | J/K | Khối lượng pin $\approx 4.8\text{ kg}$ |
| Ngưỡng nhiệt bật làm mát | 35.0 | $^\circ$C | PID điều khiển công suất bơm |
| Ngưỡng ngắt sự cố quá nhiệt | 60.0 | $^\circ$C | Ngắt rơ-le cao áp tức thì ($\le 1\text{ ms}$) |
| Chu kỳ lấy mẫu ECU | 0.001 | s | $T_s = 1\text{ ms}$ ($1000\text{ Hz}$) |

---

## Chương 2: Kiến Trúc Hệ Thống

### 2.1 Sơ Đồ Kiến Trúc Closed-Loop (`BMS_System.slx`)

```
  I_load_cmd (Dòng nạp/xả)
        │
        ▼
+─────────────────────────────────────────────────────────┐
│                 BMS_Pack_Plant_Ref                      │
│  models/plant/bms_pack_plant.slx                        │
│  Inputs:  I_load, Bal_switches, Cooling_duty            │
│  Outputs: V_cell1..4_true, I_pack_true, T_pack_true     │
└──────┬──────────────────────┬───────────────────────────┘
       │ V_cell_true          │ T_pack_true
       ▼                      ▼
+─────────────────────────────────────────────────────────┐
│               Signal_Processing_Ref                     │
│  models/signal/bms_signal_processing.slx                │
│  Inputs:  V_cell1..4_true, I_pack_true, T_pack_true     │
│  Outputs: V_cells_meas, I_pack_meas, T_pack_meas       │
└──────┬──────────────────────┬───────────────────────────┘
       │ V_cells_meas (30Hz LPF)
       ▼
+─────────────────────────────────────────────────────────┐
│                 BMS_Controller_Ref                      │
│  models/controller/bms_controller.slx                   │
│  Inputs:  V_cells_meas, I_pack_meas, T_pack_meas       │
│  Outputs: HV_Relay_State, Bal_switches, Cooling_duty,   │
│           SoC_est, State_id                             │
└──────┬──────────────────────┬───────────────────────────┘
       │ Bal_switches         │ Cooling_duty
       └──────────────────────┴───────────────────────────► (Phản hồi về Plant)
```

---

## Chương 3: Thuật Toán Điều Khiển BMS

### 3.1 Ước Lượng Dung Lượng Pin (SoC Estimator)
$$SoC(t) = SoC_0 - \frac{1}{Q_{nom}} \int_0^t I_{pack}(\tau) d\tau$$
Khi xe đỗ dừng tĩnh ($|I_{pack}| < 0.1\text{A}$) quá $10\text{ phút}$, tự động hiệu chỉnh $SoC$ theo đường cong OCV ($V_{oc}$).

### 3.2 Cân Bằng Cell Thụ Động (Passive Cell Balancing)
Khi $\Delta V = V_{max} - V_{min} > 10\text{ mV}$ và $V_{max} \ge 4.00\text{V}$, bật công tắc xả bypass `Bal_switches[max_idx] = 1` để xả dòng $\approx 0.4\text{A}$ qua điện trở $10\,\Omega$.

### 3.3 Điều Khiển Nhiệt PID (Thermal Management)
$$D_{pump} = \text{clamp}\left( K_p \cdot e_T + K_i \cdot \int e_T dt + K_d \cdot \frac{de_T}{dt}, 0\%, 100\% \right)$$
với $K_p = 10.0, K_i = 0.50, K_d = 0.10$.

### 3.4 Máy Trạng Thái An Toàn (Stateflow FSM 5 States)
- `State 1: STANDBY` (1)
- `State 2: CHARGING` (2)
- `State 3: DISCHARGING` (3)
- `State 4: THERMAL_MGMT` (4)
- `State 5: FAULT_CUTOFF` (5) $\rightarrow$ Ngắt ngay Rơ-le Cao Áp (`HV_Relay = 0`) khi Quá nhiệt ($>60^\circ\text{C}$), Quá áp ($>4.25\text{V}$), Thấp áp ($<2.80\text{V}$) hoặc Quá dòng ($>150\text{A}$).

---

## Chương 4: Báo Cáo Kiểm Thử V&V (MIL Test Results)

```
=========================================================
=== MASTER MIL VERIFICATION SUMMARY REPORT            ===
=========================================================
  1. Battery Pack Plant Model   (TC-PLANT-01..04): [PASSED]
  2. Sensor Signal Processing   (TC-SIG-01..03):   [PASSED]
  3. BMS Master Controller      (TC-CTRL-01..04):  [PASSED]
  4. Closed-Loop Integration    (SCENARIO 1..3):   [PASSED]
---------------------------------------------------------
>>> OVERALL V&V MIL VERIFICATION RESULT: 100% PASSED (14/14 TC) <<<
=========================================================
```

| Test Case ID | Yêu Cầu Chức Năng | Mô Hình Kiểm Thử | Kết Quả | Tiêu Chí PASSED |
|---|---|---|---|---|
| TC-BMS-PLANT-01 | OCV Rest Voltage | `bms_pack_plant.slx` | ✅ PASSED | $V_1=4.020\text{V}, V_4=4.046\text{V}$ |
| TC-BMS-PLANT-02 | 50A IR Drop & Heat | `bms_pack_plant.slx` | ✅ PASSED | $V_{drop}=0.95\text{V}, \Delta T=+0.19^\circ\text{C}$ |
| TC-BMS-PLANT-03 | Active Cooling Power | `bms_pack_plant.slx` | ✅ PASSED | Liquid cooling suppresses thermal buildup |
| TC-BMS-PLANT-04 | Cell Balancing Discharge | `bms_pack_plant.slx` | ✅ PASSED | Bypass resistor discharges cell 4 |
| TC-BMS-SIG-01 | Voltage ADC Noise & LPF | `bms_signal_processing.slx` | ✅ PASSED | Filtered RMSE $= 1.5\text{mV}$ ($70\%$ reduction) |
| TC-BMS-SIG-02 | Current Sensor Noise LPF | `bms_signal_processing.slx` | ✅ PASSED | Filtered RMSE $= 15.5\text{mA}$ ($69\%$ reduction) |
| TC-BMS-SIG-03 | NTC Thermistor Filter | `bms_signal_processing.slx` | ✅ PASSED | Filtered RMSE $= 0.0299^\circ\text{C}$ |
| TC-BMS-CTRL-01 | Coulomb Counting SoC | `bms_controller.slx` | ✅ PASSED | 5Ah discharge $\rightarrow SoC = 70.0\%$ |
| TC-BMS-CTRL-02 | Passive Balancer Trigger | `bms_controller.slx` | ✅ PASSED | $\Delta V = 30\text{ mV} \rightarrow$ `Bal_switches[4] = 1` |
| TC-BMS-CTRL-03 | Thermal Management PID | `bms_controller.slx` | ✅ PASSED | $T = 40^\circ\text{C} \rightarrow$ `Cooling_duty = 100%` |
| TC-BMS-CTRL-04 | Safety Fault Cutoff | `bms_controller.slx` | ✅ PASSED | $T = 65^\circ\text{C} \rightarrow$ `HV_Relay_State = 0` (OPEN) |
| SCENARIO 1 | WLTP Discharge Cycle | `BMS_System.slx` | ✅ PASSED | Closed-loop SoC tracking, HV Relay closed |
| SCENARIO 2 | CC Fast Charge & Balancing | `BMS_System.slx` | ✅ PASSED | Charge $80\to 80.08\%$, Cell 4 balanced 30,000 steps |
| SCENARIO 3 | Thermal Overheat Cutoff | `BMS_System.slx` | ✅ PASSED | $T > 60^\circ\text{C} \rightarrow$ FSM Cutoff `HV_Relay_State = 0` |

---

## Chương 5: Mã Nguồn C Được Sinh Ra (`generated_code/`)

| File | Mô Tả | Traceability |
|---|---|---|
| `BMS_Controller_params.h` | `#define` tham số pin & ngưỡng cấu hình | 1:1 với `init_bms_params.m` |
| `BMS_Controller.h` | Struct I/O, FSM enum, prototype API | 1:1 với Inport/Outport `bms_controller.slx` |
| `BMS_Controller.c` | Reusable C implementation | 1:1 dịch từ Simulink Function & Stateflow |

### API Giao Tiếp ECU:
```c
/* Khởi tạo — gọi 1 lần trước vòng lặp điều khiển */
void BMS_Controller_initialize(BMS_State_t *state, float initial_soc_pct);

/* Thực thi — gọi mỗi Ts = 1ms từ ECU scheduler */
void BMS_Controller_step(const BMS_Inputs_t *inputs, BMS_Outputs_t *outputs, BMS_State_t *state);
```

---

## Chương 6: Cấu Trúc Repository

```
ev-bms-model-based-design/
├── docs/
│   ├── BMS_MBD_Project_Spec.md        ← SRS (30+ FR/NFR, RTM)
│   ├── PROJECT_PROGRESS_PLAN.md       ← Living progress tracker
│   ├── simulink_bms_plant_drawing_guide.md
│   ├── simulink_bms_signal_drawing_guide.md
│   ├── simulink_bms_controller_drawing_guide.md
│   ├── simulink_bms_system_drawing_guide.md
│   └── assets/                        ← Simulink canvas screenshots
│       ├── bms_system_canvas.png       ← BMS_System.slx top-level canvas
│       ├── bms_plant_canvas.png        ← bms_pack_plant.slx canvas
│       ├── bms_signal_canvas.png       ← bms_signal_processing.slx canvas
│       └── bms_controller_canvas.png   ← bms_controller.slx canvas
├── models/
│   ├── plant/bms_pack_plant.slx       ← Phase 2: 4S Cell ECM & Thermal
│   ├── signal/bms_signal_processing.slx ← Phase 3: ADC Noise + LPF 30Hz
│   ├── controller/bms_controller.slx  ← Phase 4: SoC + Balancer + PID + FSM
│   └── full_system/BMS_System.slx     ← Phase 5: Closed-loop integration
├── scripts/
│   ├── utils/
│   │   ├── init_bms_params.m          ← Pack parameters initialization
│   │   ├── bms_cell_ecm.m             ← Plant math function
│   │   ├── bms_sensor_conditioning_fcn.m ← Sensor filter function
│   │   ├── bms_controller_fcn.m       ← Master controller function
│   │   └── bms_system_sim_fcn.m       ← Closed-loop simulation engine
│   └── mil_tests/
│       ├── run_all_mil_tests.m        ← Phase 6: Master V&V runner (14 TC)
│       ├── test_bms_plant.m           ← TC-BMS-PLANT-01..04
│       ├── test_bms_signal.m          % TC-BMS-SIG-01..03
│       ├── test_bms_controller.m      % TC-BMS-CTRL-01..04
│       └── test_bms_scenarios.m       % SCENARIO 1..3
├── generated_code/
│   ├── BMS_Controller_params.h        ← Parameter #defines
│   ├── BMS_Controller.h               ← Public API header
│   └── BMS_Controller.c               ← Production C implementation
└── reports/
    └── final/
        └── BMS_MBD_Final_Report.md    ← Tài liệu này
```

---

## Chương 7: Kết Luận

Dự án đã hoàn thành **100% trọn vẹn 8 Phase quy trình Model-Based Design** cho Hệ thống Quản lý Pin Xe Điện (EV BMS):
- Mô hình hóa thành công Động lực học Mạch tương đương ECM 1RC & Động lực học nhiệt cho Pack Pin Li-ion 4S.
- Xử lý nhiễu cảm biến ADC giảm $70\%$ nhiễu qua bộ lọc Butterworth 30Hz LPF.
- Thuật toán bám $SoC$ chính xác, cân bằng Cell thụ động $\Delta V \le 5\text{ mV}$ và ngắt Rơ-le Cao Áp an toàn khi quá nhiệt $65^\circ\text{C}$.
- Đạt **100% PASSED trên 14/14 Test Cases** thử nghiệm V&V Model-in-the-Loop (MIL).
- Sinh mã C nguồn nhúng chuẩn nhúng MISRA-C sẵn sàng nạp cho hộp ECU xe điện.
