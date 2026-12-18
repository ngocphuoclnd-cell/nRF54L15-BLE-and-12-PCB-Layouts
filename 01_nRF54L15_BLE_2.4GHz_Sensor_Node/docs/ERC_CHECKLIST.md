# Checklist Kiểm tra ERC & Giải trình Tính toán Kỹ thuật (`nRF54L15-QFAA` + `BME280`)
**Dự án:** `exercise.PrjPcb` / `exercise.SchDoc` — Node Cảm biến Môi trường BLE 2.4 GHz (25 × 35 mm, 4-layer FR-4)  
**Ngày xác thực:** `2026-12-09`  
**Kết quả Thực tế (`get_erc_violations` & `check_schematic`):** **`0` Fatal / `0` Errors / `0` Warnings ERC** (`27` `No ERC` markers, `50` components, `27` nets); **`check_schematic` = `0` issues** (`50` components, `100 mil` grid, khung A2).

---

## 0. Tóm tắt Trạng thái Hoàn thiện Schematic & Project (`2026-12-09`)

| Hạng mục Kiểm tra | Trạng thái / Giá trị Thực tế | Ghi chú Đồng bộ |
| :--- | :--- | :--- |
| **ERC (`get_erc_violations`)** | **`0` Fatal, `0` Errors, `0` Warnings** | Biên dịch sạch trên `exercise.PrjPcb` (`27` `No ERC`, `50` linh kiện, `27` nets) |
| **Schematic Drafting (`check_schematic`)** | **`0` issues** | Lưới chuẩn `100 mil`, khổ giấy A2, 6 khối chức năng rõ ràng |
| **A2 Title Block (`exercise.SchDoc`)** | **Đã điền đầy đủ** | `Title = nRF54L15 BLE 2.4GHz Environmental Sensor Node`, `DocumentNumber = NRF54L15-ENV-NODE-01`, `Revision = 1.0`, `SheetNumber = 1`, `SheetTotal = 1`, `Date = 2026-12-09`, `DrawnBy = Altium Designer 26` |
| **Chuẩn hóa Net LED (`R6.2–D2.2`)** | **`LED_D2_A`** | Đã đổi tên tường minh từ `NetD2_2` → `LED_D2_A` và đồng bộ ECO sang `exercise.PcbDoc` |
| **Assembly Variant (`exercise.PrjPcb`)** | **`PCBA`** (`46` Fitted / `4` Not Fitted) | Đánh dấu `Not Fitted` cho `C_PI1, C_PI2, J2, TP1`; xuất Pick & Place trực tiếp từ Variant `PCBA` (`46` dòng), BOM giữ `[No Variations]` (`35` dòng nhóm / `50` linh kiện, cột `DNP`) |

---

## 1. Danh sách Chân Không dùng (NC / Unused GPIO) & Xử lý Đạt 0 Lỗi ERC

Trên gói `nRF54L15-QFAA` (QFN-48) có tổng cộng **31 chân GPIO** (`P0.00..P0.04` [5], `P1.00..P1.14` [15], `P2.00..P2.10` [11]). Thiết kế sử dụng **7 GPIO** (`P1.00/XL1`, `P1.01/XL2`, `P1.04/I2C_SCL`, `P1.05/I2C_SDA`, `P1.06/VBAT_ADC`, `P2.00/LED_STATUS`, `P0.00/UART_TX`), còn lại **24 GPIO không dùng** thuộc 4 dải chân (`P0.01..P0.04`, `P1.02..P1.03`, `P1.07..P1.14`, `P2.01..P2.10`), cùng **3 chân NC chuyên biệt** (`U2.4`, `E1.2`, `J2.6`) — tổng cộng **27 vị trí đặt `No ERC`**.

### 1.1 Bảng 24 GPIO Không dùng trên `U1` (`nRF54L15-QFAA`)

