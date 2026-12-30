# Stopwatch IP giao tiếp AXI4-Lite

Môn Thiết kế hệ thống nhúng · Học viện Kỹ thuật Mật mã  
Dương Văn Đạt – DT070110 · GVHD: ThS. Nguyễn Thanh Ngọc

## Tổng quan

Đồng hồ bấm giờ trên FPGA Arty A7-35T, sử dụng VHDL và MicroBlaze. IP hỗ trợ Start, Stop, Lap, Reset qua nút nhấn hoặc UART. Xung nhịp 100 MHz, độ phân giải 10 ms, giới hạn 99:59.99.

## Cấu trúc

| Đường dẫn | Nội dung |
|---|---|
| `rtl/` | RTL Stopwatch |
| `sim/` | Testbench VHDL |
| `simulation/tb.xpr` | Project mô phỏng |
| `build/hw/stopwatch.xpr` | Project hệ thống |
| `build/ip_repo/` | IP đóng gói |
| `axi_vip/` | Testbench SystemVerilog và script tạo mô hình VIP |
| `vivado/` | XDC và script tái tạo phần cứng |
| `vitis/` | Ứng dụng C và script build |
| `tests/` | Kiểm tra hỗ trợ |
| `docs/` | Nhật ký mô phỏng có sẵn |

## Bản đồ thanh ghi

| Offset | Thanh ghi | Chức năng |
|---|---|---|
| 0x00 | CONTROL | Start/Stop/Lap/Reset |
| 0x04 | TIME_CS | Thời gian tích lũy |
| 0x08 | LAP_CS | Mốc Lap |
| 0x0C | STATUS | Trạng thái |
| 0x10 | ID | 0x53573031 |

## Hướng dẫn sử dụng

Yêu cầu Vivado/Vitis Unified 2025.1, Artix-7 xc7a35ticsg324-1L.

1. Mở `simulation/tb.xpr`, chọn `tb_stopwatch` làm Simulation Top, chạy Behavioral Simulation rồi Run All. Nhật ký gốc: [XSim](docs/xsim-results.txt).
2. Mở `build/hw/stopwatch.xpr`. Nếu cần, thêm `build/ip_repo` vào IP Repository, mở system.bd, Validate Design và Generate Output Products. Kiểm tra địa chỉ Stopwatch 0x44A00000, UART 0x40600000. Tạo bitstream và xuất XSA nếu thay đổi phần cứng.
3. Trong Vitis, tạo platform standalone từ `build/hw/system_wrapper.xsa`, tạo ứng dụng và thêm `vitis/main.c`. Build và chạy trên kit.
4. Mở terminal UART 115200 baud, 8N1, không flow control.

| Nút | Phím | Chức năng |
|---|---|---|
| BTN0 | S / 0 | Start |
| BTN1 | P / 1 | Stop |
| BTN2 | L / 2 | Lap |
| BTN3 | R / 3 | Reset |
| — | ? | Refresh |

## AXI VIP

Đóng project hiện tại, chạy `source` với đường dẫn tới `axi_vip/run.tcl` trong Tcl Console. Script tạo project VIP riêng, dùng IP Repository chung và chạy `stopwatch_ip_tb.sv`. Các script hỗ trợ được giữ để có thể tái tạo thiết kế.

## Báo cáo

Báo cáo môn học: Thiết kế hệ thống nhúng.

Đề tài: Thiết kế và đóng gói Stopwatch IP giao tiếp AXI4-Lite.

Sinh viên: Dương Văn Đạt – DT070110.

[Tải báo cáo PDF](docs/Stopwatch_IP_Duong_Van_Dat_DT070110.pdf)
