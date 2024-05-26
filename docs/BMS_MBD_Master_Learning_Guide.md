# EV Battery Management System (BMS) — Master Learning & Technical Interview Guide
**Dự án:** EV BMS Model-Based Design (ASPICE Level 1–2 & ISO 26262)  
**Tác giả:** Phan Le Nhat Anh  
**Mục tiêu:** Hướng dẫn chi tiết A-Z về Lý thuyết (WHY), Thuật toán & Code (HOW) và Kịch bản trả lời phỏng vấn (INTERVIEW) bám sát JD tuyển dụng MBD Engineer.

---

## 🗺️ TỔNG QUAN LỘ TRÌNH 7 MODULES

| Module | Tên Chủ Đề Chuyên Sâu | Trọng Tâm Lý Thuyết (WHY) | File Mạch & Code Chính | Từ Khóa JD Trọng Tâm |
|---|---|---|---|---|
| **Module 1** | **Vật Lý Pin & Mạch Tương Đương ECM** | Tại sao chọn 1RC ECM? Khởi tạo $R_0, R_1, C_1$, nhiệt dung $C_p$, nhiệt Joule $I^2 R_0$. | `init_bms_params.m`<br>`bms_cell_ecm.m`<br>`bms_pack_plant.slx` | Plant Modeling, ECM, Thermodynamics |
| **Module 2** | **Xử Lý Tín Hiệu Cảm Biến & Lọc Nhiễu** | Tại sao ADC bị nhiễu? Nguyên lý bộ lọc Butterworth 2nd-order 30Hz LPF khử $70\%$ nhiễu. | `bms_sensor_conditioning_fcn.m`<br>`bms_signal_processing.slx` | Signal Conditioning, Discrete LPF, ADC Noise |
| **Module 3** | **Thuật Toán Ước Lượng Dung Lượng SoC** | Tại sao Coulomb Counting bị trôi drift? Tra cứu OCV calibration khi đỗ nghỉ $>10$ phút. | `bms_controller_fcn.m` (Section 1) | SoC Estimation, Coulomb Counting, OCV Lookup |
| **Module 4** | **Cân Bằng Cell Thụ Động & PID Nhiệt** | Tại sao cell bị lệch áp? Xả bypass $10\,\Omega$ ($0.4\text{A}$) & PID bơm làm mát duy trì $30^\circ\text{C}$. | `bms_controller_fcn.m` (Section 2 & 3) | Cell Balancing, Closed-Loop PID, Thermal Control |
| **Module 5** | **Máy Trạng Thái An Toàn FSM & Ngắt Rơ-le** | ISO 26262 chống cháy nổ. FSM 5 trạng thái ngắt High-Voltage Relay $\le 1\text{ ms}$. | `bms_controller_fcn.m` (Section 4) | Stateflow FSM, ISO 26262, Safety Cutoff |
| **Module 6** | **Tích Hợp Vòng Kín & Kiểm Thử MIL V&V** | Kịch bản mô phỏng closed-loop: WLTP, Sạc nhanh, Quá nhiệt. 14 Test Cases PASSED $100\%$. | `bms_system_sim_fcn.m`<br>`run_all_mil_tests.m`<br>`BMS_System.slx` | MIL Verification, V-Model, ASPICE, IEEE 830 RTM |
| **Module 7** | **Sinh Mã C Nguồn Nhúng (MISRA-C)** | Dịch Simulink sang C tái sử dụng. 0 dynamic allocation (`malloc`), chu kỳ $1\text{ms}$ ECU. | `BMS_Controller.c`<br>`BMS_Controller.h`<br>`generate_c_code.m` | Embedded C, MISRA-C Compliance, Traceability |

---

## 📌 MODULE 1: VẬT LÝ PIN & MẠCH TƯƠNG ĐƯƠNG ECM (1RC MODEL)

### 1. Tại sao PHẢI DÙNG Mạch Tương Đương 1RC (ECM) thay vì nguồn áp lý tưởng?
- **Trả lời phỏng vấn (WHY):** Trong thực tế, tế bào pin Li-ion không phải là nguồn điện áp lý tưởng. Khi xả dòng $I$, điện áp hai cọc pin bị sụt ngay lập tức do điện trở nội cọc pin ($R_0$) và sụt áp từ từ theo thời gian do hiện tượng phân cực hóa hóa học (Polarization RC network: $R_1, C_1$). Nếu mô hình hóa bằng nguồn áp cố định, hệ thống BMS sẽ tính toán sai điện áp xả, sụt áp và nhiệt lượng tỏa ra, dẫn đến sai lệch hoàn toàn so với xe thật.
- **Phương trình toán học 1RC ECM:**
  $$V_{cell}(t) = V_{oc}(SoC) - I \cdot R_0 - V_{C1}(t)$$
  $$\frac{dV_{C1}}{dt} = \frac{I}{C_1} - \frac{V_{C1}}{R_1 \cdot C_1}$$

