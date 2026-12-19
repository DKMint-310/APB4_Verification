// Single request for tests that coordinate reset or fixture timing with the bus.
class apb_single_seq extends apb_base_seq;
  `uvm_object_utils(apb_single_seq)
  apb_txn item;

  function new(string name = "apb_single_seq");
    super.new(name);
  endfunction

  task send(apb_sequencer sequencer, bit [31:0] addr, bit write,
            bit [31:0] data = '0, bit [3:0] strb = '0);
    item = apb_txn::type_id::create("item");
    item.addr = addr;
    item.write = write;
    item.wdata = data;
    item.strb = strb;
    start(sequencer);
  endtask

  task body();
    start_item(item);
    finish_item(item);
  endtask
endclass : apb_single_seq
