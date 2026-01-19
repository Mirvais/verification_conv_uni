//==============================================================================
// seq_sram_base.svh (deterministic base; children randomize by overriding rand_*)
//==============================================================================

class seq_sram_base extends uvm_sequence #(sram_seq_item);

    `uvm_object_utils(seq_sram_base)

    `uvm_declare_p_sequencer(sram_sequencer)

    sram_config m_sram_cfg;


    //==============================================================================================
    // Range knobs (tests override; used by CHILD sequences only)
    //==============================================================================================

    logic [10:0] addr_min  = 11'd0;
    logic [10:0] addr_max  = 11'd2047;

    logic [31:0] wdata_min = 32'h0;
    logic [31:0] wdata_max = 32'hFFFF_FFFF;

    int unsigned rd_latency_cycles_min = 1;
    int unsigned rd_latency_cycles_max = 1;


    //==============================================================================================
    // Blueprint (persistent) transaction
    //   - still used + copied every op to preserve any randc state in CHILD overrides
    //==============================================================================================

    protected sram_seq_item blueprint_tr;



//=================================================================================================
// Builder / Connect
//=================================================================================================

    function new(string name = "seq_sram_base");
        super.new(name);
    endfunction : new


    virtual function string seq_tag();
        return "seq_sram_base";
    endfunction : seq_tag



//=================================================================================================
// Helpers
//=================================================================================================

    protected function void ensure_blueprint();

        if (blueprint_tr == null) begin
            blueprint_tr = sram_seq_item::type_id::create("blueprint_tr");
        end

    endfunction : ensure_blueprint


    virtual task automatic pre_run();

        if (p_sequencer == null) begin
            `uvm_fatal(get_name(), "p_sequencer is null in pre_run()")
        end


        //-----------------
        if (!uvm_config_db#(sram_config)::get(p_sequencer, "", "sram_config", m_sram_cfg)) begin
            `uvm_fatal(get_name(), "Cannot find <sram_config> for SRAM sequence!")
        end


        //-----------------
        ensure_blueprint();

    endtask : pre_run


    virtual task run_main();
    endtask : run_main


    virtual function void on_write_rsp(sram_seq_item rsp);
    endfunction : on_write_rsp


    virtual function void on_read_rsp(sram_seq_item rsp);
    endfunction : on_read_rsp



//=================================================================================================
// Write path (DETERMINISTIC)
//=================================================================================================

    virtual function void rand_write(
        ref sram_seq_item tr,
        logic [10:0]      a_addr,
        logic [31:0]      a_data
    );

        tr.is_write          = 1'b1;
        tr.addr              = a_addr;
        tr.wdata             = a_data;
        tr.rd_latency_cycles = 0;

    endfunction : rand_write


    task automatic do_write(logic [10:0] addr, logic [31:0] data = '0);

        sram_seq_item tr;
        sram_seq_item rsp;


        //-----------------
        rand_write(blueprint_tr, addr, data);


        //-----------------
        // Send COPY so blueprint keeps any randc state (when child overrides randomize)
        //-----------------
        tr = sram_seq_item::type_id::create("tr", , get_full_name());
        tr.copy(blueprint_tr);
        tr.tr_id = sram_seq_item::alloc_tr_id();


        //-----------------
        start_item(tr);
        finish_item(tr);


        //-----------------
        get_response(rsp, tr.get_transaction_id());
        on_write_rsp(rsp);

    endtask : do_write



//=================================================================================================
// Read path (DETERMINISTIC)
//=================================================================================================

    virtual function void rand_read(
        ref sram_seq_item tr,
        logic [10:0]      a_addr
    );

        tr.is_write = 1'b0;
        tr.wdata    = 32'd0;
        tr.addr     = a_addr;

        // Deterministic latency in base (children override if they want randomized latency)
        tr.rd_latency_cycles = rd_latency_cycles_min;

    endfunction : rand_read


    task automatic do_read(logic [10:0] addr, output logic [31:0] value);

        sram_seq_item tr;
        sram_seq_item rsp;


        //-----------------
        rand_read(blueprint_tr, addr);


        //-----------------
        // Send COPY so blueprint keeps any randc state (when child overrides randomize)
        //-----------------
        tr = sram_seq_item::type_id::create("tr", , get_full_name());
        tr.copy(blueprint_tr);
        tr.tr_id = sram_seq_item::alloc_tr_id();


        //-----------------
        start_item(tr);
        finish_item(tr);


        //-----------------
        get_response(rsp, tr.get_transaction_id());
        value = rsp.rdata;
        on_read_rsp(rsp);

    endtask : do_read



//=================================================================================================
// Run
//=================================================================================================

    virtual task body();

        pre_run();


        //-----------------
        run_main();

    endtask : body


endclass : seq_sram_base
