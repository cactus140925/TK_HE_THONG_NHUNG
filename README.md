# Thiết kế và đóng gói Stopwatch IP giao tiếp AXI4-Lite

Môn Thiết kế hệ thống nhúng · Học viện Kỹ thuật Mật mã · Khoa Điện tử - Vi mạch  
**Sinh viên:** Dương Văn Đạt – DT070110  
**Giảng viên hướng dẫn:** ThS. Nguyễn Thanh Ngọc

[Báo cáo đầy đủ (PDF)](docs/Stopwatch_IP_Duong_Van_Dat_DT070110.pdf)

## Tổng quan

Đề tài xây dựng đồng hồ bấm giờ bằng VHDL trên FPGA Arty A7-35T, đóng gói thành ngoại vi AXI4-Lite và tích hợp với vi xử lý mềm MicroBlaze. Người dùng điều khiển bằng bốn nút nhấn trên kit hoặc gửi ký tự qua UART từ máy tính.

Bộ đếm hoạt động độc lập với phần mềm. Khi nhận lệnh Lap, IP lưu mốc thời gian hiện tại vào thanh ghi riêng mà không dừng bộ đếm chính. Khi Stop rồi Start lại, IP giữ cả phần chu kỳ chưa đủ một bước 10 ms. Chương trình C đọc các thanh ghi và hiển thị thời gian dưới dạng `MM:SS.cc`.

## Thông số kỹ thuật

| Thông số | Giá trị |
|---|---|
| FPGA | Artix-7 xc7a35ticsg324-1L |
| Kit | Digilent Arty A7-35T |
| Công cụ | Vivado và Vitis Unified 2025.1 |
| Ngôn ngữ | VHDL, SystemVerilog (AXI VIP), C |
| Clock | 100 MHz (10 ns) |
| Độ phân giải | 10 ms |
| Miền hiển thị | 00:00.00 – 99:59.99 |
| Bus ngoại vi | AXI4-Lite, dữ liệu 32 bit |
| UART | 115200 baud, 8N1 |
| Bộ nhớ MicroBlaze | 64 KiB |

## Kiến trúc hệ thống

![Sơ đồ kiến trúc](docs/images/architecture.svg)

![Block Design trong Vivado](docs/images/block-design.png)

Stopwatch IP gồm ba tiến trình: `debounce` (lọc nút), `bus_access` (giao tiếp AXI4-Lite) và `timekeeper` (đếm và chốt mốc). Với clock 100 MHz, mỗi bước 10 ms tương ứng 1 000 000 chu kỳ. Bộ đếm quay vòng sau 99:59.99. Stop giữ phần chu kỳ lẻ; Lap lưu mốc mà không dừng bộ đếm. Reset ưu tiên hơn Stop và Start.

## Giao tiếp AXI4-Lite

Địa chỉ cơ sở Stopwatch: `0x44A00000`; UART Lite: `0x40600000`.

### Bản đồ thanh ghi Stopwatch

| Offset | Thanh ghi | Truy cập | Nội dung |
|---|---|---|---|
| `0x000` | CONTROL | Ghi, đọc 0 | Bit 0–3: Start, Stop, Lap, Reset |
| `0x004` | TIME_CS | Đọc | Thời gian tích lũy (cs) |
| `0x008` | LAP_CS | Đọc | Mốc gần nhất (cs) |
| `0x00C` | STATUS | Đọc | Trạng thái và số thứ tự Lap |
| `0x010` | ID | Đọc | `0x53573031` (SW01) |

STATUS gồm bit 0 (running), 1 (stopped), 2 (lap_valid), 3 (wrapped), 7:4 (nút sau lọc) và 31:16 (số thứ tự Lap). Hai kênh ghi AW/W được nhận độc lập; phản hồi được giữ khi master chưa sẵn sàng.

## Điều khiển qua UART

| Nút | Phím UART | Giá trị CONTROL | Chức năng |
|---|---|---|---|
| BTN0 | S / s / 0 | `0x01` | Start |
| BTN1 | P / p / 1 | `0x02` | Stop |
| BTN2 | L / l / 2 | `0x04` | Lap |
| BTN3 | R / r / 3 | `0x08` | Reset |
| — | ? | — | In lại trạng thái |

