class apb_txn extends uvm_sequence_item;
  `uvm_object_utils(apb_txn)

  rand bit [31:0] addr;
  rand bit        write;
  rand bit [31:0] wdata;
  rand bit [3:0]  strb;

  // Keep sampled DUT responses four-state so unknown values remain visible.
  logic [31:0] rdata;
  logic        slverr;
  int unsigned wait_cycles;
  // Driver requests extra idle cycles. Monitor reports the actual bus gap.
  int unsigned idle_cycles = 0;
  bit has_previous = 0;

  // Out-of-map addresses remain available for negative tests.
  constraint aligned_address_c { addr[1:0] == 2'b00; }
  constraint read_strobes_c { if (!write) strb == 4'b0000;}

  function new(string name = "apb_txn");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf("addr=%08h write=%0b wdata=%08h strb=%04b rdata=%08h slverr=%0b waits=%0d",
                     addr, write, wdata, strb, rdata, slverr, wait_cycles);
  endfunction
endclass : apb_txn
