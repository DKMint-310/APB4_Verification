class apb_agent extends uvm_agent;
  `uvm_component_utils(apb_agent)

  apb_agent_cfg cfg;
  apb_sequencer sequencer;
  apb_driver driver;
  apb_monitor monitor;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(apb_agent_cfg)::get(this, "", "cfg", cfg))
      `uvm_fatal("APB_NO_CFG", "Agent configuration was not provided")
    if (cfg == null)
      `uvm_fatal("APB_NULL_CFG", "Agent configuration is null")
    if (cfg.vif == null)
      `uvm_fatal("APB_NO_VIF", "Agent virtual interface is null")

    is_active = cfg.is_active;
    uvm_config_db#(apb_agent_cfg)::set(this, "monitor", "cfg", cfg);
    monitor = apb_monitor::type_id::create("monitor", this);
    if (cfg.is_active == UVM_ACTIVE) begin
      uvm_config_db#(apb_agent_cfg)::set(this, "driver", "cfg", cfg);
      driver = apb_driver::type_id::create("driver", this);
      sequencer = apb_sequencer::type_id::create("sequencer", this);
    end
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if (cfg.is_active == UVM_ACTIVE)
      driver.seq_item_port.connect(sequencer.seq_item_export);
  endfunction
endclass : apb_agent
