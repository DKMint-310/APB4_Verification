class apb_mask_seq extends apb_base_seq;
  `uvm_object_utils(apb_mask_seq)
  localparam int EXPECTED_TRANSFERS = 3 * (1 + 16 * 4);

  function new(string name = "apb_mask_seq");
    super.new(name);
  endfunction

  task body();
    bit [31:0] pattern;
    for (int word_idx = 0; word_idx < 3; word_idx++) begin
      pattern = (word_idx == 1) ? 32'h5555_5555 : 32'hAAAA_AAAA;
      transfer(word_idx * 4, 1, pattern, 4'hF);
      for (int mask = 0; mask < 16; mask++) begin
        // Toggle every selected byte, then check the target and both neighbours.
        transfer(word_idx * 4, 1, ~pattern, mask[3:0]);
        for (int lane = 0; lane < 4; lane++)
          if (mask[lane]) pattern[8*lane +: 8] = ~pattern[8*lane +: 8];
        for (int rd = 0; rd < 3; rd++)
          transfer(rd * 4, 0);
      end
    end
  endtask
endclass : apb_mask_seq
