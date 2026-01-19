
class sram_config extends uvm_object;

    `uvm_object_utils(sram_config)



    virtual sram_if m_vif;


    //=======================
    // Protocol knobs
    //=======================

    bit          has_ready             = 1'b1;

    bit          gate_reads_with_ready = 1'b0;


    //=======================
    // Defaults for driver behavior
    //=======================

    int unsigned write_pulse_cycles    = 1;

    //=======================
    // Polarity / active-state table
    //   key   : signal name (string)
    //   value : literal active value on the pin (0=active-low, 1=active-high)
    //=======================

    logic signal_active_state[string];


    //=======================
    // Constructor
    //=======================

    function new(string name = "sram_config");

        super.new(name);
        //-----------------
        // Wrapper signals whose polarity matters:
        //   WRITEn: write-active when low (active value = 0)
        //-----------------
        signal_active_state["WRITEn"] = 1'b0;

    endfunction : new


endclass : sram_config
