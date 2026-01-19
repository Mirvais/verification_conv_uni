#!/bin/bash
set -euo pipefail

# ======================================================
# 1) COMPILE (vlog)
# ======================================================

vlog -sv -cover bcesf -timescale 1ns/1ns \
  +incdir+UVM/clock_uvc \
  +incdir+UVM/reset_uvc \
  +incdir+UVM/id_stage_uvc \
  +incdir+UVM/exe_out_uvc \
  +incdir+UVM/exe_stage_uvc \
  +incdir+ID_EXE_STAGE/TB \
  \
  ID_EXE_STAGE/DUT/common.sv \
  UVM/clock_uvc/clock_if.sv \
  UVM/reset_uvc/reset_if.sv \
  UVM/id_stage_uvc/id_stage_if.sv \
  UVM/exe_stage_uvc/exe_stage_if.sv \
  UVM/exe_out_uvc/exe_out_if.sv \
  \
  ID_EXE_STAGE/DUT/alu.sv \
  ID_EXE_STAGE/DUT/ALU_control.sv \
  ID_EXE_STAGE/DUT/execute_stage.sv \
  ID_EXE_STAGE/DUT/instruction_pkg.sv \
  ID_EXE_STAGE/DUT/register_file.sv \
  ID_EXE_STAGE/DUT/control.sv \
  ID_EXE_STAGE/DUT/Decompression.sv \
  ID_EXE_STAGE/DUT/decode_stage.sv \
  ID_EXE_STAGE/DUT/top_wrapper.sv \
  \
  ID_EXE_STAGE/TB/tb_top.sv


# ======================================================
# 2) SIMULATE (vsim) - batch mode
# ======================================================

vsim -c work.tb_top \
  -sv_seed 7979700 \
  +UVM_NO_RELNOTES \
  +UVM_VERBOSITY=UVM_HIGH \
  +UVM_TESTNAME=basic_test \
  -do "run -all; quit"


# ======================================================
# 3) RUN REFERENCE MODEL
# ======================================================

python3.6 ID_EXE_STAGE/REF_MODEL/id_ex.py


# ======================================================
# (Optional) Re-compile + interactive sim with waves
# This block is the same compile again, then launches GUI.
# ======================================================

vlog -sv -cover bcesf -timescale 1ns/1ns \
  +incdir+UVM/clock_uvc \
  +incdir+UVM/reset_uvc \
  +incdir+UVM/id_stage_uvc \
  +incdir+UVM/exe_out_uvc \
  +incdir+UVM/exe_stage_uvc \
  +incdir+ID_EXE_STAGE/TB \
  \
  ID_EXE_STAGE/DUT/common.sv \
  UVM/clock_uvc/clock_if.sv \
  UVM/reset_uvc/reset_if.sv \
  UVM/id_stage_uvc/id_stage_if.sv \
  UVM/exe_stage_uvc/exe_stage_if.sv \
  UVM/exe_out_uvc/exe_out_if.sv \
  \
  ID_EXE_STAGE/DUT/alu.sv \
  ID_EXE_STAGE/DUT/ALU_control.sv \
  ID_EXE_STAGE/DUT/execute_stage.sv \
  ID_EXE_STAGE/DUT/instruction_pkg.sv \
  ID_EXE_STAGE/DUT/register_file.sv \
  ID_EXE_STAGE/DUT/control.sv \
  ID_EXE_STAGE/DUT/Decompression.sv \
  ID_EXE_STAGE/DUT/decode_stage.sv \
  ID_EXE_STAGE/DUT/top_wrapper.sv \
  \
  ID_EXE_STAGE/TB/tb_top.sv


vsim -i work.tb_top \
  -sv_seed 7979700 \
  -coverage \
  +UVM_NO_RELNOTES \
  +UVM_VERBOSITY=UVM_HIGH \
  +UVM_TESTNAME=basic_test \
  -do "add wave sim/:tb_top:*; run -all"
