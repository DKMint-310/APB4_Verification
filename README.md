# APB4 UVM Verification

A SystemVerilog/UVM testbench for the PULP `apb_regs` peripheral, with an
independent register model, protocol checks, and functional coverage.

**Vivado 2024.2 regression, 2026-12-19** — 10 normal runs passed across
1,017 completed transfers. All 3 diagnostic tests detected the expected faults.
The merged functional coverage report recorded 71/71 planned bins.

## Quick start

Run from the repository root with Vivado 2024.2 on `PATH`.

```powershell
# Build and run one test
powershell -NoProfile -ExecutionPolicy Bypass -File .\sim\run_tb.ps1 -TestName apb_smoke_test

# Build once and run the full regression
powershell -NoProfile -ExecutionPolicy Bypass -File .\sim\regress.ps1
```

Both scripts accept `-VivadoBin 'C:\Xilinx\Vivado\2024.2\bin'`. Use `-SkipBuild`
only when the compiled sources are unchanged. See `results/regression.txt`
for the summary, `results/tb_compile/` for build logs and
`results/runs/<test>_seed<seed>/` for each `simulate.log` and `waves.wdb`.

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
- Reset restores the model and cancels incomplete transfers. The agent
  samples reset on rising edges. Subcycle pulses, unaligned accesses and
  changes to register-side inputs are outside the verification scope.

## Testbench

Sequences send items through the sequencer to the driver. The driver controls
the APB interface, which connects to the DUT through an adapter. The monitor
publishes completed transfers to the scoreboard and coverage collector, and
sends reset notifications to the scoreboard. Sampled protocol checks validate
APB timing and signal stability. A separate checker watches `reg_q_o` for
changes outside the byte lanes of a completed write. A test-only fixture
can delay ACCESS at the adapter to exercise wait states and timeouts.

| Test | Scope | Expected transfers |
|---|---|---:|
| `apb_smoke_test` | Reset-value reads and full-word RW writes/reads | 10 |
| `apb_error_test` | RO errors, out-of-map accesses, and zero-strobe writes | 10 |
| `apb_byte_write_test` | Preservation of unselected bytes across writes | 4 |
| `apb_mask_test` | All 16 masks on each RW word and address isolation | 195 |
| `apb_back_to_back_test` | Contiguous RR, RW, WW and WR pairs | 7 |
| `apb_reset_test` | Abort during SETUP and stalled ACCESS, then read all registers | 10 |
| `apb_wait_test` | One and three wait cycles on reads and writes | 4 |
| `apb_random_test` | Random requests and idle gaps, then RW readback | 259 per seed |

## Regression criteria

Normal runs require zero UVM errors and fatals, reset detection, matching
transfer counts and matching data and responses. The default random seeds
are 1, 7 and 42. The regression merges 71 functional bins from normal runs
and lists missing indices per group. These cover 48 register/mask combinations,
6 direction/region combinations, 4 adjacent pairs, 3 idle lengths, 3 wait
lengths, 5 write data patterns and 2 responses. RTL code coverage is separate.

Three diagnostic tests deliberately generate UVM errors. The regression
checks their IDs, counts and scoreboard mismatches separately. To reproduce
one, pass its name and `-CheckDetection` to `run_tb.ps1`. Without that flag
the runner reports the injected error as a failure.

| Diagnostic test | Required diagnostic |
|---|---|
| `apb_timeout_test` | One `APB_TIMEOUT`, followed by a successful recovery read |
| `apb_protocol_fault_test` | Two `APB_PROTOCOL` errors for read strobes in SETUP and ACCESS |
| `apb_response_fault_test` | One `APB_RESPONSE` for an inverted error response |

## Repository layout

| Directory | Contents |
|---|---|
| `tb/agent/` | Transaction, configuration, sequencer, driver, monitor, agent |
| `tb/env/` | Environment, scoreboard, coverage |
| `tb/sequences/`, `tb/tests/` | Stimulus and UVM tests |
| `tb/top/` | Interface, DUT adapter, clock/reset, simulation top |
| `tb/assertions/` | Sampled APB protocol and register timing checks |
| `sim/` | Source lists and compile/run scripts |
| `third_party/` | Pinned DUT sources, dependencies, and licenses |
| `results/` | Generated output, excluded from Git |

## RTL provenance

The DUT comes from `pulp-platform/apb` at revision
`4821618d652cb2b219483f037395b902771a44dd`. Supporting RTL comes from
`pulp-platform/common_cells` v1.16.2. Local fixes preserve unselected bytes
and prevent SETUP writes. Run `python scripts/check_vendor.py` to check the
vendored files. Sources retain their upstream licenses. Patch details are in
[third_party/README.md](third_party/README.md).
