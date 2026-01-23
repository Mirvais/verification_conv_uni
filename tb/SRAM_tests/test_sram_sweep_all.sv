//=================================================================================================
//     Multi-trial SRAM wrapper pattern test
//
//       TRIAL 0 (2 threads):
//         - Thread 0: write all 1s to EVEN addresses only
//         - Thread 1: write all 0s to ODD  addresses only
//         - Then read all addresses
//
//       TRIAL 1 (1 thread): write all 0s to ALL addresses, then read all
//       TRIAL 2 (1 thread): write all 1s to ALL addresses, then read all
//       TRIAL 3 (1 thread): write random  to ALL addresses, then read all
//
//     Notes:
//       - Scoreboard is NOT reset between trials (delta-style evaluation).
//=================================================================================================


class test_sram_sweep_all extends test_sram_base;

    `uvm_component_utils(test_sram_sweep_all)



//==============================================================================================
// Knobs / Members
//==============================================================================================

    localparam int unsigned SRAM_DEPTH = 2048;

    // Baselines (queue sizes at start of each trial) for delta-style evaluation/reporting
    protected int unsigned m_base_mismatch_q_sz;
    protected int unsigned m_base_obs_not_exp_q_sz;
    protected int unsigned m_base_exp_not_obs_q_sz;



//==============================================================================================
// Constructor / tag
//==============================================================================================

    function new(string name = "test_sram_sweep_all", uvm_component parent = null);
        super.new(name, parent);
        //-----------------
        m_base_mismatch_q_sz     = 0;
        m_base_obs_not_exp_q_sz  = 0;
        m_base_exp_not_obs_q_sz  = 0;
    endfunction : new


    virtual function string base_test_tag();
        return "test_sram_sweep_all";
    endfunction : base_test_tag


    //-----------------
    // Pre-env hook (runs before tb_env is created)
    //-----------------
    virtual function void pre_env_build();
        super.pre_env_build();
        //-----------------
        m_top_config.tb_mode = top_config::TB_MODE_SRAM;
    endfunction : pre_env_build



//==============================================================================================
// Flow config
//==============================================================================================

    virtual function void configure_flow();

        default_configure_flow();
        //-----------------
        num_trials          = 4;
        sb_reset_each_trial = 0;
        settling_delay      = 20ns;

        // Default is single-threaded; trial-specific count is returned by get_w_seq_thread_count().
        w_seq_thread_count  = 1;

    endfunction : configure_flow

//==============================================================================================
// Coverage config
//==============================================================================================
virtual function void configure_coverage();
  coverage_component_sram cov;
  if (!uvm_config_db#(coverage_component_sram)::get(null, "", "coverage_handle_sram", cov)) begin
    `uvm_fatal(get_name(), "Cannot get coverage_handle_sram")
  end
  cov.enable_driver_intent_cov(1);
  cov.enable_pin_protocol_cov(0); 
endfunction



//==============================================================================================
// Write parallelism control
//==============================================================================================

    virtual function int unsigned get_w_seq_thread_count(int unsigned trial_idx);

        // TRIAL 0 is double-threaded (even/odd split). Others are single-threaded.
        if (trial_idx == 0) return 2;

        return 1;

    endfunction : get_w_seq_thread_count



