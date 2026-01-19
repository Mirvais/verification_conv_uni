/*==============================================================================
  Configuration object for main_module uVC
  - Holds virtual `main_module_if` handle (bound in tb_top/top_config).
  - Controls whether the agent is active/passive and whether the monitor runs.
==============================================================================*/

class mm_config extends uvm_object;

    //-----------------
    // Control flags
    //-----------------
    // For now the main_module agent is purely passive (monitor only),
    // but we keep is_active for future extensions.
    bit is_active = UVM_PASSIVE;

    // The monitor is active.
    bit has_monitor = 1;

    // Per-test transaction log for main_module path (0 = quiet, 1 = print)
    bit mm_monitor_has_tr_print = 0;



    //-----------------
    // Virtual interface
    //-----------------
    virtual mm_if m_vif;



    //===============
    // Factory registration
    //===============
    `uvm_object_utils_begin(mm_config)
      `uvm_field_int(is_active,             UVM_ALL_ON | UVM_DEC)
      `uvm_field_int(has_monitor,           UVM_ALL_ON | UVM_DEC)
      `uvm_field_int(mm_monitor_has_tr_print, UVM_ALL_ON | UVM_DEC)
    `uvm_object_utils_end



    //===============
    // Constructor
    //===============
    function new(string name = "mm_config");

        super.new(name);

    endfunction : new



endclass : mm_config
