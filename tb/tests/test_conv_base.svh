
virtual class test_conv_base extends test_base;

    //=========================
    // Sequence handles (persist beyond local task scope)
    //=========================
    protected seq_base kernel_seq;
    protected seq_base ifm_seq;
    protected seq_base read_ofm_seq;


    //=========================
    // Flow knobs (tests override via configure_flow())
    //=========================
    int unsigned num_trials;
    bit          reset_each_trial;
    bit          sb_reset_each_trial;

    localparam time POST_TRIAL_DELAY = 500ns;


    //=========================
    // Trial result container (evaluation outputs)
    //=========================
    typedef struct {
        int          mismatches;
        int unsigned num_reads;
        bit          extra_flag;
        int unsigned obs_not_exp_count;
        int unsigned exp_not_obs_count;
        bit          trial_pass;
    } trial_result_t;


    //=========================
    // Last evaluated results (visible to derived tests)
    //=========================
    protected trial_result_t m_last_trial_result;
    protected bit            m_last_stop_now;



//==============================================================================================
// Constructor / tag
//==============================================================================================

    //=========================
    // Constructor
    //=========================
    function new(string name = "test_conv_base", uvm_component parent = null);

        super.new(name, parent);
        //-----------------
        num_trials          = 1;
        reset_each_trial    = 0;
        sb_reset_each_trial = 1;
        //-----------------
        m_last_trial_result.mismatches         = 0;
        m_last_trial_result.num_reads          = '0;
        m_last_trial_result.extra_flag         = 1'b0;
        m_last_trial_result.obs_not_exp_count  = '0;
        m_last_trial_result.exp_not_obs_count  = '0;
        m_last_trial_result.trial_pass         = 1'b0;
        //-----------------
        m_last_stop_now = 1'b0;

    endfunction : new


    //=========================
    // Tag for printouts (override in child if desired)
    //=========================
    virtual function string base_test_tag();
        return "test_conv_base";
    endfunction : base_test_tag



//==============================================================================================
// Build
//==============================================================================================

    //=========================
    // Build
    //=========================
    virtual function void build_phase(uvm_phase phase);

        super.build_phase(phase);
        //-----------------
        m_top_config.m_apb_config.apb_has_print_transactions = 0;
        //-----------------
        configure_flow();

    endfunction : build_phase



//==============================================================================================
// Hooks
//==============================================================================================

    //=========================
    // Hook: Kernel Randomization
    //=========================
    virtual function void configure_kernel_seq_randomization(seq_kernel k_seq);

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


    //=========================
    // Hook: IFM Randomization
    //=========================
    virtual function void configure_ifm_seq_randomization(seq_ifm ifm_seq);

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


    //=========================
    // Hook: pre-trial actions
    //=========================
    virtual task pre_main_seq_actions(int unsigned trial_idx);

        if (sb_reset_each_trial) begin
            m_scoreboard.conv_reset();
        end

    endtask : pre_main_seq_actions

//==============================================================================================
// PURE: sequence steps (child MUST implement these or call default_* on them)
//==============================================================================================

    //=========================
    // PURE: flow configuration
    //=========================
    pure virtual function void configure_flow();


    //=========================
    // PURE: parallel disturbance step
    //   - Runs in parallel with kernel + IFM
    //=========================
    pure virtual task set_seq_parallel_disturbance(int unsigned trial_idx);


    //=========================
    // PURE: reset step
    //=========================
    pure virtual task set_seq_reset(int unsigned trial_idx);


    //=========================
    // PURE: kernel step
    //=========================
    pure virtual task set_seq_kernel(int unsigned trial_idx);


    //=========================
    // PURE: IFM step
    //=========================
    pure virtual task set_seq_ifm(int unsigned trial_idx);


    //=========================
    // PURE: OFM readback step
    //=========================
    pure virtual task set_seq_apb_read(int unsigned trial_idx);


