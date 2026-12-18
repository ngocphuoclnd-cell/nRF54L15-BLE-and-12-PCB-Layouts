# Checklist Xuất Hồ sơ Sản xuất PCBA (`OutJob`) — Altium Designer 26

**Dự án:** `exercise.PrjPcb` (`exercise.PcbDoc`, `exercise.SchDoc`)  
**Ngày xuất & Xác thực đồng bộ:** `2026-12-09` (`Fabrication_Outputs` `5:46:50–5:46:51 PM`; `Documentation_PDF` `5:55:55 PM`; 5× PNGs `5:56–5:57 PM`)  
**Tệp cấu hình xuất tự động:** `d:\Altium26\12Layout_PCB\exercise\exercise.OutJob`  
**Thư mục đầu ra mặc định:** `d:\Altium26\12Layout_PCB\exercise\Project Outputs for exercise\`  
**Thông số đặt mạch chuẩn (JLCPCB / PCBWay / Nhà máy SMT):** 4 lớp FR-4, dày `1.6 mm` (`JLC04161H-7628`), kích thước `25.0 × 35.0 mm` (`R = 1.5 mm`), hoàn thiện bề mặt **ENIG** (cần thiết cho chân QFN pitch `0.4 mm` & pad tiếp xúc Tag-Connect `J2`), khe khoét nhiệt `0.80 mm` quanh `U3`.

---

## 0. Chuẩn bị Trước khi Xuất (`Pre-Flight`)

- [x] Mở `d:\Altium26\12Layout_PCB\exercise\exercise.PrjPcb` trong **Altium Designer 26** (đã cấu hình Assembly Variant **`PCBA`**: `C_PI1, C_PI2, J2, TP1` = `Not Fitted`).
- [x] Mở `exercise.PcbDoc` → chạy **Tools → Polygon Pours → Repour All** để đảm bảo toàn bộ 4 lớp đồng (`L1 GND`, `L2 GND`, `L3 VDD`, `L4 GND`) được đổ mới nhất (`0` slivers, `0` flagged).
- [x] Chạy **Tools → Design Rule Check (Batch DRC)** → xác nhận **`0 Warnings, 0 Rule Violations`**, **`0 Un-Routed Nets`**, `check_routing` `clean: true`, `check_silkscreen` `needs_attention_count = 0`, lưu `exercise.PcbDoc`.
- [x] Cấu hình và kiểm tra tệp **`exercise.OutJob`** (`Pick Place` gắn Variant `PCBA`, `Bill of Materials` giữ `[No Variations]`, `Mechanical 1` bỏ khỏi `AddToAllPlots`, tắt `Keep-Out Layer` rỗng).

---

## 1. Hạng mục 1: Xuất Gerber RS-274X / Gerber X2 (`Fabrication Outputs`)

Trong `exercise.OutJob`, mục **Fabrication Outputs → Gerber Files** (hoặc **Gerber X2 Files**):

- [x] **Cấu hình `Gerber Files` đã xác thực trên `exercise.OutJob`** (Document: `exercise.PcbDoc`):
  1. **Tab General:**
     - **Units:** `Millimeters` (**Metric**).
     - **Format:** `4:4` (độ phân giải `0.0001 mm` cho pad QFN `0.4 mm` & khe `0.80 mm`).
  2. **Tab Layers — Đủ các lớp bắt buộc của mạch 4 lớp (không sinh `.GKO` rỗng):**
     - `Top Layer` (`.GTL`) — Tín hiệu & đường CPWG 50 Ω (`W = 0.320 mm`, khe hở thực tế `0.400 mm`; `72,467` bytes, `D01=2565`, `D03=293`, `G36=66`)
     - `Mid Layer 1` (`L2_GND`, `.G1`) — Mặt phẳng Solid GND
     - `Mid Layer 2` (`L3_VDD`, `.G2`) — Mặt phẳng VDD `+3.0 V`
     - `Bottom Layer` (`.GBL`) — Tín hiệu phụ & phủ đồng GND
     - `Top Paste` (`.GTP`) & `Bottom Paste` (`.GBP`) — `exercise.GTP` xác nhận **`172` flashes** (`156` pad SMD trên Top + `16` đảo `Top Paste` `Fill` `0.45×0.45 mm` chia `4×4` trên EPAD #49 của `U1`; `C_PI1/C_PI2` giữ paste phục vụ cân chỉnh VNA; **`0` paste flash** trên `J2` & `TP1` nhờ `PasteMaskExpansion_NoPaste_J2_TP1 = -50 mil`).
     - `Top Solder` (`.GTS`) & `Bottom Solder` (`.GBS`) — Áp dụng **Bottom-only Solder Mask Tenting** trên tất cả `126` via: `.GTS = 293` flashes (mặt trên mở via) và **`.GBS = 3` flashes** (chỉ `3` lỗ NPTH của `J2`, `0` via mở mặt đáy giúp chống hút thiếc qua thermal via EPAD #49).
     - `Top Overlay` (`.GTO`) — In lụa Designator (`939` draws), dấu Pin 1 (`U1, U2, U3, Y1, D1`), cực tính **`+` / `-`** cạnh `J1`, `C20` gọn trong đảo nhiệt `U3`.
     - `Bottom Overlay` (`.GBO`) — Có mặt trong bộ Gerber (trống, `0` draws).
     - `Mechanical 1` (`.GM1`) — Bật trong `Plot.Set` (`16908289~1`) và **đã bỏ khỏi `AddToAllPlots.Set`** để không vẽ trùng nét sang mọi lớp đồng; chứa biên bo `25.0 × 35.0 mm` (`R = 1.5 mm`) + đường bao khe khoét chữ L `0.80 mm` quanh `U3` (**`46` draws**, không lặp).
     - `Profile` (`.GM`) — `PlotBoardProfile=True` xuất đầy đủ đường bao bo mạch và vùng khoét chữ L (`14` draws + `1` `G36` cutout).
     - `Keep-Out Layer` (`16973837`) — **Đã bỏ tích khỏi `Plot.Set`** nên **không sinh tệp `.GKO` rỗng**.
     - **Mirror:** Tắt (`Unchecked`) cho tất cả các lớp.
  3. **Tab Drill Drawing:** Giữ tắt (`Unchecked`) để không trộn bảng lỗ khoan vào file đồng; xuất riêng qua NC Drill.
  4. **Tab Apertures:** Chọn **Embedded apertures (RS274X)**.
  5. **Tab Advanced:**
     - **Film Size:** Đủ lớn (mặc định `2500 × 2000 mm`).
     - **Leading/Trailing Zeroes:** `Suppress leading zeroes`.
     - **Position on Film:** **`Reference to relative origin`** (khớp gốc `(0,0)` góc dưới-trái của bo `25 × 35 mm`).
- [x] **Kiểm tra chéo file Gerber đã xuất (`12/9/2026 5:46:50 PM`):**
  - [x] Vùng Antenna `E1` (`X = 12.50..25.00, Y = 27.00..35.00 mm`) trống hoàn toàn đồng trên cả 4 lớp `GTL/G1/G2/GBL` (chỉ có 2 pad `E1` và đường feed trên `GTL`).
  - [x] Khe chữ L `0.80 mm` quanh `U3` hiện rõ và trùng khớp giữa `.GM1` (`46` draws) và `.GM` Profile; không tồn tại `.GKO`.
  - [x] `.GTL` (`72,467` bytes, `D01=2565`, `D03=293`, khe hở CPWG `0.400 mm` quanh `ANT_50R`/`ANT_FEED`), `.GTP = 172` flashes (`156` SMD + `16` EPAD islands), `.GTS = 293` flashes, `.GBS = 3` flashes (`J2` NPTH only).
  - [x] Trên `.GTO`, chữ `+` (cạnh Pin 1) và `-` (cạnh Pin 2) của `J1` rõ nét, không đè lên pad mở thiếc (`SilkToSolderMask = 4 mil`, `SilkToSilk = 4 mil`).

*(Lưu ý nếu xuất **Gerber X2**: Chọn `Fabrication Outputs → Gerber X2 Files`, thiết lập Metric `4:5`, Reference to Relative Origin, tích chọn đủ 4 lớp đồng + Mask/Paste/Overlay + `Profile` / `Mechanical 1` để đính kèm thuộc tính từng lớp theo chuẩn IPC-2581/X2.)*

---

## 2. Hạng mục 2: Xuất NC Drill (`Excellon 2:4 Metric`)

Trong `exercise.OutJob`, mục **Fabrication Outputs → NC Drill Files**:

- [x] **Cấu hình `NC Drill Files` đã xác thực (`12/9/2026 5:46:50 PM`)**:
  1. **Units:** `Millimeters` (**Metric**).
  2. **Format:** `2:4` (`METRIC,TZ`, độ phân giải `0.0001 mm` khớp Gerber `4:4`).
  3. **Leading/Trailing Zeroes:** `Suppress leading zeroes`.
  4. **Coordinate Positions:** **`Reference to relative origin`** (trùng khớp 100% với Origin của Gerber).
  5. **Other Options:**
     - [x] **`Generate separate NC Drill files for plated & non-plated holes`** (`True`): Tách riêng **`exercise-Plated.TXT`** (`126` lỗ via `0.2002 mm` / `0.20 mm` PTH) và **`exercise-NonPlated.TXT`** (**`3` lỗ định vị `0.9910 mm` / `0.991 mm` NPTH** của `J2` trên `Multi Layer`) — tổng cộng **`129` lỗ** (xem `NC Drill\exercise.DRR`).
     - [x] Tắt `Generate EIA binary drill file` (`False`).
- [x] **Kiểm tra chéo file NC Drill:**
  - [x] `NC Drill\exercise-Plated.TXT` (`126` lỗ `T01F00S00C0.2002`) và `NC Drill\exercise-NonPlated.TXT` (`3` lỗ `T02F00S00C0.9910`) khớp chính xác với lưới `5 × 5` via EPAD #49 của `U1`, các via stitching CPWG/viền bo, và `3` lỗ định vị NPTH của `J2`.

---

## 3. Hạng mục 3: Xuất Pick & Place (`Centroid CSV`)

Trong `exercise.OutJob`, mục **Assembly Outputs → Generates pick and place files**:

- [x] **Cấu hình `Generates pick and place files` gắn trực tiếp Assembly Variant `PCBA`** (`OutputVariantName3=PCBA` trong `exercise.OutJob`):
  1. **Format:** **`CSV`** (`GenerateCSVFormat=True`, tệp xuất: `Project Outputs for exercise\Pick Place\Pick Place for exercise(PCBA).csv`).
  2. **Units:** `Metric` (`mm`).
  3. **Origin:** **`Relative`** (tâm tọa độ `(0,0)` là góc dưới-trái bo mạch).
  4. **Các cột dữ liệu xuất (Columns):** `Designator`, `Comment`, `Layer`, `Footprint`, `Center-X(mm)`, `Center-Y(mm)`, `Rotation`, `Description`.
  5. **Lọc tự động theo Variant `PCBA` (`46` dòng SMT thực tế):** Altium tự động loại bỏ **`4` Designator `Not Fitted` (`DNP`)**:
     - **`C_PI1`**, **`C_PI2`** (tụ Pi-matching `DNP`, để trống pad cho tinh chỉnh VNA sau).
     - **`J2`** (`TC2030-CTX`, chỉ là pad đồng + 3 lỗ NPTH trên PCB, không có linh kiện hàn).
     - **`TP1`** (`UART_TX`, chỉ là pad đồng `Ø1.0 mm`, không có linh kiện hàn).
- [x] **Kiểm tra danh sách `46` linh kiện & góc xoay trên `Pick Place for exercise(PCBA).csv`:**
  - [x] Xác nhận đúng **`46` dòng dữ liệu SMD** (`U1`, `U2`, `U3`, `E1`, `Y1`, `Y2`, `J1`, `Q1`, `D1`, `D2`, `SW1`, `L1–L4`, `L_PI1`, `FB1–FB2`, `C1–C20`, `C_XL1–C_XL2`, `R1–R6`).
  - [x] Đối chiếu góc xoay & Pin 1: `U1` (`90°`), `U2` (`0°`), `U3` (`0°`), `D1` (`0°`), `D2` (`90°`), `Q1` (`0°`), `J1` (`270°`, hướng đầu cắm ra cạnh `X = 0`), `Y1` (`180°`), `Y2` (`0°`), `E1` (`0°`).
  - [x] *Ghi chú tọa độ `Center-X` của `J1` trong CPL:* `Pick Place for exercise(PCBA).csv` xuất `Center-X = 3.3500 mm, Center-Y = 3.3500 mm` (tâm bounding box pad/tab của footprint `J1`) trong khi gốc đặt footprint trong `PcbDoc` là `X = 3.2000 mm, Y = 3.3500 mm` (độ lệch `+0.15 mm` do hình học pad tín hiệu và 2 pad cơ khí `MP` bất đối xứng). Đây là hành vi chuẩn của Altium Pick & Place.

---

## 4. Hạng mục 4: Xuất BOM (`Bill of Materials`)

Trong `exercise.OutJob`, mục **Report Outputs → Bill of Materials**:

- [x] **Cấu hình `Bill of Materials` trên `[No Variations]`** (`OutputVariantName4=[No Variations]`, Data Source: `exercise.SchDoc`):
  1. **Columns (Đúng 9 cột theo `VisibleOrder` trong `exercise.OutJob`):**
     - `Designator`, `Quantity`, `Name` (`Comment`), `Description`, `Footprint`, `Manufacturer`, `MPN`, `Package`, `DNP` (`C_PI1, C_PI2, J2, TP1` = `DNP`).
  2. **Grouping (Gom nhóm):** Theo `MPN`, `Comment` và `Footprint` (`L3, L4`; `C1, C15, C17`; `C2..C5, C14, C19, C20`; `R2, R3`, v.v.).
  3. **Sorting:** Sắp xếp theo `Designator` tăng dần.
  4. **Export Options:** `CSV (Comma Delimited) (*.csv)` (`BatchMode=0` → `BOM\Bill of Materials-exercise.csv`, `12/9/2026 5:46:51 PM`).
- [x] **Đồng bộ 100% giữa `BOM\Bill of Materials-exercise.csv` và `exercise\docs\BOM.csv`:**
  - [x] Tổng cộng **`35` dòng nhóm linh kiện** đại diện cho đủ **`50` tổng số lượng (`Quantity`)** (`46` linh kiện hàn SMT + **`4` mục đánh dấu `DNP`**: `C_PI1, C_PI2, J2, TP1`).
  - [x] Xác nhận đúng mã `MPN` trọng yếu: `nRF54L15-QFAA-R`, `TPS7A0230PDBVR`, `BME280`, `2450AT18A0100001E`, `ECS-320-8-37B2-CKM-TR`, `ABS06-32.768KHZ-9-T`, `SM02B-SRSS-TB(LF)(SN)`, `DMG2305UX-7`, `ESD5Z5.0T1G`, `LQM18PN4R7MFRL`, `LQG15HS2N7B02D`, `LQG15HS3N6B02D`.

---

## 5. Thực thi Xuất Hàng loạt từ `exercise.OutJob` & Kiểm tra Cuối (Pre-Submission)

### 5.1 Danh mục Tệp Đầu ra đã Sinh mới & Đồng bộ từ `exercise.OutJob` (`2026-12-09`)
1. Container **`Fabrication_Outputs`** (`12/9/2026 5:46:50–5:46:51 PM`) và **`Documentation_PDF`** (`12/9/2026 5:55:55 PM`) đã chạy hoàn tất không lỗi, toàn bộ tệp mới hơn `exercise.PcbDoc` (`5:45:49 PM`) & `exercise.SchDoc` (`5:21:34 PM`):
   - `Project Outputs for exercise\Gerber\` (`exercise.GTL` [`72,467` bytes, `D01=2565`, `D03=293`, `0.400 mm` CPWG], `exercise.G1`, `exercise.G2`, `exercise.GBL`, `exercise.GTS` [`293` flashes], `exercise.GBS` [`3` flashes — `J2` NPTH only], `exercise.GTP` [`172` flashes = `156` SMD + `16` EPAD islands], `exercise.GBP`, `exercise.GTO`, `exercise.GBO`, `exercise.GM1` [`46` draws — viền bo + khe `U3` không trùng lặp], `exercise.GM` [`Profile`], `exercise.EXTREP`, `exercise.REP`, `exercise.RUL`, `exercise.apr`, `exercise-macro.APR_LIB`; **không có `.GKO`**).
   - `Project Outputs for exercise\NC Drill\` (`exercise-Plated.TXT` [`126` PTH `0.2002 mm`], `exercise-NonPlated.TXT` [`3` NPTH `0.9910 mm` cho `J2`], `exercise.DRR` [`129` tổng lỗ], `exercise.LDP`).
   - `Project Outputs for exercise\Pick Place\` (`Pick Place for exercise(PCBA).csv` [`46` dòng gắn SMT theo Variant `PCBA`, đã loại `C_PI1, C_PI2, J2, TP1`]).
   - `Project Outputs for exercise\BOM\` (`Bill of Materials-exercise.csv` [`35` dòng nhóm / `50` tổng số lượng, `4` mục `DNP`, `9` cột] — đồng bộ 1:1 với `docs\BOM.csv`).
   - `docs\exercise_Schematic.PDF` (`12/9/2026 5:55:55 PM`) và `5×` ảnh kiểm tra mới trong `docs\images\` (`pcb_top_2d.png`, `pcb_bottom_2d.png`, `pcb_3d.png`, `pcb_rf_antenna_zoom.png`, `pcb_bme280_thermal_zoom.png`, `12/9/2026 5:56:24–5:57:15 PM`).

### 5.2 Checklist Kiểm tra Chéo Trước khi Gửi Nhà máy (Pre-Submission)

- [x] **Đóng gói Gerber + Drill:** Nén toàn bộ file Gerber (`Gerber\exercise.GTL/.G1/.G2/.GBL/.GTS/.GBS/.GTP/.GBP/.GTO/.GBO/.GM1/.GM`) và cả 2 file NC Drill (`NC Drill\exercise-Plated.TXT` + `NC Drill\exercise-NonPlated.TXT`) vào 1 tệp `.zip` duy nhất (ví dụ `exercise_Gerber_Drill.zip`).
- [x] **Thông số đặt mạch PCB (PCB Fabrication Order):**
  - Layer Count: **4 Layers**, Dimensions: **`25.0 × 35.0 mm`** (`R = 1.5 mm`).
  - Thickness: **`1.6 mm`**, Impedance Control / Stackup: **`JLC04161H-7628`** (đường RF CPWG `W = 0.320 mm, G = 0.400 mm` trên `Top Layer` tham chiếu `L2`).
  - Surface Finish: **ENIG** (Electroless Nickel Immersion Gold).
  - Min Via Hole / Dia: **`0.20 mm / 0.45 mm`** (Bottom-only Solder Mask Tenting cho toàn bộ `126` via + EPAD #49 chia `16` đảo `Top Paste` `0.45×0.45 mm`, không yêu cầu VIPPO trả phí).
  - Internal Cutout: Khe cắt chữ L `0.80 mm` quanh `U3` (`BME280`) thể hiện đầy đủ trên cả `Mechanical 1` (`.GM1`) và `Profile` (`.GM`).
- [x] **Kiểm tra bộ lắp ráp PCBA:** Tải lên bộ `exercise_Gerber_Drill.zip`, `Pick Place\Pick Place for exercise(PCBA).csv` (`46` linh kiện `Fitted`) và `BOM\Bill of Materials-exercise.csv` (`35` dòng nhóm / `50` linh kiện, đánh dấu rõ `4` mục `DNP`: `C_PI1, C_PI2, J2, TP1`); kiểm tra trực quan 3D SMT Preview khớp hoàn toàn trước khi đặt hàng.
