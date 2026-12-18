# Bảng Pinout & Đối chiếu Datasheet Đầy đủ (`nRF54L15-QFAA` 49-Pin & Toàn bộ Mạch)
**Dự án:** Node Cảm biến Môi trường BLE 2.4 GHz (25 × 35 mm, 4-layer FR-4)  
**MCU:** Nordic Semiconductor `nRF54L15-QFAA` (QFN-48, 6 × 6 mm, pitch 0.4 mm, EPAD #49)  
**Ngày cập nhật & Xác thực:** 2026-12-09 (đồng bộ 100% `exercise.SchDoc`, `exercise.PcbDoc` & `libs/`)  
**Tài liệu đối chiếu:** Nordic `nRF54L15` Product Specification (`ps_nrf54L15`) & `nRF54L15-QFAA` QFN-48 Reference Circuitry; Bosch `BME280` Datasheet; TI `TPS7A02` Datasheet; Johanson `2450AT18A100` Datasheet.

---

## 1. Lưu ý Kiến trúc Nguồn & Chân Đặc thù của `nRF54L15-QFAA` (Không nhầm với `nRF52840`/`nRF52832`)

1. **Hợp nhất `VDD` (không có `VDDM` / `VGG` trên bản thương mại `QFAA`):**
   - Trong gói QFN-48 (`QFAA`), `VDD` và `VDDH` nội được nối tắt bên trong chip (chỉ hỗ trợ chế độ Normal Voltage 1.7 V – 3.6 V; mạch dùng LDO `U2` cấp **`+3.0 V`** trên net **`VDD`**).
   - Một số tài liệu bản nháp đầu tiên (early preliminary) từng ghi tên `VDDM` cho nguồn chính; ở silicon và datasheet chính thức `nRF54L15-QFAA`, **cả 5 chân nguồn chính (Pin 10, 22, 36, 47, 48)** đều được hợp nhất thành **`VDD`**. Gói `nRF54L15-QFAA` **KHÔNG có chân `VGG`**.
2. **Chế độ DC/DC Buck nội (8 MHz switcher):**
   - Chân `DCC` (Pin 46) đi qua cuộn cảm `L1 = 4.7 µH` (0603) tới `DECD` (Pin 45) cùng tụ lọc `C9 = 2.2 µF` (0402) xuống `GND`.
   - Từ `DECD` (Pin 45) đi qua hạt ferrite `FB1 = 120 Ω @ 100 MHz` (0402) cấp cho net **`DEC_RF_A`** nối chung **`DECA`** (Pin 43) và **`DECRF`** (Pin 33), lọc bằng `C6 = 2.2 µF` (0402), `C7 = 10 nF` (0402, đặt sát Pin 43) và `C8 = 10 nF` (0402, đặt sát Pin 33).
3. **Chân Reset chuyên dụng (`nRESET`, Pin 30):**
   - Khác với `nRF52832`/`nRF52840` (dùng GPIO cấu hình lại thành reset), `nRF54L15-QFAA` có chân **`nRESET` chuyên dụng tại Pin 30** (active-low, có điện trở kéo lên nội), nối qua `R1 = 1 kΩ` tới `SW1` & `J2.3`, kèm tụ lọc nhiễu RF `C13 = 3.9 pF` (0402) sát Pin 30.
4. **HFXO 32 MHz (`XC1` Pin 34, `XC2` Pin 35) vs LFXO 32.768 kHz (`XL1` Pin 1, `XL2` Pin 2):**
   - **HFXO 32 MHz:** Sử dụng tụ tải nội lập trình được (`XOSC32M.CONFIG.INTCAP`, 4.0–17.0 pF, bước 0.25 pF) kết hợp thạch anh `Y1` 2016 4 chân ($C_L = 8\text{ pF}$, ±10 ppm). **Không gắn tụ tải ngoài** trên `XC1`/`XC2`.
   - **LFXO 32.768 kHz:** Theo yêu cầu thiết kế R1, gắn thạch anh `Y2` 2012 2 chân ($C_L = 9.0\text{ pF}$) kèm 2 tụ tải ngoài `C_XL1 = 15 pF` và `C_XL2 = 15 pF` (0402 C0G) xuống `GND`; cấu hình firmware `load-capacitors = "external"`.
5. **Quy tắc Port GPIO (`P0`/`P1`/`P2`) & Errata Anomaly `[100]`:**
   - **Port `P2` (MCU domain)** không hỗ trợ `TWIM` (I2C), `SAADC`, hay `GPIOTE`/`SENSE` wakeup.
   - **`TWIM` (I2C) bắt buộc `SCL` dùng chân Clock chuyên dụng trên `P1`:** Chọn **`P1.04/AIN0` (Pin 5) -> `I2C_SCL`** và **`P1.05/AIN1` (Pin 6) -> `I2C_SDA`** (`TWIM20`/`TWIM21`), tránh hoàn toàn cặp NFC (`P1.02`/`P1.03`) và nhóm `P1.09`–`P1.12` (liên quan erratum phát xạ >1 MHz ở Rev 1).
   - **Errata Anomaly `[100]` (Rev 1 `QFAA-B00`):** Trong quá trình POR và khi `nRESET` bị kéo thấp, `P1.04–P1.07` bị nối tắt tạm thời xuống `GND` (xả `C14` và tạo dòng ~1.3 mA qua `R2`/`R3` khi giữ `SW1`). Firmware bắt buộc chờ **`>= 100 ms`** (`> 3τ` với `τ = 32 ms`) sau khi nhả reset trước khi khởi tạo `TWIM` hoặc đọc `SAADC` `VBAT_ADC`.

---

## 2. Bảng Pinout 49 Chân Đầy đủ của `U1` (`nRF54L15-QFAA`, QFN-48 6×6 mm)

| Số chân (Pin) | Tên chân (Pin Name) | Loại / Domain | Chức năng trong mạch (Circuit Function) | Kết nối Net (Net Name) | Linh kiện đi kèm & Giá trị (External Components / Handling) |
| :---: | :--- | :--- | :--- | :--- | :--- |
| **1** | `P1.00/XL1` | Bidirectional / PERI (`XL1`) | Ngõ vào thạch anh LFXO 32.768 kHz | `XL1` | `Y2.1` (`ABS06-32.768KHZ-9-T`), `C_XL1` (15 pF 0402 C0G xuống `GND`) |
| **2** | `P1.01/XL2` | Bidirectional / PERI (`XL2`) | Ngõ ra thạch anh LFXO 32.768 kHz | `XL2` | `Y2.2` (`ABS06-32.768KHZ-9-T`), `C_XL2` (15 pF 0402 C0G xuống `GND`) |
| **3** | `P1.02/NFC1` | Bidirectional / PERI | GPIO không sử dụng (mặc định NFC1) | `NC_P1_02` | Không nối (Floating); gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **4** | `P1.03/NFC2` | Bidirectional / PERI | GPIO không sử dụng (mặc định NFC2) | `NC_P1_03` | Không nối (Floating); gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **5** | `P1.04/AIN0` | Bidirectional / PERI (Clock) | Xung nhịp I2C (`TWIM` SCL, chân Clock chuyên dụng) | `I2C_SCL` | `U3.4` (`BME280.SCK`), `R3` (4.7 kΩ 0402 pull-up lên `VDD`) |
| **6** | `P1.05/AIN1` | Bidirectional / PERI | Dữ liệu I2C (`TWIM` SDA) | `I2C_SDA` | `U3.3` (`BME280.SDI`), `R2` (4.7 kΩ 0402 pull-up lên `VDD`) |
| **7** | `P1.06/AIN2` | Bidirectional / PERI (`AIN2`) | Ngõ vào ADC đo áp pin (`SAADC`, `GAIN=1/4`) | `VBAT_ADC` | Cầu phân áp `R4` (1.0 MΩ 0402) / `R5` (470 kΩ 0402) + tụ `C14` (100 nF 0402) |
| **8** | `P1.07/AIN3` | Bidirectional / PERI | GPIO không sử dụng | `NC_P1_07` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **9** | `P1.08` | Bidirectional / PERI (Clock) | GPIO không sử dụng | `NC_P1_08` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **10** | `VDD` | Power Input | Nguồn cấp chính (+3.0 V) | `VDD` | `C2` (100 nF 0402 xuống `GND`), rail `+3.0 V` từ `U2.5` |
| **11** | `P2.00` | Bidirectional / MCU | Điều khiển LED trạng thái (active-high, 0 µA khi sleep) | `LED_STATUS` | `R6` (2.2 kΩ 0402) nối tới `D2.2` (Anode); `D2.1` (Cathode) xuống `GND` |
| **12** | `P2.01` | Bidirectional / MCU | GPIO không sử dụng | `NC_P2_01` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **13** | `P2.02` | Bidirectional / MCU | GPIO không sử dụng | `NC_P2_02` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **14** | `P2.03` | Bidirectional / MCU | GPIO không sử dụng | `NC_P2_03` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **15** | `P2.04` | Bidirectional / MCU | GPIO không sử dụng | `NC_P2_04` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **16** | `P2.05` | Bidirectional / MCU | GPIO không sử dụng | `NC_P2_05` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **17** | `P2.06` | Bidirectional / MCU | GPIO không sử dụng | `NC_P2_06` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **18** | `P2.07` | Bidirectional / MCU | GPIO không sử dụng | `NC_P2_07` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **19** | `P2.08` | Bidirectional / MCU | GPIO không sử dụng | `NC_P2_08` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **20** | `P2.09` | Bidirectional / MCU | GPIO không sử dụng | `NC_P2_09` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **21** | `P2.10` | Bidirectional / MCU | GPIO không sử dụng | `NC_P2_10` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **22** | `VDD` | Power Input | Nguồn cấp chính (+3.0 V) | `VDD` | `C3` (100 nF 0402 xuống `GND`), rail `+3.0 V` |
| **23** | `P0.00` | Bidirectional / LP | Ngõ ra Debug UART TX (`UART30_TX`) | `UART_TX` | `TP1` (SMD Test Point pad đường kính 1.0 mm) |
| **24** | `P0.01` | Bidirectional / LP | GPIO không sử dụng | `NC_P0_01` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **25** | `SWDIO` | Bidirectional / Debug | Serial Wire Debug Data I/O | `SWDIO` | `J2.2` (`TC2030-CTX` Pin 2) |
| **26** | `SWDCLK` | Input / Debug | Serial Wire Debug Clock | `SWDCLK` | `J2.4` (`TC2030-CTX` Pin 4) |
| **27** | `P0.02` | Bidirectional / LP | GPIO không sử dụng | `NC_P0_02` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **28** | `P0.03` | Bidirectional / LP | GPIO không sử dụng | `NC_P0_03` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **29** | `P0.04` | Bidirectional / LP | GPIO không sử dụng | `NC_P0_04` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **30** | `nRESET` | Input / System | Reset tích cực mức thấp (có pull-up nội) | `MCU_nRESET` | `C13` (3.9 pF 0402 xuống `GND`) + `R1` (1 kΩ 0402) nối tới net `nRESET` (`J2.3`, `SW1.1`) |
| **31** | `ANT` | RF Output/Input | Cổng RF Single-Ended 2.4 GHz | `RF_ANT_RAW` | `L2` (2.7 nH 0402 nối tiếp) vào mạch lọc hài Nordic (`RF_N1`) |
| **32** | `VSS_PA` | Power Ground (RF) | Mass cho khối khuếch đại công suất RF (PA) | `GND` | Nối trực tiếp xuống mặt phẳng `GND` RF (low-inductance) |
| **33** | `DECRF` | Power Passive | Tụ lọc nguồn nội 0.9 V khối Radio | `DEC_RF_A` | Nối chung với `DECA` (Pin 43), `C8` (10 nF 0402), `C6` (2.2 µF 0402), `FB1.1` |
| **34** | `XC1` | Analog / HFXO | Chân 1 thạch anh HFXO 32 MHz | `XC1` | `Y1.1` (`ECS-320-8-37B2-CKM-TR`), dùng tụ tải nội (`INTCAP`, không gắn tụ ngoài) |
| **35** | `XC2` | Analog / HFXO | Chân 2 thạch anh HFXO 32 MHz | `XC2` | `Y1.3` (`ECS-320-8-37B2-CKM-TR`), dùng tụ tải nội (`INTCAP`, không gắn tụ ngoài) |
| **36** | `VDD` | Power Input | Nguồn cấp chính (+3.0 V) | `VDD` | `C4` (100 nF 0402 xuống `GND`), rail `+3.0 V` |
| **37** | `P1.09` | Bidirectional / PERI | GPIO không sử dụng | `NC_P1_09` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **38** | `P1.10` | Bidirectional / PERI | GPIO không sử dụng | `NC_P1_10` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **39** | `P1.11` | Bidirectional / PERI | GPIO không sử dụng | `NC_P1_11` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **40** | `P1.12` | Bidirectional / PERI | GPIO không sử dụng | `NC_P1_12` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **41** | `P1.13` | Bidirectional / PERI | GPIO không sử dụng | `NC_P1_13` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **42** | `P1.14` | Bidirectional / PERI | GPIO không sử dụng | `NC_P1_14` | Không nối; gắn `No ERC` marker; firmware cấu hình Disconnected Input |
| **43** | `DECA` | Power Passive | Tụ lọc nguồn nội 0.9 V khối Analog | `DEC_RF_A` | Nối chung với `DECRF` (Pin 33), `C7` (10 nF 0402), `C6` (2.2 µF 0402), `FB1.1` |
| **44** | `VSS` | Power Ground | Mass khối Digital / Analog | `GND` | Nối trực tiếp xuống mặt phẳng `GND` |
| **45** | `DECD` | Power Passive | Tụ lọc nguồn nội 0.9 V khối Digital Core | `DECD` | `L1.2` (4.7 µH 0603), `C9` (2.2 µF 0402 xuống `GND`), `FB1.2` (120 Ω @ 100 MHz) |
| **46** | `DCC` | Power Output | Ngõ ra chuyển mạch DC/DC Buck nội (8 MHz) | `DCC` | `L1.1` (4.7 µH 0603) nối sang `DECD` (Pin 45) |
| **47** | `VDD` | Power Input | Nguồn cấp chính (+3.0 V) | `VDD` | `C5` (100 nF 0402 xuống `GND`), `C1` (10 µF 0603), rail `+3.0 V` |
| **48** | `VDD` | Power Input | Nguồn cấp chính (+3.0 V) | `VDD` | Nối chung với Pin 47 (`C5`, `C1`), rail `+3.0 V` |
| **49** | `VSS` (EPAD) | Power Ground | Đế tản nhiệt & Mass chính (Exposed Pad) | `GND` | Mảng `5×5` (`25` thermal/GND via `0.20/0.45 mm`, pitch `0.85 mm`) xuống mặt phẳng `GND` nội; via mặt đáy phủ mặt nạ hàn (Bottom-only tenting), `Top Paste` chia `4×4` (`16` đảo `0.45×0.45 mm`) |

---

## 3. Bảng Pin-to-Net Đầy đủ cho Toàn bộ IC, Kết nối, Cảm biến, Antenna & Linh kiện Rời

### 3.1 `U2` — LDO Siêu tiết kiệm dòng `TPS7A0230PDBVR` (SOT-23-5, +3.0 V, $I_Q = 25\text{ nA}$)

| Số chân (Pin) | Tên chân | Loại | Kết nối Net | Linh kiện đi kèm & Chức năng |
| :---: | :--- | :--- | :--- | :--- |
| **1** | `IN` | Power Input | `VBAT_IN` | Nguồn pin đã qua bảo vệ & lọc `FB2`; tụ lọc `C15` (10 µF 0603) + `C16` (1.0 µF 0402) |
| **2** | `GND` | Power Ground | `GND` | Mass hệ thống |
| **3** | `EN` | Input | `VBAT_IN` | Nối thẳng lên `VBAT_IN` (Always-ON, tránh rò dòng qua điện trở pull-up ngoài) |
| **4** | `NC` | No Connect | — | Không nối (`No ERC` marker) |
| **5** | `OUT` | Power Output | `VDD` | Ngõ ra +3.0 V cấp toàn mạch; tụ lọc `C17` (10 µF 0603) + `C18` (1.0 µF 0402) |

### 3.2 `U3` — Cảm biến Môi trường Bosch `BME280` (LGA-8, 2.5 × 2.5 mm)

| Số chân (Pin) | Tên chân | Loại | Kết nối Net | Linh kiện đi kèm & Chức năng |
| :---: | :--- | :--- | :--- | :--- |
| **1** | `GND` | Power Ground | `GND` | Mass hệ thống |
| **2** | `CSB` | Input | `VDD` | Nối cứng lên `VDD` (+3.0 V) để chọn giao tiếp I2C vĩnh viễn |
| **3** | `SDI` | Bidirectional | `I2C_SDA` | Nối tới `U1.6` (`P1.05`) + điện trở pull-up `R2` (4.7 kΩ 0402) lên `VDD` |
| **4** | `SCK` | Input | `I2C_SCL` | Nối tới `U1.5` (`P1.04`) + điện trở pull-up `R3` (4.7 kΩ 0402) lên `VDD` |
| **5** | `SDO` | Input | `GND` | Nối cứng xuống `GND` để cố định địa chỉ I2C 7-bit = **`0x76`** |
| **6** | `VDDIO` | Power Input | `VDD` | Nguồn I/O +3.0 V + tụ lọc `C19` (100 nF 0402) sát chân 6 |
| **7** | `GND` | Power Ground | `GND` | Mass hệ thống |
| **8** | `VDD` | Power Input | `VDD` | Nguồn lõi +3.0 V + tụ lọc `C20` (100 nF 0402) sát chân 8 |

### 3.3 `E1` — Chip Antenna 2.4 GHz Johanson `2450AT18A100` (`2450AT18A0100001E`, SMD 1206)

| Số chân (Pin) | Tên chân | Loại | Kết nối Net | Linh kiện đi kèm & Chức năng |
| :---: | :--- | :--- | :--- | :--- |
| **1** | `FEED` | Passive / RF Input | `ANT_FEED` | Ngõ cấp tín hiệu RF 50 Ω từ mạch Pi-matching (`L_PI1.2`, `C_PI2.1`) qua CPWG 50 Ω |
| **2** | `NC` | Mechanical / NC | — | Pad neo cơ khí; gắn `No ERC` marker (**TUYỆT ĐỐI KHÔNG nối GND**) |

### 3.4 `J1` — Connector Pin Li-Po `SM02B-SRSS-TB(LF)(SN)` (JST-SH 2-Pin + 2 Tab cơ khí `1MP`)

| Số chân (Pin) | Tên chân | Loại | Kết nối Net | Ghi chú & Chống ngược cực |
| :---: | :--- | :--- | :--- | :--- |
| **1** | `1` (`+`) | Passive / Power | `VBAT_RAW` | Cực dương pin Li-Po (3.0 V – 4.2 V); bắt buộc in silkscreen `+` cạnh chân 1 |
| **2** | `2` (`-`) | Passive / Power | `GND` | Cực âm pin Li-Po; bắt buộc in silkscreen `-` cạnh chân 2 |
| *(PCB Only)* | `MP` (×2) | Mechanical | *(Floating, `net=""`)* | 2 pad SMD cơ khí không đánh số (unnumbered floating SMD mechanical pads, `net=""`) chống giật dây trên footprint PCB; không nối `GND`/Keepout và không đưa lên symbol schematic để đạt 0 lỗi ERC/ECO |

### 3.5 `J2` — Cổng Debug SWD Tag-Connect `TC2030-CTX` (6-Pin Plug-of-Nails PCB Footprint)

| Số chân (Pin) | Tên chân | Loại | Kết nối Net | Chức năng |
| :---: | :--- | :--- | :--- | :--- |
| **1** | `VDD` | Power / Sense | `VDD` | Tham chiếu điện áp nạp +3.0 V cho J-Link / nRF54L15-DK |
| **2** | `SWDIO` | Bidirectional | `SWDIO` | Nối tới `U1.25` (`SWDIO`) |
| **3** | `nRESET` | Output / Open-Drain | `nRESET` | Nối tới `R1.2` và `SW1.1` (qua `R1` 1 kΩ vào `U1.30` `MCU_nRESET`) |
| **4** | `SWDCLK` | Input / Clock | `SWDCLK` | Nối tới `U1.26` (`SWDCLK`) |
| **5** | `GND` | Ground | `GND` | Mass tham chiếu debug |
| **6** | `NC` | No Connect | — | Không sử dụng (`SWO` không dùng); gắn `No ERC` marker |

### 3.6 Bán dẫn bảo vệ, Thạch anh, Nút nhấn, LED & Test Point (`Q1`, `D1`, `D2`, `SW1`, `Y1`, `Y2`, `TP1`)

| Designator | Linh kiện / MPN | Số chân | Tên chân | Kết nối Net | Chức năng |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `Q1` | `DMG2305UX-7` (SOT-23 P-MOSFET) | 1 | `G` | `GND` | Kéo Gate xuống GND để mở kênh khi gắn đúng cực ($V_{GS} \le -3\text{ V}$) |
| `Q1` | `DMG2305UX-7` (SOT-23 P-MOSFET) | 2 | `S` | `VBAT_PROT` | Ngõ ra bảo vệ chống ngược cực ($R_{DS(on)} \approx 52\text{ m}\Omega$, sụt áp <3 mV) |
| `Q1` | `DMG2305UX-7` (SOT-23 P-MOSFET) | 3 | `D` | `VBAT_RAW` | Ngõ vào cực dương pin từ `J1.1`; khóa hoàn toàn khi cắm ngược cực |
| `D1` | `ESD5Z5.0T1G` (SOD-523 TVS 5.0 V) | 1 | `K` (Cathode) | `VBAT_RAW` | Bảo vệ ESD & quá áp xung trên ngõ vào pin ($I_R < 100\text{ nA}$) |
| `D1` | `ESD5Z5.0T1G` (SOD-523 TVS 5.0 V) | 2 | `A` (Anode) | `GND` | Xả xung ESD xuống `GND` |
| `D2` | `19-217/GHC-YR1S2/3T` (0603 Green LED) | 1 | `K` (Cathode) | `GND` | Nối mass (active-high từ `U1.11` `P2.00`) |
| `D2` | `19-217/GHC-YR1S2/3T` (0603 Green LED) | 2 | `A` (Anode) | `LED_D2_A` | Nối qua `R6` (2.2 kΩ) tới `LED_STATUS` (`U1.11`, dòng ~0.3–0.4 mA) |
| `SW1` | `B3U-1000P` (Omron SPST 2-Pin) | 1 | `1` | `nRESET` | Kéo `nRESET` xuống `GND` khi nhấn nút Reset |
| `SW1` | `B3U-1000P` (Omron SPST 2-Pin) | 2 | `2` | `GND` | Nối mass |
| `TP1` | `TEST_POINT_1MM` (1.0 mm SMD Pad) | 1 | `1` | `UART_TX` | Test point đọc log UART TX (`U1.23` `P0.00`) |
| `Y1` | `ECS-320-8-37B2-CKM-TR` (2016 4-Pin 32 MHz) | 1 | `XTAL1` | `XC1` | Nối tới `U1.34` (`XC1`) |
| `Y1` | `ECS-320-8-37B2-CKM-TR` (2016 4-Pin 32 MHz) | 2 | `GND1` | `GND` | Vỏ kim loại nối `GND` |
| `Y1` | `ECS-320-8-37B2-CKM-TR` (2016 4-Pin 32 MHz) | 3 | `XTAL2` | `XC2` | Nối tới `U1.35` (`XC2`) |
| `Y1` | `ECS-320-8-37B2-CKM-TR` (2016 4-Pin 32 MHz) | 4 | `GND2` | `GND` | Vỏ kim loại nối `GND` |
| `Y2` | `ABS06-32.768KHZ-9-T` (2012 2-Pin 32.768 kHz) | 1 | `1` | `XL1` | Nối tới `U1.1` (`P1.00/XL1`) & `C_XL1` (15 pF) |
| `Y2` | `ABS06-32.768KHZ-9-T` (2012 2-Pin 32.768 kHz) | 2 | `2` | `XL2` | Nối tới `U1.2` (`P1.01/XL2`) & `C_XL2` (15 pF) |

### 3.7 Toàn bộ Linh kiện Thụ động theo Từng Khối (`L*`, `FB*`, `C*`, `R*`)

#### A. Khối RF 2.4 GHz (Nordic Harmonic Filter + Custom Pi-Matching)
| Designator | Giá trị & Package | Chân 1 (Net) | Chân 2 (Net) | Tầng / Chức năng |
| :--- | :--- | :--- | :--- | :--- |
| `L2` | `2.7 nH` (0402) | `RF_ANT_RAW` (`U1.31`) | `RF_N1` | Stage 1 — Nordic Harmonic Filter (Series 1) |
| `C10` | `1.5 pF` 50V C0G (0402) | `RF_N1` | `GND` | Stage 1 — Nordic Harmonic Filter (Shunt 1) |
| `L3` | `3.6 nH` (0402) | `RF_N1` | `RF_N2` | Stage 1 — Nordic Harmonic Filter (Series 2, thay thế active cho 3.5 nH EOL) |
| `C11` | `2.0 pF` 50V C0G (0402) | `RF_N2` | `GND` | Stage 1 — Nordic Harmonic Filter (Shunt 2) |
| `L4` | `3.6 nH` (0402) | `RF_N2` | `ANT_50R` | Stage 1 — Nordic Harmonic Filter (Series 3) |
| `C12` | `0.3 pF` 50V C0G (0402) | `ANT_50R` | `GND` | Stage 1 — Nordic Harmonic Filter (Shunt 3 -> điểm 50 Ω) |
| `C_PI1` | `DNP` (0402) | `ANT_50R` | `GND` | Stage 2 — Pi-Matching Shunt 1 (DNP placeholder) |
| `L_PI1` | `0 Ω` jumper (0402) | `ANT_50R` | `ANT_FEED` | Stage 2 — Pi-Matching Series (0 Ω mặc định, tinh chỉnh RF theo VNA) |
| `C_PI2` | `DNP` (0402) | `ANT_FEED` | `GND` | Stage 2 — Pi-Matching Shunt 2 (DNP placeholder) |

#### B. Khối Nguồn, DC/DC Buck, Lọc & Decoupling
| Designator | Giá trị & Package | Chân 1 (Net) | Chân 2 (Net) | Vị trí / Chức năng |
| :--- | :--- | :--- | :--- | :--- |
| `L1` | `4.7 µH` (0603) | `DCC` (`U1.46`) | `DECD` (`U1.45`) | Cuộn cảm DC/DC Buck 8 MHz của `nRF54L15` |
| `FB1` | `120 Ω @ 100 MHz` (0402) | `DEC_RF_A` (`U1.33, U1.43`) | `DECD` (`U1.45`) | Hạt ferrite lọc nhiễu số giữa `DECD` và `DECA`/`DECRF` |
| `FB2` | `600 Ω @ 100 MHz` (0402) | `VBAT_PROT` (`Q1.2`) | `VBAT_IN` (`U2.1, U2.3`) | Lọc nhiễu cao tần trên đường pin vào LDO `U2` |
| `C1` | `10 µF` 10V X5R (0603) | `VDD` | `GND` | Tụ bulk tổng cho `U1` (`VDD` Pins 47/48) |
| `C2` | `100 nF` 16V X7R (0402) | `VDD` | `GND` | Tụ bypass sát `U1.10` (`VDD`) |
| `C3` | `100 nF` 16V X7R (0402) | `VDD` | `GND` | Tụ bypass sát `U1.22` (`VDD`) |
| `C4` | `100 nF` 16V X7R (0402) | `VDD` | `GND` | Tụ bypass sát `U1.36` (`VDD`) |
| `C5` | `100 nF` 16V X7R (0402) | `VDD` | `GND` | Tụ bypass sát `U1.47`/`U1.48` (`VDD`) |
| `C6` | `2.2 µF` 10V X5R (0402) | `DEC_RF_A` | `GND` | Tụ lọc bulk cho nhánh `DECA`/`DECRF` (0.9 V) |
| `C7` | `10 nF` 16V X7R (0402) | `DEC_RF_A` | `GND` | Tụ lọc cao tần đặt sát `U1.43` (`DECA`) |
| `C8` | `10 nF` 16V X7R (0402) | `DEC_RF_A` | `GND` | Tụ lọc cao tần đặt sát `U1.33` (`DECRF`) |
| `C9` | `2.2 µF` 10V X5R (0402) | `DECD` | `GND` | Tụ lọc đầu ra DC/DC Buck tại `U1.45` (`DECD`) |
| `C15` | `10 µF` 10V X5R (0603) | `VBAT_IN` | `GND` | Tụ đầu vào chính cho LDO `U2` |
| `C16` | `1.0 µF` 10V X5R (0402) | `VBAT_IN` | `GND` | Tụ cao tần đầu vào sát chân `U2.1` (`IN`) |
| `C17` | `10 µF` 10V X5R (0603) | `VDD` | `GND` | Tụ đầu ra chính cho LDO `U2` (đảm bảo $\ge 0.5\,\mu\text{F}$ effective) |
| `C18` | `1.0 µF` 10V X5R (0402) | `VDD` | `GND` | Tụ cao tần đầu ra sát chân `U2.5` (`OUT`) |
| `C19` | `100 nF` 16V X7R (0402) | `VDD` | `GND` | Tụ bypass sát `U3.6` (`BME280.VDDIO`) |
| `C20` | `100 nF` 16V X7R (0402) | `VDD` | `GND` | Tụ bypass sát `U3.8` (`BME280.VDD`) |

#### C. Khối Thạch anh, Đo pin, I2C Pull-up, Reset & LED
| Designator | Giá trị & Package | Chân 1 (Net) | Chân 2 (Net) | Chức năng |
| :--- | :--- | :--- | :--- | :--- |
| `C_XL1` | `15 pF` 50V C0G (0402) | `XL1` | `GND` | Tụ tải ngoài nhánh 1 cho LFXO `Y2` ($C_L = 9.0\text{ pF}$) |
| `C_XL2` | `15 pF` 50V C0G (0402) | `XL2` | `GND` | Tụ tải ngoài nhánh 2 cho LFXO `Y2` ($C_L = 9.0\text{ pF}$) |
| `C13` | `3.9 pF` 50V C0G (0402) | `MCU_nRESET` | `GND` | Tụ lọc nhiễu RF trên chân `U1.30` (`nRESET`) |
| `C14` | `100 nF` 16V X7R (0402) | `VBAT_ADC` | `GND` | Tụ tích điện SAADC & lọc thông thấp 5 Hz tại `U1.7` |
| `R1` | `1 kΩ` 1% (0402) | `MCU_nRESET` | `nRESET` | Cách ly & bảo vệ chân `U1.30` trước nút `SW1` và `J2.3` |
| `R2` | `4.7 kΩ` 1% (0402) | `VDD` | `I2C_SDA` | Điện trở pull-up cho đường `I2C_SDA` |
| `R3` | `4.7 kΩ` 1% (0402) | `VDD` | `I2C_SCL` | Điện trở pull-up cho đường `I2C_SCL` |
| `R4` | `1.0 MΩ` 1% (0402) | `VBAT_PROT` | `VBAT_ADC` | Điện trở nhánh trên cầu phân áp đo pin ($I_{div} = 2.86\,\mu\text{A}$ @ 4.2 V) |
| `R5` | `470 kΩ` 1% (0402) | `VBAT_ADC` | `GND` | Điện trở nhánh dưới cầu phân áp đo pin (tỷ lệ chia $0.3197\times$) |
| `R6` | `2.2 kΩ` 1% (0402) | `LED_STATUS` | `LED_D2_A` | Điện trở hạn dòng LED `D2` (~0.3–0.4 mA ở `VDD = 3.0 V`) |

---

## 4. Tổng hợp Danh sách Net Hệ thống (Net Summary)
- **Nguồn & Mass:** `VBAT_RAW`, `VBAT_PROT`, `VBAT_IN`, `VDD` (+3.0 V), `GND`, `DCC`, `DECD`, `DEC_RF_A`.
- **Dao động:** `XC1`, `XC2`, `XL1`, `XL2`.
- **Giao tiếp & Ngoại vi:** `I2C_SCL`, `I2C_SDA`, `VBAT_ADC`, `UART_TX`, `LED_STATUS`, `LED_D2_A`.
- **Debug & Reset:** `SWDIO`, `SWDCLK`, `nRESET`, `MCU_nRESET`.
- **Chuỗi RF 2.4 GHz:** `RF_ANT_RAW` -> `RF_N1` -> `RF_N2` -> `ANT_50R` -> `ANT_FEED`.
- **Không nối (`No ERC`):** `NC_P0_01`..`NC_P0_04` (4), `NC_P1_02`..`NC_P1_03` (2), `NC_P1_07`..`NC_P1_14` (8), `NC_P2_01`..`NC_P2_10` (10), cộng `U2.4`, `E1.2`, `J2.6`.
