# ======================================================
# Technology Library Compilation
# ======================================================

if {[string equal -nocase $COMPILE_TECH_LIBS "YES"]} {

    # Hard-stop on any error inside this script
    onerror {abort all}

    if {![info exists TECH_LIBS_PATH]} {
        puts "ERROR: TECH_LIBS_PATH is not defined!"
        abort all
    }

    set tech_lib_file [file join $TECH_LIBS_PATH SPHS_151013.v]

    if {![file exists $tech_lib_file]} {
        puts "ERROR: Tech lib file not found:"
        puts "       $tech_lib_file"
        abort all
    }

    puts "Compiling tech lib:"
    puts "  $tech_lib_file"

    vlog -work MEMORY \
         +acc \
         $tech_lib_file

} else {
    puts "TechLib: compile skipped."
}

}
