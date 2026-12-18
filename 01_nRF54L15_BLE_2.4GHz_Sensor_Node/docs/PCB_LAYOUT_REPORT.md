# Báo cáo Kỹ thuật Thiết kế PCB Layout: Node Cảm biến Môi trường BLE 2.4 GHz

**Dự án:** `exercise.PrjPcb` (`exercise.SchDoc` & `exercise.PcbDoc`)  
**Ngày xác thực & Đồng bộ cuối:** `2026-12-09` (Altium Designer 26.11.1)  
**Kích thước bo mạch:** `25.0 mm × 35.0 mm`, bo góc `R = 1.5 mm`, 4 lớp FR-4 (`1.6 mm`, stackup `JLC04161H-7628`)  
**Vi điều khiển & RF SoC:** Nordic Semiconductor `nRF54L15-QFAA` (QFN-48 + EPAD #49)  
**Cảm biến & Antenna:** Bosch `BME280` (LGA-8) & Johanson `2450AT18A100` (2.4 GHz Chip Antenna)  
**Công cụ thiết kế:** Altium Designer 26 (với tự động hóa DelphiScript `nRF54L15_PCB_AutoLayout.pas` & `nRF54L15_Node_Gen.pas`)

---

## 1. Kiến trúc Nguồn Siêu Tiết Kiệm Năng Lượng & Bảo Vệ

Hệ thống được cấp nguồn từ pin Li-Po 1 cell (`3.0 V – 4.2 V`) qua đầu nối `J1` (`JST-SH 2-Pin`, `SM02B-SRSS-TB(LF)(SN)`) và tối ưu cho thời gian hoạt động dài ở chế độ ngủ sâu (System ON Idle / Sleep) kết hợp xung phát BLE TX đỉnh `50–100 mA`.

### 1.1 Chuỗi Bảo vệ Ngõ vào & Điều áp LDO `TPS7A0230PDBVR` (`U2`)

1. **Chống tĩnh điện & quá áp (`D1` — `ESD5Z5.0T1G`, SOD-523):**
   - Mắc song song ngay sát chân `J1.1` (`VBAT_RAW`) và `GND`. Điện áp ngược danh định $V_{RWM} = 5.0\text{ V}$ phù hợp dải pin Li-Po tối đa `4.2 V`, với dòng rò ngược $I_R < 100\text{ nA}$, tránh làm hao pin trong thời gian chờ.
2. **Chống cắm ngược cực không sụt áp (`Q1` — `DMG2305UX-7`, SOT-23 P-MOSFET):**
   - Đầu nối JST-SH ngoài thị trường thường có hai kiểu đảo cực dây pin khác nhau, do đó bên cạnh việc in rõ ký hiệu `+` / `-` trên Top Silkscreen cạnh `J1`, mạch dùng P-MOSFET kênh P làm khóa chống ngược cực:
     - Cực `D` nối vào `VBAT_RAW` (`J1.1`), cực `G` kéo xuống `GND`, cực `S` xuất ra `VBAT_PROT`.
     - Khi cắm đúng cực, diode ký sinh dẫn mồi và kênh dẫn mở hoàn toàn với $V_{GS} \le -3.0\text{ V}$, nội trở $R_{DS(on)} \approx 52\text{ m}\Omega$ chỉ gây sụt áp **$< 3\text{ mV}$** tại dòng đỉnh BLE TX (vượt trội hoàn toàn so với diode Schottky sụt `0.3–0.4 V`). Khi cắm ngược cực, $V_{GS} > 0$ nên `Q1` khóa cứng hoàn toàn.
3. **Lọc nhiễu cao tần & LDO `U2` (`TPS7A0230PDBVR`, SOT-23-5, `+3.0 V`):**
   - `FB2` (`600 Ω @ 100 MHz`, 0402) nối từ `VBAT_PROT` sang `VBAT_IN`, lọc nhiễu chuyển mạch và nhiễu dẫn từ dây pin trước khi vào `U2`.
   - `U2` cung cấp rail **`VDD = +3.0 V`** ổn định cho toàn bộ `nRF54L15` (`U1`) và `BME280` (`U3`), có dòng tĩnh cực thấp **$I_Q = 25\text{ nA}$** (gần như không tiêu tốn năng lượng ở chế độ sleep), giúp loại bỏ hoàn toàn tổn hao nền của các LDO thông thường ($10\text{–}100\,\mu\text{A}$).
   - Chân `EN` (`U2.3`) nối trực tiếp lên `VBAT_IN` (Always-ON) để tránh tổn hao qua điện trở kéo. Điện áp sụt áp (Dropout $V_{DO}$) khoảng `50–110 mV` ở tải `50–100 mA`; khi pin xuống `3.0 V`, `VDD` duy trì `~2.89–2.95 V`, vẫn cao hơn nhiều ngưỡng tối thiểu của `nRF54L15` (`1.70 V`) và `BME280` (`1.71 V`).
   - Cụm tụ lọc đầu vào (`C15 = 10 µF` 0603 + `C16 = 1.0 µF` 0402) và đầu ra (`C17 = 10 µF` 0603 + `C18 = 1.0 µF` 0402) đảm bảo độ ổn định vòng hồi tiếp và đáp ứng dòng xung TX.

### 1.2 Kiến trúc DC/DC Buck Nội 8 MHz & Cách ly Nguồn RF (`DCC` → `L1` → `DECD` → `FB1` → `DEC_RF_A`)

- Trên bản thương mại `nRF54L15-QFAA` (QFN-48), toàn bộ 5 chân nguồn chính (`Pin 10, 22, 36, 47, 48`) hợp nhất thành một rail **`VDD = +3.0 V`**.
- Bộ chuyển đổi **DC/DC Buck nội tần số `8 MHz`** hạ áp xuống miền lõi `~0.9 V` để giảm khoảng 40–50% dòng tiêu thụ khi CPU và Radio hoạt động:
  - Ngõ ra chuyển mạch `DCC` (`U1.46`) nối qua cuộn cảm **`L1 = 4.7 µH`** (0603, `Murata LQM18PN4R7MFRL`) tới `DECD` (`U1.45`) và tụ lọc `C9 = 2.2 µF` (0402).
  - Nhằm ngăn nhiễu hài chuyển mạch `8 MHz` từ miền số `DECD` lọt vào bộ tổng hợp tần số và khuếch đại RF, nhánh **`DEC_RF_A`** (`U1.43 DECA` và `U1.33 DECRF`) được cấp qua hạt ferrite **`FB1 = 120 Ω @ 100 MHz`** (0402) và lọc ba tầng bằng `C6 = 2.2 µF` (bulk) kết hợp tụ cao tần `C7 = 10 nF` (đặt sát `U1.43`) và `C8 = 10 nF` (đặt sát `U1.33`).
- Cầu phân áp đo pin `R4 = 1.0 MΩ` / `R5 = 470 kΩ` (từ `VBAT_PROT` xuống `GND`, dòng tĩnh chỉ `~2.52 µA` @ `3.7 V`) cùng tụ tích điện `C14 = 100 nF` đưa vào `U1.7` (`P1.06/AIN2`, `SAADC GAIN = 1/4`).

---

## 2. Cấu trúc Lớp 4 Lớp & Bảng tính Đường truyền 50 Ω CPWG (R2)

### 2.1 Phân bổ 4 Lớp Đồng (`1.6 mm` Tổng độ dày)

| Lớp (Altium Layer) | Tên chức năng | Độ dày đồng ($T$) | Vai trò trong Layout |
| :--- | :--- | :---: | :--- |
| **L1 (`Top Layer`)** | Signal & 2.4 GHz RF | `0.035 mm` (`1.378 mil`, 1 oz) | Toàn bộ 50 linh kiện SMD, đường truyền CPWG 50 Ω (`ANT_50R`, `ANT_FEED`), mặt phẳng GND cộng phẳng (coplanar GND pour). |
| **L2 (`L2_GND` / `MidLayer1`)** | Solid GND Plane | `0.0152 mm` (`0.60 mil`, 0.5 oz) | Mặt phẳng tham chiếu mass liền mạch ngay dưới L1 cho đường truyền CPWG 50 Ω, HFXO, LFXO và các đường hồi dòng cao tần. |
| **L3 (`L3_VDD` / `MidLayer2`)** | VDD Power Plane | `0.0152 mm` (`0.60 mil`, 0.5 oz) | Mặt phẳng cấp nguồn `+3.0 V VDD` diện tích rộng, trở kháng thấp cho `U1`, `U3` và pull-up I2C. |
| **L4 (`Bottom Layer`)** | Low-speed Signal & GND | `0.035 mm` (`1.378 mil`, 1 oz) | Một số đoạn nối chéo tốc độ thấp (`I2C`, `VDD`, `DEC_RF_A`) và phủ đồng `GND` liên kết nhiệt/EMI qua mảng via stitching. |

> **Ghi chú triển khai CAD (L2/L3 Signal + Polygon Pour):** Thay vì dùng kiểu *Internal Plane* (âm bản) truyền thống, L2 và L3 được cấu hình là lớp *Signal* (`eMidLayer1`, `eMidLayer2`) phủ *Solid Polygon Pour* (`GND` trên L2, `VDD` trên L3). Cách làm này cho phép vùng `Polygon Pour Cutout` 4 lớp tại khu vực Antenna `E1` và vùng cách nhiệt `BME280` (`U3`) thực thi đồng nhất và kiểm tra DRC chính xác trên cả 4 lớp.

### 2.2 So sánh Stackup `JLC04161H-3313` vs `JLC04161H-7628` & Tính toán CPWG 50 Ω

Đường truyền RF trên L1 sử dụng mô hình **Conductor-Backed Coplanar Waveguide (CBCPW / CPWG)** có độ dày đồng hữu hạn $T = 0.035\text{ mm}$ (mô hình giải tích Wadell / Gupta), tham chiếu xuống mặt phẳng mass L2 cách một khoảng điện môi $H$, kèm khe hở đồng GND hai bên bề rộng $G$:

| Thông số kỹ thuật | Phương án A: `JLC04161H-3313` | Phương án B: `JLC04161H-7628` (**ĐƯỢC CHỌN**) |
| :--- | :---: | :---: |
| **Vật liệu Prepreg L1–L2 / L3–L4** | 1-ply 3313 FR-4 | 1-ply 7628 FR-4 |
| **Chiều cao điện môi $H$ (L1 → L2)** | `0.0994 mm` (`3.913 mil`) | **`0.2104 mm`** (`8.283 mil`) |
| **Độ dày lõi Core (L2 → L3)** | `1.265 mm` (`49.80 mil`) | `1.065 mm` (`41.93 mil`) |
| **Tổng độ dày bo mạch** | `1.569 mm` (~1.6 mm) | `1.586 mm` (~1.6 mm) |
| **Hằng số điện môi $\varepsilon_r$ (@ 2.4 GHz)** | `4.05` (Prepreg 3313) / `4.60` (Core) | **`4.40`** (Prepreg 7628) / **`4.60`** (Core) |
| **Độ dày đồng lớp ngoài $T$ (L1, L4)** | `0.035 mm` (`1.378 mil`, 1 oz) | **`0.035 mm`** (`1.378 mil`, 1 oz) |
| **Bề rộng đường mạch $W$ (mục tiêu 50 Ω)** | `0.140 mm` (`5.51 mil`) | **`0.320 mm`** (`12.60 mil`) *(phương án phụ: `0.300 mm`)* |
| **Khe hở đồng GND hai bên $G$** | `0.300 mm` (`11.81 mil`) | **`0.400 mm`** (`15.75 mil`) *(phương án phụ: `0.300 mm`)* |
| **Hằng số điện môi hiệu dụng $\varepsilon_{\text{eff}}$** | `3.153` | **`3.283`** |
| **Trở kháng đặc tính $Z_0$ tính được** | `50.29 Ω` (sai lệch `+0.58%`) | **`50.10 Ω`** (**sai lệch `+0.20%`**) |
| **Độ nhạy khi $\varepsilon_r$ dao động tới `4.50`** | `47.94 Ω` (`-4.13%`) | `49.60 Ω` (`-0.80%`) |
| **Bề rộng Pad RF 0402 (`nRF54L15_Node.PcbLib`)** | `0.560 × 0.620 mm` | `0.560 × 0.620 mm` |
| **Tỷ lệ khớp Pad/Trace ($W_{\text{pad}} / W$)** | **`4.0× – 4.4×`** (bước nhảy điện dung lớn) | **`1.75× – 1.94×`** (chuyển tiếp mượt, ít phản xạ) |
| **Dung sai ăn mòn & Suy hao đồng** | Đường mảnh `5.51 mil`; sai số khắc ±0.5 mil làm lệch $Z_0$ tới ±4 Ω | Đường rộng `12.60 mil`; suy hao dẫn điện thấp, ổn định sản xuất |

**Kết luận lựa chọn:** Chọn **`JLC04161H-7628`** với thông số CPWG **`W = 0.320 mm` (`12.60 mil`)**, **`G = 0.400 mm` (`15.75 mil`)**, đạt giá trị lý thuyết **$Z_0 = 50.10\,\Omega$ (sai lệch `+0.20%` so với $50.0\,\Omega$)** và $\varepsilon_{\text{eff}} = 3.283$. Trên đồng phủ thực tế sau khi sửa `Clearance_RF_CPWG` (`InNet('GND') And (InPolygon Or IsPoly)`), khe hở đo thực giữa `POUR_L1_GND` và `ANT_50R`/`ANT_FEED` đạt **`0.4001–0.4236 mm`** (`15.75–16.68 mil`), tương ứng trở kháng thực tế **$Z_0 \approx 51.60\,\Omega$** (khắc phục hoàn toàn tình trạng rơi về `0.134 mm` / `42.44 Ω` trước sửa chữa).
- *Lưu ý chuyển tiếp chân QFN:* Chân `U1.31` (`ANT`) có bề rộng pad là `0.200 mm` (`7.87 mil`) với khoảng hở giữa `Pin 31` và `Pin 32 (VSS_PA)` là `0.200 mm`. Do đó đoạn nối cổ `RF_ANT_RAW` từ `U1.31` tới `L2.1` (dài `< 1.1 mm`, tức `< \lambda_g/60`) đi với bề rộng `0.20–0.25 mm`, sau đó toàn bộ đường `ANT_50R` và `ANT_FEED` ra Antenna giữ chuẩn **`W = 0.320 mm, G = 0.400 mm`**.

---

## 3. Nguyên tắc Layout Floorplan, RF, Thạch anh & Cách nhiệt `BME280` (R3)

### 3.1 Quy hoạch Tọa độ Bo mạch `25.0 × 35.0 mm` (`R = 1.5 mm`)

- **Gốc tọa độ tương đối `(0.00, 0.00) mm`:** Đặt tại góc dưới bên trái của bo `25.0 × 35.0 mm` (`Board.XOrigin = 25.40 mm, Board.YOrigin = 25.40 mm` trong không gian tuyệt đối của Altium), 4 góc bo tròn bán kính `R = 1.50 mm`.
- **Phân vùng chức năng theo trục Y và X:**
  - **Vùng Antenna (`Y = 27.00 .. 35.00 mm`, `X = 12.50 .. 25.00 mm`):** Dành riêng cho Chip Antenna `E1` (`2450AT18A100`) và vùng cấm đồng 4 lớp.
  - **Vùng RF & HFXO (`Y = 20.50 .. 26.90 mm`, trung tâm):** Mạch lọc hài Nordic (`L2–C10–L3–C11–L4–C12`), mạng Pi-matching (`C_PI1–L_PI1–C_PI2`) đặt trên L2 GND đặc dưới biên `Y = 27.00 mm`, cùng thạch anh `Y1` (32 MHz) bên trái và nút `SW1` bên phải.
  - **Vùng Trung tâm MCU (`X = 7.35 .. 17.10 mm, Y = 11.65 .. 20.95 mm`):** `U1` (`nRF54L15-QFAA`), các tụ decoupling sát chân, `D2`/`R6` và `TP1`.
  - **Vùng Nguồn & LDO (`X = 0.60 .. 9.65 mm, Y = 0.70 .. 18.15 mm`):** Đầu nối pin `J1`, mạch bảo vệ `D1`, `Q1`, `FB2`, LDO `U2`, và cuộn cảm Buck `L1` / `FB1` (góc trái).
  - **Vùng LFXO & Đo pin (`X = 7.20 .. 15.50 mm, Y = 6.50 .. 12.00 mm`):** Thạch anh `Y2` (32.768 kHz) + `C_XL1/C_XL2`, cầu phân áp `R4/R5/C14` và pull-up I2C `R2/R3`.
  - **Vùng Nạp SWD (`X = 19.00 .. 24.50 mm, Y = 12.00 .. 19.50 mm`):** Footprint `J2` (`TC2030-CTX`) sát cạnh phải.
  - **Vùng Cảm biến Cách nhiệt (`X = 16.50 .. 25.00 mm, Y = 0.00 .. 6.50 mm`):** `U3` (`BME280`) + `C19`, `C20` tại góc dưới-phải, cách ly nhiệt hoàn toàn khỏi `U2` và `L1`.

### 3.2 Bảng Tọa độ Linh kiện Chính trên `exercise.PcbDoc` (Top Layer)

| Designator | Giá trị / MPN | Footprint | X (mm) | Y (mm) | Góc xoay (°) | Khối chức năng |
| :--- | :--- | :--- | :---: | :---: | :---: | :--- |
| **`U1`** | `nRF54L15-QFAA` | `QFN-48-1EP_6x6mm_P0.4mm` | `12.20` | `16.50` | `90` | MCU trung tâm (Pin 31 `ANT` hướng thẳng `+Y`) |
| **`U2`** | `TPS7A0230PDBVR` | `SOT-23-5` | `2.30` | `10.60` | `0` | LDO `+3.0 V` (góc dưới-trái, xa `U3` `20.34 mm`) |
| **`U3`** | `BME280` | `Bosch_LGA-8_2.5x2.5mm` | `21.40` | `3.60` | `0` | Cảm biến môi trường (góc dưới-phải, cách nhiệt) |
| **`E1`** | `2450AT18A100` | `ANT_Johanson_2450AT18A100_1206` | `18.35` | `31.20` | `0` | Chip Antenna 2.4 GHz (`FEED` Pin 1 tại `16.85, 31.20`) |
| **`Y1`** | `32MHz 8pF` | `Crystal_SMD_2016-4Pin_2.0x1.6mm` | `9.50` | `23.80` | `180` | HFXO 32 MHz sát `XC1/XC2` (`U1.34/35`) |
| **`Y2`** | `32.768kHz 9pF` | `Crystal_SMD_2012-2Pin_2.0x1.2mm` | `9.50` | `11.00` | `0` | LFXO 32.768 kHz sát `XL1/XL2` (`U1.1/2`) |
| **`J1`** | `JST-SH 2-Pin` | `JST_SH_SM02B-SRSS-TB` | `3.20` *(CPL `3.35`)* | `3.35` | `270` | Cổng pin Li-Po (mặt cắm hướng ra biên `X = 0`) |
| **`J2`** | `TC2030-CTX` | `Tag-Connect_TC2030-IDC-FP` | `21.40` | `15.80` | `90` | Cổng nạp SWD 6-pin (DNP, 3 lỗ định vị NPTH) |
| **`Q1`** | `DMG2305UX-7` | `SOT-23` | `8.00` | `4.40` | `0` | P-MOSFET chống ngược cực |
| **`D1`** | `ESD5Z5.0T1G` | `D_SOD-523` | `7.60` | `1.80` | `0` | TVS bảo vệ ESD/quá áp ngõ vào pin |
| **`D2`** | `LED_GREEN` | `LED_0603_1608Metric` | `17.10` | `11.65` | `90` | LED báo trạng thái (qua `R6` `2.2 kΩ`) |
| **`SW1`** | `RESET_SW` | `SW_SPST_Omron_B3U-1000P` | `21.50` | `23.00` | `90` | Nút nhấn Reset phần cứng |
| **`TP1`** | `UART_TX` | `TestPoint_Pad_D1.0mm` | `17.90` | `20.50` | `0` | Điểm đo `UART_TX` (`P0.00`, DNP) |
| **`L1`** | `4.7uH` | `L_0603_1608Metric` | `3.70` | `17.10` | `90` | Cuộn cảm DC/DC Buck 8 MHz (`DCC` → `DECD`) |
| **`L2`** | `2.7nH` | `L_0402_1005Metric` | `12.60` | `21.35` | `90` | Mạch lọc hài RF — Cuộn cảm nối tiếp 1 |
| **`L3`** | `3.6nH` | `L_0402_1005Metric` | `12.60` | `23.60` | `90` | Mạch lọc hài RF — Cuộn cảm nối tiếp 2 |
| **`L4`** | `3.6nH` | `L_0402_1005Metric` | `12.60` | `25.85` | `90` | Mạch lọc hài RF — Cuộn cảm nối tiếp 3 |
| **`C10 / C11 / C12`** | `1.5pF / 2.0pF / 0.3pF` | `C_0402_1005Metric` | `14.55 / 14.55 / 10.75` | `22.35 / 24.15 / 26.25` | `0 / 0 / 180` | Ba tụ nhánh song song lọc hài RF |
| **`L_PI1`** | `0R` (jumper) | `R_0402_1005Metric` | `16.35` | `26.25` | `0` | Phần tử nối tiếp Pi-matching (phóng thẳng lên `E1.1`) |
| **`C_PI1 / C_PI2`** | `DNP` | `C_0402_1005Metric` | `14.50 / 18.20` | `25.95 / 25.95` | `270` | Hai tụ shunt dự phòng tinh chỉnh VNA (DNP) |
| **`FB1 / FB2`** | `120R / 600R` | `L_0402_1005Metric` | `5.50 / 7.60` | `17.60 / 7.00` | `90 / 0` | Hạt ferrite lọc nhiễu `DECD→DEC_RF_A` và `VBAT` |
| **`C2..C5, C7..C9`** | Tụ bypass `U1` | `C_0402_1005Metric` | Sát 4 cạnh `U1` | Sát 4 cạnh `U1` | — | Toàn bộ cách chân IC `< 1.50 mm` (tâm-tới-tâm) |
| **`C19 / C20`** | `100nF` | `C_0402_1005Metric` | `18.68 / 18.68` | `2.95 / 4.45` | `180` | Tụ bypass `U3.6 (VDDIO)` và `U3.8 (VDD)` |

### 3.3 Các Nguyên tắc Layout RF, Thạch anh & Cách nhiệt đã Áp dụng

1. **Vùng Antenna `2450AT18A100` (`Y = 27.00 .. 35.00 mm`) & Cách thức Keep-out 4 Lớp:**
   - Toàn bộ hình chữ nhật `X = 12.50..25.00 mm, Y = 27.00..35.00 mm` được tạo **`Polygon Pour Cutout` (`Kind = 1`) trên cả 4 lớp đồng (`L1, L2, L3, L4`)**, kết hợp vùng cấm đi dây/via (`IsKeepout := True`) **chỉ trên 3 lớp `L2, L3, L4`**.
   - **Tại sao không đặt vùng `eKeepOutLayer` phủ trùm lên vùng Antenna?** Trong Altium Designer, một region trên `eKeepOutLayer` hoặc `Top Layer` sẽ tác động lên cả pad linh kiện `E1.1`, `E1.2` và đường dẫn `ANT_FEED` đi vào `E1`, gây ra lỗi DRC *Clearance Constraint* giả. Tách `Polygon Pour Cutout` trên L1–L4 và `IsKeepout` trên L2–L4 vừa triệt tiêu 100% đồng thừa dưới chip antenna theo đúng datasheet Johanson, vừa cho phép đường CPWG `ANT_FEED` đi thẳng vào `E1.1` hợp lệ.
   - Chân `E1.2` (`NC`) được giữ **thả nổi hoàn toàn** (không nối `GND`) theo đúng khuyến cáo nhà sản xuất.
2. **Định hướng `U1` (`rot = 90°`) & Đường RF ngắn thẳng:**
   - Xoay `U1` một góc `90°` đưa chân 31 (`ANT`) lên tọa độ `(12.00, 19.45)` hướng thẳng trục `+Y` vào chuỗi lọc hài `L2 → L3 → L4` (`X = 12.60 mm`), rẽ phải qua `L_PI1` (`16.35, 26.25`) và phóng thẳng theo đường CPWG 50 Ω (`X = 16.83 → 16.85 mm`, độ lệch ngang chỉ `0.02 mm`) xuyên qua biên `Y = 27.00 mm` tới `E1.1` (`16.85, 31.20`).
   - Toàn bộ tụ/cuộn cảm của bộ lọc hài và Pi-matching nằm trọn dưới biên `Y = 27.00 mm` trên nền mặt phẳng mass L2 liền mạch, không bẻ góc 90° trên đường RF.
3. **Tụ Decoupling `< 1.50 mm` & Hai Khối Thạch anh (`Y1`, `Y2`):**
   - Tất cả 12 tụ decoupling sát chân IC (`C2` `1.43 mm`, `C3` `1.47 mm`, `C4` `1.49 mm`, `C5` `1.49 mm`, `C7` `1.46 mm`, `C8` `1.42 mm`, `C9` `1.44 mm`, `C14` `1.43 mm`, `C16` `1.48 mm`, `C18` `1.48 mm`, `C19` `1.48 mm`, `C20` `1.45 mm`) đều đặt cách pad IC mục tiêu **`< 1.50 mm` tâm-đến-tâm** (`< 0.90 mm` mép-đến-mép), tối thiểu hóa độ tự cảm vòng nối (loop inductance).
   - **`Y1` (32 MHz HFXO, `(9.50, 23.80), rot = 180°`):** Nối thẳng xuống `U1.34/35` (`XC1/XC2`) qua hành lang đồng thoáng rộng `1.49 mm` giữa `C4` và `C8`, được bao bọc bởi vòng mass bảo vệ (**GND Guard Ring**) và dãy via stitching nối thẳng xuống L2 GND.
   - **`Y2` (32.768 kHz LFXO, `(9.50, 11.00), rot = 0°`):** Cùng cặp tụ tải ngoài `C_XL1`, `C_XL2` (`15 pF` C0G) đặt ngay sát `U1.1/2` (`XL1/XL2`), đi dây ngắn đối xứng và có vòng **GND Guard Ring** tránh nhiễu xuyên âm từ nguồn hay đường quét I2C.
4. **Cách ly Nhiệt Tuyệt đối cho Cảm biến `BME280` (`U3`):**
   - `U3` đặt tại góc đối diện hoàn toàn **(21.40, 3.60)**, cách LDO `U2` **`20.34 mm`**, cách cuộn cảm Buck `L1` **`22.26 mm`**, và cách `U1` **`15.84 mm`**.
   - Áp dụng **2 lớp bảo vệ nhiệt song song** trên vùng `X = 16.50..25.00 mm, Y = 0.00..6.50 mm`:
     1. **`Polygon Pour Cutout` 4 lớp (`L1, L2, L3, L4`)** loại bỏ toàn bộ đồng phẳng `GND` và `VDD` dẫn nhiệt cao từ phần thân bo chính vào đảo cảm biến.
     2. **Khe khoét cơ khí chữ L rộng `0.80 mm` (`Board Cutout`) + viền `Mechanical 1`:** nhánh ngang `X = 16.50..22.80 mm, Y = 5.70..6.50 mm` và nhánh đứng `X = 16.50..17.30 mm, Y = 2.60..6.50 mm` (vẽ đầy đủ bằng `6` track `0.15 mm` trên `Mechanical 1` để file `.GM1` hiển thị khớp `.GM` Profile). Khe khoét dừng cách biên phải `2.20 mm` (tránh tạo mấu FR-4 yếu dễ gãy khi tách vỉ V-cut/router) và chừa cổ nối dưới-trái `2.60 mm` (`Y = 0.00..2.60 mm`) chỉ dẫn 4 đường mạch mảnh (`I2C_SCL`, `I2C_SDA`, `VDD`, `GND`) tới `U3`, giảm tối đa sai số tự phát nhiệt lên kết quả đo nhiệt độ và độ ẩm môi trường. Designator `C20` được đặt gọn bên trong đảo nhiệt `U3` cạnh thân tụ (`check_silkscreen` `needs_attention_count = 0`).

---

## 4. Tự động hóa DelphiScript, Thermal Via & Via Stitching (R4)

### 4.1 Cấu trúc Altium DelphiScript (`exercise\scripts\nRF54L15_PCB_AutoLayout.pas`)

Script được tổ chức thành một entrypoint duy nhất `RunAll_PCB_Setup` bọc trong khối `PCBServer.PreProcess / PostProcess` và gọi tuần tự 5 thủ tục tham số hóa:
1. `SetupStackup_JLC04161H_7628(Board)`: Cấu hình 4 lớp `Top Layer`, `L2_GND`, `L3_VDD`, `Bottom Layer` với chiều cao điện môi và $\varepsilon_r$ chuẩn `JLC04161H-7628`.
2. `DrawBoardOutline_25x35_R15(Board)`: Đặt gốc tọa độ `(25.4, 25.4) mm`, dựng `Board.BoardOutline` 8 phân đoạn (4 cạnh thẳng + 4 cung tròn `R = 1.5 mm`) theo đúng chiều ngược kim đồng hồ (CCW) kèm viền ngoài & đường bao khe cắt chữ L `U3` (`6` track `0.15 mm`) trên `Mechanical 1`.
3. `CreateAntennaKeepout_4Layers(Board)`: Tạo `Polygon Pour Cutout` 4 lớp + keepout L2–L4 cho Antenna `E1` và vùng cắt đồng 4 lớp + khe khoét chữ L `0.80 mm` (`MultiLayer` `BoardCutout`) cho `U3`; bật lớp `Mechanical 15` (`Courtyard`).
4. `PlaceAllComponents_50(Board)`: Định vị chính xác toàn bộ 50 linh kiện bằng `Comp.MoveToXY` (đã xác minh toán học `0` va chạm qua toàn bộ `1,225` cặp bounding box).
5. `SetupDesignRules_4L_RF(Board)`: Tạo Net Class `RF_50R` và `PWR`, xóa các rule xung đột và nạp rule theo **thứ tự ưu tiên đảo ngược** (vì `Board.AddPCBObject` trong AD26 luôn gán rule vừa thêm thành Priority 1).

### 4.2 Cấu hình Thermal Via (EPAD #49) & Via Stitching

| Hạng mục Via | Kích thước Lỗ / Pad | Bố trí & Bước lặp (Pitch) | Kết nối & Mục đích kỹ thuật |
| :--- | :---: | :--- | :--- |
| **Thermal Via dưới `U1` EPAD #49** | `0.20 mm` / `0.45 mm` (`7.87 / 17.72 mil`) | Lưới **`5 × 5` (25 via)** đều trong vùng EPAD `4.60 × 4.60 mm` (pitch `0.85 mm`) | `Direct Connect` nối L1 EPAD xuống L2 `GND` và L4 `GND`. **Đã áp dụng Bottom-only Solder Mask Tenting** (`Top` giữ mở -> `.GTS = 293`, `.GBS = 3` NPTH only) kết hợp **EPAD Paste chia cửa sổ `4×4` (`16` `Top Paste` `Fill` `0.45×0.45 mm`)** tránh hút thiếc qua lỗ via mà không cần VIPPO đắt tiền. |
| **CPWG 50 Ω Via Stitching** | `0.20 mm` / `0.45 mm` | Hai hàng dọc hai bên đường RF (`L2–L4 → L_PI1 → Y=27 mm`), cách mép khe `0.40 mm` thêm `0.35 mm`, bước **`1.50 – 2.00 mm`** | Tại `2.45 GHz` ($\varepsilon_{\text{eff}} = 3.283$), $\lambda_g \approx 67.6\text{ mm} \Rightarrow \lambda_g/20 \approx 3.38\text{ mm}$. Bước via $\le 2.00\text{ mm} < \lambda_g/20$ triệt tiêu cộng hưởng giữa L1 GND và L2 GND. |
| **Perimeter & Guard Ring Via** | `0.20 mm` / `0.45 mm` | Viền bo cách mép `0.60–0.80 mm`, bước **`2.50 mm`** (bỏ qua vùng Antenna & `U3`); bao quanh `Y1` và `Y2` | Tạo lồng chắn EMI quanh chu vi bo mạch và cô lập hoàn toàn cặp dao động `32 MHz` / `32.768 kHz`. |

### 4.3 Bộ Design Rules trên `exercise.PcbDoc`

- **Net Classes:** `RF_50R` (`RF_ANT_RAW, RF_N1, RF_N2, ANT_50R, ANT_FEED`) và `PWR` (`VBAT_RAW, VBAT_PROT, VBAT_IN, VDD, DCC, DECD, DEC_RF_A`).
- **Clearance:** `Clearance_RF_CPWG` (Priority 1: `InNetClass('RF_50R') And IsTrack` vs `InNet('GND') And (InPolygon Or IsPoly)` = **`15.75 mil` / `0.400 mm`**, khắc phục việc `IsPoly` đơn thuần không khớp các vùng con bên trong polygon pour đã đổ trên Altium); `Clearance_Default` (Priority 2: `All` vs `All` = `5.0 mil` / `0.127 mm`).
- **Width:** `Width_RF_50R` (`ANT_50R, ANT_FEED` = `11.8 / 12.6 / 13.4 mil`, tức `0.320 mm` ưu tiên); `Width_RF_Filter` (`RF_50R` = `7.5 / 12.6 / 13.4 mil`); `Width_PWR` (`PWR` = `8.0 / 16.0 / 40.0 mil`); `Width_Default` (`5.0 / 8.0 / 50.0 mil`).
- **Via, Hole, Mask & Silk:** `RoutingVias` (`7.87 / 17.72 mil` = `0.20 / 0.45 mm`), `HoleSize` (`7.80 .. 150 mil`), `HoleToHole` (`6.0 mil`), `MinimumSolderMaskSliver` (`2.5 mil`), `SolderMaskExpansion` (`0.0 mil`, kết hợp **Bottom-only tenting** trên tất cả `126` via), `PasteMaskExpansion_NoPaste_J2_TP1` (`-50 mil` cho `InComponent('J2') Or InComponent('TP1')` triệt tiêu kem hàn trên pad test/debug; Pad 49 của `U1` đặt `PasteMaskExpansion = -5000 mil` thay thế bằng `16` đảo `Top Paste` `Fill` `0.45×0.45 mm`; `C_PI1/C_PI2` giữ paste phục vụ cân chỉnh VNA), `SilkToSolderMask` (**`4.0 mil`**), `SilkToSilk` (**`4.0 mil`**), `ComponentClearance` (`6.0 mil` ngang & dọc), `BoardOutlineClearance` (**`IsAdvanced = True`**, **`Gap = 8.0 mil`**, `SetClearance(0..14, 0..14, MilsToCoord(8.0))`; Altium 26 lược bỏ chuỗi `OBJECTCLEARANCES` trong `Rules6/Data` khi mọi ô ma trận bằng `GENERICCLEARANCE` `8mil` và in `(Gap=0mil)` trên dòng tóm tắt `.drc`, nhưng Batch DRC vẫn thực thi đúng ngưỡng `8.0 mil` — đã kiểm chứng thực nghiệm bằng track thử `2 mil`), `PolygonConnect_ThermalVias` (`Direct Connect` cho `GND` via) & `PolygonConnect_Default` (`Relief Connect`).

---

## 5. Phương án Khắc phục đã Chốt (`Phương án chốt`) & Kết quả Nghiệm thu (`2026-12-09`)

### 5.1 Tóm tắt Các Sửa chữa & Đồng bộ đã Thực thi (M1–M4)

1. **Đồng bộ Mô hình 3D `Mechanical 13`, Courtyard `Mechanical 15` & Thư viện `PcbLib`:**
   - Bảo toàn toàn bộ **`148`** đối tượng `ComponentBody` trên `Mechanical 13` của `exercise.PcbDoc` (`46` linh kiện lắp hàn, `0` va chạm 3D) và đồng bộ ngược **`52` 3D bodies** trên **`16` footprint có lắp hàn** vào `libs/nRF54L15_Node.PcbLib` (để `J2` & `TP1` = `0` body) giúp cập nhật từ thư viện không làm mất mô hình 3D.
   - Bật lớp **`Mechanical 15` (`Courtyard`)** và chuyển toàn bộ đường bao courtyard từ `'No Layer'` sang `Mechanical 15` (**`196` track trên `PcbDoc`**, **`68` track trong `PcbLib`**, **`0` primitive `'No Layer'`**); chuyển `3` lỗ định vị NPTH (`Ø0.991 mm`) của `J2` sang `Multi Layer`.
2. **Chống Hút thiếc EPAD #49 (`U1`) & Che Mặt nạ Hàn Mặt đáy Toàn bộ `126` Via:**
   - Tắt auto-paste của Pad 49 (`PasteMaskExpansion = -5000 mil`) và bố trí lưới cửa sổ **`4 × 4` = `16` `Top Paste` `Fill` (`0.45 × 0.45 mm`)** nằm xen kẽ tránh `5 × 5` thermal via (`0.20/0.45 mm`), loại bỏ nguy cơ hút thiếc/rỗ hàn mà không cần quy trình VIPPO trả phí.
   - Áp dụng **Bottom-only Solder Mask Tenting** cho toàn bộ **`126` via** (mặt trên giữ mở phục vụ đo kiểm/thoát khí: `.GTS = 293` flashes; mặt đáy che kín toàn bộ via, `.GBS = 3` flashes chỉ gồm `3` lỗ NPTH của `J2`).
3. **Làm sạch Hình học Đi dây (`check_routing`), Silkscreen (`check_silkscreen`) & Khung `Mechanical 1`:**
   - Loại bỏ toàn bộ đoạn lệch góc và góc vuông 90°/nhọn (bao gồm vát góc 45° tại `XL1`, `GND` và `SWDIO`): `check_routing()` đạt **`clean: true`** trên **`314` đoạn dây** (`208` đoạn vuông góc orthogonal, `106` đoạn 45°, `129` góc 45°, **`0` off-angle**, **`0` sharp/acute corners**), bảo toàn nguyên vẹn tính đối xứng `XC1`/`XC2` và đường `50 Ω CPWG`.
   - Sửa `Clearance_RF_CPWG` `SCOPE2EXPRESSION` từ `InNet('GND') And IsPoly` sang **`InNet('GND') And (InPolygon Or IsPoly)`** (`Priority = 1`, `Gap = 15.75 mil`) và repour toàn bộ polygon: kiểm tra thực tế trên `POUR_L1_GND` cho thấy khe hở đồng-tới-track CPWG trên `ANT_50R`/`ANT_FEED` đạt **`0.4001–0.4236 mm`** (`15.75–16.68 mil`), cho **$Z_0 \approx 51.60\ \Omega$** (thay cho mức rơi `0.134 mm` / `42.44 Ω` trước khi sửa).
   - Sắp xếp lại silkscreen (`Top Overlay`): đưa designator `C20` vào gọn bên trong đảo nhiệt `U3`, chỉnh các cụm dày đặc (`C10/C11`, `C_XL2`, `C9/C7`, `J1/C15/C16`, `C13/C3`, `L_PI1/C_PI1`, `C4/C8`, `U2`) đạt **`needs_attention_count = 0`** (`0` đối tượng ẩn/chồng lấn).
   - Bổ sung **`6` đoạn track `0.15 mm`** của khe khoét chữ L `0.80 mm` quanh `U3` lên lớp `Mechanical 1` (khớp `.GM` Profile, không trùng nét trong `.GM1`), đồng thời chuẩn hóa tên net `NetD2_2` → **`LED_D2_A`**, điền đầy đủ **A2 Title Block** (`NRF54L15-ENV-NODE-01`, Rev `1.0`, `2026-12-09`), và cấu hình Assembly Variant **`PCBA`**.
4. **Siết chặt DRC & Kiểm chứng Thực nghiệm `BoardOutlineClearance`:**
   - Cấu hình `BoardOutlineClearance` với `IsAdvanced = True`, `Gap = 8.0 mil`, `GenericClearance = 8.0 mil`, `SetClearance(0..14, 0..14, MilsToCoord(8.0))`, và kiểm chứng thực nghiệm bằng track thử đặt cách mép bo `2 mil` → Altium kích hoạt đúng vi phạm `Board Outline Clearance < 8mil`. *(Ghi chú định dạng file của Altium Designer 26: trong `Rules6/Data`, Altium lược bỏ giá trị sau `OBJECTCLEARANCES=` khi tất cả ô ma trận đều bằng `GENERICCLEARANCE` `8mil`, và dòng tóm tắt `.drc` in `Board Clearance Constraint (Gap=0mil)` — nhưng bộ kiểm tra Batch DRC thực tế vẫn thực thi đúng ngưỡng `8.0 mil`).*
   - Siết `SilkToSolderMaskClearance = 4.0 mil` và `SilkToSilkClearance = 4.0 mil` (giữ `MinimumSolderMaskSliver = 2.5 mil`, `ComponentClearance = 6.0 mil`), repour cả 4 lớp đồng và chạy Batch DRC đạt `0 Warnings, 0 Violations`.

### 5.2 Bảng Kết quả Nghiệm thu Tổng hợp (`2026-12-09`)

| Hạng mục Kiểm tra | Tiêu chuẩn Nghiệm thu | Kết quả Thực tế trên `exercise` | Trạng thái |
| :--- | :--- | :--- | :---: |
| **ERC & Schematic (`exercise.SchDoc`)** | `0` Fatal/Errors/Warnings; `check_schematic` = `0` | **`0` Fatal, `0` Errors, `0` Warnings** (`27` `No ERC`, `50` linh kiện, `27` nets, net **`LED_D2_A`**, Title Block A2 đầy đủ); `check_schematic` = `0` | **ĐẠT** |
| **Đồng bộ Thư viện & 3D `Mechanical 13`** | Bảo toàn `148` 3D bodies; đồng bộ `PcbLib`; `0` `'No Layer'` | **`148` 3D bodies** trên `PcbDoc` + **`52` bodies trên `16` footprint** trong `PcbLib`; **`196` track `Mech 15`** (`68` trong `PcbLib`), `0` `'No Layer'`, `J2` 3 NPTH trên `Multi Layer` | **ĐẠT** |
| **Đi dây, CPWG, Silkscreen & Phủ đồng** | `0` unrouted; `check_routing` `clean`; `check_silkscreen` `0`; CPWG `~50 Ω` | `0` unrouted nets; **`check_routing` `clean: true`** (`314` đoạn: `208` orthogonal, `106` 45°, `129` góc 45°, `0` off-angle, `0` sharp/acute); khe CPWG `POUR_L1_GND` đo thực **`0.4001–0.4236 mm`** ($Z_0 \approx 51.60\ \Omega$); **`check_silkscreen` `needs_attention_count = 0`**; `4` Polygon Pour (`0` slivers, `0` flagged) | **ĐẠT** |
| **Batch DRC (`exercise.PcbDoc`)** | `0` Warnings, `0` Violations trên toàn bộ `20` rules | **`0 Warnings, 0 Rule Violations, 0 Waived Violations`** (`12/9/2026 5:46:01 PM`, `Design Rule Check - exercise.drc`: `Clearance_RF_CPWG=15.75mil (InPolygon Or IsPoly)`, `SilkToSolderMask=4mil`, `SilkToSilk=4mil`, `Sliver=2.5mil`, `ComponentClearance=6mil`, `BoardOutlineClearance=8mil` đã kiểm chứng thực nghiệm) | **ĐẠT** |
| **Xuất Hồ sơ OutJob (`exercise.OutJob`)** | Đồng bộ hoàn toàn sau sửa chữa, không có `.GKO` rỗng | Đã xuất mới toàn bộ (`Fabrication_Outputs` **`12/9/2026 5:46:50–5:46:51 PM`**, `Documentation_PDF` **`5:55:55 PM`**, 5× PNGs **`5:56–5:57 PM`**): `.GTL` (`72,467` bytes, `D01=2565`, `D03=293`, khe CPWG `0.400 mm`), `.GTP = 172` flashes (`156` SMD + `16` EPAD `Top Paste` islands), `.GTS = 293`, `.GBS = 3` (`J2` NPTH only), `.GM1` (`46` draws gồm viền bo + khe `U3` không lặp), `.GM` Profile, không có `.GKO`; `NC Drill = 126 PTH (0.2002 mm) + 3 NPTH (0.9910 mm) = 129`; `Pick Place for exercise(PCBA).csv = 46` dòng (`PCBA` variant); `BOM = 35` dòng nhóm / `50` linh kiện (`4` `DNP`) | **ĐẠT** |

### 5.3 Hình ảnh Kiểm tra Layout Thực tế (`exercise.PcbDoc`, Chụp mới `2026-12-09`)

#### A. Toàn cảnh Mặt trên (Top Layer 2D) & Mặt dưới (Bottom Layer 2D)
| Mặt trên (`Top Layer` — Linh kiện, CPWG, Courtyard Mech 15 & Vùng Keepout) | Mặt dưới (`Bottom Layer` — Phủ đồng GND, Via Tented & Khe cắt nhiệt) |
| :---: | :---: |
| ![PCB Top Layer 2D](images/pcb_top_2d.png) | ![PCB Bottom Layer 2D](images/pcb_bottom_2d.png) |

#### B. Tổng thể 3D & Chi tiết Khối RF Antenna / Cách nhiệt `BME280`
- **Tổng thể 3D (`pcb_3d.png`):** Xác nhận `148` khối 3D `Mechanical 13` hoàn chỉnh, lớp phủ xanh, pad ENIG vàng, ký hiệu cực tính `+`/`-` cạnh `J1`, dấu Pin 1 trên `Y1` và toàn bộ silkscreen sắc nét không chồng lấn (`C20` gọn trong đảo nhiệt `U3`).

![PCB 3D View](images/pcb_3d.png)

| Cận cảnh Khối RF & Vùng Keepout Antenna `E1` | Cận cảnh Đảo Cách nhiệt `BME280` (`U3`) & Khe chữ L |
| :---: | :---: |
| ![RF Antenna Zoom](images/pcb_rf_antenna_zoom.png) | ![BME280 Thermal Isolation Zoom](images/pcb_bme280_thermal_zoom.png) |
