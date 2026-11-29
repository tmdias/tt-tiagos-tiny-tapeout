# Validation and sign-off status — revision 1.0

## Performed

- Static text-level check of 13 RTL modules and 13 named module instances, including their port names and connection widths.
- Consistency of RTL filenames, metadata source list, test Makefile source list, top module name, and 24 pin labels.
- Evaluation of all 80 combinations of state and Moore output against the approved table.
- Enumeration of binary intermediate states for the eight normal non-self state transitions. No intermediate-code pulse was found for `pl_r_y`, `rst_guard`, `rst_button`, or `sel_r_y`. The initialization-to-guard transition can produce `green` and `en_seg7` pulses, and the green-to-load-yellow transition can produce an `en_guard` pulse. This does not account for logic-gate propagation or asynchronous reset transitions.
- Python syntax check of the cocotb test file.
- All three pin-test scenarios passed against a separate idealized Python cycle model. This checks test expectations, not RTL behavior; see `test/reference_check.log`.

The actual check output is provided in `test/static_check.log`.

## Local HDL validation — 2026-11-29

The project was compiled, simulated, and synthesized in an Ubuntu 24.04.5 LTS VM (VirtualBox 7.1.18, GA kernel 6.8, 8 vCPUs, 16 GiB RAM) using OSS CAD Suite release 2026-11-29 for Linux x64.

| Tool | Version reported in the VM |
| --- | --- |
| Icarus Verilog | 14.0 (devel), s20260301-1296-ga2f4a3ac1-dirty |
| Verilator | 5.055 devel, v5.054-432-g664f8840e |
| Yosys | 0.71+140, 0aea618d4 |
| GTKWave | 4.0.0-prealpha, e40ba79 |
| Python | 3.11.6 |
| cocotb | 2.1.0.dev0+41564633 |

### Compilation and simulation

- All 13 RTL modules compiled successfully with Icarus Verilog. The initial component-test compilation reported missing `timescale` directives in the RTL modules. Explicit `timescale 1ns/1ps` directives were subsequently added to all 13 RTL modules; no functional RTL change was intended.
- The elementary-component testbench reported `PASS: elementary component tests`, ending at 2260 ns, both before and after the directive change.
- All three cocotb RTL tests passed before and after the directive change. The final regression results are shown below.
- The GTKWave application opened the FST trace successfully; the observed state sequence, guard count, countdown, and request handling were consistent with the tested scenarios. Waveform inspection does not establish physical timing correctness.

| Test | Result | Simulated time (ns) |
| --- | --- | ---: |
| default_cycle_and_pending_during_red | PASS | 25098500 |
| zero_guard_short_red_and_held_button | PASS | 5889500 |
| maximum_configuration_and_reset | PASS | 39002000 |
| Total | 3 PASS, 0 FAIL, 0 SKIP | 69990000 |

Final regression wall-clock time: 3.34 s. The simulation uses a 1 us MCLK period to preserve cycle relationships without using the physical operating period.

### Generic logic synthesis

The supplied Yosys synthesis log and exported Verilog/JSON netlists were generated before the `timescale` correction. `synth` and `check -assert` completed successfully, with zero structural problems reported. The design contains 168 generic logic cells, including 35 flip-flops and 133 combinational cells. No latches, remaining RTL processes, or memories were reported.

| Generic sequential cell | Count |
| --- | ---: |
| `$_DFFE_PP0P_` | 14 |
| `$_DFFSR_PPP_` | 4 |
| `$_DFF_PN1_` | 2 |
| `$_DFF_PP0_` | 15 |
| Total | 35 |

The four Yosys-counted warnings (`Complex async reset for dff`) concern the four down-counter bits. Each was mapped to a generic set/reset flip-flop, with `S = pl & d[i]` and `R = pl & ~d[i]`. The netlist also retains three state flip-flops connected to the diagnostic state output and the expected clock-domain interconnections. These are encouraging generic synthesis results, not proof of legal physical mapping or hazard-free asynchronous control.

### Outstanding validation

The final source revision still requires the official CI tests, SKY130 technology mapping, gate-level regression, physical timing verification, placement and routing, DRC/LVS, and Tiny Tapeout precheck. The generic synthesis should be repeated on the final committed source. The local cocotb build is a development version, not the exact stable version pinned for CI. Verilator version availability was verified, but a separate local lint run has not been reported. No physical area or fabrication-readiness claim is made.

## Required engineering checks

| Item | Required evidence |
| --- | --- |
| RTL functionality | Local elementary-component and cocotb tests passed. Repeat in CI and extend coverage where needed, particularly around reset and phase boundaries. |
| Asynchronous parallel load | Confirm Yosys infers the expected set/reset flip-flop behavior for each down-counter bit; confirm legal SKY130 HD mapping, including set/reset priority, mutual exclusion and pulse width. If mapping fails, revisit the RTL or mapping explicitly; do not silently change the approved architecture. |
| State encoding | Inspect the synthesized register and decode logic. The `fsm_encoding = "none"` attribute is intended to suppress automatic FSM recoding; Boolean equivalence does not guarantee hazard-free gates. |
| Generated clocks | Confirm clock relationships and propagation to divider output and debouncer output nets. Add and verify generated-clock/aperiodic event-clock constraints based on actual mapped pin names. Do not mark the related domains asynchronous merely to suppress violations. |
| Recovery/removal and setup/hold | Check asynchronous preset/reset assertion and release against the 1 Hz and event clock, and status paths into MCLK. Review minimum pulse widths and the possible `en_guard` pulse. |
| Debounce and configuration | Confirm synchronizer implementation and asynchronous input assumptions; DIP switches must be stable before reset release and capture. Confirm the physical timing of reset synchronization in both derived clock domains. |
| Reset transitions | Analyze transitions from every operating state to `init_config`. Normal-transition encoding analysis does not prove these safe. Verify request and guard initialization, and that transient down-counter values are overwritten before use. |
| Functional limitations | Confirm that one pending request, reset priority, a brief zero on display, and phase-dependent timing are acceptable. A request coinciding with active request reset may be lost. |
| Area and sign-off | Confirm fit in 1x1 tile, GDS build, DRC/LVS/precheck, gate-level tests and all relevant timing checks. |
| Demo board | Confirm 1024 Hz clock generation, switch/button wiring, reset behavior and display polarity for the actual board revision. |

## Initial physical configuration

`src/config.json` retains the standard Tiny Tapeout SKY130 template settings with `CLOCK_PERIOD = 20` ns and `CLOCK_PORT = "clk"`. The 20 ns value is a conservative initial implementation target, not the board operating period (976562.5 ns at 1024 Hz). No custom SDC has been activated because the actual post-synthesis pin/net names and generated-clock handling have not yet been inspected. The default configuration alone is not sufficient to sign off this multi-clock design. In particular, review coverage of all sequential endpoints and avoid unverified clock exceptions.

The next implementation step is to run the official TTSKY26d workflows, inspect technology mapping, and establish and verify the final clock constraints. If a synthesis or timing issue necessitates an architectural change, record the change and revalidate the functional behavior before submission.
