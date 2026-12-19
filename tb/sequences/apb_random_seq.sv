class apb_random_seq extends apb_base_seq;
  `uvm_object_utils(apb_random_seq)
  localparam int EXPECTED_TRANSFERS = 256 + 3;

  function new(string name = "apb_random_seq");
    super.new(name);
  endfunction

  task body();
    apb_txn item;
    for (int i = 0; i < EXPECTED_TRANSFERS - 3; i++) begin
      item = apb_txn::type_id::create("item");
      start_item(item);
      if (!item.randomize() with {
            addr inside {32'h0, 32'h4, 32'h8, 32'hC, 32'h10, 32'hFFFF_FFFC};
          })
        `uvm_fatal("APB_RANDOM", "Could not randomize an aligned APB request")
      // XSim 2024.2 produced nonzero read strobes with the inline address constraint.
      if (!item.write) item.strb = '0;
      item.idle_cycles = $urandom_range(4, 0);
      if (i < 3)
        `uvm_info("APB_STIMULUS", $sformatf("addr=%h write=%b data=%h strb=%h extra_idle=%0d",
                  item.addr, item.write, item.wdata, item.strb, item.idle_cycles), UVM_LOW)
      finish_item(item);
    end
    for (int i = 0; i < 3; i++)
      transfer(i * 4, 0);
  endtask
endclass : apb_random_seq
