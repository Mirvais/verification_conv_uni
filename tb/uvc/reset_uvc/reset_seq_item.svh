
/*==============================================================================
reset transaction

  • a reset operation with delay and length.
  
  Carries monitor-observed values (`reset_value`, `clocks`).
  • reset_value  : sampled (monitor writes, scoreboard reads).
  • clocks       : cycles elapsed between reset transitions (monitor writes).
==============================================================================*/

class reset_seq_item extends uvm_sequence_item;

    // Delay before activate reset
    rand int unsigned reset_delay;

    // Reset length
    rand int unsigned reset_length;

    // Monitored 
    bit reset_value;
    int unsigned clocks; // observed length by monitor


    //===============
    // - Factory registration 
    // - Auto-generates get/print/copying/compare
    //===============

    `uvm_object_utils_begin(reset_seq_item)
      `uvm_field_int       (reset_delay,  UVM_DEFAULT|UVM_DEC)
      `uvm_field_int       (reset_length, UVM_DEFAULT|UVM_DEC)
      `uvm_field_int       (reset_value,  UVM_DEFAULT|UVM_DEC)
      `uvm_field_int       (clocks,       UVM_DEFAULT|UVM_DEC)
    `uvm_object_utils_end

    //===============
    // recording
    //===============
    function void do_record(uvm_recorder recorder);

        super.do_record(recorder);
        //-----------------
        recorder.record_field("reset_delay",  reset_delay,  $bits(reset_delay),  UVM_DEC);
        recorder.record_field("reset_length", reset_length, $bits(reset_length), UVM_DEC);
        recorder.record_field("reset_value",  reset_value,  $bits(reset_value),  UVM_DEC);
        recorder.record_field("clocks",       clocks,       $bits(clocks),       UVM_DEC);

    endfunction : do_record

    //===============
    // Constructor
    //===============

    function new (string name = "reset_seq_item");

        super.new(name);

    endfunction : new

endclass : reset_seq_item
