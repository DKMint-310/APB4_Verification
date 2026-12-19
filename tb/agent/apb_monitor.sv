class apb_monitor extends uvm_monitor;
  `uvm_component_utils(apb_monitor)

  apb_agent_cfg cfg;
  virtual apb_if vif;
  uvm_analysis_port #(apb_txn) analysis_port;
  uvm_analysis_port #(bit) reset_port;
  apb_txn txn;
  int unsigned wait_cycles = 0;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    analysis_port = new("analysis_port", this);
    reset_port = new("reset_port", this);
    void'(uvm_config_db#(apb_agent_cfg)::get(this, "", "cfg", cfg));
    vif = cfg.vif;
  endfunction

  task run_phase(uvm_phase phase);
    bit reset_reported = 0;
    bit has_previous = 0;
    int unsigned idle_cycles = 0;

    forever begin
      @(vif.monitor_cb);
      if (vif.monitor_cb.preset_n !== 1'b1) begin
        wait_cycles = 0;
        idle_cycles = 0;
        has_previous = 0;
        if (vif.monitor_cb.preset_n === 1'b0 && !reset_reported) begin
          // The payload means reset detected, not the level of preset_n.
          reset_port.write(1'b1);
          reset_reported = 1;
        end
        continue;
      end

      reset_reported = 0;
      if (vif.monitor_cb.psel === 1'b1 &&
          vif.monitor_cb.penable === 1'b1) begin
        if (vif.monitor_cb.pready === 1'b1) begin
          txn = apb_txn::type_id::create("txn");
          txn.addr = vif.monitor_cb.paddr;
          txn.write = vif.monitor_cb.pwrite;
          txn.wdata = vif.monitor_cb.pwdata;
          txn.strb = vif.monitor_cb.pstrb;
          txn.rdata = vif.monitor_cb.prdata;
          txn.slverr = vif.monitor_cb.pslverr;
          txn.wait_cycles = wait_cycles;
          txn.has_previous = has_previous;
          txn.idle_cycles = idle_cycles;
          analysis_port.write(txn);
          has_previous = 1;
          idle_cycles = 0;
          wait_cycles = 0;
        end else begin
          wait_cycles++;
        end
      end else begin
        wait_cycles = 0;
        if (has_previous && vif.monitor_cb.psel === 1'b0)
          idle_cycles++;
      end
    end
  endtask
endclass : apb_monitor
