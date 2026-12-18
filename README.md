# Bộ 12 Thiết kế Layout PCB Phần cứng Nhúng & IoT (Trọng tâm: Node BLE 2.4 GHz `nRF54L15`)

> **Tác giả:** Lâm Ngọc Phước — Sinh viên ngành Kỹ thuật Máy tính (`MT25KTM2`), Trường Đại học Bách khoa – ĐHQG TP.HCM (HCMUT)  
> **Email:** `phuoc.lambk25@hcmut.edu.vn`  
> **Công cụ thiết kế:** Altium Designer 26  
> **Thời gian thực hiện:** 11/2026 – 12/2026

---

## 1. Dự án Trọng tâm: Node Cảm biến Môi trường BLE 2.4 GHz (`nRF54L15` & `BME280` — PCB 4 Lớp)

Thư mục chi tiết: [`01_nRF54L15_BLE_2.4GHz_Sensor_Node/`](01_nRF54L15_BLE_2.4GHz_Sensor_Node/)  
Báo cáo kỹ thuật chuyên sâu: [`PCB_LAYOUT_REPORT.md`](01_nRF54L15_BLE_2.4GHz_Sensor_Node/docs/PCB_LAYOUT_REPORT.md) | Sơ đồ nguyên lý PDF: [`exercise_Schematic.PDF`](01_nRF54L15_BLE_2.4GHz_Sensor_Node/docs/exercise_Schematic.PDF)

