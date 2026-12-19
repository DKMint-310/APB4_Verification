class apb_response_fault_test extends apb_base_test;
  `uvm_component_utils(apb_response_fault_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    uvm_config_db#(int)::set(this, "env.scoreboard", "expected_transactions", 1);
  endfunction

  task run_phase(uvm_phase phase);
    apb_single_seq seq;
    phase.raise_objection(this);
    wait_for_reset_release();
    seq = apb_single_seq::type_id::create("seq");
    ctrl.invert_response = 1;
    seq.send(env.agent.sequencer, 12, 0);
    @(negedge cfg.vif.pclk);
    ctrl.invert_response = 0;
    finish_traffic();
    phase.drop_objection(this);
  endtask
endclass : apb_response_fault_test
