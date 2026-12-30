`timescale 1ns/1ps
import axi_vip_pkg::*;
import design_1_axi_vip_0_0_pkg::*;

module stopwatch_ip_tb;
  localparam logic [31:0] BASE = 32'h44A0_0000;
  bit clk = 0, rstn = 0;
  wire [3:0] led;
  always #5 clk = ~clk;
  // Instantiate the Verilog block design directly, without a wrapper.
  design_1 dut (.aclk_0(clk), .aresetn_0(rstn), .btn(4'b0), .led(led));
  design_1_axi_vip_0_0_mst_t agent;
  xil_axi_resp_t resp;
  logic [31:0] now_cs, saved, value, stopped;
  int test_no = 0;

  task automatic wr(input logic [31:0] cmd);
    agent.AXI4LITE_WRITE_BURST(BASE, 3'b000, cmd, resp);
    if (resp !== 2'b00) $fatal(1,"FAIL %0d: cmd=%h BRESP=%h",test_no,cmd,resp);
  endtask

  task automatic rd(input int offset, output logic [31:0] data);
    agent.AXI4LITE_READ_BURST(BASE + offset, 3'b000, data, resp);
    if (resp !== 2'b00 || $isunknown(data))
      $fatal(1,"FAIL %0d: offset=%h RRESP=%h data=%h",test_no,offset,resp,data);
  endtask

  task automatic verify_reg(input int offset, input logic [31:0] expected);
    logic [31:0] actual;
    rd(offset,actual);
    if (actual !== expected)
      $fatal(1,"FAIL %0d: offset=%h read=%h expected=%h",test_no,offset,actual,expected);
    if (offset == 12 && led !== expected[3:0])
      $fatal(1,"FAIL %0d: LED=%h expected=%h",test_no,led,expected[3:0]);
  endtask

  initial begin
    #100000;
    $fatal(1,"FAIL %0d: timeout at 100 us",test_no);
  end

  initial begin
    repeat (20) @(posedge clk);
    @(negedge clk); rstn = 1;
    repeat (5) @(posedge clk);
    agent = new("Stopwatch AXI VIP",dut.axi_vip_0.inst.IF);
    agent.start_master();
    $display("Stopwatch IP | AMD AXI VIP Master | AXI4-Lite | base=%h",BASE);
    test_no = 1;
    verify_reg(16,32'h53573031);
    verify_reg(12,2);
    verify_reg(4,0);
    verify_reg(8,0);
    $display("[PASS 1/6] ID=53573031, reset status=2, TIME=LAP=0");

    test_no = 2;
    wr(1);
    verify_reg(12,1);
    rd(4,now_cs);
    repeat (40) @(posedge clk);
    rd(4,value);
    if (value <= now_cs) $fatal(1,"FAIL 2: TIME did not advance");
    $display("[PASS 2/6] Start: TIME %0d -> %0d",now_cs,value);

    test_no = 3;
    wr(4);
    verify_reg(12,32'h00010005);
    rd(8,saved);
    repeat (40) @(posedge clk);
    rd(4,now_cs);
    verify_reg(8,saved);
    if (saved == 0 || now_cs <= saved) $fatal(1,"FAIL 3: Lap");
    $display("[PASS 3/6] Lap: LAP=%0d held, TIME=%0d",saved,now_cs);

    test_no = 4;
    wr(2);
    verify_reg(12,32'h00010006);
    rd(4,stopped);
    repeat (40) @(posedge clk);
    verify_reg(4,stopped);
    verify_reg(8,saved);
    $display("[PASS 4/6] Stop: TIME=%0d held",stopped);

    test_no = 5;
    wr(1);
    repeat (40) @(posedge clk);
    rd(4,now_cs);
    if (now_cs <= stopped) $fatal(1,"FAIL 5: Resume");
    verify_reg(8,saved);
    verify_reg(12,32'h00010005);
    $display("[PASS 5/6] Resume: TIME=%0d, LAP=%0d",now_cs,saved);

    test_no = 6;
    wr(8);
    verify_reg(4,0);
    verify_reg(8,0);
    verify_reg(12,2);
    $display("[PASS 6/6] Reset: TIME=LAP=0, STATUS=2");
    $display("STOPWATCH AXI VIP: 6/6 PASS");
    $finish;
  end
endmodule
