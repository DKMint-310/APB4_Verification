class apb_coverage extends uvm_subscriber #(apb_txn);
  `uvm_component_utils(apb_coverage)

  bit sampled_write;
  bit [1:0] sampled_region;
  bit sampled_error;
  bit [3:0] sampled_strobes;
  int unsigned sample_count = 0;

  bit [1:0] sampled_gap, sampled_wait, sampled_pair;
  bit [2:0] sampled_pattern;
  bit previous_write, has_previous;
  int unsigned adjacent_count, total_waits;
  // Portable hit masks for merging independent XSim runs in the regression.
  bit [47:0] mask_hits;
  bit [5:0] operations;
  bit [3:0] pairs;
  bit [2:0] gaps, waits;
  bit [4:0] patterns;
  bit [1:0] responses;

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
    idle_gap: coverpoint sampled_gap iff (has_previous) {
      bins adjacent = {0}; bins one = {1}; bins multiple = {2};
    }
    wait_length: coverpoint sampled_wait {
      bins immediate = {0}; bins one = {1}; bins multiple = {2};
    }
    adjacent_pair: coverpoint sampled_pair iff (has_previous && sampled_gap == 0) {
      bins rr = {0}; bins rw = {1}; bins wr = {2}; bins ww = {3};
    }
    write_pattern: coverpoint sampled_pattern iff (sampled_write && sampled_region == 0 && sampled_strobes != 0) {
      bins zeros = {0}; bins ones = {1}; bins aa = {2}; bins five = {3}; bins other = {4};
    }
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
    has_previous = t.has_previous;
    sampled_gap = (t.idle_cycles > 1) ? 2 : t.idle_cycles;
    sampled_wait = (t.wait_cycles > 1) ? 2 : t.wait_cycles;
    sampled_pair = {previous_write, t.write};
    case (t.wdata)
      32'h0000_0000: sampled_pattern = 0;
      32'hFFFF_FFFF: sampled_pattern = 1;
      32'hAAAA_AAAA: sampled_pattern = 2;
      32'h5555_5555: sampled_pattern = 3;
      default:       sampled_pattern = 4;
    endcase
    operations[{sampled_region, t.write}] = 1;
    responses[sampled_error] = 1;
    waits[sampled_wait] = 1;
    total_waits += t.wait_cycles;
    if (has_previous) begin
      gaps[sampled_gap] = 1;
      if (sampled_gap == 0) begin
        adjacent_count++;
        pairs[sampled_pair] = 1;
      end
    end
    if (t.write && sampled_region == 0) begin
      mask_hits[{t.addr[3:2], t.strb}] = 1;
      if (t.strb != 0) patterns[sampled_pattern] = 1;
    end
    previous_write = t.write;
    transfers_cg.sample();
    sample_count++;
  endfunction

  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("APB_COVERAGE",
      $sformatf("samples=%0d masks=%h ops=%h pairs=%h gaps=%h waits=%h patterns=%h responses=%h",
                sample_count, mask_hits, operations, pairs, gaps, waits, patterns, responses),
      UVM_LOW)
  endfunction
endclass : apb_coverage
