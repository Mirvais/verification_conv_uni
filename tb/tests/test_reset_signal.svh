//==============================================================================
// Reset-mid-convolution test (modernized)
//   - Extends test_conv_base (canonical conv flow)
//   - Runs two trials:
//       TRIAL 0: assert reset mid-convolution via parallel disturbance thread
//                (trial is expected to be "broken"; evaluation is skipped)
//       TRIAL 1: clean convolution run after reset (must PASS via scoreboard)
//   - Uses test_conv_base run_phase:
//       set_seq_reset()
//       pre_main_seq_actions()
//       fork: kernel + ifm  ||  parallel disturbance
//       set_seq_read_ofm()  (skipped here)
//       post_main_seq_actions() -> scoreboard-based evaluation/reporting
//==============================================================================

class test_reset_signal extends test_conv_base;

    `uvm_component_utils(test_reset_signal)


//==============================================================================================
// Constructor and tag
//==============================================================================================

    //-----------------
    // Constructor
    //-----------------
    function new(string name = "test_reset_signal",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction : new


    //-----------------
    // Tag for printouts (override base)
    //-----------------
    virtual function string base_test_tag();
        return "GEO_reset_midconv";
    endfunction : base_test_tag



//==============================================================================================
// Flow configuration (PURE)
//==============================================================================================

    //-----------------
    // Flow knobs
    //-----------------
    virtual function void configure_flow();

        num_trials          = 2;
        reset_each_trial    = 1;   // ensure trial 1 starts clean regardless of trial 0 behavior
        sb_reset_each_trial = 1;

    endfunction : configure_flow



//==============================================================================================
// PURE sequence step overrides (defaults + disturbance behavior)
//==============================================================================================

    //-----------------
    // Reset step
    //-----------------
    virtual task set_seq_reset(int unsigned trial_idx);
        default_set_seq_reset(trial_idx);
    endtask : set_seq_reset


    //-----------------
    // Kernel step
    //-----------------
    virtual task set_seq_kernel(int unsigned trial_idx);
        default_set_seq_kernel(trial_idx);
    endtask : set_seq_kernel


    //-----------------
    // IFM step
    //-----------------
    virtual task set_seq_ifm(int unsigned trial_idx);
        default_set_seq_ifm(trial_idx);
    endtask : set_seq_ifm


    //-----------------
    // Parallel disturbance step
    //   - Trial 0 only: wait some random HCLK cycles then assert reset
    //   - Trial 1: no disturbance
    //-----------------
    virtual task set_seq_parallel_disturbance(int unsigned trial_idx);

        string         tag;
        virtual apb_if apb_vif;
        int unsigned   reset_wait_cycles;

        tag = base_test_tag();

        //-----------------
        if (trial_idx != 0) begin
            default_set_seq_parallel_disturbance(trial_idx);
            return;
        end

        //-----------------
        apb_vif = m_top_config.m_apb_config.m_vif;

        //-----------------
        reset_wait_cycles = $urandom_range(50, 300);

        $display("|  [%s] TRIAL %0d: Will assert mid-convolution reset after %0d HCLK cycles",
                 tag, trial_idx, reset_wait_cycles);

        //-----------------
        repeat (reset_wait_cycles) @(posedge apb_vif.HCLK);

        $display("|  [%s] TRIAL %0d: Asserting mid-convolution reset now (time=%0t)",
                 tag, trial_idx, $time);

        //-----------------
        do_single_reset(1'b1);

        $display("|  [%s] TRIAL %0d: Post-reset init wait completed (time=%0t)",
                 tag, trial_idx, $time);

    endtask : set_seq_parallel_disturbance


    //-----------------
    // OFM readback step (SKIP for this test)
    //-----------------
    virtual task set_seq_read_ofm(int unsigned trial_idx);

        string tag;
        tag = base_test_tag();

        //-----------------
        $display("|  [%s] TRIAL %0d: OFM readback skipped (test_reset_signal)", tag, trial_idx);

    endtask : set_seq_read_ofm



//==============================================================================================
// Hooks: pass/fail + per-trial reporting
//==============================================================================================

    //-----------------
    // Pass/fail policy
    //   - Trial 0: expected to be disrupted by reset (skip evaluation)
    //   - Trial 1: PASS iff mismatches == 0 (base policy)
    //-----------------
    virtual function bit evaluate_trial_pass(
        int unsigned trial_idx,
        int          mismatches,
        int unsigned num_reads,
        bit          extra_flag
    );

        if (trial_idx == 0) begin
            return 1'b1;
        end

        return super.evaluate_trial_pass(trial_idx, mismatches, num_reads, extra_flag);

    endfunction : evaluate_trial_pass


    //-----------------
    // Per-trial reporting
    //-----------------
    virtual task post_trial_report(
        int unsigned trial_idx,
        bit          trial_pass,
        int          mismatches,
        int unsigned num_reads,
        bit          extra_flag
    );

        string tag;
        tag = base_test_tag();

        //-----------------
        if (trial_idx == 0) begin
            $display("   [%s] TRIAL %0d : mid-reset disturbance applied (evaluation skipped) mism=%0d reads=%0d extra=%0b  %s",
                     tag, trial_idx, mismatches, num_reads, extra_flag, "N/A");
            return;
        end

        //-----------------
        super.post_trial_report(trial_idx, trial_pass, mismatches, num_reads, extra_flag);

    endtask : post_trial_report


endclass : test_reset_signal
