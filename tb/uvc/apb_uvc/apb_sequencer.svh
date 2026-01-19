/*==============================================================================
  APB sequencer

  - Extends the built-in uvm_sequencer#(apb_seq_item)
  - Adds an analysis port for publishing seq_ids (window_id + 3 tr_ids)
==============================================================================*/

class apb_sequencer extends uvm_sequencer #(apb_seq_item);

    `uvm_component_utils(apb_sequencer)

    //-----------------
    // Publish: window mapping (seq_ids)
    // 
    //-----------------
    uvm_analysis_port #(seq_ids) seq_ids_ap;

    //===============
    // Constructor
    //===============
    function new(string name = "apb_sequencer", uvm_component parent = null);

        super.new(name, parent);
        //-----------------
        seq_ids_ap = new("seq_ids_ap", this);

    endfunction : new


endclass : apb_sequencer