| Nhóm Port | Số chân (Pin) | Tên chân (Pin Name) | Net Name | Xử lý Schematic (ERC) | Cấu hình Firmware khuyến nghị |
| :--- | :---: | :--- | :--- | :--- | :--- |
| `P1` (NFC) | **3** | `P1.02/NFC1` | `NC_P1_02` | Đặt `No ERC` (`eNoERC` / `no_connect`) tại đầu chân | `NRF_GPIO_PIN_INPUT_DISCONNECT` (Input buffer ngắt, Pull disabled; không bật NFC để tránh rò dòng) |
| `P1` (NFC) | **4** | `P1.03/NFC2` | `NC_P1_03` | Đặt `No ERC` tại đầu chân | `NRF_GPIO_PIN_INPUT_DISCONNECT` (Input buffer ngắt, Pull disabled) |
| `P1` | **8** | `P1.07/AIN3` | `NC_P1_07` | Đặt `No ERC` tại đầu chân | `NRF_GPIO_PIN_INPUT_DISCONNECT` (Lưu ý Errata `[100]`: không dùng kéo ngoài khi reset) |
| `P1` | **9** | `P1.08` | `NC_P1_08` | Đặt `No ERC` tại đầu chân | `NRF_GPIO_PIN_INPUT_DISCONNECT` |
| `P2` | **12–21** | `P2.01` .. `P2.10` (10 chân) | `NC_P2_01` .. `NC_P2_10` | Đặt `No ERC` trên từng chân 12..21 | `NRF_GPIO_PIN_INPUT_DISCONNECT` (Tắt buffer ngõ vào CMOS tránh dòng rò shoot-through khi thả nổi) |
| `P0` | **24** | `P0.01` | `NC_P0_01` | Đặt `No ERC` tại đầu chân | `NRF_GPIO_PIN_INPUT_DISCONNECT` |
| `P0` | **27–29** | `P0.02` .. `P0.04` (3 chân) | `NC_P0_02` .. `NC_P0_04` | Đặt `No ERC` trên từng chân 27..29 | `NRF_GPIO_PIN_INPUT_DISCONNECT` |
| `P1` | **37–42** | `P1.09` .. `P1.14` (6 chân) | `NC_P1_09` .. `NC_P1_14` | Đặt `No ERC` trên từng chân 37..42 | `NRF_GPIO_PIN_INPUT_DISCONNECT` (Tránh phát xạ >1 MHz của `P1.09–P1.12` trên Rev 1) |

> **Tại sao dùng `No ERC` + Disconnected Input thay vì nối cứng `GND` trên PCB?**  
> Nối cứng toàn bộ 24 GPIO xuống `GND` làm tốn diện tích đi dây và via trên bo siêu nhỏ 25 × 35 mm, đồng thời có nguy cơ chập nguồn nếu firmware cấu hình nhầm thành Output High. Đặt `No ERC` trên Schematic kết hợp mặc định/cấu hình `PIN_CNF[n].INPUT = Disconnect` trong Zephyr (`status = "disabled"`) triệt tiêu 100% dòng rò ngõ vào thả nổi mà vẫn giữ PCB thông thoáng cho RF & nguồn.

### 1.2 Bảng 3 Chân NC Chuyên biệt trên Linh kiện Khác

| Linh kiện | Chân | Tên chân | Xử lý Schematic (ERC) | Lý do & Lưu ý PCB |
| :--- | :---: | :--- | :--- | :--- |
| `U2` (`TPS7A0230PDBVR`) | **4** | `NC` | Đặt `No ERC` | Chân không kết nối nội bộ theo datasheet TI `TPS7A02`; để trống (hoặc floating pad). |
| `E1` (`2450AT18A100`) | **2** | `NC` | Đặt `No ERC` | Pad neo cơ khí bằng gốm/kim loại trên chip antenna; **TUYỆT ĐỐI KHÔNG nối `GND`** vì sẽ làm mất cộng hưởng 2.4 GHz. |
| `J2` (`TC2030-CTX`) | **6** | `NC` | Đặt `No ERC` | Chân `SWO` không dùng trên node siêu tiết kiệm pin; để trống để đạt 0 lỗi ERC. |

---

## 2. Checklist Kiểm tra Nguồn, Kiểu Chân (Pin Type) & Điều kiện ERC

Đánh dấu kiểm tra đã xác thực trên `exercise.SchDoc` & `exercise.PcbDoc` (`2026-12-09`):

- [x] **Power Rail `VDD` (+3.0 V) & Pin Types:**
  - `U2.5` (`OUT`) khai báo kiểu `Power Output`; toàn bộ các chân cấp nguồn `U1.10, U1.22, U1.36, U1.47, U1.48` (`VDD`), `U3.6` (`VDDIO`), `U3.8` (`VDD`), `U3.2` (`CSB`), `J2.1` (`VDD`) nối vào cùng net `VDD` có power port `VDD`.
  - Đủ tụ lọc cho `VDD`: `C17` (10 µF 0603) + `C18` (1.0 µF 0402) tại `U2.5`; `C1` (10 µF 0603) + `C2..C5` (4 × 100 nF 0402) sát các chân `VDD` của `U1`; `C19, C20` (2 × 100 nF 0402) sát `U3.6, U3.8`.
