# ======================================================
# Global Configuration (Windows / Linux Compatible)
# ======================================================

# ------------------------------------------------------
# Detect OS (optional, mainly for debug)
# ------------------------------------------------------
set OS_NAME $tcl_platform(os)
puts "Detected OS: $OS_NAME"

# ------------------------------------------------------
# Project root
# ------------------------------------------------------
# 1: File root (recommanded)
set SCRIPT_DIR [file normalize [file dirname [info script]]]
set base_geo   $SCRIPT_DIR

# 2: Fxied root on Windows
# set base_geo "C:/projects/verification-accelerator-main"

puts "Project root: $base_geo"

# ------------------------------------------------------
# Project sub-directories
# ------------------------------------------------------
set rtl  [file join $base_geo rtl]
set tb   [file join $base_geo tb]


# Fixed root on Linux
#set TECH_LIBS_PATH "/usr/local-eit/cad2/cmpstm/oldmems/mem2011"
# File root

set TECH_LIBS_PATH [file join $base_geo Behavior_Models_65nm]

set LIB_DIR        [file join $base_geo libs]

# ------------------------------------------------------
# Questa / UVM paths
# ------------------------------------------------------
# ------------------------------------------------------
# Detect QUESTA_HOME (Windows AppsAnywhere friendly)
# ------------------------------------------------------
if {[info exists ::env(QUESTA_HOME)]} {
    set QUESTA_HOME [file normalize $::env(QUESTA_HOME)]
    puts "QUESTA_HOME (from env) = $QUESTA_HOME"
} else {
    # Try to locate vsim
    set VSIM_PATH [auto_execok vsim]
    if {$VSIM_PATH eq ""} {
        puts "ERROR: vsim not found in PATH"
        return
    }

    # auto_execok may return a list
    set VSIM_PATH [lindex $VSIM_PATH 0]

    # vsim.exe is typically in <QUESTA_HOME>/win64
    set QUESTA_HOME [file dirname [file dirname $VSIM_PATH]]
    set QUESTA_HOME [file normalize $QUESTA_HOME]

    puts "QUESTA_HOME (inferred) = $QUESTA_HOME"
}

set UVM_PRECOMPILED [file join $QUESTA_HOME uvm-1.2]
set QUESTA_UVM_SRC  [file join $QUESTA_HOME verilog_src questa_uvm_pkg-1.2 src]
set UVM_SRC         [file join $QUESTA_HOME verilog_src uvm-1.2 src]

puts "QUESTA_HOME     = $QUESTA_HOME"
puts "QUESTA_UVM_SRC  = $QUESTA_UVM_SRC"
puts "UVM_SRC         = $UVM_SRC"

# ------------------------------------------------------
# Compilation switches
# ------------------------------------------------------
set COMPILE_RTL        "YES"
set COMPILE_TECH_LIBS "YES"
set COMPILE_UVM        "NO"
set USE_UVM_EXT        "NO"

set SHOW_VLOG_CMDS     "NO"
set ENABLE_DEBUGDB    "NO"

# ======================================================
# vlog wrapper (print full vlog command)
# ======================================================
if {[llength [info commands ::vlog_real]] == 0} {

    rename ::vlog ::vlog_real

    proc ::vlog {args} {
        global SHOW_VLOG_CMDS

        if {[string equal -nocase $SHOW_VLOG_CMDS "YES"]} {
            puts "### VLOG_CMD: vlog {*}$args"
        }

        ::vlog_real {*}$args
    }
}

# ======================================================
# Transcript logging
# ======================================================
set LOG_DIR [file join $base_geo logs]
if {![file exists $LOG_DIR]} {
    file mkdir $LOG_DIR
}

set timestamp [clock format [clock seconds] -format %Y%m%d_%H%M]
set LOG_FILE  [file join $LOG_DIR "transcript_${timestamp}.log"]

transcript file $LOG_FILE
puts "Transcript logging enabled → $LOG_FILE"
