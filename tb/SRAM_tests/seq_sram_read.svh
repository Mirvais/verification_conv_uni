class seq_sram_read extends seq_sram_base;

    `uvm_object_utils(seq_sram_read)


//==============================================================================================
// Members
//==============================================================================================

    int unsigned num_reads = 16;

    int gap_cycles = -1;

    bit          fixed_read_values     = 1'b0;



//==============================================================================================
// Constructor / tag
//==============================================================================================

    function new(string name = "seq_sram_read");
        super.new(name);
    endfunction : new


    virtual function string seq_tag();
        return "seq_sram_read";
    endfunction : seq_tag



//==============================================================================================
// Randomization override (hook)
//==============================================================================================

    //=========================
    // rand_read
    //   - Deterministic address (uses a_addr)
    //   - Only latency may vary
    //=========================
    virtual function void rand_read(
        ref sram_seq_item tr,
        logic [10:0]      a_addr
    );

        //-----------------
        // Fixed mode: use deterministic base behavior
        //-----------------
        if (fixed_read_values) begin
            super.rand_read(tr, a_addr);
            return;
        end

        //-----------------
        // Randomized mode:
        //   - only randomize latency (no addr randomization / no randc burn)
        //   - then force addr deterministically
        //-----------------
        `TB_RAND_CHECK( tr.randomize() with {
            is_write == 1'b0;
            wdata    == 32'h0;
            rd_latency_cycles inside { [rd_latency_cycles_min : rd_latency_cycles_max] };
        } )

        tr.addr = a_addr;

    endfunction : rand_read


//==============================================================================================
// Main payload
//==============================================================================================

    virtual task run_main();

        int unsigned i;
        int unsigned gap;
        logic [31:0] rd_val;

        int unsigned range_sz;
        int unsigned base_addr;
        logic [10:0] curr_addr;

        //-----------------
        // Deterministic sweep over [addr_min : addr_max]
        //-----------------
        base_addr = addr_min;
        range_sz  = (addr_max >= addr_min) ? (addr_max - addr_min + 1) : 1;

        //-----------------
        for (i = 0; i < num_reads; i++) begin

            //-----------------
            // Wrap if num_reads > range size
            //-----------------
            curr_addr =base_addr + (i % range_sz);

            //-----------------
            do_read(curr_addr, rd_val);

            //-----------------
            gap = (gap_cycles < 0) ? $urandom_range(0, 3) : gap_cycles;

            //-----------------
            repeat (gap) @(posedge m_sram_cfg.m_vif.CLK);

        end

    endtask : run_main


endclass : seq_sram_read
