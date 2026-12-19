// Test-only controls, separate from the APB pins and agent.
interface apb_test_ctrl;
  bit reset_request = 0;
  int unsigned wait_cycles = 0;
  bit invert_response = 0;
endinterface

module apb_wait_fixture(apb_if bus, apb_test_ctrl ctrl, output logic allow_access);
  int unsigned remaining;

  always @(posedge bus.pclk or negedge bus.preset_n) begin
    if (!bus.preset_n || !bus.psel)
      remaining <= 0;
    else if (!bus.penable)
      remaining <= ctrl.wait_cycles;
    else if (remaining != 0)
      remaining <= remaining - 1;
  end

  assign allow_access = (remaining == 0);
endmodule
