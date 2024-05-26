# EV BMS Model-Based Design — Từ Điển Thuật Ngữ & Từ Viết Tắt (Bảng Tra Cứu)
**Dự án:** EV Battery Management System (BMS) Model-Based Design  
**Tác giả:** Phan Le Nhat Anh  
**Mục đích:** Bảng tra cứu toàn bộ thuật ngữ kỹ thuật, từ viết tắt, biến số và định nghĩa có trong dự án.

---

## 1. THUẬT NGỮ QUY TRÌNH Ô TÔ & MBD (AUTOMOTIVE & MBD STANDARDS)

| Từ Viết Tắt | Tên Tiếng Anh Đầy Đủ | Giải Thích Nghĩa Kỹ Thuật Dễ Hiểu |
|---|---|---|
| **MBD** | Model-Based Design | **Thiết kế dựa trên mô hình:** Phương pháp lập trình hệ thống ô tô bằng sơ đồ khối Simulink thay vì gõ code tay ngay từ đầu, giúp mô phỏng thử nghiệm trước khi nạp vào chip. |
| **ECU** | Electronic Control Unit | **Hộp điều khiển điện tử:** "Bộ não" máy tính trên xe hơi (như BMS ECU điều khiển pin, ABS ECU điều khiển phanh, ECM ECU điều khiển động cơ). |
| **ASPICE** | Automotive Software Process Improvement and Capability Determination | **Tiêu chuẩn quy trình phần mềm ô tô:** Bộ quy định kiểm soát chất lượng phần mềm ô tô từ khâu viết yêu cầu, thiết kế mô hình đến test thử nghiệm (Dự án đạt **ASPICE Level 1–2**). |
| **ISO 26262** | Functional Safety for Road Vehicles | **Tiêu chuẩn An toàn chức năng xe cơ giới:** Tiêu chuẩn bắt buộc chống cháy nổ, tai nạn nguy hiểm cho phần mềm xe điện. |
| **ASIL** | Automotive Safety Integrity Level | **Cấp độ rủi ro an toàn ô tô:** Phân cấp từ ASIL-A (nhẹ nhất) đến ASIL-D (nguy hiểm nhất như nổ pin, mất phanh). Dự án BMS đạt cấp cao nhất **ASIL-D**. |
| **MIL** | Model-in-the-Loop | **Kiểm thử mô hình vòng kín:** Chạy test mô hình Simulink trên máy tính để kiểm tra thuật toán đúng sai trước khi sinh ra code. |
| **SIL** | Software-in-the-Loop | **Kiểm thử mã phần mềm:** Dịch mô hình Simulink ra code C rồi chạy test code C trên máy tính để so sánh với mô hình. |
| **HIL** | Hardware-in-the-Loop | **Kiểm thử phần cứng thực tế:** Nạp code C vào hộp ECU thật và nối với tủ giả lập tín hiệu pin thật để test. |
| **SRS** | Software Requirements Specification | **Bản đặc tả yêu cầu phần mềm:** File tài liệu ghi rõ hệ thống phải làm được những gì (tuân thủ chuẩn **IEEE 830**). |
| **RTM** | Requirements Traceability Matrix | **Bảng vết truy xuất yêu cầu:** Bảng nối 1-1 giữa yêu cầu tính năng với file code và bài test case tương ứng. |
| **MISRA-C** | Motor Industry Software Reliability Association | **Chuẩn mã C an toàn cho ô tô:** Bộ quy tắc viết code C nghiêm ngặt (như cấm dùng `malloc`, cấm con trỏ nguy hiểm) để code không bao giờ bị đơ chip. |
| **V-Model** | Software Development V-Model | **Mô hình hình chữ V:** Quy trình phát triển ô tô với nhánh trái là Viết yêu cầu $\to$ Thiết kế, nhánh phải là Kiểm thử Test $\to$ Nghiệm thu. |

---

## 2. THUẬT NGỮ LÝ THUYẾT PIN & ĐIỆN HÓA (BATTERY PHYSICS & ELECTROCHEMISTRY)

