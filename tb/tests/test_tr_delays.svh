//==============================================================================
// Transaction-delay sweep test
//   - Runs x trials
//   - Transaction delays are fixed within a trial (min == max)
//   - But randomized across different trials
//==============================================================================

class test_tr_delays extends test_conv_base;

    `uvm_component_utils(test_tr_delays)


//==============================================================================================
// Parameters and per-trial bookkeeping
//==============================================================================================

    localparam int unsigned NUM_TRIALS = 256; // 4^4 permutations of delays


    //-----------------
    // TODO: Keep these as queues for future coverage-driven early-stop
    //       (trial count may become < NUM_TRIALS, so we don't want fixed-size arrays)
    //-----------------
    int unsigned pre_w_used      [$];
    int unsigned pre_r_used      [$];
    int unsigned mid_w_used      [$];
    int unsigned mid_r_used      [$];

    int          mismatch_cnt    [$];
    int unsigned num_reads       [$];
    bit          extra_data_flag [$];
    bit          pass_flags      [$];
    int unsigned obs_ofms_cnt    [$];



//==============================================================================================
// Per-trial randomized delay knobs (fixed for a whole trial)
//==============================================================================================

    //-----------------
    // randc combo index guarantees we hit all 4^4 permutations (0..3 for each) exactly once
    //-----------------
    randc int unsigned delay_combo;

    constraint c_delay_combo_range {
        delay_combo inside {[0:NUM_TRIALS-1]};
    }

    //-----------------
    // Decoded per-trial delays (used by seq randomization hooks)
    //-----------------
    int unsigned pre_tr_delay_wr;
    int unsigned pre_tr_delay_rd;
    int unsigned mid_tr_delay_wr;
    int unsigned mid_tr_delay_rd;


//==============================================================================================
// Constructor, tag
//==============================================================================================

    function new(string name = "test_tr_delays", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new


    virtual function string base_test_tag();
        return "tr_delays_test";
    endfunction : base_test_tag



//==============================================================================================
// Flow knobs
//==============================================================================================

    virtual function void configure_flow();

        num_trials          = NUM_TRIALS;
        reset_each_trial    = 1;
        sb_reset_each_trial = 1;

    endfunction : configure_flow



//==============================================================================================
// Sequence randomization hooks (force min == max for the whole trial)
//==============================================================================================

    virtual function void configure_kernel_seq_randomization(seq_kernel k_seq);

        if (k_seq == null) return;

        //-----------------
        // Force fixed delays for this trial (min == max)
        //-----------------
        k_seq.pre_tr_delay_wr_min = pre_tr_delay_wr;  k_seq.pre_tr_delay_wr_max = pre_tr_delay_wr;
        k_seq.pre_tr_delay_rd_min = pre_tr_delay_rd;  k_seq.pre_tr_delay_rd_max = pre_tr_delay_rd;
        k_seq.mid_tr_delay_wr_min = mid_tr_delay_wr;  k_seq.mid_tr_delay_wr_max = mid_tr_delay_wr;
        k_seq.mid_tr_delay_rd_min = mid_tr_delay_rd;  k_seq.mid_tr_delay_rd_max = mid_tr_delay_rd;


        //-----------------
        // Keep existing random ranges if enabled by top_config
        //-----------------
        if (m_top_config.random_kernel) begin
            k_seq.var0_min = 8'd0;   k_seq.var0_max = 8'd3;
            k_seq.var1_min = 8'd0;   k_seq.var1_max = 8'd3;
            k_seq.var2_min = 8'd0;   k_seq.var2_max = 8'd3;
            k_seq.var3_min = 8'd0;   k_seq.var3_max = 8'd0;
        end

    endfunction : configure_kernel_seq_randomization


    //-----------------
    virtual function void configure_ifm_seq_randomization(seq_ifm ifm_seq);

        if (ifm_seq == null) return;

        //-----------------
        // Force fixed delays for this trial (min == max)
        //-----------------
        ifm_seq.pre_tr_delay_wr_min = pre_tr_delay_wr;  ifm_seq.pre_tr_delay_wr_max = pre_tr_delay_wr;
        ifm_seq.pre_tr_delay_rd_min = pre_tr_delay_rd;  ifm_seq.pre_tr_delay_rd_max = pre_tr_delay_rd;
        ifm_seq.mid_tr_delay_wr_min = mid_tr_delay_wr;  ifm_seq.mid_tr_delay_wr_max = mid_tr_delay_wr;
        ifm_seq.mid_tr_delay_rd_min = mid_tr_delay_rd;  ifm_seq.mid_tr_delay_rd_max = mid_tr_delay_rd;


        //-----------------
        // Keep existing random ranges if enabled by top_config
        //-----------------
        if (m_top_config.random_ifm) begin
            ifm_seq.var0_min = 8'd0;  ifm_seq.var0_max = 8'd31;
            ifm_seq.var1_min = 8'd0;  ifm_seq.var1_max = 8'd31;
            ifm_seq.var2_min = 8'd0;  ifm_seq.var2_max = 8'd31;
            ifm_seq.var3_min = 8'd0;  ifm_seq.var3_max = 8'd31;
        end

    endfunction : configure_ifm_seq_randomization



//==============================================================================================
// Required steps (PURE) - defaults
//==============================================================================================

    virtual task set_seq_parallel_disturbance(int unsigned trial_idx);
        default_set_seq_parallel_disturbance(trial_idx);
    endtask : set_seq_parallel_disturbance


    virtual task set_seq_reset(int unsigned trial_idx);
        default_set_seq_reset(trial_idx);
    endtask : set_seq_reset


    virtual task set_seq_kernel(int unsigned trial_idx);
        default_set_seq_kernel(trial_idx);
    endtask : set_seq_kernel


    virtual task set_seq_ifm(int unsigned trial_idx);
        default_set_seq_ifm(trial_idx);
    endtask : set_seq_ifm


    virtual task set_seq_apb_read(int unsigned trial_idx);
        default_set_seq_apb_read(trial_idx);
    endtask : set_seq_apb_read



//==============================================================================================
// Pre actions: choose per-trial delays (after reset, before sequences)
//==============================================================================================

    virtual task pre_main_seq_actions(int unsigned trial_idx);

        string tag;
        tag = base_test_tag();

        //-----------------
        super.pre_main_seq_actions(trial_idx);


        //-----------------
        // Randomize trial delay combo (fixed within this trial)
        //-----------------
        `TB_RAND_CHECK(this.randomize())


        //-----------------
        // Decode delays from randc combo (each in [0:3])
        //-----------------
        pre_tr_delay_wr =  (delay_combo >> 0) & 2'b11;
        pre_tr_delay_rd =  (delay_combo >> 2) & 2'b11;
        mid_tr_delay_wr =  (delay_combo >> 4) & 2'b11;
        mid_tr_delay_rd =  (delay_combo >> 6) & 2'b11;


        //-----------------
        // Store for final summary (queues allow future early-stop)
        //-----------------
        pre_w_used.push_back(pre_tr_delay_wr);
        pre_r_used.push_back(pre_tr_delay_rd);
        mid_w_used.push_back(mid_tr_delay_wr);
        mid_r_used.push_back(mid_tr_delay_rd);


        //-----------------
        // Per-trial log (like original nature)
        //-----------------
        $display("|  [%s] TRIAL %0d: fixed delays: pre_w=%0d pre_r=%0d mid_w=%0d mid_r=%0d",
                 tag, trial_idx,
                 pre_tr_delay_wr, pre_tr_delay_rd,
                 mid_tr_delay_wr, mid_tr_delay_rd);

    endtask : pre_main_seq_actions



