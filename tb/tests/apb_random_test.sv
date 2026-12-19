class apb_random_test extends apb_base_test;
  `uvm_component_utils(apb_random_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    uvm_config_db#(int)::set(this, "env.scoreboard", "expected_transactions",
                             apb_random_seq::EXPECTED_TRANSFERS);
  endfunction

  task run_phase(uvm_phase phase);
    apb_random_seq seq;
    seq = apb_random_seq::type_id::create("seq");
    run_sequence(phase, seq);
  endtask
endclass : apb_random_test
