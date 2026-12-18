# APB4 UVM Verification

A SystemVerilog/UVM testbench for the PULP `apb_regs` peripheral, with an
independent register model, protocol checks, and functional coverage.

## Status

The testbench integration and three directed tests are implemented. On
2026-12-19, Vivado 2024.2 simulation passed smoke (10 transfers), error (10),
and byte-write (4) tests at seed 1 after a local RTL fix for partial-write
preservation. All three runs reported zero UVM errors/fatals. Coverage closure
is pending.

RTL review also identified potential register updates during SETUP.
Run results and the remaining verification work are tracked in
[WORKFLOW.md](WORKFLOW.md).

## DUT configuration

- APB4 with one requester and one peripheral.
- 32-bit address and data, four byte strobes, 4-byte register spacing.
- Asynchronous active-low reset and zero wait states.
- Word-aligned accesses with `PPROT` held at zero.

| Address | Register | Access | Reset value |
|---|---|---|---|
| `0x00` | DATA0 | RW | `0x00000000` |
| `0x04` | DATA1 | RW | `0x00000000` |
| `0x08` | DATA2 | RW | `0x00000000` |
| `0x0C` | ID | RO | `0x41504234` |

### Checking contract

- Successful RW writes update bytes selected by `PSTRB` and preserve other
  bytes. A zero-strobe write leaves the register unchanged.
- Reads return the expected register value. RO writes and accesses outside
  `0x00..0x0F` return `PSLVERR`.
- Errored writes leave the model unchanged. Read payload is checked only on
  successful reads.
- Reset restores the register model and cancels incomplete transfers.
  Unaligned accesses and runtime changes to register-side inputs are outside
  the current scope.

## Testbench

Sequences send items through the sequencer to the driver. The driver controls
the APB interface, which connects to the DUT through an adapter. The monitor
publishes completed transfers to the scoreboard and coverage collector, and
sends reset notifications to the scoreboard. Sampled protocol checks validate
APB timing and signal stability.

| Test | Scope | Expected transfers |
|---|---|---:|
| `apb_smoke_test` | Reset-value reads and full-word RW writes/reads | 10 |
| `apb_error_test` | RO errors, out-of-map accesses, and zero-strobe writes | 10 |
| `apb_byte_write_test` | Preservation of unselected bytes across writes | 4 |

## Run

Use PowerShell with Vivado 2024.2 tools on `PATH`.

```powershell
# Compile sources.
.\sim\compile_tb.ps1

# Compile, elaborate, and run the smoke test.
.\sim\run_tb.ps1 -TestName apb_smoke_test -Seed 1

# Reuse a successful build when sources have not changed.
.\sim\run_tb.ps1 -TestName apb_error_test -Seed 1 -SkipBuild
.\sim\run_tb.ps1 -TestName apb_byte_write_test -Seed 1 -SkipBuild
```

Both scripts accept `-VivadoBin 'C:\Xilinx\Vivado\2024.2\bin'`.
Build logs are saved under `results/tb_compile/`; test logs and waveforms under
`results/runs/<test>_seed<seed>/`. The runner requires zero UVM errors/fatals,
an observed reset, and the expected number of completed transfers to report PASS.

## Repository layout

| Directory | Contents |
|---|---|
| `tb/agent/` | Transaction, configuration, sequencer, driver, monitor, agent |
| `tb/env/` | Environment, scoreboard, coverage |
| `tb/sequences/`, `tb/tests/` | Stimulus and UVM tests |
| `tb/top/` | Interface, DUT adapter, clock/reset, simulation top |
| `tb/assertions/` | Sampled APB protocol checks |
| `sim/` | Source lists and compile/run scripts |
| `third_party/` | Pinned DUT sources, dependencies, and licenses |
| `results/` | Generated output, excluded from Git |

## RTL provenance

The DUT comes from `pulp-platform/apb` at revision
`4821618d652cb2b219483f037395b902771a44dd`. Supporting RTL comes from
`pulp-platform/common_cells` v1.16.2. A local patch fixes the APB reset-history
flag. Sources retain their upstream licenses. Revision and patch details are in
[third_party/README.md](third_party/README.md).