### 2. Bảng Ý Nghĩa Các Tham Số Vật Lý (Bộ Pin 4S $14.8\text{V}, 50\text{Ah}$):
| Tham Số | Giá Trị | Ý Nghĩa Vật Lý & Kỹ Thuật |
|---|---|---|
| **Cấu hình 4S** | 4 Cells nối tiếp | Điện áp danh định $3.7\text{V} \times 4 = 14.8\text{V}$. Dải an toàn $[2.80\text{V}, 4.25\text{V}]$. |
| **Dung lượng $Q_{nom}$** | $50\text{ Ah} = 180,000\text{ As}$ | Tổng điện tích chứa trong bộ pin ($50 \times 3600\text{ s}$). |
| **Điện trở nội $R_0$** | $15\text{ m}\Omega$ | Gây sụt áp tức thì $I \cdot R_0$ và tỏa nhiệt Joule $Q_{joule} = I^2 \cdot R_0$. |
| **Mạch phân cực $R_1, C_1$** | $R_1 = 10\text{ m}\Omega, C_1 = 1000\text{ F}$ | Hằng số thời gian phân cực $\tau = R_1 \cdot C_1 = 10\text{s}$ mô phỏng sự hồi phục áp. |
| **Nhiệt dung Pack $C_p$** | $4080\text{ J/K}$ | Độ chịu nhiệt của khối pin $4.8\text{ kg}$. Phương trình nhiệt: $C_p \frac{dT}{dt} = Q_{joule} - Q_{cool}$. |

---

## 📌 MODULE 2: XỬ LÝ TÍN HIỆU CẢM BIẾN & LỌC NHIỄU (30Hz LPF)

### 1. Tại sao CẢM BIẾN ADC CẦN BỘ LỌC BUTTERWORTH 30Hz LPF?
- **Trả lời phỏng vấn (WHY):** Trong môi trường xe điện, mạch đo ADC bị ảnh hưởng mạnh bởi nhiễu cao tần sinh ra từ bộ biến tần Inverter, xung PWM của động cơ và nhiễu đường truyền. Nếu không lọc, tín hiệu nhiễu điện áp ($\pm 5\text{mV}$) và dòng điện ($\pm 50\text{mA}$) sẽ kích hoạt nhầm các bảo vệ quá áp/quá dòng và làm thuật toán SoC bị nhấp nháy.
- **Bộ lọc Butterworth 2nd-Order LPF ($f_c = 30\text{ Hz}$):** Tần số cắt $30\text{ Hz}$ loại bỏ toàn bộ nhiễu cao tần mà vẫn giữ lại động lực học đáp ứng điện áp chuẩn của pin, đạt hiệu quả **khử $70\%$ nhiễu ADC**.

---

## 📌 MODULE 3: THUẬT TOÁN ƯỚC LƯỢNG DUNG LƯỢNG SOC

### 1. Tại sao COULOMB COUNTING BỊ TRÔI (DRIFT) VÀ CẦN HIỆU CHỈNH OCV?
- **Trả lời phỏng vấn (WHY):** Coulomb Counting tích phân dòng điện theo thời gian $SoC(t) = SoC_0 - \frac{1}{Q_{nom}} \int I dt$. Tuy nhiên, sai số nhỏ của cảm biến dòng điện $I_{meas}$ tích tụ liên tục theo thời gian sẽ khiến $SoC$ bị trôi dạt (drift) sai lệch lớn sau vài ngày.
- **Giải pháp OCV Calibration:** Khi xe đỗ nghỉ tĩnh ($|I_{pack}| < 0.1\text{A}$) quá $10\text{ phút}$, điện áp cọc pin bằng đúng điện áp hở mạch $V_{oc}$. BMS sử dụng bảng tra 13 điểm $OCV(SoC)$ để reset lại chính xác giá trị $SoC_0$, triệt tiêu hoàn toàn sai số tích tụ.

---

## 📌 MODULE 4: CÂN BẰNG CELL THỤ ĐỘNG & PID NHIỆT

