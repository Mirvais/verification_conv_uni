//=================================================================================================
// File: sram_sequencer.svh
// Description:
//     Sequencer for SRAM wrapper UVC.
//=================================================================================================


class sram_sequencer extends uvm_sequencer #(sram_seq_item);

    `uvm_component_utils(sram_sequencer)



//-----------------
// Constructor
//-----------------
    function new(string name, uvm_component parent = null);
        super.new(name, parent);
    endfunction : new


endclass : sram_sequencer
