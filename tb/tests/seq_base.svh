//==============================================================================
// Convolution base sequence
//   - Owns common plumbing (pre_run, do_write/do_read, set_read_mode)
//   - Owns common flow (body) via run_main() hook
//   - Children implement payload flow in run_main()
//   - Children can hook responses via on_write_rsp()/on_read_rsp()
//==============================================================================

class seq_base extends uvm_sequence #(apb_seq_item);

    `uvm_object_utils(seq_base)

    `uvm_declare_p_sequencer(apb_sequencer)

    top_config m_top_cfg;

    bit seq_has_tr_print = 0;

    // Test will set this so that multiple sequences cover window_id 0..337
    int unsigned window_id_offset;

    // Default random 0-255 but tests can override
    byte var0_min = 8'd0, var0_max = 8'd255;
    byte var1_min = 8'd0, var1_max = 8'd255;
    byte var2_min = 8'd0, var2_max = 8'd255;
    byte var3_min = 8'd0, var3_max = 8'd255;

    // Default FIXED but tests can override
    int unsigned pre_tr_delay_wr_min = 0, pre_tr_delay_wr_max = 0;
    int unsigned pre_tr_delay_rd_min = 1, pre_tr_delay_rd_max = 1;

    int unsigned mid_tr_delay_wr_min = 0, mid_tr_delay_wr_max = 0;
    int unsigned mid_tr_delay_rd_min = 1, mid_tr_delay_rd_max = 1;

    int unsigned prdata_delay_rd_min = 1, prdata_delay_rd_max = 1;

//=================================================================================================
// Builder / Connect
//=================================================================================================

    //=================
    // Constructor
    //=================
    function new(string name = "seq_base");
        super.new(name);
    endfunction : new


    //=========================
    // Tag
    //=========================
    virtual function string seq_tag();
        return "seq_base";
    endfunction : seq_tag