- [x] **Chân Regulator nội `DECD`, `DECA`, `DECRF` & Switcher `DCC`:**
  - `U1.46` (`DCC`) khai báo `Power Output` (hoặc `Passive`), nối trực tiếp `L1.1` (`4.7 µH`, `Passive`) -> `L1.2` -> `U1.45` (`DECD`, `Passive`) -> `C9` (`2.2 µF` xuống `GND`).
  - `FB1` (`120 Ω @ 100 MHz`) nối `DECD` với `DEC_RF_A` (`U1.43` `DECA` + `U1.33` `DECRF`, cả 2 khai báo `Passive`), lọc bằng `C6` (`2.2 µF`) + `C7` (`10 nF` sát Pin 43) + `C8` (`10 nF` sát Pin 33). Không bị lỗi ERC "Floating Power" hay "Unconnected Power Pin".
- [x] **Tương thích Điện áp & Dropout của `TPS7A0230PDBVR` (`U2`):**
  - `U2.1` (`IN`) và `U2.3` (`EN`) cùng nối net `VBAT_IN` (tạo từ `VBAT_PROT` qua `FB2`, lọc bằng `C15 = 10 µF` + `C16 = 1.0 µF`).
  - Điện áp sụt áp (Dropout $V_{DO}$) của `TPS7A0230PDBVR` khoảng **50–110 mV** ở tải đỉnh BLE TX 50–100 mA (tối đa 205–270 mV ở 200 mA). Khi pin Li-Po giảm xuống dưới ~3.1 V, `VDD` bám theo $V_{BAT} - V_{DO}$ xuống ngưỡng cắt pin 3.0 V (~2.89–2.95 V trên `VDD`), vẫn cao hơn rất nhiều so với ngưỡng tối thiểu của `nRF54L15` (1.70 V) và `BME280` (1.71 V).
- [x] **Cấu hình `SAADC` & `nRF54L15` Rev 1 Errata Anomaly `[100]`:**
  - `U1.7` (`P1.06/AIN2`) đo `VBAT_ADC`: `SAADC` dùng tham chiếu nội $V_{REF} = 0.9\text{ V}$, dải đo single-ended toàn thang $V_{FS} = 0.5 \times V_{REF} / \text{GAIN}$.
  - Firmware **BẮT BUỘC chọn `GAIN = 1/4`** ($V_{FS} = 1.800\text{ V}$) thay vì `GAIN = 1/3` ($V_{FS} = 1.350\text{ V}$) vì điện áp cầu phân áp ở pin đầy 4.2 V + sai số 1% lên tới **$1.361\text{ V}$** (sẽ bị bão hòa/clipping nếu dùng `1/3`).
  - **Errata `[100]` (Rev 1 `QFAA-B00`):** Khi POR và trong suốt thời gian `nRESET` bị giữ thấp, cụm chân `P1.04–P1.07` bị nối tắt nội xuống `GND`, làm xả tụ `C14` và kéo dòng ~1.3 mA qua `R2`/`R3` khi nhấn giữ `SW1`. Firmware **BẮT BUỘC đợi `>= 100 ms`** ($> 3\tau$, với $\tau \approx 32\text{ ms}$) sau khi nhả reset mới khởi tạo `TWIM` (I2C) hoặc lấy mẫu `SAADC` `VBAT_ADC`.
- [x] **Kiểm tra ERC cho `SWDIO`, `SWDCLK`, `nRESET`, `LED_D2_A` & `I2C`:**
  - `U1.25` (`SWDIO`, `Bidirectional`) -> `J2.2`; `U1.26` (`SWDCLK`, `Input`) -> `J2.4` (`Passive` trên connector `J2`).
  - `U1.30` (`nRESET`, `Input`) -> `MCU_nRESET` -> `C13` (`3.9 pF` xuống `GND`) + `R1` (`1 kΩ`) -> `nRESET` -> `SW1.1` + `J2.3`.
  - `U1.11` (`P2.00`) -> `LED_STATUS` -> `R6` (`2.2 kΩ`) -> net tường minh **`LED_D2_A`** -> `D2.2` (Anode), `D2.1` (Cathode) -> `GND`.
  - `I2C_SDA` (`U1.6`, `U3.3`, `R2`) và `I2C_SCL` (`U1.5`, `U3.4`, `R3`) dùng đúng chân Clock chuyên dụng `P1.04` cho `SCL`, tránh hoàn toàn `P1.02`/`P1.03` (NFC) và `P1.09`–`P1.12`.
