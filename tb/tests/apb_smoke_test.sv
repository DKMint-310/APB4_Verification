class apb_smoke_test extends apb_base_test;
  `uvm_component_utils(apb_smoke_test)

  // First APB test in the real environment, not a standalone UVM example.

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    uvm_config_db#(int)::set(this, "env.scoreboard", "expected_transactions",
                           apb_write_read_seq::EXPECTED_TRANSFERS);
  endfunction

  task run_phase(uvm_phase phase);
    apb_write_read_seq seq;
    phase.raise_objection(this);
    do begin
      @(cfg.vif.monitor_cb);
    end while (cfg.vif.monitor_cb.preset_n !== 1'b1);
    seq = apb_write_read_seq::type_id::create("seq");
    seq.start(env.agent.sequencer);
    finish_traffic();
    phase.drop_objection(this);
  endtask
endclass : apb_smoke_test
