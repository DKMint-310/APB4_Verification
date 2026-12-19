class apb_burst_seq extends apb_base_seq;
  `uvm_object_utils(apb_burst_seq)
  localparam int EXPECTED_TRANSFERS = 7;

  function new(string name = "apb_burst_seq");
    super.new(name);
  endfunction

  task body();
    // The first five transfers exercise RR, RW, WW and WR across adjacent cycles.
    transfer(0, 0);
    transfer(4, 0);
    transfer(0, 1, 32'hFFFF_FFFF, 4'hF);
    transfer(4, 1, 32'h0000_0000, 4'hF);
    transfer(0, 0);
    transfer(4, 0);
    transfer(12, 0);
  endtask
endclass : apb_burst_seq