//==============================================================================================
// Hooks: post-main actions (extend base, then store results)
//==============================================================================================

    virtual task post_main_seq_actions(
        int unsigned trial_idx,
        output bit   stop_now
    );

        int          mismatches;
        int unsigned reads;
        bit          extra_flag;
        bit          trial_pass;
        bit          local_stop;

        //-----------------
        super.post_main_seq_actions(trial_idx, stop_now);


        //-----------------
        get_current_trial_summary(
            mismatches,
            reads,
            extra_flag,
            trial_pass,
            local_stop
        );


        //-----------------
        mismatch_cnt.push_back(mismatches);
        num_reads.push_back(reads);
        extra_data_flag.push_back(extra_flag);
        pass_flags.push_back(trial_pass);
        obs_ofms_cnt.push_back(m_scoreboard.get_obs_total_count());

    endtask : post_main_seq_actions



//==============================================================================================
// Final summary (PASS rows first, then FAIL rows)
//==============================================================================================

    task automatic print_final_summary;

        int    total_trials;
        int    num_pass;
        int    num_fail;
        string tag;

        tag = base_test_tag();

        total_trials = pass_flags.size();
        num_pass     = 0;

        for (int i = 0; i < total_trials; i++) begin
            if (pass_flags[i]) begin
                num_pass++;
            end
        end

        num_fail = total_trials - num_pass;

        //-----------------
        // Sort indices:
        //   key0: PASS first (0), FAIL last (1)
        //   key1..3: delay priorities (picked): pre_w, pre_r, mid_w, mid_r
        //-----------------
        begin
            int          sort_id[];
            int unsigned key_pass[];
            int unsigned key_pre_w[];
            int unsigned key_pre_r[];
            int unsigned key_mid_w[];
            int unsigned key_mid_r[];

            sort_id   = new[total_trials];
            key_pass  = new[total_trials];
            key_pre_w = new[total_trials];
            key_pre_r = new[total_trials];
            key_mid_w = new[total_trials];
            key_mid_r = new[total_trials];

            for (int i = 0; i < total_trials; i++) begin
                sort_id[i]   = i;
                key_pass[i]  = (pass_flags[i] ? 0 : 1);
                key_pre_w[i] = pre_w_used[i];
                key_pre_r[i] = pre_r_used[i];
                key_mid_w[i] = mid_w_used[i];
                key_mid_r[i] = mid_r_used[i];
            end

            test_base::sort_indices_by_4keys(
                sort_id,
                key_pass,
                key_pre_w,
                key_pre_r,
                key_mid_w,
                total_trials
            );

            //-----------------
            $display("================================================");
            $display(" [%s] TRIAL SUMMARY (total trials = %0d)", tag, total_trials);
            $display(" Trial  pre_w  pre_r  mid_w  mid_r  obs_ofms    RESULT");
            $display(" -----------------------------------------------------");

            //-----------------
            // PASS rows first, then FAIL rows (by sorted indices)
            //-----------------
            for (int i = 0; i < total_trials; i++) begin
                int k;
                k = sort_id[i];

                if (pass_flags[k]) begin
                    $display("%04d pre_w=%0d pre_r=%0d mid_w=%0d mid_r=%0d  %0d   RESULT: PASS",
                             k,
                             pre_w_used[k], pre_r_used[k],
                             mid_w_used[k], mid_r_used[k],
                             obs_ofms_cnt[k]);
                end
            end

            for (int i = 0; i < total_trials; i++) begin
                int k;
                k = sort_id[i];

                if (!pass_flags[k]) begin
                    $display("%04d pre_w=%0d pre_r=%0d mid_w=%0d mid_r=%0d  %0d   RESULT: FAIL",
                             k,
                             pre_w_used[k], pre_r_used[k],
                             mid_w_used[k], mid_r_used[k],
                             obs_ofms_cnt[k]);
                end
            end
        end


        //-----------------
        $display(" \n Total trials: %0d  PASSES: %0d  FAILS: %0d",
                 total_trials, num_pass, num_fail);

        $display("================================================");

    endtask : print_final_summary


    virtual task post_test_summary();
        print_final_summary();
    endtask : post_test_summary


endclass : test_tr_delays
