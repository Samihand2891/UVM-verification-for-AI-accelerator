# PyUVM accelerator verification — learning checklist

We will build this one component at a time, explain the UVM idea beside the code,
and keep the passing direct-Cocotb test as a baseline.

## Progress

- [x] Confirm the existing Cocotb K=3 test passes with Icarus.
- [x] Set up the separate PyUVM folder and Python runner.
- [x] **1. PyUVM smoke test:** make a `uvm_test` run and check reset-visible status.
- [x] **2. Transaction model:** define one matrix operation (`K`, `A`, and `B`).
- [x] **3. Sequence and sequencer:** create a directed K=3 operation and send it as an item.
- [x] **4. Driver:** load A/B, pulse `start`, and wait for completion.
- [x] **5. Agent connection:** connect the sequencer to the driver and run a K=3 item.
- [x] **6. Monitor:** observe host writes, completion, and result reads.
- [x] **7. Scoreboard:** independently calculate `C = A × B` and compare all 16 words.
- [x] **8. Environment:** assemble the agent, monitor, and scoreboard under a reusable environment.
- [x] **9. Directed scenarios:** cover K boundaries, invalid K, signed corners, and reset recovery.
  - [x] K=1 and K=64 boundaries.
  - [x] Invalid K=0 and K=65 report `error`, remain idle, and produce no valid result.
  - [x] Reset followed by a valid K=2 recovery operation.
  - [x] Signed INT8 corner data includes -128, 127, -1, and 0.
  - [x] Busy-write rejection: probe writes during K=64 and check the result remains unchanged.
- [x] **10. Coverage and random tests:** three seeded operations (seed `20261115`); scoreboard reports tested K values, sign/zero classes, and signed endpoints.
- [x] **11. Checker confidence:** temporarily biased the expected C[0][0] by +1; simulation failed with coordinate, actual, expected, and mismatch count. Removed the probe and reran the passing suite.

## Synthesis and physical implementation

Current repository state: pre-place Sky130 HD estimates remain in `scripts/ppa_sky130.sh` and `scripts/systolic_sweep.sh`. A first block-level ORFS run for `top` completed through GDS, DRC, and LVS using provisional 10 ns timing constraints. Configuration and the pinned Docker runner are in `physical_design/orfs/`; reports and generated data are under ignored `results/orfs/`. Routed size/precision sweeps and a clean-from-scratch rerun remain open.

### 12. Synthesis flow and evidence

- [x] **12.1 Define the initial implementation target:** `top`, ROWS=4, COLS=4, IN_W=8, ACC_W=32, K_MAX=64, SAT=0; active-low asynchronous reset; Sky130 HD TT 1.8 V library; provisional 10 ns clock and 2 ns IO budgets.
- [ ] **12.2 Confirm synthesizable hierarchy:** elaborate `top` and `systolic` with explicit parameters; resolve black boxes, inferred latches, undriven signals, width warnings, and unsupported constructs. `top` synthesis check reports zero problems; review remaining canonicalization and platform-cell warnings.
- [x] **12.3 Freeze a verified RTL baseline:** `make sim TOP=top`, PyUVM, and Cocotb all passed at RTL revision `0032a9c`, with the initial target parameters above.
- [x] **12.4 Create reproducible synthesis scripts:** ORFS config and pinned Docker runner define the source list, top/parameters, Sky130 platform, SDC, and output directory.
- [ ] **12.5 Complete timing constraints:** specify clock period and uncertainty, input/output delays, input transition, output loads, and false/multicycle paths only when justified by the interface. Review `synthesis/abc_sky130.constr` against the selected design and library.
- [x] **12.6 Map sequential and arithmetic cells:** mapped to Sky130 HD TT. The input/output buffers became 4,608 enabled standard-cell flops; there are no SRAM macros in this run.
- [x] **12.7 Check the synthesized netlist:** `synth_check.txt` reports zero problems and ORFS LEC checks passed during timing repair/finalization.
- [x] **12.8 Capture synthesis reports:** synthesis, placement, routed timing, power-grid, DRC, and LVS reports are saved under `results/orfs/`; configuration and image digest are documented in `physical_design/orfs/` and the README.
- [ ] **12.9 Make PPA sweeps reproducible:** run size and precision sweeps from a clean checkout; store machine-readable results and distinguish pre-place estimates from routed results. Document limitations of ABC delay and assumed sequential overhead.

### 13. Physical design flow setup

