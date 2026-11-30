# Validation report — revision 1.0

Local release candidate: Slew v5 (November 30, 2026). This report records pre-silicon verification; it is not a silicon characterization or a certification of hazard-free operation.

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

## SKY130 physical implementation — 2026-11-30

The initial TTSKY26d implementation at commit `07319bf` passed the remote workflows and Precheck. The local flow reproduced the initial results and was then optimized without modifying the functional RTL. The final local candidate is Slew v5; its final remote workflow results have not yet been obtained.

| Component | Validated version / configuration |
| --- | --- |
| LibreLane | 3.0.14 (Docker) |
| Tiny Tapeout support tools | `41dbb514` |
| PDK | sky130A, open_pdks revision `8afc8346a57fe1ab7934ba5a6056ea8b43078e71` |
| Standard-cell library | sky130_fd_sc_hd |
| Tile | 1x1 |
| MCLK constraint | 20 ns (50 MHz) |
| Nominal application clock | 1024 Hz |

### Timing constraints and physical optimization

The initial implementation constrained only MCLK, leaving 13 sequential clock pins without an associated clock. The final timing model uses the following clocks (times in ns, at the implementation constraint):

| Clock | Period | Rising edge | Falling edge |
| --- | ---: | ---: | ---: |
| clk | 20 | 0 | 10 |
| osc_1hz | 20480 | 10220 | 20460 |
| osc_64hz | 320 | 140 | 300 |
| button_event | 320 | 140 | 300 |

The first two generated clocks use explicit edge indices to preserve the divider phase relationship. The event clock is a periodic timing abstraction of the debounced button's possible rising edges; it is not a periodic signal in operation. The default LibreLane I/O constraints, clock uncertainty, and electrical limits are retained.

Applying all clocks during CTS caused an unexpected OpenROAD failure while treating the divider output network as a clock tree. Restricting CTS to the primary clock avoided this failure, but a primary-clock-only optimization followed by full-clock signoff revealed 114 hold/removal occurrences. The final `timing_pnr.sdc` therefore selects the full constraints in `OpenROAD.ResizerTimingPostCTS` and `OpenROAD.ResizerTimingPostGRT` and uses the default primary-clock constraints in other PnR steps. `SIGNOFF_SDC_FILE` selects `timing.sdc` throughout signoff STA. The clock driver pins are resolved from named nets rather than hard-coded cell instance numbers.

The linter excludes `TIMESCALEMOD` only for black-box models, in addition to the preexisting black-box exceptions. No project RTL warnings are suppressed by this change. The final flow also enables design repair and timing repair after global routing, with slew margins of 30% after global placement and 40% after global routing. The electrical limits themselves were not relaxed.

| Iteration | Maximum slew violations | Hold/removal occurrences | Flow result |
| --- | ---: | ---: | --- |
| Initial implementation | 41 | 0 (incomplete clock coverage) | PASS |
| SDC v2 | 41 | 114 | FAIL |
| SDC v3 | 41 | 0 | PASS |
| Slew v1 | 41 | 0 | PASS |
| Slew v2 | 11 | 6 | FAIL |
| Slew v3 | 11 | 0 | PASS |
| Slew v4 | 8 | 0 | PASS |
| Slew v5 | 0 | 0 | PASS |

### Physical implementation results

| Metric | Initial local implementation | Final local implementation |
| --- | ---: | ---: |
| Standard cells (including taps) | 473 | 490 |
| Standard-cell area (µm², including taps) | 2990.37 | 3114.24 |
| Core utilization (including taps) | 18.13% | 18.88% |
| Mapped sequential cells | 35 | 35 |
| Routed wire length (µm) | 4620 | 4840 |
| Lint warnings | 446 | 0 |
| Worst reported setup slack (ns) | +9.849350 | +7.445154 |
| Worst reported hold slack (ns) | +0.110264 | +0.034707 |
| Maximum slew violations | 41 | 0 |
| Maximum capacitance/fanout violations | 0 / 0 | 0 / 0 |
| Magic DRC and LVS errors | 0 / 0 | 0 / 0 |

The baseline timing results are not directly comparable in coverage because only MCLK was constrained. The `design__instance__count__hold_buffer` metric in the final run is 4, reflecting the last repair step rather than the total number of delay elements. Local KLayout DRC and XOR are disabled by the project's physical configuration and are not claimed as passed. The final metrics report zero antenna violations and zero critical disconnected pins.

