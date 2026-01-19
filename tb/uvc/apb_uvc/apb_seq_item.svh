/*==============================================================================
  APB transaction
==============================================================================*/

class apb_seq_item extends uvm_sequence_item;

//TODO:
// in the lab files the constraints are in the sequence not sequence item


    rand bit        write;
    //-----------------------
    rand bit [11:0] addr;
        
    constraint addr_dut_valid {
        addr inside {12'h000, 12'h004, 12'h008, 12'h00C, 12'h010, 12'h014};
    }
    //-----------------------
    // byte3 -> bits [31:24], byte2 -> [23:16], byte1 -> [15:8], byte0 -> [7:0]
    rand bit [7:0]  byte3;
    rand bit [7:0]  byte2;
    rand bit [7:0]  byte1;
    rand bit [7:0]  byte0;
    
    constraint c_byte_ranges {
        byte3 inside {[0:255]};
        byte2 inside {[0:255]};
        byte1 inside {[0:255]};
        byte0 inside {[0:255]};
    }
    //-----------------------
    // Packed 32-bit word that actually goes to the DUT
    bit  [31:0]     wdata;



    //=======================
    // Response fields
    //=======================

    /* OFM readback correlation metadata (SRAM address space)
       Response tr from driver needs to have these*/
    bit          has_sram_key;
    logic [10:0] sram_addr_key;

    bit [31:0] rdata;
    bit        error;



    //=======================
    // pre and mid transaction delays
    //=======================
    rand int unsigned pre_tr_delay_wr;
    rand int unsigned pre_tr_delay_rd;
    rand int unsigned mid_tr_delay_wr;
    rand int unsigned mid_tr_delay_rd;
    rand int unsigned prdata_delay_rd;

    constraint c_wait_ranges {
        pre_tr_delay_wr inside {[0:3]};
        pre_tr_delay_rd inside {[0:3]};
        mid_tr_delay_wr inside {[0:3]};
        mid_tr_delay_rd inside {[0:3]};
        prdata_delay_rd inside {[0:3]};
    }


    //=======================
    // Unique transaction ID
    //=======================
    static int unsigned class_tr_id = 0;
           int unsigned tr_id;


    //=======================
    // Constructor
    //=======================
    function new(string name = "apb_seq_item");

        super.new(name);
        //------------------
        tr_id = '0;
        has_sram_key  = 1'b0;
        sram_addr_key = '0;
        prdata_delay_rd = '0;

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

    //=======================
    // After randomize: pack bytes into wdata
    //=======================

    function void post_randomize();

        super.post_randomize();
        //-------------------
        // Pack the four bytes into the 32-bit bus word
        wdata = {byte3, byte2, byte1, byte0};

    endfunction : post_randomize

    //=======================
    /* Factory registration
       these fileds will be included in copy/compare/print
        //TODO: 
        using the all on option does not allow for removing anything from recording
         uvm_field_int(mid_tr_delay_rd, UVM_ALL_ON | UVM_DEC) */
    //=======================
    `uvm_object_utils_begin(apb_seq_item)

      `uvm_field_int(tr_id,           UVM_DEFAULT | UVM_DEC | UVM_NORECORD)

      `uvm_field_int(write,           UVM_DEFAULT | UVM_DEC | UVM_NORECORD)
      `uvm_field_int(addr,            UVM_DEFAULT | UVM_HEX | UVM_NORECORD)

      `uvm_field_int(byte3,           UVM_DEFAULT | UVM_HEX | UVM_NORECORD)
      `uvm_field_int(byte2,           UVM_DEFAULT | UVM_HEX | UVM_NORECORD)
      `uvm_field_int(byte1,           UVM_DEFAULT | UVM_HEX | UVM_NORECORD)
      `uvm_field_int(byte0,           UVM_DEFAULT | UVM_HEX | UVM_NORECORD)

      `uvm_field_int(wdata,           UVM_DEFAULT | UVM_HEX | UVM_NORECORD)

      `uvm_field_int(has_sram_key,    UVM_DEFAULT | UVM_DEC | UVM_NORECORD)
      `uvm_field_int(sram_addr_key,   UVM_DEFAULT | UVM_HEX | UVM_NORECORD)
      `uvm_field_int(rdata,           UVM_DEFAULT | UVM_HEX | UVM_NORECORD)
      `uvm_field_int(error,           UVM_DEFAULT | UVM_DEC | UVM_NORECORD)

      `uvm_field_int(pre_tr_delay_wr, UVM_DEFAULT | UVM_DEC | UVM_NORECORD)
      `uvm_field_int(pre_tr_delay_rd, UVM_DEFAULT | UVM_DEC | UVM_NORECORD)
      `uvm_field_int(mid_tr_delay_wr, UVM_DEFAULT | UVM_DEC | UVM_NORECORD)
      `uvm_field_int(mid_tr_delay_rd, UVM_DEFAULT | UVM_DEC | UVM_NORECORD)
      `uvm_field_int(prdata_delay_rd, UVM_DEFAULT | UVM_DEC | UVM_NORECORD)

    `uvm_object_utils_end


//TODO: ignore
    //=======================
    // Recording 
    // comment out any you don't want recorded
    //=======================
    function void do_record(uvm_recorder recorder);

        bit is_ifm_wr;
        bit is_kernel_wr;
        bit is_rdmode_wr;
        bit is_ofm_rd;



        super.do_record(recorder);

        //-----------------
        is_ifm_wr    = (write && (addr == IIN_ADDR));
        is_kernel_wr = (write && (addr inside {WA_ADDR, WB_ADDR, WC_ADDR}));
        is_rdmode_wr = (write && (addr == RD_MODE_ADDR));
        is_ofm_rd    = (!write && (addr == OUT_ADDR));

        //-----------------
        // Always useful
        //-----------------
        recorder.record_field("write", write, $bits(write), UVM_DEC);
        recorder.record_field("addr_", addr,  $bits(addr),  UVM_HEX);

        //-----------------
        // IFM writes: keep tr_id + full payload
        //-----------------
        if (is_ifm_wr) begin
            recorder.record_field("tr_id_", tr_id, $bits(tr_id), UVM_DEC);

            recorder.record_field("byte3",  byte3, $bits(byte3), UVM_HEX);
            recorder.record_field("byte2",  byte2, $bits(byte2), UVM_HEX);
            recorder.record_field("byte1",  byte1, $bits(byte1), UVM_HEX);
            recorder.record_field("byte0",  byte0, $bits(byte0), UVM_HEX);
            recorder.record_field("wdata",  wdata, $bits(wdata), UVM_HEX);

            recorder.record_field("pre_wr", pre_tr_delay_wr, $bits(pre_tr_delay_wr), UVM_DEC);
            recorder.record_field("mid_wr", mid_tr_delay_wr, $bits(mid_tr_delay_wr), UVM_DEC);

            return;
        end

        //-----------------
        // OFM reads: keep rdata + SRAM key, skip tr_id/bytes/wdata
        //-----------------
        if (is_ofm_rd) begin
            recorder.record_field("rdata_",        rdata,        $bits(rdata),        UVM_HEX);
            recorder.record_field("rdata_hi",      rdata[31:16], $bits(rdata[31:16]), UVM_HEX);
            recorder.record_field("rdata_lo",      rdata[15:0],  $bits(rdata[15:0]),  UVM_HEX);
            recorder.record_field("has_sram_key",  has_sram_key, $bits(has_sram_key), UVM_DEC);
            recorder.record_field("sram_addr_key", sram_addr_key,$bits(sram_addr_key),UVM_HEX);

            recorder.record_field("pre_rd", pre_tr_delay_rd, $bits(pre_tr_delay_rd), UVM_DEC);
            recorder.record_field("mid_rd", mid_tr_delay_rd, $bits(mid_tr_delay_rd), UVM_DEC);
            // if you added prdata_delay_rd:
            // recorder.record_field("pr_rd", prdata_delay_rd, $bits(prdata_delay_rd), UVM_DEC);

            return;
        end

        //-----------------
        // Kernel writes: record addr+wdata(+optional delays)
        //-----------------
        if (is_kernel_wr) begin
            recorder.record_field("wdata",  wdata, $bits(wdata), UVM_HEX);
            recorder.record_field("pre_wr", pre_tr_delay_wr, $bits(pre_tr_delay_wr), UVM_DEC);
            recorder.record_field("mid_wr", mid_tr_delay_wr, $bits(mid_tr_delay_wr), UVM_DEC);
            return;
        end

        //-----------------
        // RD_MODE writes: minimal
        //-----------------
        if (is_rdmode_wr) begin
            recorder.record_field("wdata",  wdata, $bits(wdata), UVM_HEX);
            return;
        end

        //-----------------
        // Default: minimal fallback
        //-----------------
        if (write)
            recorder.record_field("wdata", wdata, $bits(wdata), UVM_HEX);
        else
            recorder.record_field("rdata_", rdata, $bits(rdata), UVM_HEX);

    endfunction : do_record




endclass : apb_seq_item
