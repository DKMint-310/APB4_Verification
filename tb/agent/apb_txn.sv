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

  // TODO: Add legal address/alignment/strobe constraints.

  function new(string name = "apb_txn");
    super.new(name);
  endfunction

  // TODO: Add convert2string/do_copy/do_compare when needed.
endclass : apb_txn
