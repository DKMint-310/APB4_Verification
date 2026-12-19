class apb_driver extends uvm_driver #(apb_txn);
  `uvm_component_utils(apb_driver)

  apb_agent_cfg cfg;
  virtual apb_if vif;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    void'(uvm_config_db#(apb_agent_cfg)::get(this, "", "cfg", cfg));
    vif = cfg.vif;
  endfunction

  task drive_idle();
    vif.driver_cb.paddr <= '0;
    vif.driver_cb.psel <= 1'b0;
    vif.driver_cb.penable <= 1'b0;
    vif.driver_cb.pwrite <= 1'b0;
    vif.driver_cb.pwdata <= '0;
    vif.driver_cb.pstrb <= '0;
    vif.driver_cb.pprot <= '0;
  endtask

  task drive_setup();
    vif.driver_cb.psel    <= 1'b1;
    vif.driver_cb.penable <= 1'b0;
    vif.driver_cb.paddr   <= req.addr;
    vif.driver_cb.pwrite  <= req.write;
    vif.driver_cb.pwdata  <= req.wdata;
    // Normal sequences constrain read strobes. Allow explicit checker tests.
    vif.driver_cb.pstrb   <= req.strb;
    vif.driver_cb.pprot   <= 3'b000;
  endtask

  task run_phase(uvm_phase phase);
    bit completed;
    bit prefetched = 0;
    @(vif.driver_cb);
    drive_idle();

    forever begin
      if (!prefetched) begin
        wait (vif.driver_cb.preset_n == 1'b1);
        seq_item_port.get_next_item(req);
        @(vif.driver_cb);
      end
      completed = 0;
      req.rdata = 'x;
      req.slverr = 'x;
      req.wait_cycles = 0;

      begin : transfer
        // Reset may have asserted while get_next_item() was blocked.
        if (vif.driver_cb.preset_n !== 1'b1)
          disable transfer;
        if (req.idle_cycles > 0) begin
          drive_idle();
          repeat (req.idle_cycles) begin
            @(vif.driver_cb);
            if (vif.driver_cb.preset_n !== 1'b1)
              disable transfer;
          end
        end
        drive_setup();

        @(vif.driver_cb);
        if (vif.driver_cb.preset_n !== 1'b1)
          disable transfer;

        // ACCESS: hold the request until completion, sampled reset, or timeout.
        vif.driver_cb.penable <= 1'b1;
        do begin
          @(vif.driver_cb);
          if (vif.driver_cb.preset_n !== 1'b1)
            disable transfer;
          if (vif.driver_cb.pready !== 1'b1) begin
            req.wait_cycles++;
            if (req.wait_cycles >= cfg.timeout_cycles) begin
              `uvm_error("APB_TIMEOUT",
                $sformatf("PREADY not asserted after %0d wait cycles",
                          req.wait_cycles))
              disable transfer;
            end
          end
        end while (vif.driver_cb.pready !== 1'b1);

        req.rdata  = vif.driver_cb.prdata;
        req.slverr = vif.driver_cb.pslverr;
        completed = 1;
      end : transfer

      // Release the item on completion, reset abort, or timeout.
      seq_item_port.item_done();
      // A ready successor can drive SETUP on this very completion edge.
      prefetched = 0;
      if (completed && cfg.back_to_back) begin
        seq_item_port.try_next_item(req);
        prefetched = (req != null);
      end
      if (!prefetched)
        drive_idle();
    end
  endtask
endclass : apb_driver
