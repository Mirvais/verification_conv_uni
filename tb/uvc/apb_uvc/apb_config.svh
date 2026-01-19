/*==============================================================================
  Configuration object for APB uVC
rtual `apb_if` handle bound in tb_top/top_config.
==============================================================================*/

class apb_config extends uvm_object;


    //-----------------
    // Control flags
    //-----------------
    // The Sequencer and driver are activated
    bit is_active = UVM_ACTIVE;

    // The monitor is active.
    bit has_monitor = 1;

    // Per-test transaction log (0 = quiet, 1 = print)
    bit apb_has_print_transactions = 1;


    //-----------------
    // Virtual interface
    //-----------------
    virtual apb_if m_vif;


    //===============
    // Factory registration
    //===============
    `uvm_object_utils_begin(apb_config)
      `uvm_field_int(is_active,   UVM_ALL_ON | UVM_DEC)
      `uvm_field_int(has_monitor, UVM_ALL_ON | UVM_DEC)
    `uvm_object_utils_end


    //===============
    // Constructor
    //===============
    function new(string name = "apb_config");

        super.new(name);

    endfunction : new


endclass : apb_config
