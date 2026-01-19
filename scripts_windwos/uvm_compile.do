

# ======================================================
# UVM Selection Logic
# ======================================================
if {[string equal -nocase $COMPILE_UVM "YES"]} {
    puts "### COMPILING UVM FROM SOURCE ###"
    vlog \
        -work uvm \
        -sv \
        +acc \
        +define+UVM_NO_DPI \
        +incdir+$UVM_SRC \
        "$UVM_SRC/uvm_pkg.sv"
} else {
    puts "### USING PRECOMPILED UVM ###"
    vmap uvm $UVM_PRECOMPILED
}

# ======================================================
# Questa UVM debug package (optional GUI helpers)
# (compiled into UVM_EXT, using precompiled uvm)
# ======================================================
if {[string equal -nocase $USE_UVM_EXT "YES"]} {
    puts "### COMPILING UVM_EXT (questa_uvm_pkg) ###"
    vlog \
        -work UVM_EXT \
        -sv \
        -L uvm \
        +acc \
        +incdir+$UVM_SRC \
        +incdir+$QUESTA_UVM_SRC \
        "$QUESTA_UVM_SRC/questa_uvm_pkg.sv"
} else {
    puts "### UVM_EXT (questa_uvm_pkg) DISABLED ###"
}
