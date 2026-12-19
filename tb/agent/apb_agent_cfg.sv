class apb_agent_cfg extends uvm_object;
  `uvm_object_utils(apb_agent_cfg)

  virtual apb_if vif;
  uvm_active_passive_enum is_active = UVM_ACTIVE;
  int unsigned timeout_cycles = 100;
  bit back_to_back = 0;

  function new(string name = "apb_agent_cfg");
    super.new(name);
  endfunction
endclass : apb_agent_cfg