| Thuật Ngữ / Ký Hiệu | Tên Đầy Đủ / Đơn Vị | Giải Thích Nghĩa Kỹ Thuật Dễ Hiểu |
|---|---|---|
| **BMS** | Battery Management System | **Hệ thống Quản lý Pin:** Bộ phận giám sát điện áp, dòng điện, nhiệt độ, ước lượng % pin và bảo vệ bộ pin xe điện không bị cháy nổ. |
| **Li-ion** | Lithium-ion Battery | **Pin Lithium-ion:** Loại pin sạc năng lượng cao được sử dụng phổ biến nhất trên các dòng xe điện hiện nay (Tesla, VinFast). |
| **Cell** | Single Battery Cell | **Tế bào pin đơn:** 1 viên/lõi pin đơn lẻ (áp định mức $3.7\text{V}$). |
| **Pack** | Battery Pack | **Bộ pin (Pack):** Khối pin tổng hợp gồm nhiều cell ghép nối tiếp và song song lại với nhau. |
| **4S Configuration** | 4 Series Cells | **Cấu hình 4S:** Khối pin ghép 4 cell nối tiếp nhau ($3.7\text{V} \times 4 = 14.8\text{V}$ nominal). |
| **Nominal Voltage** | Volt (V) | **Điện áp danh định:** Điện áp hoạt động chuẩn trung bình của bộ pin ($14.8\text{V}$). |
| **Capacity ($Q_{nom}$)** | Ampere-hour (Ah) / As | **Dung lượng pin:** Sức chứa điện tích của pin ($50\text{ Ah} = 180,000\text{ As}$). Pin $50\text{Ah}$ xả dòng $50\text{A}$ sẽ hết pin trong 1 giờ. |
| **SoC** | State of Charge (%) | **Trạng thái dung lượng pin (%):** Phần trăm pin còn lại (giống % pin trên điện thoại: $100\%$ đầy, $0\%$ cạn). |
| **SoH** | State of Health (%) | **Trạng thái sức khỏe pin (%):** Độ chai của pin theo thời gian ($100\%$ pin mới, $80\%$ pin đã chai). |
| **OCV** | Open Circuit Voltage (V) | **Điện áp hở mạch:** Điện áp giữa 2 cọc pin khi pin ở trạng thái đỗ nghỉ hoàn toàn (dòng xả $I = 0\text{A}$). |
| **ECM** | Equivalent Circuit Model | **Mạch tương đương:** Sơ đồ mạch điện giả lập pin bằng Điện trở + Tụ điện để tính toán sụt áp và tỏa nhiệt trên máy tính. |
| **1RC Model** | 1-Resistor 1-Capacitor Model | **Mạch tương đương 1RC:** Mô hình pin gồm 1 điện trở nội $R_0$ nối tiếp 1 cụm $R_1 \parallel C_1$ (Điện trở phân cực $R_1$ song song Tụ phân cực $C_1$). |
| **$R_0$** | Ohmic Internal Resistance ($\Omega$) | **Điện trở nội cọc pin:** Điện trở của vật liệu cực pin ($15\text{ m}\Omega$), gây sụt áp ngay lập tức khi bắt đầu xả dòng. |
| **$R_1, C_1$** | Polarization Resistance & Capacitance | **Điện trở & Tụ điện phân cực:** Mô phỏng sự sụt áp từ từ và quá trình hồi áp hóa học của pin ($\tau = R_1 \cdot C_1 = 10\text{s}$). |
| **Joule Heating ($Q_{joule}$)** | Watt (W) / Joule (J) | **Nhiệt Joule tỏa ra:** Nhiệt sinh ra do dòng điện chạy qua điện trở pin: $Q_{joule} = I^2 \cdot R_0$. |
| **Thermal Mass ($C_p$)** | Joule per Kelvin (J/K) | **Nhiệt dung của bộ pin:** Khả năng hấp thụ nhiệt của bộ pin ($4080\text{ J/K}$ cho bộ pin $4.8\text{ kg}$). |
| **Thermal Runaway** | Overheat Fire Hazard | **Sự cố quá nhiệt mất kiểm soát:** Hiện tượng nổ/cháy pin khi nhiệt độ vượt quá $60^\circ\text{C}$ làm nóng nổ dây chuyền các cell. |

---

## 3. THUẬT NGỮ ĐIỀU KHIỂN & ĐIỆN TỬ (CONTROL SYSTEMS & ELECTRONICS)

