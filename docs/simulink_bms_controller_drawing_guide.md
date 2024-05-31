# Hướng Dẫn Vẽ Mô Hình Simulink: `bms_controller.slx`
**Dự án:** EV Battery Management System (BMS) — Model-Based Design  
**Mục tiêu:** Xây dựng mô hình Bộ Điều Khiển Trung Tâm BMS Master Controller: Bao gồm thuật toán ước lượng dung lượng Pin **SoC Estimator**, thuật toán cân bằng Cell thụ động **Passive Cell Balancer ($\Delta V > 10\text{ mV}$)**, bộ điều khiển nhiệt **Thermal PID**, và máy trạng thái an toàn **Stateflow Safety FSM (5 States)**.

---

## 1. Sơ Đồ Kiến Trúc Canvas (`bms_controller.slx`)

```
   (Đầu Vào Cảm Biến - Bên Trái)           (Khối Xử Lý Controller Trung Tâm)            (Đầu Ra Tín Hiệu - Bên Phải)
   +──────────────────────────+           +───────────────────────────────+            +──────────────────────────+
   | 1: V_cells_meas [4x1]    | ────────> |                               | ─────────> | 1: HV_Relay_State (0/1)  |
   | 2: I_pack_meas           | ────────> |  MATLAB Function / Stateflow  |            +──────────────────────────+
   | 3: T_pack_meas           | ────────> |  BMS_Master_Controller        | ─────────> | 2: Bal_switches [4x1]    |
   +──────────────────────────+           |  (SoC + Balancing + PID + FSM)|            +──────────────────────────+
   | Constant: Ts (0.001s)    | ────────> |                               | ─────────> | 3: Cooling_duty (0..100%)|
   +──────────────────────────+           +───────────────────────────────+            +──────────────────────────+
                                                                          ─────────> | 4: SoC_est (%)           |
                                                                                       +──────────────────────────+
                                                                          ─────────> | 5: State_id (1..5)       |
                                                                                       +──────────────────────────+
```

---

## 2. Hướng Dẫn Nối Dây Chi Tiết 5 Bước

### 🚀 Bước 1: Mở Canvas Mới

Trong **MATLAB Command Window**, gõ 4 câu lệnh:
```matlab
cd('C:\product\ev-bms-model-based-design')
run('scripts/utils/init_bms_params.m')
new_system('bms_controller')
open_system('bms_controller')
```
- Lưu file tại: `C:\product\ev-bms-model-based-design\models\controller\bms_controller.slx`.

---

### 🔹 Bước 2: Thêm 3 Khối Tín Hiệu Đầu Vào (Inports - Bên Trái)
Tạo 3 khối Inport xếp từ trên xuống dưới:
1. Inport 1: Đổi tên **`V_cells_meas`**
2. Inport 2: Đổi tên **`I_pack_meas`**
3. Inport 3: Đổi tên **`T_pack_meas`**

---

### ⚙️ Bước 3: Thêm Khối MATLAB Function Trung Tâm & Constant `Ts`

1. Đúp chuột vào giữa canvas gõ `MATLAB Function` $\rightarrow$ thả khối **MATLAB Function**.
2. Đổi tên khối này thành: **`BMS_Master_Controller`**.
3. Double-click mở khối, dán toàn bộ code điều khiển trung tâm chuẩn dưới đây vào:

