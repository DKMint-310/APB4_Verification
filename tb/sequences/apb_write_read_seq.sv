class apb_write_read_seq extends apb_base_seq;
  `uvm_object_utils(apb_write_read_seq)

  localparam int EXPECTED_TRANSFERS = 10;

  function new(string name = "apb_write_read_seq");
    super.new(name);
  endfunction

  task body();
    // Verify the reset values of all four words, including the RO ID word.
    for (int i = 0; i < 4; i++)
      transfer(32'(i * 4), 1'b0);

    for (int i = 0; i < 3; i++) begin
      transfer(32'(i * 4), 1'b1, 32'hA5B6_C7D8 ^ 32'(i), 4'b1111);
      transfer(32'(i * 4), 1'b0);
    end
  endtask
endclass : apb_write_read_seq
