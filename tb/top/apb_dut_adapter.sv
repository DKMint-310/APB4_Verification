`include "apb/typedef.svh"

module apb_dut_adapter(apb_if bus);
  typedef logic [31:0] addr_t;
  typedef logic [31:0] data_t;
  typedef logic [3:0] strb_t;
  `APB_TYPEDEF_REQ_T(apb_req_t, addr_t, data_t, strb_t)
  `APB_TYPEDEF_RESP_T(apb_resp_t, data_t)

  apb_req_t request;
  apb_resp_t response;
  logic [3:0][31:0] reg_init;
  logic [3:0][31:0] reg_values;

  assign request.paddr = bus.paddr;
  assign request.pprot = bus.pprot;
  assign request.psel = bus.psel;
  assign request.penable = bus.penable;
  assign request.pwrite = bus.pwrite;
  assign request.pwdata = bus.pwdata;
  assign request.pstrb = bus.pstrb;
  assign bus.pready = response.pready;
  assign bus.prdata = response.prdata;
  assign bus.pslverr = response.pslverr;
  assign reg_init = {32'h4150_4234, 32'h0, 32'h0, 32'h0};

  apb_regs #(
    .NoApbRegs(4), .ApbAddrWidth(32), .AddrOffset(4),
    .ApbDataWidth(32), .RegDataWidth(32), .ReadOnly(4'b1000),
    .req_t(apb_req_t), .resp_t(apb_resp_t)
  ) dut (
    .pclk_i(bus.pclk), .preset_ni(bus.preset_n),
    .req_i(request), .resp_o(response), .base_addr_i(32'h0),
    .reg_init_i(reg_init), .reg_q_o(reg_values)
  );
endmodule : apb_dut_adapter
