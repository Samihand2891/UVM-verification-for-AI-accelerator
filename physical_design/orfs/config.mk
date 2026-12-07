# OpenROAD-flow-scripts configuration for the integrated accelerator.
# Run with the project mounted at /workspace in the ORFS container.

export PLATFORM = sky130hd
export DESIGN_NAME = top
export DESIGN_NICKNAME = tiny_ai_top

export VERILOG_FILES = $(sort $(wildcard /workspace/rtl/*.sv))
export SDC_FILE = /workspace/physical_design/orfs/constraint.sdc
export WORK_HOME = /workspace/results/orfs

# Match the verified RTL defaults explicitly so implementation runs are repeatable.
export VERILOG_TOP_PARAMS = ROWS 4 COLS 4 IN_W 8 ACC_W 32 K_MAX 64 SAT 0

# Initial floorplan values. Tune these after reviewing synthesis area and congestion.
export CORE_UTILIZATION = 40
export PLACE_DENSITY = 0.50
export TNS_END_PERCENT = 100
