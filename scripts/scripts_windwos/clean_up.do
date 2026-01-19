# ======================================================
# Move trash artifacts into questa_artifacts
# Coverage + logs already have their own folders, so we don't touch them.
# ======================================================
proc move_if_exists {src dst_dir} {
    if {[file exists $src]} {
        file rename -force $src [file join $dst_dir [file tail $src]]
    }
}

proc stash_questa_artifacts {} {
    global ART_DIR

    #-----------------
    # Common single-file artifacts
    #-----------------
    move_if_exists "vsim.wlf"              $ART_DIR
    move_if_exists "wave.wlf"              $ART_DIR
    move_if_exists "vsim.dbg"              $ART_DIR
    move_if_exists "tcl_stacktrace.txt"    $ART_DIR
    move_if_exists "vish_stacktrace.vstf"  $ART_DIR
    move_if_exists "vsim_stacktrace.vstf"  $ART_DIR
    move_if_exists "certe_dump.xml"        $ART_DIR


    #-----------------
    # Any extra WLFs/debug dumps that still ended up in root
    #-----------------
    foreach f [glob -nocomplain "*.wlf"] {
        move_if_exists $f $ART_DIR
    }
    foreach f [glob -nocomplain "*.dbg"] {
        move_if_exists $f $ART_DIR
    }
}

stash_questa_artifacts
puts "Questa artifacts moved → $ART_DIR"
