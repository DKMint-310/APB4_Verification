# Third-party RTL

The verification repository vendors a subset of two upstream repositories,
with the local APB fixes documented below.

| Directory | Upstream | Fixed revision | License |
|---|---|---|---|
| apb | https://github.com/pulp-platform/apb | 4821618d652cb2b219483f037395b902771a44dd | SHL-0.51 |
| common_cells | https://github.com/pulp-platform/common_cells | 46b3907d9ac97861ab5dee27d177b76530fdd038 (v1.16.2) | SHL-0.51 |

See each directory's LICENSE and the original file copyright headers.
Original upstream SHA-256 digests and source paths are recorded in
`manifest.json`. `python scripts/check_vendor.py` checks the exact patched
digest for `apb_regs.sv` and the original upstream digests for all other files.

The common_cells version is the version declared by APB's upstream Bender.yml.
Only addr_decode, cf_math_pkg and the registers macros are needed here.
Full-package dependencies common_verification and tech_cells_generic are not
used by this subset. The copied Bender.yml files document upstream provenance;
they are not the build entry points for this partial snapshot. Use `sim/dut.f`.

The APB source file contains both apb_regs and apb_regs_intf, so APB interface,
package and mapping/type macros are included even when selecting apb_regs.

## Local APB fixes

On 2026-12-19, the `has_reset_q` flop in `apb/src/apb_regs.sv` was changed to
use `has_reset_d` as its D input. The upstream self-feedback kept the flag low
after reset, causing partial writes to merge with initialization values and
lose unselected bytes. The reproducer is `apb_byte_write_test`, which writes
`0x11223344`, replaces the low byte with `0xDD`, and expects `0x112233DD`.

The original write enable also allowed updates at the end of SETUP. With
`apb_register_checks` enabled, the smoke test exposed three early changes on
`reg_q_o` even though all readbacks matched. Gating `reg_update` with
`resp_o.pready` (PSEL and PENABLE in this DUT) defers each update until
the completing ACCESS edge. The same smoke test then reported no errors.

The upstream revision, license headers, and baseline hashes are retained.