| Thuật Ngữ / Ký Hiệu | Tên Đầy Đủ | Giải Thích Nghĩa Kỹ Thuật Dễ Hiểu |
|---|---|---|
| **ADC** | Analog-to-Digital Converter | **Bộ chuyển đổi Tín hiệu Tương tự sang Số:** Mạch đọc điện áp/dòng điện/nhiệt độ từ cảm biến biến thành số liệu cho chip xử lý. |
| **LPF** | Low-Pass Filter | **Bộ lọc thông thấp:** Bộ lọc loại bỏ toàn bộ nhiễu tần số cao (nhiễu răng cưa), chỉ giữ lại tín hiệu tần số thấp mượt mà. |
| **Butterworth 2nd-Order** | Second-Order Butterworth Filter | **Bộ lọc Butterworth bậc 2:** Thuật toán lọc tín hiệu phẳng nhất không bị gợn biên độ, với tần số cắt $f_c = 30\text{ Hz}$. |
| **Cutoff Frequency ($f_c$)** | Hertz (Hz) | **Tần số cắt ($30\text{ Hz}$):** Ngưỡng tần số mà bộ lọc bắt đầu triệt tiêu nhiễu cao tần (tần số $>30\text{Hz}$ bị chặn lại). |
| **Coulomb Counting** | Current Integration Method | **Thuật toán đếm Coulomb:** Phương pháp tính % pin bằng cách tích phân liên tục dòng điện xả/nạp theo thời gian. |
| **OCV Calibration** | Rest Voltage Recalibration | **Hiệu chỉnh OCV khi đỗ nghỉ:** Đỗ xe nghỉ $>10$ phút để tra điện áp $V_{oc}$ sửa lại lỗi trôi tích phân % pin. |
| **Passive Balancing** | Passive Cell Balancing | **Cân bằng cell thụ động:** Bật công tắc xả bớt điện qua điện trở $10\,\Omega$ ($0.4\text{A}$) cho cell áp cao nhất để đưa 4 cell về bằng áp nhau. |
| **Bypass Resistor ($R_{bal}$)** | Ohm ($\Omega$) | **Điện trở xả bypass ($10\,\Omega$):** Điện trở dùng để tiêu tán bớt điện năng dư thừa của cell cao áp thành nhiệt lượng nhỏ. |
| **Thermal PID** | Proportional-Integral-Derivative | **Bộ điều khiển nhiệt PID:** Thuật toán điều chỉnh công suất bơm làm mát dung dịch ($0..100\%$) để giữ nhiệt pin ở $30^\circ\text{C}$. |
| **Stateflow FSM** | Finite State Machine | **Máy trạng thái hữu hạn Stateflow:** Thuật toán quản lý chuyển đổi giữa 5 trạng thái vận hành xe và ngắt rơ-le an toàn. |
| **HV Relay / Contactor** | High-Voltage Relay | **Rơ-le Cao Áp:** Công tắc điện lớn nối/ngắt bộ pin với động cơ xe. Khi sự cố xảy ra, rơ-le mở ra (`HV_Relay = 0`) để cách ly bộ pin ngay lập tức. |
| **NTC Thermistor** | Negative Temperature Coefficient | **Cảm biến nhiệt độ NTC:** Điện trở biến đổi theo nhiệt độ dùng để đo nhiệt độ pin. |
| **Hall Current Sensor** | Hall Effect Sensor | **Cảm biến dòng điện hiệu ứng Hall:** Cảm biến đo dòng nạp/xả của pin không cần chạm trực tiếp vào dây điện. |

---

## 4. BẢNG TRA CỨU MÔ HÌNH SIMULINK (.SLX)

| Tên File Mô Hình | Đường Dẫn Trong Repo | Giải Thích Chức Năng |
|---|---|---|
| **`bms_pack_plant.slx`** | `models/plant/` | Mô hình vật lý bộ pin 4S ECM 1RC & Động lực nhiệt truyền chất làm mát. |
| **`bms_signal_processing.slx`** | `models/signal/` | Phân hệ đọc ADC cộng nhiễu Gaussian và lọc Butterworth 2nd-order 30Hz LPF. |
| **`bms_controller.slx`** | `models/controller/` | Phân hệ điều khiển trung tâm (SoC + Cell Balancer + Thermal PID + Stateflow FSM). |
| **`BMS_System.slx`** | `models/full_system/` | Mô hình tích hợp vòng kín khép kín toàn hệ thống (Top-Level Closed-Loop Integration). |

---

## 5. BẢNG TRA CỨU TÊN BIẾN TÍN HIỆU (SIGNAL I/O VARIABLES)