- [x] **Kiểm tra Đồng bộ Symbol vs Footprint của `J1` (`SM02B-SRSS-TB(LF)(SN)`):**
  - Footprint `JST_SH_SM02B-SRSS-TB_1x02-1MP_P1.00mm_Horizontal` có 2 pad SMD cơ khí không đánh số (`MP`, `net=""` thả nổi), trong khi Schematic Symbol `JST_SH_2P` chỉ khai báo **2 chân điện (`1`, `2`)** để đạt 0 lỗi ERC/ECO unmatched pin.
  - **Bắt buộc** vẽ ký hiệu cực tính `+` (cạnh Pin 1 `VBAT_RAW`) và `-` (cạnh Pin 2 `GND`) trên lớp Top Silkscreen vì cáp pin Li-Po JST-SH bán sẵn trên thị trường có thể đảo ngược cực giữa các nhà cung cấp.
- [x] **Kiểm tra Toàn vẹn Danh sách Net, Designator & Assembly Variant `PCBA`:**
  - Đủ 50 Designator (`46` linh kiện `Fitted` + `4` `Not Fitted` trong Variant **`PCBA`**: `C_PI1, C_PI2, J2, TP1`).
  - Không có single-pin net ngoài 27 vị trí đã gắn `No ERC` (`24` GPIO không dùng + `U2.4` + `E1.2` + `J2.6`); tổng `27` nets hoạt động khớp 100% giữa `SchDoc` và `PcbDoc`.
  - Các net đặt `DNP` (`C_PI1`, `C_PI2`) có chân nối song song giữa `ANT_50R`/`ANT_FEED` và `GND` nên không làm hở mạch đường RF chính (`L_PI1 = 0 Ω` nối tiếp).

---

## 3. Giải trình Tính toán & Lựa chọn Phương án Kỹ thuật

### 3.1 Lựa chọn Antenna 2.4 GHz: Johanson `2450AT18A100` vs PCB Inverted-F Antenna (IFA)

Trên bo mạch siêu nhỏ **25 × 35 mm (diện tích tổng $875\text{ mm}^2$)**:

| Thông số đánh giá | PCB Inverted-F Antenna (IFA, chuẩn Nordic Ref) | Chip Antenna Johanson `2450AT18A100` (`2450AT18A0100001E`) |
| :--- | :--- | :--- |
| **Kích thước vùng Keepout đồng** | Cần dải bức xạ ~15 × 6 mm + khoảng cách ground clearance 3–5 mm $\Rightarrow$ chiếm **~20 × 9 mm ($\approx 180\text{ mm}^2$, chiếm 20.6% diện tích bo)** | Thân gốm 1206 (**3.2 × 1.6 × 1.3 mm**); vùng keepout góc bo chỉ **~6.5 × 13.5 mm ($\approx 87.8\text{ mm}^2$, chiếm 10.0% diện tích bo)** |
| **Độ nhạy với kích thước GND Plane** | Thiết kế tham chiếu Nordic đòi hỏi mặt phẳng GND $\ge 30 \times 30\text{ mm}$. Bề rộng bo chỉ **25 mm** làm lệch tần số cộng hưởng >150 MHz và giảm băng thông mạnh | Có thể tinh chỉnh (tune) dễ dàng để bù mặt đất hẹp 25 × 35 mm thông qua mạng Pi-matching 3 phần tử 0402 (`C_PI1`, `L_PI1`, `C_PI2`) |
| **Hiệu năng RF (2.4–2.5 GHz)** | Tốt (~0 đến +2 dBi) trên bo DK lớn, nhưng suy giảm nghiêm trọng trên bo 25 mm | Peak Gain **+0.5 dBi**, Avg Gain **-0.5 dBi**, hiệu suất bức xạ **~74–76%**, băng thông 100 MHz (2400–2500 MHz), VSWR < 2:1 |
| **Chi phí BOM & Lắp ráp** | $0.00 (đồng PCB) | ~$0.35–$0.55 (gắn SMD 1206 tiêu chuẩn) |

