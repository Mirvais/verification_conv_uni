class seq_sram_write extends seq_sram_base;

    `uvm_object_utils(seq_sram_write)


//==============================================================================================
// Members
//==============================================================================================

    int unsigned num_writes = 16;

    int gap_cycles = -1;

    // Skip knobs
    bit skip_odd  = 1'b0;
    bit skip_even = 1'b0;

    bit fixed_write_values = 1'b0;

    typedef struct {
        logic [10:0]  addr;
        logic [31:0]  wdata;
    } fixed_input_t;

    fixed_input_t fixed_inputs[];

//==============================================================================================
// Constructor / tag
//==============================================================================================

    //========================
    // constructor
    //========================
    function new(string name = "seq_sram_write");
        super.new(name);
    endfunction : new

    //========================
    // tag      
    //========================
    virtual function string seq_tag();
        return "seq_sram_write";
    endfunction : seq_tag

    //========================
    // pre_run
    //========================
    virtual task automatic pre_run();

        super.pre_run();
        //-----------------
        if (fixed_write_values && fixed_inputs.size() != num_writes) begin
                `uvm_fatal(seq_tag(), $sformatf("input array size (%0d) does not match num_writes (%0d)", fixed_inputs.size(), num_writes))            
        end 
        //-----------------
        if (!fixed_write_values) begin

            fixed_inputs = new[num_writes];
            //-----------------
            foreach (fixed_inputs[i]) begin
                fixed_inputs[i].addr  = '0;
                fixed_inputs[i].wdata = '0;
            end
        end

    endtask : pre_run

//==============================================================================================
// Randomization override
//==============================================================================================

    virtual function void rand_write(
        ref sram_seq_item tr,
        logic [10:0]      a_addr,
        logic [31:0]      a_data
    );

        //-----------------
        if (skip_odd && skip_even) begin
            `uvm_fatal(get_name(), "Illegal: skip_odd && skip_even are both 1")
        end

        // Deterministic mode
        if (fixed_write_values) begin
            super.rand_write(tr, a_addr, a_data);
            //-----------------
            return;
        end

        //-----------------
        // Randomized mode
        `TB_RAND_CHECK( tr.randomize() with {

            is_write == 1;

            addr  inside { [addr_min  : addr_max]  };
            wdata inside { [wdata_min : wdata_max] };

            if (skip_even) addr[0] == 1'b1;   // only odd addresses
            if (skip_odd)  addr[0] == 1'b0;   // only even addresses

            rd_latency_cycles == 0;
        } )

    endfunction : rand_write



//==============================================================================================
// Main payload
//==============================================================================================

    virtual task run_main();

        int unsigned i;
        int unsigned gap;
        //-----------------
        for (i = 0; i < num_writes; i++) begin

            // arguments are ignored in random mode
            do_write(fixed_inputs[i].addr, fixed_inputs[i].wdata);
            //-----------------
            gap = (gap_cycles < 0) ? $urandom_range(0, 3) : gap_cycles;
            //-----------------
            repeat (gap) @(posedge m_sram_cfg.m_vif.CLK);

        end

    endtask : run_main


endclass : seq_sram_write
