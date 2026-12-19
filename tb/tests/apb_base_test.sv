class apb_base_test extends uvm_test;
  `uvm_component_utils(apb_base_test)

  apb_agent_cfg cfg;
  virtual apb_test_ctrl ctrl;
  apb_env env;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cfg = apb_agent_cfg::type_id::create("cfg");
    if (!uvm_config_db#(virtual apb_if)::get(this, "", "vif", cfg.vif))
      `uvm_fatal("APB_NO_VIF", "tb_top did not publish the APB interface")
    if (cfg.vif == null)
      `uvm_fatal("APB_NULL_VIF", "The APB virtual interface is null")

    cfg.is_active = UVM_ACTIVE;
    if (!uvm_config_db#(virtual apb_test_ctrl)::get(this, "", "ctrl", ctrl))
      `uvm_fatal("APB_NO_CTRL", "Missing test controls")
    uvm_config_db#(apb_agent_cfg)::set(this, "env.agent", "cfg", cfg);
    env = apb_env::type_id::create("env", this);
  endfunction

  function void end_of_elaboration_phase(uvm_phase phase);
    super.end_of_elaboration_phase(phase);
    uvm_top.print_topology();
    if (env.agent.driver.seq_item_port.size() != 1)
      `uvm_fatal("APB_CONNECTION", "Driver must connect to one sequencer")
    if (env.agent.monitor.analysis_port.size() != 2)
      `uvm_fatal("APB_CONNECTION", "Monitor must connect to scoreboard and coverage")
    if (env.agent.monitor.reset_port.size() != 1)
      `uvm_fatal("APB_CONNECTION", "Monitor reset port must connect to scoreboard")
  endfunction

  task run_phase(uvm_phase phase);
    `uvm_fatal("APB_BASE_TEST", "Select a concrete test such as apb_smoke_test")
  endtask

  task wait_for_reset_release();
    do @(cfg.vif.monitor_cb);
    while (cfg.vif.monitor_cb.preset_n !== 1'b1);
  endtask

  task pulse_reset();
    // Caller is at a falling edge, away from the sampling edge.
    ctrl.reset_request = 1;
    repeat (2) @(negedge cfg.vif.pclk);
    ctrl.reset_request = 0;
    wait_for_reset_release();
  endtask

  task run_sequence(uvm_phase phase, apb_base_seq seq);
    phase.raise_objection(this);
    wait_for_reset_release();
    seq.start(env.agent.sequencer);
    finish_traffic();
    phase.drop_objection(this);
  endtask

  // Give the monitor time to publish the final transaction before ending run.
  task finish_traffic();
    @(cfg.vif.monitor_cb);
    if (env.scoreboard.reset_count == 0)
      `uvm_error("APB_NO_RESET", "Monitor did not observe an asserted reset")
  endtask
endclass : apb_base_test
