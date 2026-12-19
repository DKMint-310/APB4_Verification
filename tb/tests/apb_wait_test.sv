class apb_wait_test extends apb_base_test;
  `uvm_component_utils(apb_wait_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cfg.timeout_cycles = 4;
    uvm_config_db#(int)::set(this, "env.scoreboard", "expected_transactions", 4);
  endfunction

  task run_phase(uvm_phase phase);
    apb_single_seq seq;
    phase.raise_objection(this);
    wait_for_reset_release();
    seq = apb_single_seq::type_id::create("seq");
    for (int delay_cycles = 1; delay_cycles <= 3; delay_cycles += 2) begin
      ctrl.wait_cycles = delay_cycles;
      seq.send(env.agent.sequencer, 0, 1, 32'hDEAD_0000 | delay_cycles, 4'hF);
      if (seq.item.wait_cycles != delay_cycles)
        `uvm_error("APB_DRIVER_WAIT", "Incorrect write wait count")
      seq.send(env.agent.sequencer, 0, 0);
      if (seq.item.wait_cycles != delay_cycles)
        `uvm_error("APB_DRIVER_WAIT", "Incorrect read wait count")
    end
    @(negedge cfg.vif.pclk);
    if (env.coverage.total_waits != 8 || env.coverage.waits != 3'b110)
      `uvm_error("APB_MONITOR_WAIT", "Expected two 1-cycle and two 3-cycle waits")
    finish_traffic();
    phase.drop_objection(this);
  endtask
endclass : apb_wait_test