//==============================================================================================
// Sequence randomization hooks
//==============================================================================================

    //-----------------
    // Writes: per-thread configuration (called by base for every write thread)
    //-----------------
    virtual function void configure_wr_seq_randomization_thread(
        seq_sram_write s,
        int unsigned   trial_idx,
        int unsigned   thread_idx
    );

        if (s == null) return;

        //-----------------
        // Common knobs
        //-----------------
        s.gap_cycles = 0;

        s.addr_min   = 11'd0;
        s.addr_max   = 11'd2047;

        s.rd_latency_cycles_min = 0;
        s.rd_latency_cycles_max = 0;

        // default skip policy
        s.skip_odd  = 1'b0;
        s.skip_even = 1'b0;

        //-----------------
        // Trial-specific behavior
        //-----------------
        case (trial_idx)

            //=========================
            // TRIAL 0: 2 threads
            //   T0: even only, all 1s
            //   T1: odd  only, all 0s
            //=========================
            0: begin

                // Each thread produces 1024 accepted writes
                s.num_writes = (SRAM_DEPTH / 2);

                case (thread_idx)

                    0: begin
                        s.wdata_min = 32'hFFFF_FFFF;
                        s.wdata_max = 32'hFFFF_FFFF;

                        // even only => reject odd addresses
                        s.skip_odd  = 1'b1;
                        s.skip_even = 1'b0;
                    end

                    1: begin
                        s.wdata_min = 32'h0000_0000;
                        s.wdata_max = 32'h0000_0000;

                        // odd only => reject even addresses
                        s.skip_odd  = 1'b0;
                        s.skip_even = 1'b1;
                    end

                    default: begin
                        `uvm_fatal(get_name(),
                                   $sformatf("TRIAL 0 expects thread_idx 0..1, got %0d", thread_idx))
                    end

                endcase

            end

            //=========================
            // TRIAL 1: 1 thread, all 0s
            //=========================
            1: begin

                s.num_writes = SRAM_DEPTH;

                s.wdata_min  = 32'h0000_0000;
                s.wdata_max  = 32'h0000_0000;

            end

            //=========================
            // TRIAL 2: 1 thread, all 1s
            //=========================
            2: begin

                s.num_writes = SRAM_DEPTH;

                s.wdata_min  = 32'hFFFF_FFFF;
                s.wdata_max  = 32'hFFFF_FFFF;

            end

            //=========================
            // TRIAL 3: 1 thread, random
            //=========================
            default: begin

                s.num_writes = SRAM_DEPTH;

                s.wdata_min  = 32'h0000_0000;
                s.wdata_max  = 32'hFFFF_FFFF;

            end

        endcase

    endfunction : configure_wr_seq_randomization_thread



    //-----------------
    // Reads: sweep all addresses, fixed latency
    //-----------------
    virtual function void configure_rd_seq_randomization(seq_sram_read s);

        if (s == null) return;

        //-----------------
        // Read ALL addresses
        //-----------------
        s.num_reads  = SRAM_DEPTH;
        s.gap_cycles = 0;

        s.addr_min   = 11'd0;
        s.addr_max   = 11'd2047;

        //-----------------
        // Fixed read latency
        //-----------------
        s.rd_latency_cycles_min = 1;
        s.rd_latency_cycles_max = 1;

    endfunction : configure_rd_seq_randomization



//==============================================================================================
// No-reset trials: take baselines at start of trial
//==============================================================================================

    virtual task pre_main_seq_actions(int unsigned trial_idx);

        // Local snapshots
        sram_scoreboard::mismatch_t mism_q[$];
        sram_seq_item               obs_q[$];
        sram_seq_item               exp_q[$];

        super.pre_main_seq_actions(trial_idx);

        //-----------------
        // Baseline scoreboard queue sizes (delta-based evaluation/reporting)
        //-----------------
        if (m_sram_scoreboard != null) begin

            m_sram_scoreboard.get_mismatches(mism_q);
            m_sram_scoreboard.get_obs_not_exp_tr_q(obs_q);
            m_sram_scoreboard.get_exp_not_obs_tr_q(exp_q);

            m_base_mismatch_q_sz     = mism_q.size();
            m_base_obs_not_exp_q_sz  = obs_q.size();
            m_base_exp_not_obs_q_sz  = exp_q.size();

        end

    endtask : pre_main_seq_actions



//==============================================================================================
// Evaluation policy (delta-based, queue-size driven)
//==============================================================================================

    virtual function bit evaluation_policy(
        int unsigned trial_idx,
        int unsigned mismatches,
        int unsigned obs_not_exp_count,
        int unsigned exp_not_obs_count
    );

        int          delta_mism;
        int unsigned delta_obs_not_exp;
        int unsigned delta_exp_not_obs;

        //-----------------
        // Convert totals -> per-trial deltas (saturating, since queues can shrink on consumption)
        //-----------------
        delta_mism = int'(mismatches) - int'(m_base_mismatch_q_sz);

        delta_obs_not_exp = (obs_not_exp_count > m_base_obs_not_exp_q_sz)
                            ? (obs_not_exp_count - m_base_obs_not_exp_q_sz)
                            : 0;

        delta_exp_not_obs = (exp_not_obs_count > m_base_exp_not_obs_q_sz)
                            ? (exp_not_obs_count - m_base_exp_not_obs_q_sz)
                            : 0;

        //-----------------
        // Pass iff this trial introduced no new problems
        //-----------------
        return ((delta_mism == 0) &&
                (delta_obs_not_exp == 0) &&
                (delta_exp_not_obs == 0));

    endfunction : evaluation_policy



//==============================================================================================
// Reporting policy
//   - Keep style similar
//   - For mismatches: print mismatch structs at the end
//==============================================================================================

    virtual task reporting_policy(
        int unsigned trial_idx,
        input trial_result_t result
    );

        string tag;

        // Local snapshots
        sram_scoreboard::mismatch_t mism_q[$];

        tag = base_test_tag();

        //-----------------
        $display("   [%s] TRIAL %0d mismatches=%0d", tag, trial_idx, result.mismatches);

        //-----------------
        // Extra PASS/FAIL print at end (keep style)
        //-----------------
        $display("   [%s] %s", tag, (result.trial_pass ? "PASS" : "FAIL"));

        //-----------------
        // NEW: print mismatch structs (only those introduced in this trial)
        //-----------------
        if ((m_sram_scoreboard != null) && (result.mismatches > m_base_mismatch_q_sz)) begin

            int unsigned start_idx;

            m_sram_scoreboard.get_mismatches(mism_q);

            start_idx = m_base_mismatch_q_sz;

            $display("   [%s] TRIAL %0d mismatch structs:", tag, trial_idx);

            for (int unsigned i = start_idx; i < mism_q.size(); i++) begin
                // Print full struct (field names + values)
                $display("     %p", mism_q[i]);
            end

        end

    endtask : reporting_policy



endclass : test_sram_sweep_all
