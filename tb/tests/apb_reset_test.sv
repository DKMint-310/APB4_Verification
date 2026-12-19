class apb_reset_test extends apb_base_test;
  `uvm_component_utils(apb_reset_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    uvm_config_db#(int)::set(this, "env.scoreboard", "expected_transactions", 10);
  endfunction

  task run_phase(uvm_phase phase);
    apb_single_seq seq;
    phase.raise_objection(this);
    wait_for_reset_release();
    seq = apb_single_seq::type_id::create("seq");
    for (int access_phase = 0; access_phase < 2; access_phase++) begin
      seq.send(env.agent.sequencer, 0, 1, 32'hCAFE_BABE, 4'hF);
      // Force at least one sampled wait before interrupting ACCESS.
      ctrl.wait_cycles = access_phase ? 3 : 0;
      fork
        seq.send(env.agent.sequencer, 4, 1, 32'hDEAD_BEEF, 4'hF);
        begin
          do @(negedge cfg.vif.pclk);
          while (cfg.vif.psel !== 1'b1 || cfg.vif.penable !== access_phase[0]);
          if (access_phase) @(negedge cfg.vif.pclk);
          pulse_reset();
        end
      join
      ctrl.wait_cycles = 0;
      if (env.scoreboard.observed_count != 5*access_phase + 1 ||
          env.scoreboard.reset_count != access_phase + 2 ||
          seq.item.slverr !== 1'bx || seq.item.wait_cycles != access_phase)
        `uvm_error("APB_RESET_ABORT", "Incorrect completion, wait count or reset notification")
      for (int i = 0; i < 4; i++)
        seq.send(env.agent.sequencer, i*4, 0);
    end
    finish_traffic();
    phase.drop_objection(this);
  endtask
endclass : apb_reset_test
