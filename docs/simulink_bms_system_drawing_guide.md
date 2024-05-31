# Hướng Dẫn Vẽ Mô Hình Simulink Tích Hợp Top-Level: `BMS_System.slx`
**Dự án:** EV Battery Management System (BMS) — Model-Based Design  
**Mục tiêu:** Tích hợp 3 khối Subsystem (Khối Vật Lý Bộ Pin `bms_pack_plant.slx`, Khối Xử Lý Cảm Biến `bms_signal_processing.slx` và Khối Điều Khiển Trung Tâm `bms_controller.slx`) thành hệ thống điều khiển BMS khép kín hoàn chỉnh (Closed-Loop System).

---

## 1. Sơ Đồ Kiến Trúc Canvas Tích Hợp (`BMS_System.slx`)

```
   (Đầu Vào Tải)                          (Vòng Lặp Điều Khiển Khép Kín Closed-Loop)                   (Đầu Ra Đèn Báo / Scopes)
   +─────────────────+                   +─────────────────────────────────────────────────────────+   +──────────────────────────+
   | 1: I_load_cmd   | ────────────────> |                  1. BMS_Pack_Plant_Ref                   | ─>| Out1: V_cell_true[1..4]  |
   |                 |                   |  Inputs:  I_load, Bal_switches, Cooling_duty           |   | Out2: I_pack_true        |
   +─────────────────+                   |  Outputs: V_cell1..4_true, I_pack_true, T_pack_true    | ─>| Out3: T_pack_true        |
                                         +────────────────────────────┬────────────────────────────+   +──────────────────────────+
                                                                      │ True Signals
                                                                      ▼
                                         +─────────────────────────────────────────────────────────+   +──────────────────────────+
                                         |               2. Signal_Processing_Ref                  | ─>| Out4: V_cells_meas       |
                                         |  Inputs:  V_cell1..4_true, I_pack_true, T_pack_true    |   | Out5: I_pack_meas        |
                                         |  Outputs: V_cells_meas, I_pack_meas, T_pack_meas       | ─>| Out6: T_pack_meas        |
                                         +────────────────────────────┬────────────────────────────+   +──────────────────────────+
                                                                      │ Measured Signals (30Hz LPF)
                                                                      ▼
                                         +─────────────────────────────────────────────────────────+   +──────────────────────────+
                                         |                  3. BMS_Controller_Ref                  | ─>| Out7: HV_Relay_State     |
                                         |  Inputs:  V_cells_meas, I_pack_meas, T_pack_meas       | ─>| Out8: Cooling_duty       |
                                         |  Outputs: HV_Relay_State, Bal_switches, Cooling_duty,  | ─>| Out9: SoC_est (%)        |
                                         |           SoC_est, State_id                             | ─>| Out10: State_id (1..5)  |
                                         +────────────────────────────┬────────────────────────────+   +──────────────────────────+
                                                                      │ Bal_switches & Cooling_duty
                                                                      └───────────────────────────────► (Phản Hồi Về Khối 1 Plant)
```

---

## 2. Hướng Dẫn Nối Dây Chi Tiết 5 Bước

### 🚀 Bước 1: Mở Canvas Tích Hợp Mới

Trong **MATLAB Command Window**, gõ 4 câu lệnh:
```matlab
cd('C:\product\ev-bms-model-based-design')
run('scripts/utils/init_bms_params.m')
new_system('BMS_System')
open_system('BMS_System')
```
- Lưu file tại: `C:\product\ev-bms-model-based-design\models\full_system\BMS_System.slx`.

---

### 🔹 Bước 2: Thêm Khối Đầu Vào `I_load_cmd` (Inport 1)
- Ở phía bên trái canvas, thêm 1 khối Inport (gõ `Inport`) $\rightarrow$ Đổi tên: **`I_load_cmd`** (Dòng điện tải nạp/xả).

---

### ⚙️ Bước 3: Thêm 3 Khối Subsystem Integration (Khối Model Reference / MATLAB Function)

