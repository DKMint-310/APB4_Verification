`uvm_analysis_imp_decl(_reset)

class apb_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(apb_scoreboard)

  uvm_analysis_imp #(apb_txn, apb_scoreboard) analysis_export;
  uvm_analysis_imp_reset #(bit, apb_scoreboard) reset_export;

  // Baseline contract: three RW words and one constant RO ID word.
  bit [31:0] expected_regs [0:3];
  int unsigned observed_count = 0;
  int unsigned mismatch_count = 0;
  int unsigned reset_count = 0;
  // Tests may configure the number of completed (not aborted) transfers.
  // -1 leaves the exact count unspecified; zero traffic is always an error.
  int expected_transactions = -1;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    analysis_export = new("analysis_export", this);
    reset_export = new("reset_export", this);
    void'(uvm_config_db#(int)::get(this, "", "expected_transactions",
                                 expected_transactions));
    if (expected_transactions < -1)
      `uvm_fatal("APB_BAD_COUNT", "expected_transactions must be -1 or nonnegative")
    reset_model();
  endfunction

  function void reset_model();
    expected_regs[0] = 32'h0000_0000;
    expected_regs[1] = 32'h0000_0000;
    expected_regs[2] = 32'h0000_0000;
    expected_regs[3] = 32'h4150_4234;
  endfunction

  function void write_reset(bit reset_asserted);
    if (reset_asserted) begin
      reset_model();
      reset_count++;
    end
  endfunction

  function void write(apb_txn txn);
    bit mapped;
    bit expected_slverr;
    int unsigned reg_index;

    if (txn == null) begin
      mismatch_count++;
      `uvm_error("APB_NULL_TXN", "Received a null transaction")
      return;
    end
    observed_count++;

    // Unaligned requests are outside this project's checking contract.
    if (txn.addr[1:0] != 2'b00) begin
      mismatch_count++;
      `uvm_error("APB_UNALIGNED",
        $sformatf("Unsupported unaligned address 0x%08h", txn.addr))
      return;
    end

    mapped = (txn.addr <= 32'h0000_000C);
    expected_slverr = !mapped || (txn.write && txn.addr == 32'h0000_000C);

    // Case inequality also detects unknown DUT responses.
    if (txn.slverr !== expected_slverr) begin
      mismatch_count++;
      `uvm_error("APB_RESPONSE",
        $sformatf("addr=0x%08h write=%0b: expected PSLVERR=%0b, got %0b",
                  txn.addr, txn.write, expected_slverr, txn.slverr))
      return;
    end

    // Expected errors neither update the model nor require valid read data.
    if (expected_slverr)
      return;

    reg_index = int'(txn.addr[3:2]);
    if (txn.write) begin
      for (int byte_index = 0; byte_index < 4; byte_index++) begin
        if (txn.strb[byte_index])
          expected_regs[reg_index][8*byte_index +: 8] =
            txn.wdata[8*byte_index +: 8];
      end
    end else if (txn.rdata !== expected_regs[reg_index]) begin
      mismatch_count++;
      `uvm_error("APB_READ_DATA",
        $sformatf("addr=0x%08h: expected PRDATA=0x%08h, got 0x%08h",
                  txn.addr, expected_regs[reg_index], txn.rdata))
    end
  endfunction

  function void check_phase(uvm_phase phase);
    super.check_phase(phase);
    if (observed_count == 0) begin
      mismatch_count++;
      `uvm_error("APB_NO_TRAFFIC", "No completed APB transactions were observed")
    end
    if (expected_transactions >= 0 &&
        observed_count != expected_transactions) begin
      mismatch_count++;
      `uvm_error("APB_COUNT",
        $sformatf("Expected %0d completed transactions, observed %0d",
                  expected_transactions, observed_count))
    end
  endfunction

  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    // This is a checker summary, not an overall test PASS declaration.
    `uvm_info("APB_SCOREBOARD",
      $sformatf("Observed=%0d mismatches=%0d resets=%0d expected=%0d",
                observed_count, mismatch_count, reset_count,
                expected_transactions), UVM_LOW)
  endfunction
endclass : apb_scoreboard