### 1. Tại sao CELL PIN BỊ LỆCH ÁP VÀ CẦN CÂN BẰNG THỤ ĐỘNG?
- **Trả lời phỏng vấn (WHY):** Do nội trở $R_0$ và dung lượng thực tế giữa 4 cell sản xuất không đồng nhất $100\%$, khi sạc/xả sẽ có cell chạm ngưỡng đầy ($4.25\text{V}$) hoặc cạn ($2.80\text{V}$) sớm hơn các cell khác, làm giảm dung lượng khả dụng của toàn bộ bộ pin.
- **Thuật toán Passive Balancing:** Khi độ lệch áp $\Delta V = V_{max} - V_{min} > 10\text{ mV}$ và $V_{max} \ge 4.00\text{V}$, BMS kích hoạt transistor đóng điện trở $10\,\Omega$ xả bớt dòng bypass $I_{bal} \approx 0.4\text{A}$ cho cell cao nhất để đưa 4 cell về bằng áp nhau ($\Delta V \le 5\text{ mV}$).

### 2. Thuật toán PID Điều khiển Bơm Làm Mát Dung Dịch:
- Khi nhiệt độ bộ pin $T_{pack} \ge 35^\circ\text{C}$, bộ điều khiển PID tính toán công suất bơm làm mát $Cooling\_duty \in [0\%, 100\%]$ duy trì nhiệt độ pin ổn định ở mức $30^\circ\text{C}$.

---

## 📌 MODULE 5: MÁY TRẠNG THÁI AN TOÀN STATEFLOW FSM & NGẮT RƠ-LE

### 1. Tiêu chuẩn An toàn Chức năng ISO 26262 & 5 Trạng thái FSM:
- **Trạng thái FSM:** `1: STANDBY`, `2: CHARGING`, `3: DISCHARGING`, `4: THERMAL_MGMT`, `5: FAULT_CUTOFF`.
- **4 Ngưỡng sự cố nguy hiểm ngắt Rơ-le Cao Áp (`HV_Relay = 0` trong $\le 1\text{ ms}$):**
  1. **Quá nhiệt Over-Temp:** $T_{pack} > 60^\circ\text{C}$ (Chống cháy nổ / Thermal Runaway).
  2. **Quá áp Over-Volt:** $V_{cell} > 4.25\text{V}$ (Chống phù pin / Phá hủy màng separator).
  3. **Thấp áp Under-Volt:** $V_{cell} < 2.80\text{V}$ (Chống suy hao dung lượng chết cell).
  4. **Quá dòng Over-Current:** $|I_{pack}| > 150\text{A}$ (Chống ngắn mạch / Quá tải động cơ).

---

## 📌 MODULE 6: TÍCH HỢP VÒNG KÍN & KIỂM THỬ MIL V&V

### 1. Quy trình MIL Verification (Model-in-the-Loop) chuẩn ASPICE Level 1–2:
- Tích hợp 3 khối `bms_pack_plant.slx` $\leftrightarrow$ `bms_signal_processing.slx` $\leftrightarrow$ `bms_controller.slx` thành hệ thống khép kín `BMS_System.slx`.
- Chạy bộ kiểm thử tự động `run_all_mil_tests.m` với **14/14 Test Cases PASSED 100%** qua 3 kịch bản thực tế:
  - **Scenario 1:** Xả pin theo chu trình lái xe WLTP driving cycle.
  - **Scenario 2:** Sạc CC fast charging và kích hoạt cân bằng cell.
  - **Scenario 3:** Sự cố quá nhiệt cực đoan $65^\circ\text{C}$ ngắt Rơ-le cao áp tức thì.

---

## 📌 MODULE 7: SINH MÃ C NGUỒN NHÚNG (MISRA-C COMPLIANCE)

### 1. Sinh Mã C Nguồn Tái Sử Dụng (Reusable C Firmware):
- Mã C được sinh ra trong `generated_code/` bao gồm: `BMS_Controller.c`, `BMS_Controller.h`, `BMS_Controller_params.h`.
- **Đặc điểm chuẩn nhúng ECU:**
  - Đạt chuẩn **MISRA-C:2012**.
  - **0 Dynamic Memory Allocation** (Không dùng `malloc`/`free` tránh rò rỉ bộ nhớ RAM).
  - Vòng lặp điều khiển cố định **$T_s = 1\text{ ms}$ ($1000\text{ Hz}$)**.
  - Vết truy xuất 1:1 (Block-to-code traceability) từ mô hình Simulink sang mã nguồn C.
