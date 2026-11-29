# Traffic Light Controller

**Tiny Tapeout SKY130 — TTSKY26d | Revision 1.0 (2026-11-29)**

Author: Tiago M Dias\
Instituto Superior de Engenharia de Lisboa (ISEL)\
Contact: tiago.dias@isel.pt

## Project overview

A dedicated digital controller for a vehicular traffic light, with a pushbutton to request a temporary stop in traffic. The controller stores one pending request, enforces a green guard period, and then sequences the yellow and red lights. A hexadecimal seven-segment display shows the remaining red countdown; its decimal point indicates a pending request.

The design is based on the first assessed assignment of the Fundamentals of Digital Systems (FSD) course at ISEL for the 2026/2027 academic year. It extends the original CPLD-oriented design with configurable guard and red times, clock division, reset synchronization, button debouncing, and diagnostic outputs for ASIC implementation.

**[Project documentation (datasheet source)](docs/info.md)** describes the full operating sequence, timing configuration, request handling, display, internal architecture, pin assignments, and hardware test instructions. The nominal external clock is 1024 Hz. The original assignment's timing settings are six guard ticks, four yellow ticks, and nine red ticks.

## Repository organization

| Path | Contents |
| --- | --- |
| `src/` | Thirteen Verilog-2005 modules and physical design configuration |
| `test/` | Component testbench, cocotb system tests, and consistency checks |
| `docs/info.md` | Functional description and hardware operating instructions |
| `info.yaml` | Tiny Tapeout metadata, pin assignments, and source list |
| `.github/workflows/` | Tiny Tapeout build, test, and documentation workflows |
| [VALIDATION.md](VALIDATION.md) | Verification results and outstanding sign-off requirements |

Top module: `tt_um_tmdias_traffic_light_controller`. The requested physical area is one tile (1x1).

## Local verification (Ubuntu 24.04 LTS)

The local environment was validated in an Ubuntu 24.04.5 LTS virtual machine (GA kernel 6.8) using the [OSS CAD Suite](https://github.com/YosysHQ/oss-cad-suite-build), release 2026-11-29, for Linux x64. See the [Tiny Tapeout testing guide](https://tinytapeout.com/hdl/testing/).

Install the auxiliary packages and extract the suite (after downloading and verifying the release archive):

```sh
sudo apt update
sudo apt install git make wget curl unzip
sudo tar -xzf oss-cad-suite-linux-x64-20261129.tgz -C /opt
source /opt/oss-cad-suite/environment
```

Activate the suite in each new terminal before running local HDL tools. Its bundled Python and cocotb were sufficient for the local tests; no additional Python environment was required. The GitHub Actions workflow uses its own Python environment and the pinned dependencies in `test/requirements.txt`.

Run static checks, compile the RTL, and simulate the elementary components from the repository root:

```sh
python3 test/check_structure.py
python3 test/check_test_expectations.py
iverilog -g2005 -Wall -s tt_um_tmdias_traffic_light_controller \
    -o /tmp/traffic_light.vvp src/*.v
iverilog -g2005 -Wall -s tb_components -o /tmp/components.vvp src/*.v test/tb_components.v
vvp /tmp/components.vvp
```

Run the cocotb system tests and inspect the waveforms:

```sh
cd test
make clean
make
python3 -m cocotb_tools.check_results results.xml
gtkwave tb.fst
cd ..
```

The tests accelerate the external clock to a 1 us simulated period while preserving clock-cycle relationships. For a generic synthesis smoke test (not technology mapping):

```sh
yosys -p 'read_verilog src/*.v; synth -top tt_um_tmdias_traffic_light_controller; check -assert; stat'
```

## Tiny Tapeout integration and validation

The project targets the [Tiny Tapeout SKY130 Verilog template](https://github.com/TinyTapeout/ttsky-verilog-template) and the `ttsky26d` actions. The documentation workflow uses `info.yaml` and `docs/info.md` to generate the datasheet preview.

Local Verilog compilation, elementary-component simulation, all three RTL cocotb tests, and generic Yosys synthesis have passed. The RTL tests were repeated successfully after adding explicit `timescale` directives. See [VALIDATION.md](VALIDATION.md) for tool versions, results, limitations, and outstanding sign-off requirements. SKY130 technology mapping, gate-level simulation, timing analysis, physical verification, and the official workflows remain pending.

## License

Copyright (c) 2026 Tiago M Dias. Licensed under the Apache License, Version 2.0; see [LICENSE](LICENSE). The Tiny Tapeout infrastructure remains subject to its applicable notices and license. The original course assignment document is not included in the repository.
