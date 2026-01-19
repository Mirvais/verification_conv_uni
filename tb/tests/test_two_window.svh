
class test_two_window extends test_conv_base;

    `uvm_component_utils(test_two_window)


//==============================================================================================
// constructor and build phase
//==============================================================================================

    //====================
    // Constructor
    //====================
    function new(string name = "test_two_window", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new


    //=========================
    // Tag for printouts (override base)
    //=========================
    virtual function string base_test_tag();
        return "two_window_test";
    endfunction : base_test_tag


//==============================================================================================
// Flow configuration (PURE)
//==============================================================================================

    //=========================
    // Flow knobs (trial count, reset policy, optional readback)
    //=========================
    virtual function void configure_flow();

        num_trials          = 1;
        reset_each_trial    = 0;  // base will still reset on trial 0
        sb_reset_each_trial = 1;

    endfunction : configure_flow


//==============================================================================================
// Test configurations (randomization knobs)
//==============================================================================================

    
    function void configure_kernel_seq_randomization(seq_kernel k_seq);

        if (k_seq == null) return;
        //--------------------
        k_seq.pre_tr_delay_wr_min = 0; k_seq.pre_tr_delay_wr_max = 0;
        k_seq.pre_tr_delay_rd_min = 1; k_seq.pre_tr_delay_rd_max = 1;
        k_seq.mid_tr_delay_wr_min = 0; k_seq.mid_tr_delay_wr_max = 0;
        k_seq.mid_tr_delay_rd_min = 1; k_seq.mid_tr_delay_rd_max = 1;
        //--------------------
        if (m_top_config.random_kernel) begin
            k_seq.var0_min = 8'd0;   k_seq.var0_max = 8'd3;
            k_seq.var1_min = 8'd0;   k_seq.var1_max = 8'd3;
            k_seq.var2_min = 8'd0;   k_seq.var2_max = 8'd3;
            k_seq.var3_min = 8'd0;   k_seq.var3_max = 8'd0;
        end
        
    endfunction : configure_kernel_seq_randomization
    //--------------------
    function void configure_ifm_seq_randomization(seq_ifm ifm_seq);

        if (ifm_seq == null) return;
        //--------------------
        ifm_seq.pre_tr_delay_wr_min = 0; ifm_seq.pre_tr_delay_wr_max = 0;
        ifm_seq.pre_tr_delay_rd_min = 1; ifm_seq.pre_tr_delay_rd_max = 1;
        ifm_seq.mid_tr_delay_wr_min = 0; ifm_seq.mid_tr_delay_wr_max = 0;
        ifm_seq.mid_tr_delay_rd_min = 1; ifm_seq.mid_tr_delay_rd_max = 1;
        //--------------------
        if (m_top_config.random_ifm) begin
            ifm_seq.var0_min = 8'd0;  ifm_seq.var0_max = 8'd31;
            ifm_seq.var1_min = 8'd0;  ifm_seq.var1_max = 8'd31;
            ifm_seq.var2_min = 8'd0;  ifm_seq.var2_max = 8'd31;
            ifm_seq.var3_min = 8'd0;  ifm_seq.var3_max = 8'd31;
        end

    endfunction : configure_ifm_seq_randomization


//==============================================================================================
// PURE sequence step overrides (call base defaults)
//==============================================================================================

    //=========================
    // parallel disturbance step
    //=========================
    virtual task set_seq_parallel_disturbance(int unsigned trial_idx);
        default_set_seq_parallel_disturbance(trial_idx);
    endtask : set_seq_parallel_disturbance


    //=========================
    // reset step
    //=========================
    virtual task set_seq_reset(int unsigned trial_idx);
        default_set_seq_reset(trial_idx);
    endtask : set_seq_reset


    //=========================
    // kernel step
    //=========================
    virtual task set_seq_kernel(int unsigned trial_idx);
        default_set_seq_kernel(trial_idx);
    endtask : set_seq_kernel


    //=========================
    // IFM step
    //=========================
    virtual task set_seq_ifm(int unsigned trial_idx);
        default_set_seq_ifm(trial_idx);
    endtask : set_seq_ifm


    //=========================
    // OFM readback step (SKIP for this test)
    //=========================
    virtual task set_seq_apb_read(int unsigned trial_idx);
        default_set_seq_apb_read(trial_idx);
    endtask : set_seq_apb_read


endclass : test_two_window
