//==============================================================================
// SRAM write transaction (main_module → scoreboard)
//==============================================================================

class mm_seq_item extends uvm_sequence_item;

    `uvm_object_utils(mm_seq_item)

    // Match scoreboard expectations
    logic [11:0] addr;
    logic [31:0] wdata;

    function new(string name = "mm_seq_item");
        super.new(name);
    endfunction : new


//=================================================================================================
// Recording
//=================================================================================================

    function void do_record(uvm_recorder recorder);

        super.do_record(recorder);
        //-----------------
        recorder.record_field("addr",  addr,  $bits(addr),  UVM_HEX);
        recorder.record_field("wdata_hi", wdata[31:16], $bits(wdata[31:16]), UVM_HEX);
        recorder.record_field("wdata_lo", wdata[15:0],  $bits(wdata[15:0]),  UVM_HEX);

    endfunction : do_record

endclass : mm_seq_item