1. **Khối 1: `BMS_Pack_Plant_Ref` (Khối Vật Lý Pin)**
   - Thả 1 khối MATLAB Function hoặc Subsystem $\rightarrow$ đổi tên thành **`BMS_Pack_Plant_Ref`**.
   - Khối này chứa hàm `bms_cell_ecm` (nhận `I_load`, `Bal_switches`, `Cooling_duty`, `Ts` $\rightarrow$ ra 6 tín hiệu thật `V_cell1..4_true`, `I_pack_true`, `T_pack_true`).

2. **Khối 2: `Signal_Processing_Ref` (Khối Bộ Lọc Cảm Biến 30Hz)**
   - Thả 1 khối MATLAB Function hoặc Subsystem $\rightarrow$ đổi tên thành **`Signal_Processing_Ref`**.
   - Khối này chứa hàm `bms_sensor_conditioning_fcn` (nhận 6 tín hiệu thật $\rightarrow$ lọc qua 30Hz LPF ra `V_cells_meas`, `I_pack_meas`, `T_pack_meas`).

3. **Khối 3: `BMS_Controller_Ref` (Khối Điều Khiển Trung Tâm)**
   - Thả 1 khối MATLAB Function hoặc Subsystem $\rightarrow$ đổi tên thành **`BMS_Controller_Ref`**.
   - Khối này chứa hàm `bms_controller_fcn` (nhận 3 tín hiệu đo đạc $\rightarrow$ ra `HV_Relay_State`, `Bal_switches`, `Cooling_duty`, `SoC_est`, `State_id`).

---

### 🔌 Bước 4: Nối Dây Vòng Kín (Closed-Loop Wiring)

1. **Nối Tín Hiệu Nguồn Tải:**
   - Inport **`I_load_cmd`** $\rightarrow$ Nối vào cổng `I_load` của `BMS_Pack_Plant_Ref`.

2. **Nối Tín Hiệu Thật Từ Plant Sang Signal Processing:**
   - Cổng `V_cell1..4_true` của Plant $\rightarrow$ Nối vào cổng `V_cell1..4_true` của Signal Processing.
   - Cổng `I_pack_true` của Plant $\rightarrow$ Nối vào cổng `I_pack_true` của Signal Processing.
   - Cổng `T_pack_true` của Plant $\rightarrow$ Nối vào cổng `T_pack_true` của Signal Processing.

3. **Nối Tín Hiệu Lọc Từ Signal Processing Sang Controller:**
   - Cổng `V_cells_meas` $\rightarrow$ Nối vào `V_cells_meas` của Controller.
   - Cổng `I_pack_meas` $\rightarrow$ Nối vào `I_pack_meas` của Controller.
   - Cổng `T_pack_meas` $\rightarrow$ Nối vào `T_pack_meas` của Controller.

4. **Nối Đường Vòng Phản Hồi (Feedback Loop) Từ Controller Về Plant:**
   - Tín hiệu `Bal_switches` từ Controller $\rightarrow$ **Nối phản hồi về** cổng `Bal_switches` của `BMS_Pack_Plant_Ref`.
   - Tín hiệu `Cooling_duty` từ Controller $\rightarrow$ **Nối phản hồi về** cổng `Cooling_duty` của `BMS_Pack_Plant_Ref`.

---

### 📍 Bước 5: Cấu Hình Solver & Lưu File
1. Bấm **Ctrl + E** $\rightarrow$ Solver: **Fixed-step**, **ode4 (Runge-Kutta)**, Step size: **`0.001`**.
2. Bấm **Apply** $\rightarrow$ **OK**.
3. Bấm **Ctrl + S** lưu file vào: `C:\product\ev-bms-model-based-design\models\full_system\BMS_System.slx`.

---

## 3. Chạy Thử Nghiệm Mô Phỏng 3 Kịch Bản Thực Tế

Sau khi lưu file `BMS_System.slx`, bạn mở Command Window gõ:

```matlab
run('scripts/mil_tests/test_bms_scenarios.m')
```
