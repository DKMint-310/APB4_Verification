module apb_protocol_assertions(apb_if bus);
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  // Sampled procedural checks also run on simulators with limited SVA support.
  bit previous_valid = 0;
  logic previous_select, previous_enable, previous_ready;
  logic [71:0] previous_request;
  logic [71:0] current_request;

  always @(bus.monitor_cb) begin
    if (bus.monitor_cb.preset_n !== 1'b1) begin
      previous_valid = 0;
    end else begin
      current_request = {bus.monitor_cb.paddr, bus.monitor_cb.pwrite,
                         bus.monitor_cb.pwdata, bus.monitor_cb.pstrb,
                         bus.monitor_cb.pprot};

      if ($isunknown({bus.monitor_cb.psel, bus.monitor_cb.penable}))
        `uvm_error("APB_UNKNOWN", "Unknown PSEL/PENABLE")
      if (bus.monitor_cb.penable === 1'b1 && bus.monitor_cb.psel !== 1'b1)
        `uvm_error("APB_PROTOCOL", "PENABLE asserted without PSEL")

      if (bus.monitor_cb.psel === 1'b1) begin
        if ($isunknown({bus.monitor_cb.paddr, bus.monitor_cb.pwrite,
                        bus.monitor_cb.pstrb, bus.monitor_cb.pprot}) ||
            (bus.monitor_cb.pwrite === 1'b1 && $isunknown(bus.monitor_cb.pwdata)))
          `uvm_error("APB_UNKNOWN", "Unknown request signals")
        if (bus.monitor_cb.pwrite === 1'b0 && bus.monitor_cb.pstrb !== 4'b0000)
          `uvm_error("APB_PROTOCOL", "Read request must have zero PSTRB")
      end

      if (previous_valid && previous_select === 1'b1) begin
        if (previous_enable === 1'b0 ||
            (previous_enable === 1'b1 && previous_ready === 1'b0)) begin
          if (bus.monitor_cb.psel !== 1'b1 || bus.monitor_cb.penable !== 1'b1 ||
              current_request !== previous_request)
            `uvm_error("APB_PROTOCOL", "SETUP/wait must advance to ACCESS with a stable request")
        end else if (previous_enable === 1'b1 && previous_ready === 1'b1 &&
                     bus.monitor_cb.penable !== 1'b0)
          `uvm_error("APB_PROTOCOL", "Completed ACCESS must leave PENABLE low next cycle")
      end

      if (bus.monitor_cb.psel === 1'b1 && bus.monitor_cb.penable === 1'b1) begin
        if (!previous_valid || previous_select !== 1'b1 ||
            !(previous_enable === 1'b0 ||
              (previous_enable === 1'b1 && previous_ready === 1'b0)))
          `uvm_error("APB_PROTOCOL", "ACCESS without a preceding SETUP or wait")
        if ($isunknown(bus.monitor_cb.pready))
          `uvm_error("APB_UNKNOWN", "Unknown PREADY during ACCESS")
        if (bus.monitor_cb.pready === 1'b1) begin
          if ($isunknown(bus.monitor_cb.pslverr) ||
              (bus.monitor_cb.pwrite === 1'b0 && bus.monitor_cb.pslverr === 1'b0 &&
               $isunknown(bus.monitor_cb.prdata)))
            `uvm_error("APB_UNKNOWN", "Unknown completion response")
        end
      end

      previous_valid = 1;
      previous_select = bus.monitor_cb.psel;
      previous_enable = bus.monitor_cb.penable;
      previous_ready = bus.monitor_cb.pready;
      previous_request = current_request;
    end
  end
endmodule : apb_protocol_assertions