//=================================================================================================
// Helpers
//=================================================================================================

    //=========================
    // Helper: ensure file-based arrays are loaded once
    //   - Fills global ifm_words_from_file[][]
    //=========================
    protected task automatic load_arrays_if_needed();

        static bit loaded = 1'b0;
        //-----------------
        if (loaded)
            return;
        //-----------------
        load_arrays_from_file();
        //-----------------
        loaded = 1'b1;

    endtask : load_arrays_if_needed


    //=========================
    // Hook: pre-run setup
    //   - File-based child can override to load arrays, etc.
    //=========================
    virtual task automatic pre_run();

        /*In seq_base you must do the uvm_config_db::get() yourself because a sequence is a uvm_object and it doesn’t automatically get a top_config handle injected for you.*/
        if (!uvm_config_db#(top_config)::get(null, "", "top_config", m_top_cfg)) begin
            `uvm_fatal(get_name(), "Cannot find <top_config> for sequence!")
        end
        //-----------------
        seq_has_tr_print = m_top_cfg.seq_has_tr_print;

    endtask : pre_run


    //=========================
    // Hook: post-run actions
    //=========================
    virtual task post_ifm();
    endtask : post_ifm


    //=========================
    // Hook: main payload (child implements)
    //=========================
    virtual task run_main();
    endtask : run_main


    //=========================
    // Hook: write response callback
    //=========================
    virtual function void on_write_rsp(apb_seq_item rsp);
    endfunction : on_write_rsp


    //=========================
    // Hook: read response callback
    //=========================
    virtual function void on_read_rsp(apb_seq_item rsp);
    endfunction : on_read_rsp

//=================================================================================================
// Write path
//=================================================================================================

    //=========================
    // rand_write
    //=========================
    virtual function void rand_write(
        ref apb_seq_item tr,
        logic [11:0]    a_addr,
        logic [31:0]    a_data
    );
        //-----------------
        // Deterministic default for ALL writes
        //-----------------
        tr.write = 1'b1;
        tr.addr  = a_addr;
        tr.wdata = a_data;

        // Optional, but keeps fields consistent for debug/prints
        tr.byte0 = a_data[7:0];
        tr.byte1 = a_data[15:8];
        tr.byte2 = a_data[23:16];
        tr.byte3 = a_data[31:24];

        // Fixed delays by default
        tr.pre_tr_delay_wr = '0;
        tr.mid_tr_delay_wr = '0;
        tr.pre_tr_delay_rd = '1;
        tr.mid_tr_delay_rd = '1;

    endfunction : rand_write


    //==========================
    // Generic APB write
    //==========================
    task automatic do_write(logic [11:0] addr, logic [31:0] data = '0);

        apb_seq_item tr;
        apb_seq_item rsp;

        //-----------------
        tr = apb_seq_item::type_id::create("tr", , get_full_name());
        tr.tr_id = apb_seq_item::alloc_tr_id();

        //-----------------
        tr.has_sram_key  = 1'b0;
        tr.sram_addr_key = '0;

        //-----------------
        rand_write(tr, addr, data);

        //-----------------
        start_item(tr);
        //-----------------
        finish_item(tr);

        //-----------------
        get_response(rsp, tr.get_transaction_id());

        //-----------------
        on_write_rsp(rsp);

    endtask : do_write

//=================================================================================================
// Read path
//=================================================================================================

    //==========================
    // Read-side randomization
    //==========================
    virtual function void rand_read(
        ref apb_seq_item tr,
        logic [11:0]    a_addr
    );

        `TB_RAND_CHECK( tr.randomize() with {
            write == 0;
            addr  inside { a_addr };
            //-----------------
            pre_tr_delay_wr inside { [pre_tr_delay_wr_min : pre_tr_delay_wr_max] };
            pre_tr_delay_rd inside { [pre_tr_delay_rd_min : pre_tr_delay_rd_max] };
            mid_tr_delay_wr inside { [mid_tr_delay_wr_min : mid_tr_delay_wr_max] };
            mid_tr_delay_rd inside { [mid_tr_delay_rd_min : mid_tr_delay_rd_max] };
            //-----------------
            prdata_delay_rd inside { [prdata_delay_rd_min : prdata_delay_rd_max] };
        } )

    endfunction : rand_read


    //==========================
    // Generic APB read
    //==========================
    task automatic do_read(logic [11:0] addr, output int value);

        apb_seq_item tr;
        apb_seq_item rsp;

        //-----------------
        tr = apb_seq_item::type_id::create("tr", , get_full_name());
        tr.tr_id = apb_seq_item::alloc_tr_id();

        //-----------------
        tr.has_sram_key  = 1'b0;
        tr.sram_addr_key = '0;

        //-----------------
        rand_read(tr, addr);

        //-----------------
        start_item(tr);
        //-----------------
        finish_item(tr);

        //-----------------
        get_response(rsp, tr.get_transaction_id());

        //-----------------
        value = rsp.rdata;

        //-----------------
        on_read_rsp(rsp);

    endtask : do_read


    //==========================
    // Read mode control
    //==========================
    virtual task set_read_mode(bit enable);

        apb_seq_item tr;
        apb_seq_item rsp;

        //-----------------
        tr = apb_seq_item::type_id::create("tr_read_mode", , get_full_name());
        tr.tr_id = apb_seq_item::alloc_tr_id();

        //-----------------
        tr.write = 1;
        tr.addr  = RD_MODE_ADDR;
        tr.wdata = enable ? 32'd1 : 32'd0;

        //-----------------
        tr.pre_tr_delay_wr  = '0;
        tr.pre_tr_delay_rd  = '1;
        tr.mid_tr_delay_wr  = '0;
        tr.mid_tr_delay_rd  = '1;

        //-----------------
        start_item(tr);
        //-----------------
        finish_item(tr);

        //-----------------
        get_response(rsp, tr.get_transaction_id());

    endtask : set_read_mode

//=================================================================================================
// Run
//=================================================================================================

    //=========================
    // Main body
    //=========================
    virtual task body();

        pre_run();
        //-----------------
        run_main();
        //-----------------
        post_ifm();

    endtask : body


endclass : seq_base
