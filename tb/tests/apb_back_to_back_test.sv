class apb_back_to_back_test extends apb_base_test;
  `uvm_component_utils(apb_back_to_back_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cfg.back_to_back = 1;
    uvm_config_db#(int)::set(this, "env.scoreboard", "expected_transactions",
                             apb_burst_seq::EXPECTED_TRANSFERS);
  endfunction

  task run_phase(uvm_phase phase);
    apb_burst_seq seq;
    seq = apb_burst_seq::type_id::create("seq");
    run_sequence(phase, seq);
  endtask

  function void check_phase(uvm_phase phase);
    super.check_phase(phase);
    if (env.coverage.adjacent_count != apb_burst_seq::EXPECTED_TRANSFERS - 1 ||
        env.coverage.pairs != 4'hF)
      `uvm_error("APB_GAP", "Expected contiguous RR/RW/WR/WW traffic")
  endfunction
endclass : apb_back_to_back_test
