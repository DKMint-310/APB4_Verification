class apb_timeout_test extends apb_base_test;
  `uvm_component_utils(apb_timeout_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cfg.timeout_cycles = 3;
    uvm_config_db#(int)::set(this, "env.scoreboard", "expected_transactions", 1);
  endfunction

  task run_phase(uvm_phase phase);
    apb_single_seq seq;
    phase.raise_objection(this);
    wait_for_reset_release();
    seq = apb_single_seq::type_id::create("seq");
    ctrl.wait_cycles = 5;
    seq.send(env.agent.sequencer, 0, 1, 32'hDEAD_BEEF, 4'hF);
    // Reset the stalled bus before another rising edge, then prove recovery.
    @(negedge cfg.vif.pclk);
    if (seq.item.wait_cycles != cfg.timeout_cycles || env.scoreboard.observed_count != 0)
      `uvm_error("APB_ABORT", "Timeout did not abort at the configured limit")
    ctrl.wait_cycles = 0;
    pulse_reset();
    seq.send(env.agent.sequencer, 0, 0);
    finish_traffic();
    phase.drop_objection(this);
  endtask
endclass : apb_timeout_test
