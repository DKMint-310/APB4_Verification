class apb_base_seq extends uvm_sequence #(apb_txn);
  `uvm_object_utils(apb_base_seq)

  function new(string name = "apb_base_seq");
    super.new(name);
  endfunction

  // Directed helper: only the scoreboard checks DUT response correctness.
  task transfer(bit [31:0] addr, bit write,
                bit [31:0] wdata = '0, bit [3:0] strb = '0);
    apb_txn item;
    item = apb_txn::type_id::create("item");
    start_item(item);
    item.addr = addr;
    item.write = write;
    item.wdata = wdata;
    item.strb = write ? strb : 4'b0000;
    finish_item(item);
  endtask
endclass : apb_base_seq
