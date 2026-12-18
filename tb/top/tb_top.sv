`timescale 1ns/1ps
module tb_top;
  import uvm_pkg::*;
  import apb_tb_pkg::*;

  logic pclk = 1'b0;
  logic preset_n = 1'b0;
  apb_if bus(.pclk(pclk), .preset_n(preset_n));
  apb_dut_adapter dut_adapter(.bus(bus));
  apb_protocol_assertions protocol_checks(.bus(bus));

  always #5ns pclk = ~pclk;

  initial begin
    // Release away from the rising sampling edge.
    repeat (5) @(negedge pclk);
    preset_n = 1'b1;
  end

  initial begin
    #100us;
    $fatal(1, "APB_WATCHDOG: test did not finish within 100 us");
  end

  initial begin
    uvm_config_db #(virtual apb_if)::set(null, "uvm_test_top", "vif", bus);
    run_test("apb_smoke_test");
  end
endmodule : tb_top
