class apb_error_seq extends apb_base_seq;
  `uvm_object_utils(apb_error_seq)

  localparam int EXPECTED_TRANSFERS = 10;

  function new(string name = "apb_error_seq");
    super.new(name);
  endfunction

  task body();
    // ID reads succeed; an attempted write must error and preserve the ID.
    transfer(32'h0000_000C, 1'b0);
    transfer(32'h0000_000C, 1'b1, 32'hDEAD_BEEF, 4'b1111);
    transfer(32'h0000_000C, 1'b0);

    // Seed DATA0 before invalid requests so the final read checks preservation.
    transfer(32'h0000_0000, 1'b1, 32'h1122_3344, 4'b1111);
    transfer(32'h0000_0010, 1'b0);
    transfer(32'h0000_0010, 1'b1, 32'hAABB_CCDD, 4'b1111);
    transfer(32'hFFFF_FFFC, 1'b0);
    transfer(32'hFFFF_FFFC, 1'b1, 32'h5566_7788, 4'b1111);

    // A valid zero-strobe write succeeds but changes no bytes.
    transfer(32'h0000_0000, 1'b1, 32'hFFFF_FFFF, 4'b0000);
    transfer(32'h0000_0000, 1'b0);
  endtask
endclass : apb_error_seq