//==============================================================================================
// Default implementations (child can call these from PURE overrides)
//==============================================================================================

    //=========================
    // DEFAULT: configure_flow
    //=========================
    protected function void default_configure_flow();

        num_trials          = 1;
        reset_each_trial    = 1;
        sb_reset_each_trial = 1;

    endfunction : default_configure_flow


    //=========================
    // DEFAULT: parallel disturbance step
    //=========================
    protected task automatic default_set_seq_parallel_disturbance(int unsigned trial_idx);

        string tag;
        tag = base_test_tag();
        //-----------------
        $display("|  [%s] TRIAL %0d: No parallel disturbance actions", tag, trial_idx);

    endtask : default_set_seq_parallel_disturbance


    //=========================
    // DEFAULT: reset step
    //=========================
    protected task automatic default_set_seq_reset(int unsigned trial_idx);

        string tag;
        tag = base_test_tag();
        //-----------------
        if ((trial_idx == 0) || reset_each_trial) begin
            $display("|  [%s] TRIAL %0d: Applying reset at time=%0t", tag, trial_idx, $time);
            //-----------------
            do_single_reset(1);
        end

    endtask : default_set_seq_reset


    //=========================
    // DEFAULT: kernel step
    //=========================
    protected task automatic default_set_seq_kernel(int unsigned trial_idx);

        string     tag;
        seq_kernel k_seq;
        //-----------------
        tag = base_test_tag();
            //-----------------
            k_seq = seq_kernel::type_id::create("kernel_seq", this);
            //-----------------
            k_seq.random_kernel = m_top_config.random_kernel;
            //-----------------
            configure_kernel_seq_randomization(k_seq);
            //-----------------
            kernel_seq = k_seq;
            //-----------------
            kernel_seq.start(m_tb_env.m_apb_agent.m_apb_agent_sequencer);
            //-----------------
        $display("|  [%s] TRIAL %0d: Finished kernel sequence at time=%0t", tag, trial_idx, $time);

    endtask : default_set_seq_kernel


    //=========================
    // DEFAULT: IFM step
    //=========================
    protected task automatic default_set_seq_ifm(int unsigned trial_idx);

        string  tag;
        seq_ifm s;
        //-----------------
        tag = base_test_tag();
            //-----------------
            s = seq_ifm::type_id::create("ifm_seq", this);
            //-----------------
            s.random_ifm       = m_top_config.random_ifm;
            s.num_rows         = m_top_config.num_rows;
            s.window_id_offset = m_top_config.window_id_offset;
            //-----------------
            configure_ifm_seq_randomization(s);
            //-----------------
            ifm_seq = s;
            //-----------------
            ifm_seq.start(m_tb_env.m_apb_agent.m_apb_agent_sequencer);
            //-----------------
        $display("|  [%s] TRIAL %0d: Finished IFM sequence at time=%0t", tag, trial_idx, $time);

    endtask : default_set_seq_ifm


    //=========================
    // DEFAULT: OFM readback step (RUN)
    //=========================
    protected task automatic default_set_seq_apb_read(int unsigned trial_idx);

        string       tag;
        seq_apb_read s;

        tag = base_test_tag();
            //-----------------
            s = seq_apb_read::type_id::create("read_ofm_seq", this);
            //-----------------
            read_ofm_seq = s;
            //-----------------
            read_ofm_seq.start(m_tb_env.m_apb_agent.m_apb_agent_sequencer);
            //-----------------
        $display("|  [%s] TRIAL %0d: Finished OFM readback at time=%0t", tag, trial_idx, $time);

    endtask : default_set_seq_apb_read


//==============================================================================================
// Evaluation
//==============================================================================================

    //=========================
    /* HOOK: Default PASS/FAIL  
           - no mismatches
           - no unpaired (observed-not-expected or expected-not-observed) */
    //=========================
    virtual function bit evaluation_policy(
        int unsigned trial_idx,
        int          mismatches,
        int unsigned num_reads,
        bit          extra_flag
    );

        return ((mismatches == 0) && (!extra_flag));

    endfunction : evaluation_policy


    //=========================
    // Evaluate a trial
    //=========================
    protected task automatic evaluate_trial(
        int unsigned        trial_idx,
        output trial_result_t result
    );

        
        #POST_TRIAL_DELAY;
        //-----------------
        result.mismatches        = m_scoreboard.get_mismatch_count();
        result.num_reads         = m_scoreboard.get_read_count();
        //-----------------
        result.obs_not_exp_count = m_scoreboard.get_obs_not_exp_count();
        result.exp_not_obs_count = m_scoreboard.get_exp_not_obs_count();
        //-----------------
        // Derive extra_flag from counts        
        result.extra_flag = ((result.obs_not_exp_count != 0) || (result.exp_not_obs_count != 0));
        //-----------------
        // Policy decides PASS/FAIL
        result.trial_pass = evaluation_policy(
            trial_idx,
            result.mismatches,
            result.num_reads,
            result.extra_flag
        );
        //-----------------
        m_last_trial_result = result;

    endtask : evaluate_trial