- [x] **13.1 Select and pin the flow:** OpenROAD-flow-scripts Docker image pinned by digest in `physical_design/orfs/run_docker.sh`.
- [x] **13.2 Configure the Sky130 platform:** use the ORFS `sky130hd` platform views consistently for synthesis and physical design.
- [x] **13.3 Define initial floorplan inputs:** 40% target utilization, square aspect ratio, `unithd` placement site, ORFS pin placement, 0.50 placement density; resulting core/die dimensions are in the final reports.
- [x] **13.4 Plan power delivery:** platform PDN generated; VDD/VSS connectivity passed. Static worst drop was 0.000231 V (0.01%); no EM signoff was run.
- [x] **13.5 Add physical-only cells:** platform inserted tap, filler, clock, timing-repair, and antenna cells; placement checks passed.
- [x] **13.6 Define initial IO and clock assumptions:** `clk`, active-low async reset, 10 ns clock, 0.20 ns uncertainty, and 2 ns IO delays are constrained. These are provisional assumptions, not system requirements.
- [x] **13.7 Create repeatable run configuration:** config, SDC, pinned Docker runner, and output path are in `physical_design/orfs/` and `results/orfs/`.

### 14. Place, clock, route, and signoff checks

- [x] **14.1 Floorplan and initial checks:** floorplan, IO placement, tap insertion, PDN, and placement checks completed.
- [x] **14.2 Global placement and legalization:** placement completed; detailed-place report shows zero slew, fanout, capacitance, setup, hold, and placement violations.
- [x] **14.3 Clock-tree synthesis:** CTS inserted 604 clock buffers; post-CTS timing repair found no setup or hold violations.
- [x] **14.4 Global and detailed routing:** routing and antenna repair completed; final detailed-router violation count was zero and KLayout DRC passed. Incremental global routing emitted a congestion warning after diode insertion; retain this as a physical-design limitation to review.
- [x] **14.5 Parasitic extraction and timing:** routed SPEF extracted; final TT timing reported 0.091 ns setup slack, 0.140 ns hold slack, and about 100.9 MHz Fmax at the provisional constraint.
- [x] **14.6 Physical verification:** KLayout DRC reported zero violations; KLayout LVS reported matching netlists; VDD/VSS connectivity passed.
- [x] **14.7 Power and reliability estimates:** static IR analysis completed. Power is an ORFS estimate under default activity assumptions; EM and multi-corner signoff remain outside this run.
- [x] **14.8 Final implementation report:** results, settings, run image digest, and output paths documented in this checklist and the project README.
- [x] **14.9 Compare implementation results:** mapped cell area (265,850 µm²) and final cell area (297,744 µm²) recorded; routed timing and physical-only cell impact documented in the README.
- [ ] **14.10 Re-run from clean state:** demonstrate that the documented command regenerates the selected reports from RTL and configuration, without relying on stale intermediates.

## Final goal — optimize the RTL-to-GDSII pipeline

Optimize the RTL choices, implementation parameters, constraints, and Tcl/ORFS setup using
repeatable routed results. Keep the current 4×4 INT8 run as the baseline. A candidate counts as
an improvement only when it meets the agreed design constraints and passes the required physical
checks; compare routed results rather than relying only on pre-place estimates.

- [ ] **FG.1 Set the optimization target:** define the required workload/configurations and the
  objective (for example, area, timing, power, or a weighted tradeoff), plus hard limits. Use
  realistic clock and IO requirements instead of the current provisional SDC values.
- [ ] **FG.2 Validate the baseline inputs:** close the remaining hierarchy/lint warnings, review
  the SDC for unconstrained paths and justified exceptions, and record the baseline RTL revision,
  tool image digest, and configuration.
- [ ] **FG.3 Automate controlled sweeps:** make RTL parameters and relevant synthesis, floorplan,
  placement, CTS, and routing settings selectable from the scripts/Tcl configuration. Run
  parameter sweeps (including array size and supported precision/configuration choices) with
  consistent constraints and capture machine-readable settings and PPA results.
- [ ] **FG.4 Optimize and compare candidates:** use synthesis and routed timing/area/power reports
  to identify bottlenecks; change RTL architecture or flow settings one group at a time, record
  each experiment, and compare candidates against the objective and baseline.
- [ ] **FG.5 Validate the selected implementation:** rerun the best candidate from a clean state;
  confirm timing, routing, DRC, LVS, and power-grid checks; save its GDS, reports, exact commands,
  and reproducibility metadata.
- [ ] **FG.6 Document remaining signoff scope:** identify any checks outside this block-level flow
  that would be needed for a chip/tapeout target, such as foundry signoff decks, multi-corner
  timing, EM/IR signoff, and padframe/package integration.

## Current interface assumptions

- Default design: 4 rows × 4 columns, signed INT8 inputs, signed 32-bit accumulated outputs.
- A and B are loaded through the host write ports before `start`.
- The host supplies K as a count from 1 through 64; zero and values above 64 are rejected.
- Results are read in row-major order after `result_valid` becomes high.
- A and B writes presented while `busy` is high are ignored; load matrices before `start`.
