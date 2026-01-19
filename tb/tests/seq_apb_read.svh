
class seq_apb_read extends seq_base;

    `uvm_object_utils(seq_apb_read)


    // OFM readback SRAM keys (only for OUT_ADDR reads done via do_read_ofm)
    logic [10:0] ofm_read_sram_key_q[$];


    //==========================
    // Constructor
    //==========================
    function new(string name = "seq_apb_read");
        super.new(name);
    endfunction : new


    //==========================
    // Tag
    //==========================
    virtual function string seq_tag();
        return "seq_apb_read";
    endfunction : seq_tag


//=================================================================================================
// Read path
//=================================================================================================

    //==========================
    // OFM APB read (tagged with SRAM key)
    //==========================
    task automatic do_read_ofm(
        logic [11:0]  addr,
        logic [10:0]  sram_key,
        output int    value
    );

        apb_seq_item tr;
        apb_seq_item rsp;


        //-----------------
        tr = apb_seq_item::type_id::create("tr_keyed", , get_full_name());
        tr.tr_id = apb_seq_item::alloc_tr_id();

        //-----------------
        tr.has_sram_key  = 1'b1;
        tr.sram_addr_key = sram_key;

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
        if (addr == OUT_ADDR) begin
            ofm_read_sram_key_q.push_back(sram_key);
        end

    endtask : do_read_ofm


    //==========================
    // Read all OFM words via APB
    //  - Monitor/scoreboard are expected to observe these reads on the bus path
    //==========================
    task automatic read_all_ofm();

        int idx;
        int value;

        int unsigned tmp_key;
        logic [10:0] sram_key;

        for (idx = 0; idx < NUM_OUT_WORDS; idx++) begin
            tmp_key  = window_id_offset + idx;
            sram_key = tmp_key[10:0];
            do_read_ofm(OUT_ADDR, sram_key, value);
        end

    endtask : read_all_ofm


//=================================================================================================
// Run
//=================================================================================================

    //==========================
    // Main payload
    //==========================
    virtual task run_main();

        string tag;
        tag = seq_tag();
        //-----------------
        // Optional settling before enabling read mode
        #30ns;
        set_read_mode(1'b1);
        #30ns;
        //-----------------
        read_all_ofm();
        //-----------------
        set_read_mode(1'b0);

    endtask : run_main


endclass : seq_apb_read
