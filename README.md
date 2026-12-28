
# Thiết kế hệ thống CRC Generator/Checker bằng VHDL trên FPGA Arty A7-35T

- **Kiến trúc Serial:** Thiết kế bộ tạo và kiểm tra CRC-8 theo phương pháp nối tiếp, xử lý lần lượt từng bit dữ liệu qua nhiều chu kỳ clock.
- **Kiến trúc Parallel:** Thiết kế bộ tạo và kiểm tra CRC-8 theo phương pháp song song, sử dụng mạng logic tổ hợp nhằm giảm số chu kỳ xử lý.
- **Error Injector:** Hỗ trợ kiểm thử các trường hợp không lỗi, lỗi một bit dữ liệu, lỗi một bit CRC và lỗi hai bit dữ liệu.
- Hệ thống đã được thiết kế RTL, mô phỏng, tổng hợp, Implementation và kiểm chứng thực tế trên kit FPGA Arty A7-35T bằng VIO và ILA.
- Các module thực hiện chức năng CRC được tự thiết kế bằng VHDL. IP VIO và ILA chỉ phục vụ điều khiển và quan sát tín hiệu.

## Video demo và báo cáo

- **Video demo sản phẩm trên FPGA:** [Xem video trên Google Drive](https://drive.google.com/file/d/1Yg_0bSar04xEr4yExXJVLwcRCnyaIl-r/view?usp=sharing)
- **Báo cáo Thực tập cơ sở 2 (PDF):** [Xem báo cáo PDF](./Bao_cao_TTCS2/%C4%90%E1%BB%93ng%20Th%E1%BB%8B%20Hi%E1%BB%81n%20-DT070216.pdf)
## Thông số kỹ thuật chính

| Thành phần | Giá trị |
|---|---|
| Kit FPGA | Digilent Arty A7-35T (`xc7a35ticsg324-1L`) |
| Clock hệ thống | 100 MHz |
| Ngôn ngữ thiết kế | VHDL |
| Công cụ phát triển | Vivado 2024.1 |
| Thuật toán | CRC-8 |
| Đa thức sinh | G(x) = x^8 + x^2 + x + 1 |
| Polynomial | `0x07` |
| Giá trị khởi tạo CRC | `0x00` |
| Thứ tự xử lý | MSB-first |
| Độ rộng dữ liệu | 32 bit |
| Độ rộng CRC | 8 bit |
| Độ rộng khung truyền | 40 bit |
| Kiến trúc | Serial và Parallel |
| Công cụ kiểm chứng phần cứng | VIO và ILA |

## Cấu trúc project

```
.
├── TTCS2_cuoiKi.srcs/
│   ├── sources_1/
│   │   └── new/          # Mã nguồn VHDL RTL
│   └── sim_1/
│       └── new/          # Mã nguồn Testbench
├──  Bao_cao_TTCS2.pdf # Báo cáo Thực tập cơ sở 2
└── README.md
```

### Các module RTL chính

- `crc_gen_serial.vhd`: Bộ tạo mã CRC theo kiến trúc Serial.
- `crc_checker_serial.vhd`: Bộ kiểm tra CRC theo kiến trúc Serial.
- `crc_gen_parallel.vhd`: Bộ tạo mã CRC theo kiến trúc Parallel.
- `crc_checker_parallel.vhd`: Bộ kiểm tra CRC theo kiến trúc Parallel.
- `crc_controller.vhd`: Điều khiển trình tự hoạt động của hệ thống.
- `error_injector.vhd`: Tạo lỗi có chủ đích trên khung truyền.
- `crc_serial_top.vhd`: Module tích hợp kiến trúc Serial.
- `crc_parallel_top.vhd`: Module tích hợp kiến trúc Parallel.
- `crc_demo_top.vhd`: Module đỉnh tích hợp hai kiến trúc và các khối phục vụ kiểm chứng trên FPGA.

### Các file Testbench

- `tb_crc_gen_serial.vhd`
- `tb_crc_checker_serial.vhd`
- `tb_crc_gen_parallel.vhd`
- `tb_crc_checker_parallel.vhd`
- `tb_crc_controller.vhd`
- `tb_error_injector.vhd`
- `tb_crc_serial_top.vhd`
- `tb_crc_parallel_top.vhd`

## Các chế độ kiểm thử

| Chế độ | Chức năng |
|---|---|
| `00` | Không tạo lỗi |
| `01` | Tạo lỗi một bit dữ liệu |
| `10` | Tạo lỗi một bit CRC |
| `11` | Tạo lỗi hai bit dữ liệu |

## Kết quả kiểm chứng trên FPGA

Dữ liệu đầu vào: `0x12345678`

Mã CRC tạo được: `0x1C`

Khung truyền ban đầu: `0x123456781C`

| Test | Khung nhận | Phần dư CRC | Kết quả |
|---|---|---|---|
| Không lỗi | `123456781C` | `00` | Không lỗi |
| Lỗi một bit dữ liệu | `123456581C` | `AE` | Có lỗi |
| Lỗi một bit CRC | `1234567814` | `38` | Có lỗi |
| Lỗi hai bit dữ liệu | `123452581C` | `05` | Có lỗi |

Hai kiến trúc Serial và Parallel cho kết quả kiểm tra CRC nhất quán trong cả bốn trường hợp kiểm thử.

## So sánh hai kiến trúc

Kết quả tài nguyên và timing sau Implementation:

| Thông số | Serial | Parallel |
|---|---:|---:|
| LUT | 197 | 171 |
| FF | 327 | 300 |
| IOB | 169 | 169 |
| WNS (ns) | 4.572 | 4.219 |
| TNS (ns) | 0 | 0 |
| WHS (ns) | 0.140 | 0.108 |
| THS (ns) | 0 | 0 |
| Fmax ước tính (MHz) | 184.23 | 172.98 |
| Số chu kỳ xử lý | 78 | 8 |
| Thời gian xử lý tại 100 MHz | 780 ns | 80 ns |

Kiến trúc Parallel giảm 89.74% thời gian xử lý so với kiến trúc Serial, tương ứng với tỷ lệ độ trễ 9.75 lần.

Trong thiết kế thực hiện, kiến trúc Parallel sử dụng ít hơn 13.20% LUT và 8.26% FF so với kiến trúc Serial.

Cả hai kiến trúc đều đáp ứng ràng buộc timing tại tần số 100 MHz. Giá trị Fmax trong bảng là giá trị ước tính từ báo cáo timing, không phải tần số tối đa đã được kiểm chứng thực tế trên FPGA.