| Tên Biến Code | Kiểu Dữ Liệu | Đơn Vị | Giải Thích Nghĩa Kỹ Thuật Dễ Hiểu |
|---|---|---|---|
| **`V_cells_meas`** | `float [4]` | Volt (V) | Mảng 4 điện áp đo đạc của 4 cell pin (sau khi đã lọc 30Hz LPF). |
| **`I_pack_meas`** | `float` | Ampere (A) | Dòng điện pack đo đạc ($I > 0$: xả pin, $I < 0$: nạp sạc pin). |
| **`T_pack_meas`** | `float` | $^\circ$C | Nhiệt độ pack pin đo đạc từ cảm biến NTC. |
| **`HV_Relay_State`** | `float / uint8` | Trạng thái | Trạng thái Rơ-le Cao Áp ($1.0$: ĐÓNG/Vận hành bình thường, $0.0$: MỞ/NGẮT sự cố). |
| **`Bal_switches`** | `float [4]` | Trạng thái | Mảng 4 công tắc cân bằng cell ($1.0$: BẬT xả bypass cell đó, $0.0$: TẮT). |
| **`Cooling_duty`** | `float` | Phần trăm (%) | Công suất bơm làm mát dung dịch từ $0.0\%$ (tắt) đến $100.0\%$ (tối đa). |
| **`SoC_est`** | `float` | Phần trăm (%) | Ước lượng dung lượng pin còn lại ($0.0\%$ đến $100.0\%$). |
| **`State_id`** | `float / uint8` | ID Trạng thái | Trạng thái FSM hiện tại ($1$: Standby, $2$: Charge, $3$: Discharge, $4$: Thermal, $5$: Fault). |

---

## 6. BẢNG TRA CỨU 5 TRẠNG THÁI FSM (STATE MACHINE)

| State ID | Tên Trạng Thái FSM | Điều Kiện Kích Hoạt | Hành Động Điều Khiển |
|---|---|---|---|
| **1** | `BMS_STATE_STANDBY` | Xe đỗ dừng nghỉ, không nạp xả ($I \approx 0\text{A}$) | Rơ-le đóng (`HV_Relay = 1`), theo dõi điện áp OCV. |
| **2** | `BMS_STATE_CHARGING` | Xe đang cắm sạc pin ($I < -0.5\text{A}$) | Rơ-le đóng (`HV_Relay = 1`), giám sát quá áp cell đầy. |
| **3** | `BMS_STATE_DISCHARGING` | Xe đang chạy xả pin ($I > 0.5\text{A}$) | Rơ-le đóng (`HV_Relay = 1`), bám Coulomb Counting SoC. |
| **4** | `BMS_STATE_THERMAL_MGMT` | Pin bị nóng ($T \ge 35^\circ\text{C}$) | Kích hoạt bơm làm mát dung dịch PID ($0..100\%$). |
| **5** | `BMS_STATE_FAULT_CUTOFF` | Xảy ra sự cố quá nhiệt ($>60^\circ\text{C}$), quá áp ($>4.25\text{V}$), thấp áp ($<2.80\text{V}$), quá dòng ($>150\text{A}$) | **NGẮT RƠ-LE CAO ÁP TỨC THÌ (`HV_Relay = 0`) TRONG $\le 1\text{ ms}$ CHỐNG CHÁY NỔ!** |

---

## 7. BẢNG TRA CỨU FILE SCRIPT MATLAB (`scripts/`)

| Tên File Script | Đường Dẫn Trong Repo | Chức Năng Thực Thi |
|---|---|---|
| **`init_bms_params.m`** | `scripts/utils/` | Khởi tạo toàn bộ tham số vật lý pin ($Q_{nom}, R_0, R_1, C_1, C_p, T_s$). |
| **`bms_cell_ecm.m`** | `scripts/utils/` | Hàm tính toán phương trình vi phân mạch 1RC ECM & truyền nhiệt vật lý pin. |
| **`bms_sensor_conditioning_fcn.m`** | `scripts/utils/` | Hàm cộng nhiễu Gaussian và lọc 2nd-order Butterworth 30Hz LPF. |
| **`bms_controller_fcn.m`** | `scripts/utils/` | Hàm thuật toán BMS Controller (SoC + Balancing + Thermal PID + Safety FSM). |
| **`bms_system_sim_fcn.m`** | `scripts/utils/` | Engine chạy mô phỏng vòng kín khép kín kết nối Plant $\leftrightarrow$ Signal $\leftrightarrow$ Controller. |
| **`run_all_mil_tests.m`** | `scripts/mil_tests/` | Master MIL Test Runner thực thi tự động toàn bộ 14 test cases ($100\%$ PASSED). |
| **`generate_c_code.m`** | `scripts/codegen/` | Runner kiểm tra cấu trúc mã C nguồn nhúng sinh ra trong `generated_code/`. |
