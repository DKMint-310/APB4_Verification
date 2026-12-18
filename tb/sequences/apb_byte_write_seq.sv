class apb_byte_write_seq extends apb_base_seq;
  `uvm_object_utils(apb_byte_write_seq)

  localparam int EXPECTED_TRANSFERS = 4;

  function new(string name = "apb_byte_write_seq");
    super.new(name);
  endfunction

  task body();
    transfer(32'h00, 1'b0);
    transfer(32'h00, 1'b1, 32'h1122_3344, 4'b1111);
    transfer(32'h00, 1'b1, 32'hAABB_CCDD, 4'b0001);
    // The scoreboard expects 32'h1122_33DD: unselected bytes must be retained.
    transfer(32'h00, 1'b0);
  endtask
endclass : apb_byte_write_seq
