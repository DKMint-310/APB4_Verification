class apb_coverage extends uvm_subscriber #(apb_txn);
  `uvm_component_utils(apb_coverage)

  bit sampled_write;
  bit [1:0] sampled_region;
  bit sampled_error;
  bit [3:0] sampled_strobes;
  int unsigned sample_count = 0;

  // Starter coverage; full plan and closure criteria are tracked in WORKFLOW.md.
  covergroup transfers_cg;
    option.per_instance = 1;
    direction: coverpoint sampled_write {
      bins read = {0}; bins write = {1};
    }
    region: coverpoint sampled_region {
      bins rw = {0}; bins ro = {1}; bins unmapped = {2};
    }
    response: coverpoint sampled_error {
      bins okay = {0}; bins error = {1};
    }
    strobes: coverpoint sampled_strobes iff (sampled_write && sampled_region == 0) {
      bins masks[] = {[0:15]};
    }
    direction_region: cross direction, region;
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    transfers_cg = new();
  endfunction

  function void write(apb_txn t);
    if (t == null || $isunknown(t.slverr))
      return;
    sampled_write = t.write;
    sampled_region = (t.addr < 32'hC) ? 0 : ((t.addr < 32'h10) ? 1 : 2);
    sampled_error = t.slverr;
    sampled_strobes = t.strb;
    transfers_cg.sample();
    sample_count++;
  endfunction
endclass : apb_coverage
