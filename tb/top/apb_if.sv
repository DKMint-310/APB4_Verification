interface apb_if(input logic pclk, input logic preset_n);
  // Baseline APB4 configuration: 32-bit address/data, four byte strobes.
  logic [31:0] paddr;
  logic        psel;
  logic        penable;
  logic        pwrite;
  logic [31:0] pwdata;
  logic [3:0]  pstrb;
  logic [2:0]  pprot;

  logic        pready;
  logic [31:0] prdata;
  logic        pslverr;

  clocking driver_cb @(posedge pclk);
    default input #1step output #0;
    input preset_n, pready, prdata, pslverr;
    output paddr, psel, penable, pwrite, pwdata, pstrb, pprot;
  endclocking : driver_cb

  clocking monitor_cb @(posedge pclk);
    default input #1step;
    input preset_n;
    input paddr, psel, penable, pwrite, pwdata, pstrb, pprot;
    input pready, prdata, pslverr;
  endclocking : monitor_cb

  modport driver (clocking driver_cb, input pclk, preset_n);

  modport monitor (clocking monitor_cb, input pclk, preset_n);

  modport dut (
    input pclk, preset_n,
    input paddr, psel, penable, pwrite, pwdata, pstrb, pprot,
    output pready, prdata, pslverr
  );
endinterface : apb_if