```matlab
function [HV_Relay_State, Bal_switches, Cooling_duty, SoC_est, State_id] = bms_master_controller_fcn(V_cells_meas, I_pack_meas, T_pack_meas, Ts)
% =========================================================================
% EV BMS — Master Controller Function (SoC, Cell Balancer, Thermal PID, FSM)
% State IDs: 1=STANDBY, 2=CHARGING, 3=DISCHARGING, 4=THERMAL_MGMT, 5=FAULT_CUTOFF
% =========================================================================

persistent soc_integral pid_integral prev_error fsm_state ocv_timer;

if isempty(soc_integral)
    soc_integral = 0.80 * 50.0 * 3600.0; % SoC ban đầu = 80%
    pid_integral = 0.0;
    prev_error = 0.0;
    fsm_state = 1;                       % 1 = STANDBY
    ocv_timer = 0.0;
end

Q_nom_As = 50.0 * 3600.0;

%% 1. Ước lượng SoC (Coulomb Counting + Tra cứu OCV khi đỗ xe)
if abs(I_pack_meas) < 0.1
    ocv_timer = ocv_timer + Ts;
    if ocv_timer > 600.0 % Đỗ nghỉ > 10 phút -> Hiệu chỉnh OCV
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
SoC_est = soc_frac * 100.0; % [0..100%]

%% 2. Thuật toán Cân bằng Cell Thụ động (Passive Cell Balancing)
Bal_switches = zeros(4,1);
v_max = max(V_cells_meas);
v_min = min(V_cells_meas);
delta_v = v_max - v_min;

% Bật điện trở xả bypass cho cell có áp cao nhất khi Delta V > 10mV & V_max >= 4.0V
if delta_v > 0.010 && v_max >= 4.00 && I_pack_meas < 5.0
    [~, max_idx] = max(V_cells_meas);
    Bal_switches(max_idx) = 1.0;
end

%% 3. Bộ điều khiển Nhiệt PID (Thermal Management PID)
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

%% 4. Máy Trạng Thái An Toàn Stateflow FSM & Ngắt Rơ-le Cao Áp
has_over_temp  = T_pack_meas > 60.0;
has_over_volt  = any(V_cells_meas > 4.25);
has_under_volt = any(V_cells_meas < 2.80);
has_over_curr  = abs(I_pack_meas) > 150.0;

if has_over_temp || has_over_volt || has_under_volt || has_over_curr
    fsm_state = 5; % FAULT_CUTOFF (Sự cố an toàn)
else
    if fsm_state == 5
        % Giữ trạng thái FAULT cho đến khi Reset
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

% Trạng thái Rơ-le Cao Áp: 1 = ĐÓNG (Đang chạy), 0 = MỞ (Ngắt an toàn)
if fsm_state == 5
    HV_Relay_State = 0.0; % OPEN / CUTOFF
else
    HV_Relay_State = 1.0; % CLOSED / NORMAL
end

State_id = double(fsm_state);
end
```
- Bấm **Save** trên trình biên tập code.

4. Nhấp đúp chuột bên dưới khối Inport $\rightarrow$ gõ **`Constant`** $\rightarrow$ đặt tên `Sample_Time_Ts`, giá trị `Ts` (hoặc `0.001`). Nối vào cổng `Ts` của khối `BMS_Master_Controller`.

---

### 📍 Bước 4: Thêm 5 Khối Tín Hiệu Đầu Ra (Outports - Bên Phải)
Ở bên phải canvas, tạo 5 khối Outport:
1. Outport 1: Đổi tên **`HV_Relay_State`** $\leftarrow$ Nối từ cổng `HV_Relay_State`
2. Outport 2: Đổi tên **`Bal_switches`** $\leftarrow$ Nối từ cổng `Bal_switches`
3. Outport 3: Đổi tên **`Cooling_duty`** $\leftarrow$ Nối từ cổng `Cooling_duty`
4. Outport 4: Đổi tên **`SoC_est`** $\leftarrow$ Nối từ cổng `SoC_est`
5. Outport 5: Đổi tên **`State_id`** $\leftarrow$ Nối từ cổng `State_id`

---

### ⚙️ Bước 5: Cấu Hình Solver & Lưu File
1. Bấm **Ctrl + E** $\rightarrow$ Solver: **Fixed-step**, **ode4 (Runge-Kutta)**, Step size: **`0.001`**.
2. Bấm **Apply** $\rightarrow$ **OK**.
3. Bấm **Ctrl + S** lưu file vào:
   `C:\product\ev-bms-model-based-design\models\controller\bms_controller.slx`

---

## 3. Kiểm Tra Bằng Automated Unit Test Suite

Sau khi lưu file `models/controller/bms_controller.slx`, bạn sang **MATLAB Command Window** gõ:

```matlab
run('scripts/mil_tests/test_bms_controller.m')
```