`PRINT_INTERVAL_CS = 100U`: in định kỳ mỗi giây thời gian chạy, đồng thời in ngay khi trạng thái hoặc số thứ tự Lap thay đổi, khi thời gian giảm hoặc khi nhận yêu cầu Refresh. Mỗi bản ghi kết thúc bằng CR/LF. Mốc chưa hợp lệ được hiển thị `--:--.--`.

## Mô phỏng và kiểm thử

### Testbench VHDL

Kiểm tra AW/W lệch nhau, WSTRB, phản hồi khi master chưa sẵn sàng, lọc nút, Stop/Start, Lap và quay vòng. Báo cáo ghi nhận hai nhóm kiểm thử PASS.

![Waveform XSim](docs/images/waveform.png)

### AXI VIP

Kiểm tra IP đã đóng gói với AXI VIP Master. Theo báo cáo, LAP giữ ở 5 khi TIME tăng đến 10; Stop giữ TIME ở 11 và Start tiếp tục đến 15.

![Waveform AXI VIP](docs/images/axi-vip.png)

### Thực nghiệm trên Arty A7-35T

| Stop | Lap |
|---|---|
| ![Stop](docs/images/uart-stop.png) | ![Lap](docs/images/uart-lap.png) |

## Tài nguyên và định thời

Số liệu tổng hợp và triển khai được trích từ Bảng 10–11 của báo cáo.

| Phạm vi | LUT | FF | BRAM | DSP |
|---|---:|---:|---:|---:|
| Stopwatch IP | 140 | 229 | 0 | 0 |
| Toàn hệ thống | 1492 | 1533 | 16 | 0 |
| Tỷ lệ toàn hệ thống | 7,17% | 3,69% | 32% | 0% |

| Chỉ tiêu | Kết quả |
|---|---|
| WNS (Setup) | 2,179 ns |
| WHS (Hold) | 0,040 ns |
| WPWS | 3,750 ns |
| Công suất trên chip ước tính | 0,076 W |

Thiết kế đạt định thời 100 MHz theo báo cáo triển khai. Công suất là giá trị ước tính có độ tin cậy thấp của Vivado, không phải kết quả đo điện năng toàn kit.

## Cấu trúc project

```text
rtl/             RTL Stopwatch IP
sim/             Testbench VHDL
simulation/      Project mô phỏng Vivado
axi_vip/         Testbench SystemVerilog
build/hw/        Project MicroBlaze, Block Design và XSA
build/ip_repo/   IP đã đóng gói
vitis/           Chương trình main.c
docs/            Báo cáo, kết quả và hình ảnh
```

## Hướng dẫn sử dụng

1. Clone repository: `git clone https://github.com/cactus140925/TK_HE_THONG_NHUNG.git`.
2. Mở `simulation/tb.xpr` trong Vivado 2025.1, chọn `tb_stopwatch` làm simulation top và chạy Behavioral Simulation.
3. Với AXI VIP, tạo Block Design `design_1` gồm `axi_vip_0` (Master AXI4-Lite) và `stopwatch_ip_0`, địa chỉ 0x44A00000, clock 100 MHz, TICK_CYCLES = 10. Thêm testbench `axi_vip/stopwatch_ip_tb.sv`; tên instance và cổng phải khớp testbench.
4. Mở `build/hw/stopwatch.xpr`, kiểm tra IP Repository, đường dẫn nguồn, XDC và Validate Design. Nếu thiếu XDC, bổ sung từ project gốc trước khi tạo bitstream.
5. Trong Vitis 2025.1, tạo platform standalone MicroBlaze từ `build/hw/system_wrapper.xsa`, thêm `vitis/main.c`, build và chạy trên kit.
6. Mở terminal UART 115200 baud, 8N1 và thử các lệnh S, P, L, R.

## Hướng phát triển

Lưu nhiều mốc Lap, bổ sung ngắt và đánh giá sai số thời gian bằng nguồn tham chiếu độc lập.

Chi tiết thiết kế và kết quả: [Báo cáo môn học (PDF)](docs/Stopwatch_IP_Duong_Van_Dat_DT070110.pdf).
