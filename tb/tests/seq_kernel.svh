class seq_kernel extends seq_base;

    `uvm_object_utils(seq_kernel)

    //=======================
    // Mode selection
    //=======================
    bit random_kernel = 1'b0;

    //=======================
    /* DEFAULT
       randomization ranges
       Tests override*/
    //=======================

    byte var0_min = 8'd0, var0_max = 8'd5;
    byte var1_min = 8'd0, var1_max = 8'd5;
    byte var2_min = 8'd0, var2_max = 8'd5;
    byte var3_min = 8'd0, var3_max = 8'd5;



    //=======================
    // Constructor
    //=======================

    function new(string name = "seq_kernel");
        super.new(name);
    endfunction : new


    //=======================
    // Tag for printouts
    //=======================

    virtual function string seq_tag();
        return random_kernel ? "seq_kernel_rand" : "seq_kernel_file";
    endfunction : seq_tag


    //=========================
    // pre_run:
    //   - For FILE mode, ensure IFM arrays are loaded
    //=========================
    virtual task automatic pre_run();

        super.pre_run();
        //-----------------
        if (!random_kernel) begin
            load_arrays_if_needed();
        end

    endtask : pre_run


    //=========================
    // rand_write override for kernel registers
    //   - FILE mode   : deterministic write of a_data
    //   - RANDOM mode : randomized bytes + delays
    //=========================

    virtual function void rand_write(
        ref apb_seq_item tr,
        logic [11:0]    a_addr,
        logic [31:0]    a_data
    );

        if (a_addr inside { WA_ADDR, WB_ADDR, WC_ADDR }) begin

            //-----------------
            // Always randomize (bytes + delays)
            //-----------------
            `TB_RAND_CHECK( tr.randomize() with {
                write == 1;
                addr  == a_addr;

                byte0 inside { [var0_min : var0_max] };
                byte1 inside { [var1_min : var1_max] };
                byte2 inside { [var2_min : var2_max] };
                byte3 inside { [var3_min : var3_max] };

                pre_tr_delay_wr inside { [pre_tr_delay_wr_min : pre_tr_delay_wr_max] };
                pre_tr_delay_rd inside { [pre_tr_delay_rd_min : pre_tr_delay_rd_max] };
                mid_tr_delay_wr inside { [mid_tr_delay_wr_min : mid_tr_delay_wr_max] };
                mid_tr_delay_rd inside { [mid_tr_delay_rd_min : mid_tr_delay_rd_max] };
            } )
            //-----------------
            // FILE mode: override data afterwards
            //-----------------
            if (!random_kernel) begin
                tr.wdata = a_data;
            end

        end
        else begin
            //-----------------
            // Non-kernel writes: deterministic base
            //-----------------
            super.rand_write(tr, a_addr, a_data);
        end

    endfunction : rand_write


//=================================================================================================
// Run
//=================================================================================================

    //=======================
    // Main payload
    //=======================
    virtual task run_main();

        string tag;
        tag = seq_tag();

        if (!random_kernel) begin

            do_write(WA_ADDR, WA_from_file);
            do_write(WB_ADDR, WB_from_file);
            do_write(WC_ADDR, WC_from_file);

        end else begin

            //-----------------
            // RANDOM KERNEL:
            //   a_data is ignored by rand_write; we pass '0
            //-----------------
            do_write(WA_ADDR, '0);
            do_write(WB_ADDR, '0);
            do_write(WC_ADDR, '0);

        end

    endtask : run_main

endclass : seq_kernel