### Thông số Thiết kế Chính
| Hạng mục | Thông số kỹ thuật |
| :--- | :--- |
| **Vi điều khiển / RF SoC** | Nordic Semiconductor `nRF54L15-QFAA` (QFN-48 + EPAD #49) |
| **Cảm biến & Antenna** | Bosch `BME280` (LGA-8) & Johanson `2450AT18A100` (2.4 GHz Chip Antenna) |
| **Kích thước & Stackup** | `25.0 mm × 35.0 mm`, **4 lớp FR-4** (`1.6 mm`, stackup `JLC04161H-7628`: L1 Signal/RF – L2 Solid GND – L3 VDD Power – L4 Signal/GND) |
| **Đường truyền RF 2.4 GHz** | **CPWG 50 Ω** (khe hở đo thực `0.400–0.424 mm`, $Z_0 pprox 51.6\ \Omega$), Pi-matching network, vùng Keep-out 4 lớp cho Antenna & mảng Via Stitching chống EMI |
| **Kiến trúc Nguồn Siêu Tiết Kiệm** | Pin Li-Po 1 Cell → ESD `ESD5Z5.0T1G` → Khóa P-MOSFET chống ngược cực `DMG2305UX-7` (sụt áp `< 3 mV`) → LDO `TPS7A0230` (`+3.0 V`, dòng tĩnh **$I_Q = 25	ext{ nA}$**); lọc nhiễu Buck nội 8 MHz sang miền RF qua Ferrite Bead `FB1` |
| **Cách ly Nhiệt & Kiểm chứng** | Khe cắt chữ L cách ly nhiệt cho `BME280`; **0 lỗi ERC**, **0 lỗi & 0 cảnh báo DRC** trên toàn bộ 20 luật thiết kế; xuất hoàn chỉnh Gerber, NC Drill, BOM, Pick & Place (OutJob) |

### Hình ảnh Kiểm tra Thiết kế 2D / 3D thực tế

| Tổng thể PCB 3D (`148` 3D bodies) | Cận cảnh Khối RF 50 Ω & Antenna Keep-out |
| :---: | :---: |
| ![PCB 3D](01_nRF54L15_BLE_2.4GHz_Sensor_Node/docs/images/pcb_3d.png) | ![RF Antenna Zoom](01_nRF54L15_BLE_2.4GHz_Sensor_Node/docs/images/pcb_rf_antenna_zoom.png) |

| Mặt trên (Top Layer 2D) | Mặt dưới (Bottom Layer 2D) | Cận cảnh Đảo Cách nhiệt `BME280` |
| :---: | :---: | :---: |
| ![Top 2D](01_nRF54L15_BLE_2.4GHz_Sensor_Node/docs/images/pcb_top_2d.png) | ![Bottom 2D](01_nRF54L15_BLE_2.4GHz_Sensor_Node/docs/images/pcb_bottom_2d.png) | ![BME280 Thermal](01_nRF54L15_BLE_2.4GHz_Sensor_Node/docs/images/pcb_bme280_thermal_zoom.png) |

---

## 2. Danh mục Bộ 12 Thiết kế Layout PCB Thực hành trên Altium Designer

Báo cáo tổng hợp 50 trang (Sơ đồ nguyên lý, BOM, Layout 2D & 3D của 12 mạch):  
📄 [`Reports/Bao_Cao_12_Layout_Altium_PCB_Lam_Ngoc_Phuoc.pdf`](Reports/Bao_Cao_12_Layout_Altium_PCB_Lam_Ngoc_Phuoc.pdf)  
📄 Đề tài thiết kế Node BLE `nRF54L15`: [`Reports/De_Tai_nRF54L15_BLE_Sensor_Node.pdf`](Reports/De_Tai_nRF54L15_BLE_Sensor_Node.pdf)

| STT | Tên Thiết kế PCB | Nhóm chức năng / Linh kiện chính | Thư mục nguồn Altium |
| :-: | :--- | :--- | :--- |
| 1 | **Node Cảm biến Môi trường BLE 2.4 GHz (4 lớp)** | `nRF54L15-QFAA`, `BME280`, CPWG 50 Ω, `TPS7A0230` | [`01_nRF54L15_BLE_2.4GHz_Sensor_Node/`](01_nRF54L15_BLE_2.4GHz_Sensor_Node/) |
| 2 | **Module Giao tiếp CAN Bus** | `MCP2515` (SPI), `MCP2551`, thạch anh 16 MHz, trở 120 Ω | [`02_PCB_Modules/01_CAN_Bus_Module/`](02_PCB_Modules/01_CAN_Bus_Module/) |
| 3 | **Dual H-Bridge DC Motor Driver** | Mạch công suất điều khiển 2 động cơ DC đảo chiều | [`02_PCB_Modules/02_Dual_H_Bridge_DC_Motor_Driver/`](02_PCB_Modules/02_Dual_H_Bridge_DC_Motor_Driver/) |
| 4 | **Mạch Chuyển đổi USB to UART** | Cầu chuyển đổi giao tiếp USB – UART lập trình/debug | [`02_PCB_Modules/03_USB_to_UART_Converter/`](02_PCB_Modules/03_USB_to_UART_Converter/) |
| 5 | **Mạch Nguồn Buck DC-DC** | Bộ nguồn xung hạ áp hiệu suất cao | [`02_PCB_Modules/04_DC_DC_Buck_Converter/`](02_PCB_Modules/04_DC_DC_Buck_Converter/) |
| 6 | **Module Giao tiếp RS485** | Truyền thông công nghiệp vi sai chống nhiễu RS485 | [`02_PCB_Modules/05_RS485_Module/`](02_PCB_Modules/05_RS485_Module/) |
| 7 | **Mạch Nguồn LDO 3.3V** | Ổn áp tuyến tính nhiễu thấp 3.3 V | [`02_PCB_Modules/06_3V3_LDO_Linear_Regulator/`](02_PCB_Modules/06_3V3_LDO_Linear_Regulator/) |
| 8 | **Mạch Sạc Pin Li-ion 1 Cell** | Quản lý sạc & bảo vệ pin Lithium-ion 1S | [`02_PCB_Modules/07_Single_Cell_Li_ion_Charger/`](02_PCB_Modules/07_Single_Cell_Li_ion_Charger/) |
| 9 | **STM32F103 Development Board** | Bo phát triển vi điều khiển ARM Cortex-M3 `STM32F103` | [`02_PCB_Modules/08_STM32F103_Development_Board/`](02_PCB_Modules/08_STM32F103_Development_Board/) |
| 10 | **ESP32 IoT Sensor Board** | Bo mạch nút cảm biến Wi-Fi/BLE dùng `ESP32` | [`02_PCB_Modules/09_ESP32_IoT_Sensor_Board/`](02_PCB_Modules/09_ESP32_IoT_Sensor_Board/) |
| 11 | **Ethernet Controller Board** | Mạch giao tiếp mạng có dây Ethernet | [`02_PCB_Modules/10_Ethernet_Controller_Board/`](02_PCB_Modules/10_Ethernet_Controller_Board/) |
| 12 | **Module Mở rộng (PWM 16 kênh & LED Matrix 8×8)** | 16-Channel 12-bit PWM Controller & LED RGB Matrix 8×8 | [`02_PCB_Modules/11_16Ch_12bit_PWM_Controller/`](02_PCB_Modules/11_16Ch_12bit_PWM_Controller/) · [`12_LED_RGB_Matrix_8x8/`](02_PCB_Modules/12_LED_RGB_Matrix_8x8/) |

*(Ghi chú: Các thư mục lưu vết tự động `History/`, `__Previews/` và gói thư viện bên thứ ba `chipfc_altium_libs-master` đã được lọc khỏi repository theo chuẩn quản lý mã nguồn phần cứng; thư viện tự tạo `nRF54L15_Node.SchLib/.PcbLib` được lưu đầy đủ trong dự án).*
