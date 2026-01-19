/*==============================================================================
  SRAM transaction
==============================================================================*/

class sram_seq_item extends uvm_sequence_item;

    //=======================
    // Request fields
    //=======================
    rand bit          is_write;
    //-----------------------
    randc logic [10:0] addr;
    //-----------------------
    rand logic [31:0] wdata;

    //=======================
    // Response fields
    //=======================
    logic [31:0]      rdata;

    //=======================
    // Optional pacing knobs 
    //=======================
    randc int unsigned rd_latency_cycles;
    //-----------------------
    constraint c_latency_range {
        rd_latency_cycles inside {[0:31]};
    }

    //=======================
    // Unique transaction ID
    //=======================
    static int unsigned class_tr_id = 0;
           int unsigned tr_id;


    //=======================
    // Constructor
    //=======================
    function new(string name = "sram_seq_item");

        super.new(name);
        //------------------
        tr_id             = '0;
        rdata             = '0;
        rd_latency_cycles = '0;

    endfunction : new



    //=======================
    // Helper for unique IDs
    //=======================

    static function int unsigned alloc_tr_id();

        alloc_tr_id = class_tr_id;
        class_tr_id++;

    endfunction : alloc_tr_id



    //=======================
    // pre_randomize / post_randomize
    //=======================

    function void pre_randomize();
        super.pre_randomize();
    endfunction : pre_randomize


    function void post_randomize();
        super.post_randomize();
    endfunction : post_randomize



    //=======================
    /* Factory registration
       These fields will be included in copy/compare/print
       Note:
         - Keep UVM_NORECORD here and do custom do_record below (like APB)
    */
    //=======================
    `uvm_object_utils_begin(sram_seq_item)

      `uvm_field_int(tr_id,             UVM_DEFAULT | UVM_DEC | UVM_NORECORD)

      `uvm_field_int(is_write,          UVM_DEFAULT | UVM_DEC | UVM_NORECORD)
      `uvm_field_int(addr,              UVM_DEFAULT | UVM_HEX | UVM_NORECORD)
      `uvm_field_int(wdata,             UVM_DEFAULT | UVM_HEX | UVM_NORECORD)

      `uvm_field_int(rdata,             UVM_DEFAULT | UVM_HEX | UVM_NORECORD)

      `uvm_field_int(rd_latency_cycles, UVM_DEFAULT | UVM_DEC | UVM_NORECORD)


    `uvm_object_utils_end



    //=======================
    // Recording
    //=======================

    function void do_record(uvm_recorder recorder);

        super.do_record(recorder);
        //-----------------

        // Always
        recorder.record_field("wr",   is_write, $bits(is_write), UVM_DEC);
        recorder.record_field("addr", addr,     $bits(addr),     UVM_HEX);
        recorder.record_field("tr_id", tr_id,  $bits(tr_id),  UVM_DEC);

        // Writes
        if (is_write) begin
            recorder.record_field("wdata", wdata,  $bits(wdata),  UVM_HEX);
            //-----------------
            return;
        end

        // Reads
        recorder.record_field("rdata", rdata, $bits(rdata), UVM_HEX);
        recorder.record_field("lat",   rd_latency_cycles, $bits(rd_latency_cycles), UVM_DEC);

    endfunction : do_record


endclass : sram_seq_item
