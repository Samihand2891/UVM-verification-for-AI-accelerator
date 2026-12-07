# Tiny AI Accelerator

![RTL regression](https://img.shields.io/badge/RTL%20%2B%20UVM-regression%20passing-2ea043)
![Physical design](https://img.shields.io/badge/RTL--to--GDS-baseline%20complete-2ea043)
![Current focus](https://img.shields.io/badge/current%20focus-flow%20optimization-d29922)

## A. Project introduction and progress

This project implements and verifies a parameterized, buffered **4 × 4 output-stationary systolic
accelerator**. It computes matrix multiplication, `C = A × B`, using signed INT8 inputs and 32-bit
accumulators. The design is parameterized for array dimensions, operand and accumulator widths,
maximum K, and optional saturation.

The project has progressed from RTL and UVM-style verification to a baseline Sky130HD
RTL-to-GDSII run. The current final goal is to optimize the RTL-to-GDSII flow parameters and
Tcl/SDC setup.

| Workstream | Status | Evidence |
|---|---|---|
| RTL blocks and integrated top | ✅ Complete | `rtl/`, self-checking SystemVerilog testbenches |
| PyUVM and cocotb verification | ✅ Complete | `testbench/pyuvm/`, `testbench/cocotb/` |
| Generic and Sky130 pre-P&R PPA studies | ✅ Baseline complete | Plots in Section C; scripts in `scripts/` |
| Baseline Sky130HD RTL-to-GDSII | ✅ Complete | GDS generated; KLayout DRC: 0 violations; LVS: netlists match |
| Flow parameter and Tcl/SDC optimization | 🟡 In progress | Tune and compare implementation settings and constraints |

### Design at a glance

| Parameter | Current baseline |
|---|---|
| Array | 4 × 4 processing elements |
| Input format | Signed INT8 |
| Accumulator | Signed 32-bit |
| K range | 1–64; invalid K values are rejected |
| Peak array throughput | 16 MAC operations per cycle |
| RTL configuration | `ROWS=4 COLS=4 IN_W=8 ACC_W=32 K_MAX=64 SAT=0` |

The top integrates input buffers, a controller FSM, the systolic array, and output memory.
Within the array, A values move across each row and B values move down each column. Each
processing element accumulates one output value.

## B. Reproduce with Makefile, SDC/Tcl, and ORFS commands

Run these commands from the repository root.

### RTL simulation and synthesis

```bash
make sim TOP=top
make sim TOP=systolic P="ROWS=4 COLS=4"
make sim-vl TOP=systolic
make lint TOP=systolic
make synth TOP=top
```

`make synth` runs generic Yosys synthesis. For the PyUVM test, use the project’s Python
environment with cocotb and PyUVM installed:

```bash
cd testbench/pyuvm
make sim PYTHON=python
cd ../..
```

The Sky130 pre-P&R estimate scripts use a local Sky130 PDK installation:

```bash
scripts/ppa_sky130.sh systolic ROWS=8 COLS=8
scripts/systolic_sweep.sh
scripts/adder_depth.sh ks
```

### ORFS RTL-to-GDSII

Docker is required. The project wrapper pins the ORFS image, mounts this repository into the
container, and runs the OpenROAD Flow Scripts stages. Run the full flow, including DRC and LVS:

```bash
./physical_design/orfs/run_docker.sh
```

To run and inspect the flow stage by stage:

```bash
./physical_design/orfs/run_docker.sh synth
./physical_design/orfs/run_docker.sh floorplan
./physical_design/orfs/run_docker.sh place
./physical_design/orfs/run_docker.sh cts
./physical_design/orfs/run_docker.sh route
./physical_design/orfs/run_docker.sh finish
./physical_design/orfs/run_docker.sh drc
./physical_design/orfs/run_docker.sh lvs
```

The wrapper keeps intermediate and final outputs in `results/orfs/` on the host. The final GDS
is written to:

```text
results/orfs/results/sky130hd/tiny_ai_top/base/6_final.gds
```

### Configuration and Tcl/SDC constraints

Edit `physical_design/orfs/config.mk` to change the platform, top module, RTL parameters,
core utilization, or placement density. The baseline parameter line is:

```make
export VERILOG_TOP_PARAMS = ROWS 4 COLS 4 IN_W 8 ACC_W 32 K_MAX 64 SAT 0
```

Timing constraints are in `physical_design/orfs/constraint.sdc`. SDC is Tcl-based; the current
file creates a 10 ns clock, applies uncertainty and input/output delays, and sets output load.
The core commands are:

```tcl
create_clock -name core_clock -period 10.0 [get_ports clk]
set_clock_uncertainty 0.20 [get_clocks core_clock]
set_input_delay 2.0 -clock core_clock [all_inputs -no_clocks]
set_output_delay 2.0 -clock core_clock [all_outputs]
set_load 0.005 [all_outputs]
```

These are provisional block-level assumptions. Change them to reflect the intended interface and
clock target before using timing as a system-level target. ORFS invokes its own Tcl scripts for
synthesis and physical implementation; the commands above are the project's SDC constraints,
not a replacement for the ORFS flow.

## C. Plots and output results

The checked-in plots summarize verification, latency, throughput, area, and architecture-level
PPA studies. The PPA tables below are **pre-P&R estimates** unless stated otherwise.

### Verification and cycle-level characterization

The regression includes the unit testbenches, the systolic and top-level tests, and the PyUVM
suite. The recorded characterization runs compared 7,440 output words with zero mismatches.

![Latency by K](results/02_latency_vs_k.png)

![Throughput by K](results/03_throughput_vs_k.png)

![Controller timing](results/04_fsm_timing_k4.png)

![Verification overview](results/05_verification_effort.png)

### Integrated top synthesis

Yosys generic synthesis reports 22,917 cells and 5,540 flip-flops for the integrated top.
The input buffers hold 4,096 bits at K_MAX=64 and are the largest contributor to the flip-flop
count.

![Integrated top area breakdown](results/06_area_breakdown_top.png)

### PPA versus array size

Sky130HD typical-corner pre-P&R estimate for the systolic array, INT8, ACC_W=32:

![PPA versus array size](results/07_ppa_vs_array_size.png)

| Array | Cells | Area (µm²) | Fmax (MHz) | Peak GOPS |
|---|---:|---:|---:|---:|
| 2 × 2 | 2,421 | 20,563 | 115 | 0.9 |
| 4 × 4 | 9,843 | 84,136 | 114 | 3.6 |
| 8 × 8 | 39,374 | 341,107 | 117 | 15.0 |
| 16 × 16 | 160,343 | 1,376,809 | 113 | 57.9 |

### PPA versus precision

Pre-P&R estimate for a 4 × 4 array with ACC_W = 2 × IN_W + 16:

![PPA versus precision](results/08_ppa_vs_precision.png)

| Input width | Accumulator width | Cells | Area (µm²) | Fmax (MHz) | Peak GOPS |
|---:|---:|---:|---:|---:|---:|
| INT4 | 24 | 4,278 | 39,329 | 159 | 5.1 |
| INT8 | 32 | 9,843 | 84,136 | 114 | 3.6 |
| INT16 | 48 | 28,864 | 231,618 | 72 | 2.3 |

### Adder depth study

![Adder depth](results/09_adder_depth.png)

The adder study compares ripple-carry, 4-bit block CLA, and Kogge–Stone structures across
multiple widths. The measured logic-depth and cell-count tradeoffs are shown in the plot.

## D. GDSII layout and continuing optimization

The image below shows the initial full-chip view of the routed Sky130HD block layout. The actual
GDSII file is produced by the ORFS run and is available locally at
`results/orfs/results/sky130hd/tiny_ai_top/base/6_final.gds`.

![Tiny AI Accelerator initial routed GDSII layout](docs/images/tiny-ai-top-layout.png)

### Baseline physical-design results

| Metric | Initial result |
|---|---:|
| Platform corner | Sky130HD, typical, 25 °C, 1.8 V |
| Mapped synthesis cell area | 265,850 µm² |
| Final standard-cell area | 297,744 µm² |
| Core area / die area | 662,547 / 667,889 µm² |
| Setup slack / hold slack | 0.091 / 0.140 ns |
| KLayout DRC | 0 violations |
| KLayout LVS | Netlists match |

This is a **baseline implementation**, not the end of the physical-design work. Optimization of
the RTL-to-GDSII flow parameters and Tcl/SDC constraints is continuing. The 10 ns clock, 0.20 ns
uncertainty, and 2 ns input/output budgets are provisional. The initial run also reported a
global-route congestion warning during antenna-diode repair, while final detailed routing and
KLayout DRC completed without reported violations. The GDS is a block-level layout, not a
pad-framed chip.

Next, compare changes to floorplan utilization, placement density, timing constraints, and routing
settings against area, timing, congestion, DRC, and LVS results. Routed size/precision sweeps and
power estimation remain future work.
