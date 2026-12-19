module apb_register_checks(apb_if bus, input logic [3:0][31:0] values);
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  // At each rising edge the port still shows the preceding edge's NBA updates.
  // Only a successful ACCESS may have changed the selected byte lanes.
  logic [3:0][31:0] previous, allowed;
  localparam logic [3:0][31:0] RESET_VALUES = {32'h4150_4234, 96'b0};

  always @(posedge bus.pclk) begin
    if (bus.preset_n !== 1'b1) begin
      previous = RESET_VALUES;
      allowed = '0;
    end else begin
      if ($isunknown(values) || ((values ^ previous) & ~allowed) !== '0)
        `uvm_error("APB_REG_TIMING",
          $sformatf("Unexpected register change: previous=%h current=%h allowed=%h",
                    previous, values, allowed))
      previous = values;
      allowed = '0;
      if (bus.psel && bus.penable && bus.pready && !bus.pslverr &&
          bus.pwrite && bus.paddr < 32'hC)
        for (int lane = 0; lane < 4; lane++)
          allowed[bus.paddr[3:2]][8*lane +: 8] = {8{bus.pstrb[lane]}};
    end
  end
endmodule