**Kết luận lựa chọn:** **Chọn Chip Antenna Johanson `2450AT18A100` (`E1`)**. Phương án này tiết kiệm **~92 mm²** diện tích quý giá trên bo 25 × 35 mm (giải phóng không gian đặt pin Li-Po JST-SH, cảm biến `BME280` cần cách ly nhiệt và khối nguồn), đồng thời đảm bảo cộng hưởng ổn định ở băng tần 2.4 GHz sau khi tinh chỉnh bằng mạng Pi-matching 0402.

---

### 3.2 Lựa chọn Cổng Nạp/Debug SWD: Tag-Connect `TC2030-CTX` vs Header 1.27 mm 10-Pin Cortex Debug

| Thông số đánh giá | Header 1.27 mm 2×5 Cortex Debug SMT | Tag-Connect `TC2030-CTX` (6-Pin Plug-of-Nails) |
| :--- | :--- | :--- |
| **Diện tích PCB chiếm dụng** | ~6.1 × 6.0 mm (**36.6 mm²** + vùng courtyard giữ đầu cắm) | ~9.9 × 3.3 mm bản có chân định vị (**32.7 mm²**; cụm pad tín hiệu chỉ 5.08 × 2.54 mm) |
| **Chiều cao cơ khí (Z-Height)** | **~5.0 mm** vỏ nhựa nhô cao khỏi mặt PCB | **0.0 mm** (chỉ gồm pad đồng mạ ENIG + 3 lỗ định vị không mạ, không có linh kiện hàn) |
| **Chi phí BOM & Hàn PCBA** | ~$0.75–$1.50/bo + chi phí gắp/hàn SMD | **$0.00/bo** (linh kiện DNP hoàn toàn trên PCBA) |
| **Số chân & Tính tương thích** | 10 chân (dư nhiều chân dự phòng không dùng) | Vừa khít 6 chân: `1=VDD`, `2=SWDIO`, `3=nRESET`, `4=SWDCLK`, `5=GND`, `6=NC` — cắm trực tiếp J-Link / nRF54L15-DK |

**Kết luận lựa chọn:** **Chọn Tag-Connect `TC2030-CTX` (`J2`)**. Với node cảm biến nhỏ gọn 25 × 35 mm, việc loại bỏ hoàn toàn chiều cao 5 mm và chi phí đầu nối trên mỗi bo sản xuất giúp giảm kích thước vỏ hộp, tối ưu chi phí PCBA mà vẫn giữ đầy đủ 5 tín hiệu SWD bắt buộc (`VDD`, `SWDIO`, `nRESET`, `SWDCLK`, `GND`).

---

### 3.3 Tính toán Tụ Tải Dao động (HFXO 32 MHz & LFXO 32.768 kHz) và Mạch Đo Pin

#### A. HFXO 32 MHz (`XC1` Pin 34, `XC2` Pin 35) — Tụ tải nội (`INTCAP`)
- Công thức tụ tải tương đương với tụ nội lập trình được trên `nRF54L15`:
  $$C_L = \frac{C_{INT}}{2} + C_{pcb}$$
  Trong đó `XOSC32M.CONFIG.INTCAP` cho phép chỉnh từ $4.0\text{ pF}$ đến $17.0\text{ pF}$ với bước $0.25\text{ pF}$.
- Thạch anh `Y1` (`ECS-320-8-37B2-CKM-TR`, 2016 4-pin, ±10 ppm) yêu cầu $C_L = 8.0\text{ pF}$. Với tụ ký sinh PCB $C_{pcb} \approx 1.0\text{–}1.5\text{ pF}$:
  $$C_{INT} = 2 \times (C_L - C_{pcb}) \approx 2 \times (8.0 - 1.25) = 13.5\text{ pF}$$
  Giá trị $13.5\text{ pF}$ nằm chính giữa dải điều chỉnh $4.0\text{–}17.0\text{ pF}$ của `nRF54L15`.
- **Quyết định:** Dùng **tụ tải nội (`load-capacitors = "internal"`)**, không gắn tụ tải ngoài trên `XC1`/`XC2`, giúp tiết kiệm 2 linh kiện 0402, giảm sai số tần số BLE xuống < ±10 ppm bằng cách hiệu chuẩn phần mềm.

#### B. LFXO 32.768 kHz (`XL1` Pin 1, `XL2` Pin 2) — Tụ tải ngoài `15 pF`
- Tuân thủ yêu cầu R1 gắn 2 tụ tải ngoài `C_XL1`, `C_XL2` cho thạch anh `Y2` (`ABS06-32.768KHZ-9-T`, 2012 2-pin, $C_L = 9.0\text{ pF}$):
  $$C_L = \frac{C_{XL1} \cdot C_{XL2}}{C_{XL1} + C_{XL2}} + C_{stray}$$
