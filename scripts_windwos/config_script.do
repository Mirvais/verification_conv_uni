# ======================================================
# Paths and Options
# ======================================================

#TODO: change address
set base_geo           "D:/VLSI/Modelsimstuff/convolution_geo"
set rtl                "$base_geo/rtl"
set tb                 "$base_geo/tb"

#TODO: change address
set TECH_LIBS_PATH     "$base_geo/Behavior_Models_65nm"
set LIB_DIR            "$base_geo/libs"

#TODO: find out how to see the path
set UVM_PRECOMPILED    "C:/questasim64_2024.1/uvm-1.2"

# YES/NO
#TODO: YES
set COMPILE_RTL       "YES"
set COMPILE_TECH_LIBS "YES"



# NEW: Questa UVM debug pkg path
set QUESTA_UVM_SRC     "C:/questasim64_2024.1/verilog_src/questa_uvm_pkg-1.2/src"
# UVM optional compilation
set UVM_SRC            "C:/questasim64_2024.1/verilog_src/uvm-1.2/src"

set COMPILE_UVM       "NO"
set USE_UVM_EXT       "NO"
set SHOW_VLOG_CMDS    "NO"
set ENABLE_DEBUGDB    "NO"


# ======================================================
# Enable/Disable full vlog commands
# ======================================================


# Only install the wrapper ONCE per simulator session
if {[llength [info commands ::vlog_real]] == 0} {

    # Rename original vlog to a hidden internal name
    rename ::vlog ::vlog_real

    # Wrapper vlog that prints the full command, then calls the real vlog
    proc ::vlog {args} {
        global SHOW_VLOG_CMDS

        if {[string equal -nocase $SHOW_VLOG_CMDS "YES"]} {
            puts "### VLOG_CMD: vlog {*}$args"
        }

        # Call the real vlog
        ::vlog_real {*}$args
    }
}


# ======================================================
# Transcript logging
# ======================================================
set LOG_DIR "logs"
if {![file exists $LOG_DIR]} {
    file mkdir $LOG_DIR
}

# Optional: timestamped log file
set LOG_FILE "$LOG_DIR/transcript_[clock format [clock seconds] -format %Y%m%d_%H%M].log"

transcript file $LOG_FILE
puts "Transcript logging enabled → $LOG_FILE"

