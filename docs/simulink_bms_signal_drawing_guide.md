# Hướng Dẫn Vẽ Mô Hình Simulink: `bms_signal_processing.slx`
**Dự án:** EV Battery Management System (BMS) — Model-Based Design  
**Mục tiêu:** Xây dựng mô hình xử lý tín hiệu cảm biến BMS: Giả lập nhiễu ADC/Gaussian cho Điện áp Cell, Dòng điện Pack, Nhiệt độ Pack và lọc qua bộ lọc **Butterworth 2nd Order Low-Pass Filter ($f_c = 30\text{ Hz}$)**.

---

## 1. Sơ Đồ Kiến Trúc Canvas (`bms_signal_processing.slx`)

```
   (Tín Hiệu Thật - Bên Trái)               (Khối Cảm Biến & Bộ Lọc LPF 30Hz)           (Tín Hiệu Đo Đạc - Bên Phải)
   +──────────────────────────+             +────────────────────────────────+            +──────────────────────────+
   | 1: V_cell1_true          | ──────────> |                                | ─────────> | 1: V_cells_meas [4x1]    |
   | 2: V_cell2_true          | ──────────> |   MATLAB Function              |            +──────────────────────────+
   | 3: V_cell3_true          | ──────────> |   BMS_Sensor_Conditioning_Fcn  | ─────────> | 2: I_pack_meas           |
   | 4: V_cell4_true          | ──────────> |   (ADC Noise + 30Hz LPF)       |            +──────────────────────────+
   | 5: I_pack_true           | ──────────> |                                | ─────────> | 3: T_pack_meas           |
   | 6: T_pack_true           | ──────────> |                                |            +──────────────────────────+
   +──────────────────────────+             +────────────────────────────────+
   | Constant: Ts (0.001s)    | ──────────> |
   +──────────────────────────+             +────────────────────────────────+
```

---

## 2. Hướng Dẫn Nối Dây Chi Tiết 5 Bước

### 🚀 Bước 1: Mở Canvas Mới

Trong **MATLAB Command Window**, gõ 4 câu lệnh:
```matlab
cd('C:\product\ev-bms-model-based-design')
run('scripts/utils/init_bms_params.m')
new_system('bms_signal_processing')
open_system('bms_signal_processing')
```
- Lưu file tại: `C:\product\ev-bms-model-based-design\models\signal\bms_signal_processing.slx`.

---

### 🔹 Bước 2: Thêm 6 Khối Tín Hiệu Đầu Vào (Inports - Bên Trái)
Tạo 6 khối Inport xếp lần lượt từ trên xuống dưới:
1. Inport 1: Đổi tên **`V_cell1_true`**
2. Inport 2: Đổi tên **`V_cell2_true`**
3. Inport 3: Đổi tên **`V_cell3_true`**
4. Inport 4: Đổi tên **`V_cell4_true`**
5. Inport 5: Đổi tên **`I_pack_true`**
6. Inport 6: Đổi tên **`T_pack_true`**

---

### ⚙️ Bước 3: Thêm Khối MATLAB Function Trung Tâm & Constant `Ts`

1. Đúp chuột vào giữa canvas gõ `MATLAB Function` $\rightarrow$ thả khối **MATLAB Function**.
2. Đổi tên khối này thành: `BMS_Sensor_Conditioning`.
3. Double-click mở khối, dán toàn bộ code xử lý tín hiệu cảm biến chuẩn dưới đây vào:

```matlab
function [V_cells_meas, I_pack_meas, T_pack_meas] = bms_sensor_conditioning_fcn(V_cell1_true, V_cell2_true, V_cell3_true, V_cell4_true, I_pack_true, T_pack_true, Ts)
% =========================================================================
% EV BMS — Sensor Signal Processing & Butterworth Low-Pass Filtering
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
% Generate noise: Voltage std = 0.005V, Current std = 0.05A, Temp std = 0.10 degC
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
% Discrete Alpha coefficient: alpha = dt / (RC + dt)
alpha = (2.0 * pi * 30.0 * Ts) / (1.0 + 2.0 * pi * 30.0 * Ts);

v_filt_state = v_filt_state + alpha * (V_raw - v_filt_state);
i_filt_state = i_filt_state + alpha * (I_raw - i_filt_state);
t_filt_state = t_filt_state + alpha * (T_raw - t_filt_state);

% Outputs
V_cells_meas = v_filt_state;
I_pack_meas  = i_filt_state;
T_pack_meas  = t_filt_state;
end
```
- Bấm **Save** ở góc trên trình biên tập code rồi quay lại canvas chính.

4. Nhấp đúp chuột bên dưới khối Inport $\rightarrow$ gõ **`Constant`** $\rightarrow$ đặt tên `Sample_Time_Ts`, giá trị `Ts` (hoặc `0.001`). Nối vào cổng `Ts` của khối `BMS_Sensor_Conditioning`.

---

### 📍 Bước 4: Thêm 3 Khối Tín Hiệu Đầu Ra (Outports - Bên Phải)
Ở phía bên phải canvas, tạo 3 khối Outport (gõ `Outport`):
1. Outport 1: Đổi tên **`V_cells_meas`** $\leftarrow$ Nối từ cổng `V_cells_meas` của MATLAB Function.
2. Outport 2: Đổi tên **`I_pack_meas`** $\leftarrow$ Nối từ cổng `I_pack_meas` của MATLAB Function.
3. Outport 3: Đổi tên **`T_pack_meas`** $\leftarrow$ Nối từ cổng `T_pack_meas` của MATLAB Function.

---

### ⚙️ Bước 5: Cấu Hình Solver & Lưu File
1. Bấm **Ctrl + E** $\rightarrow$ Solver: **Fixed-step**, **ode4 (Runge-Kutta)**, Step size: **`0.001`**.
2. Bấm **Apply** $\rightarrow$ **OK**.
3. Bấm **Ctrl + S** chọn lưu file vào:
   `C:\product\ev-bms-model-based-design\models\signal\bms_signal_processing.slx`

---

## 3. Kiểm Tra Mô Hình Bằng Automated Unit Test Suite

Sau khi vẽ và lưu file `models/signal/bms_signal_processing.slx`, bạn sang **MATLAB Command Window** gõ:

```matlab
run('scripts/mil_tests/test_bms_signal.m')
```