//==============================================================================================
// reporting
//==============================================================================================

    //=========================
    // HOOK: Each trial report 
    //=========================
    virtual task reporting_policy(
        int unsigned trial_idx,
        bit          trial_pass,
        int          mismatches,
        int unsigned num_reads,
        bit          extra_flag,
        int unsigned obs_not_exp_count,
        int unsigned exp_not_obs_count
    );

        string       tag;
        int unsigned unpaired_total;

        tag = base_test_tag();
        unpaired_total = obs_not_exp_count + exp_not_obs_count;

        $display("   [%s] mism=%0d reads=%0d extra=%0b  unpaired=%0d (obs_not_exp=%0d exp_not_obs=%0d)",
                tag, mismatches, num_reads, extra_flag, unpaired_total,
                obs_not_exp_count, exp_not_obs_count);

        $display("   [%s] %s",
                tag,
                (trial_pass ? "PASS" : "FAIL"));

        //-----------------
        // End-of-trial details from scoreboard
        //-----------------
        m_scoreboard.print_trial_compare_details(tag);

    endtask : reporting_policy





    //=========================
    // Report a trial (consumes evaluated results)
    //=========================
    protected task automatic report_trial(
        int unsigned        trial_idx,
        input  trial_result_t result
    );

        reporting_policy(
            trial_idx,
            result.trial_pass,
            result.mismatches,
            result.num_reads,
            result.extra_flag,
            result.obs_not_exp_count,
            result.exp_not_obs_count
        );

    endtask : report_trial



//==============================================================================================
// Stop decision
//==============================================================================================

    //=========================
    // HOOK: early-stop policy
    //=========================
    virtual function bit early_stop_policy(
        int unsigned trial_idx,
        bit          trial_pass,
        int          mismatches,
        int unsigned num_reads,
        bit          extra_flag
    );

        return 1'b0;

    endfunction : early_stop_policy


    //=========================
    // Decide early-stop (consumes evaluated results)
    //=========================
    protected task automatic decide_stop_now(
        int unsigned          trial_idx,
        input  trial_result_t result,
        output bit            stop_now
    );

        stop_now = early_stop_policy(
            trial_idx,
            result.trial_pass,
            result.mismatches,
            result.num_reads,
            result.extra_flag
        );
        //-----------------
        m_last_stop_now = stop_now;

    endtask : decide_stop_now



//==============================================================================================
// Getters for derived tests (after calling super.post_main_seq_actions)
//==============================================================================================

    //=========================
    // Get last evaluated results
    //=========================
    function void get_current_trial_summary(
        output int          mismatches,
        output int unsigned num_reads,
        output bit          extra_flag,
        output bit          trial_pass,
        output bit          stop_now
    );

        mismatches = m_last_trial_result.mismatches;
        num_reads  = m_last_trial_result.num_reads;
        extra_flag = m_last_trial_result.extra_flag;
        trial_pass = m_last_trial_result.trial_pass;
        stop_now   = m_last_stop_now;

    endfunction : get_current_trial_summary



//==============================================================================================
// Hooks: post main-seq actions
//==============================================================================================

    //=========================
    // HOOK: post main-seq actions (per trial)
    //=========================
    virtual task post_main_seq_actions(
        int unsigned trial_idx,
        output bit   stop_now
    );

        trial_result_t result;
        //-----------------
        evaluate_trial(trial_idx, result);
        //-----------------
        report_trial(trial_idx, result);
        //-----------------
        decide_stop_now(trial_idx, result, stop_now);

    endtask : post_main_seq_actions


    //=========================
    // HOOK: end-of-test summary (called once)
    //=========================
    virtual task post_test_summary();
    endtask : post_test_summary



//==============================================================================================
// Main conv-test flow (ALL conv tests must use this run_phase)
//==============================================================================================

    //=========================
    // Main conv-test flow
    //=========================
    virtual task run_phase(uvm_phase phase);

        string tag;
        bit    stop_now;
        tag = base_test_tag();

        //-----------------
        phase.raise_objection(this);

        //=========================
        // Trial loop
        //=========================
        for (int unsigned trial_idx = 0; trial_idx < num_trials; trial_idx++) begin

            event main_done;

            $display("================================================");
            $display("  [%s] TRIAL %0d  (time %0t)", tag, trial_idx, $time);
            $display("================================================");

            //-----------------
            // Reset step (PURE)
            //-----------------
            set_seq_reset(trial_idx);
            //-----------------
            // Pre actions (child can extend via super)
            //-----------------
            pre_main_seq_actions(trial_idx);

            //-----------------
            // Main sequences + disturbance in parallel
            //-----------------
            fork
                begin : main_thread
                    set_seq_kernel(trial_idx);
                    //-----------------
                    set_seq_ifm(trial_idx);
                    //-----------------
                    -> main_done;
                end

                begin : disturb_thread
                    set_seq_parallel_disturbance(trial_idx);
                end
            join_none

            //-----------------
            // Wait for main to finish, then kill disturbance thread
            //-----------------
            @main_done;
            disable disturb_thread;
            wait fork;

            //-----------------
            // OFM readback step (PURE)
            //-----------------
            set_seq_apb_read(trial_idx);

            //-----------------
            // Post actions: evaluate + report + stop decision
            //-----------------
            post_main_seq_actions(trial_idx, stop_now);

            //-----------------
            if (stop_now) begin
                break;
            end

        end // for trial_idx
        //-----------------
        post_test_summary();
        //-----------------
        phase.drop_objection(this);

    endtask : run_phase

endclass : test_conv_base