- Chọn `C_XL1 = C_XL2 = 15 pF` (0402 C0G 5%), với tụ ký sinh chân chip + đường mạch $C_{stray} \approx 1.5\text{ pF}$:
  $$C_L = \frac{15 \times 15}{15 + 15} + 1.5 = 7.5 + 1.5 = 9.0\text{ pF}$$
- Khớp chính xác $C_L = 9.0\text{ pF}$ của `Y2`. Firmware bắt buộc cấu hình `&lfxo { load-capacitors = "external"; }` để không bật song song tụ nội gây lệch tần số RTC.

#### C. Mạch Phân áp Đo Pin (`R4 = 1.0 MΩ`, `R5 = 470 kΩ`, `C14 = 100 nF`) & `SAADC`
1. **Dòng tiêu thụ tĩnh liên tục của cầu phân áp:**
   $$I_{div,\max} = \frac{V_{BAT,\max}}{R_4 + R_5} = \frac{4.2\text{ V}}{1.0\text{ M}\Omega + 0.47\text{ M}\Omega} = \frac{4.2}{1.47 \times 10^6} \approx 2.86\,\mu\text{A}$$
   Ở mức trung bình 3.7 V: $I_{div} \approx 2.52\,\mu\text{A}$ (chấp nhận được với pin Li-Po mà không cần MOSFET đóng cắt thêm).
2. **Dải điện áp ngõ vào `VBAT_ADC` (`U1.7`):**
   - Tỷ lệ phân áp danh định:
     $$k = \frac{R_5}{R_4 + R_5} = \frac{470\text{ k}\Omega}{1000\text{ k}\Omega + 470\text{ k}\Omega} = 0.31973$$
   - Ở $V_{BAT} = 3.0\text{ V}$ (cạn pin): $V_{ADC} = 3.0 \times 0.31973 = 0.959\text{ V}$.
   - Ở $V_{BAT} = 4.2\text{ V}$ (đầy pin): $V_{ADC} = 4.2 \times 0.31973 = 1.343\text{ V}$.
   - Trường hợp xấu nhất sai số điện trở ±1% ($R_4 = 0.99\text{ M}\Omega$, $R_5 = 474.7\text{ k}\Omega$):
     $$V_{ADC,\text{worst}} = 4.2 \times \frac{474.7}{990 + 474.7} = 1.361\text{ V}$$
   - Vì $V_{ADC,\text{worst}} = 1.361\text{ V} > 1.350\text{ V}$ (ngưỡng toàn thang của `GAIN = 1/3`), firmware **bắt buộc dùng `GAIN = 1/4`** ($V_{FS} = 1.800\text{ V}$, độ phân giải 12-bit $\approx 0.44\text{ mV/LSB}$ trên ADC, tương đương $\sim 1.37\text{ mV/LSB}$ quy đổi về $V_{BAT}$).
3. **Tính toán tụ tích điện `C14 = 100 nF` (0402 X7R):**
   - Trở kháng nguồn tương đương (Thevenin) nhìn từ `U1.7`:
     $$R_{th} = R_4 \parallel R_5 = \frac{1000\text{ k}\Omega \times 470\text{ k}\Omega}{1470\text{ k}\Omega} \approx 319.7\text{ k}\Omega$$
   - Với `C14 = 100 nF`: hằng số thời gian $\tau = R_{th} \cdot C_{14} = 319.7\text{ k}\Omega \times 100\text{ nF} \approx 32.0\text{ ms}$, tương ứng tần số cắt bộ lọc thông thấp:
     $$f_c = \frac{1}{2\pi R_{th} C_{14}} \approx 4.98\text{ Hz}$$
   - Dung lượng tụ tích điện `100 nF` lớn gấp hàng chục nghìn lần tụ lấy mẫu nội của `SAADC` (~vài pF), đảm bảo sụt áp trong pha acquisition (`t_acq` 10–40 µs) nhỏ hơn $0.1\text{ LSB}$ khi lấy mẫu ở tần số thấp ($\le 1\text{ Hz}$).
   - Sau POR / nhả `SW1`, tụ `C14` cần $3\tau \approx 96\text{ ms}$ để nạp đạt 95% điện áp ổn định (và hồi phục sau Errata `[100]`), do đó yêu cầu trễ khởi tạo firmware **`>= 100 ms`**.