### Nine-corner static timing analysis

| Parasitic / PVT corner | Worst setup slack (ns) | Worst hold slack (ns) |
| --- | ---: | ---: |
| min_ff_n40C_1v95 | 13.120430 | 0.034707 |
| nom_ff_n40C_1v95 | 13.098607 | 0.035743 |
| max_ff_n40C_1v95 | 13.076305 | 0.036655 |
| min_tt_025C_1v80 | 11.704755 | 0.200895 |
| nom_tt_025C_1v80 | 11.674788 | 0.202422 |
| max_tt_025C_1v80 | 11.644985 | 0.203631 |
| min_ss_100C_1v60 | 7.555635 | 0.679137 |
| nom_ss_100C_1v60 | 7.500097 | 0.681882 |
| max_ss_100C_1v60 | 7.445154 | 0.683930 |

All nine corners report zero setup, hold, slew, capacitance and fanout violations. Recovery and removal are included in the applicable max/min path checks. The STA reports are the evidence for the full-clock analysis; the SDC exported in `final/sdc` may reflect the primary-clock-only PnR constraint rather than the full signoff constraint. Preserve the two source SDC files and the final post-PnR reports when archiving results.

### Final functional gate-level regression

The final powered netlist (`final/pnl/*.pnl.v`) was simulated with Icarus Verilog 14.0 (devel), cocotb 2.1.0.dev0+41564633, and the SKY130 HD functional Verilog models with power pins enabled. The logical-only netlist lacks the power ports expected by the testbench and must not be used with this configuration.

| Test | Result | Simulated time (ns) |
| --- | --- | ---: |
| default_cycle_and_pending_during_red | PASS | 25098500 |
| zero_guard_short_red_and_held_button | PASS | 5889500 |
| maximum_configuration_and_reset | PASS | 39002000 |
| Total | 3 PASS, 0 FAIL, 0 SKIP | 69990000 |

Wall-clock time: 4.35 s. The regression uses a 1 us MCLK period with the original divider ratios. The tests verify pin-level behavior under the exercised scenarios, not cycle-by-cycle equivalence for all input sequences. No SDF back-annotation was used; the functional simulation is not timing validation.

## Limitations and remaining sign-off work

- **Timing abstraction:** the OpenSTA clock report shows an anomalous approximately 140 ns skew for `osc_64hz` at a generated-clock source. Path inspection suggests phase accounting, but this interpretation has not been conclusively resolved. Signals such as the debounced button also serve as data in feedback logic; their dual clock/data timing interpretation warrants independent review. Default I/O constraints are generic, not a measured board timing contract. Zero violations apply to the analyzed model only.
- **Asynchronous logic:** legal SKY130 set/reset flip-flop mapping was observed. Static timing analysis and ideal state-code enumeration do not establish mutual exclusion or absence of glitches in physical asynchronous control paths, especially at reset and state transitions. The delay buffers added by the resizer can change relative path delays. A debounced request coincident with an active request reset may be lost by design.
- **Simulation:** SDF files were generated for nine corners but have not been annotated in simulation. Minimum-pulse behavior, metastability, reset transitions and phase-boundary cases merit further investigation. The 50 MHz timing constraint is not a silicon-characterized Fmax.
- **External hardware:** the nominal 1024 Hz clock, board reset, display polarity, pin mapping and output loading must be confirmed on the actual ETR board and fabricated chip. No silicon measurements exist yet. This is an educational design, not a safety-certified traffic controller.
- **Final submission:** repeat the official RTL and gate-level tests, GDS build, docs generation and Tiny Tapeout Precheck on the final committed configuration. Compare the remote metrics with the local candidate before submission. The initial remote PASS does not certify the revised physical implementation.

## Reproduction and retained evidence

Use the commands in [README.md](README.md) with the listed tool versions. Preserve the final metrics, post-PnR STA reports, SDF, netlists, hardening log, functional test results and FST in a local implementation archive; commit the RTL, configuration, source SDC, tests and documentation rather than generated implementation artifacts. The initial generic synthesis output and static checks are recorded in the existing `test/` logs; the final local metrics are the source of the physical results above.
