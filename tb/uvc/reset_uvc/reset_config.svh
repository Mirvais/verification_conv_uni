
/*==============================================================================
 configuration object for reset uVC

 Purpose:
  • Holds agent settings and the virtual interface handle for the reset uVC.
  • Shared by agent, driver, and monitor via the UVM config DB.

 Fields:
  • is_active   : whether sequencer/driver should be created and run.
  • has_monitor : whether the monitor should be instantiated.
  • m_vif       : virtual `reset_if` handle bound in tb_top/top_config.
==============================================================================*/

class reset_config extends uvm_object;

    // The Sequencer and driver are activated
    bit is_active = 1;

    // The monitor is active. 
    bit has_monitor = 1;

    // virtual RESET interface.
    virtual reset_if m_vif;


    //===============
    // - Factory registration 
    // - Auto-generates get/print/copying/compare
    //===============
    `uvm_object_utils_begin(reset_config)

      `uvm_field_int       (is_active,   UVM_ALL_ON|UVM_DEC)
      `uvm_field_int       (has_monitor, UVM_ALL_ON|UVM_DEC)

    `uvm_object_utils_end

    //===============
    // Constructor
    //===============
    function new (string name = "reset_config");

        super.new(name);
        
    endfunction : new


endclass : reset_config
