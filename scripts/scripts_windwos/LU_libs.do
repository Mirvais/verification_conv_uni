if {[string equal -nocase $COMPILE_TECH_LIBS "YES"]} {
    vlog -work MEMORY +acc "$TECH_LIBS_PATH/SPHS_151013.v"
} else {
    puts "TechLib: mapped (compile skipped)."
}
