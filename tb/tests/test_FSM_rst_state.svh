//==============================================================================
// Reset wait-cycles sweep test (modernized)
//   - Sweeps reset "post-reset init wait" cycles across a range (randc)
//   - Runs NUM_TRIALS trials using test_conv_base run_phase:
//       set_seq_reset()            (randomize wait_cycles, apply reset + wait)
//       pre_main_seq_actions()     (scoreboard conv_reset by policy)
//       set_seq_kernel()
//       set_seq_ifm()
//       set_seq_apb_read()
//       post_main_seq_actions()    (base does: evaluate + report + stop decision)
//       post_test_summary()        (base hook, called once after trial loop)
//   - Stores per-trial evaluated outputs and prints a final sorted table
//==============================================================================

class test_FSM_rst_state extends test_conv_base;

    `uvm_component_utils(test_FSM_rst_state)


//==============================================================================================
// Parameters and per-trial bookkeeping
//==============================================================================================

    localparam int unsigned MIN_WAIT   = 330;
    localparam int unsigned MAX_WAIT   = 333;
    localparam int unsigned NUM_TRIALS = MAX_WAIT - MIN_WAIT + 1;

    //-----------------
    // Per-trial bookkeeping
    // dynamic arrays allocated in build_phase
    //-----------------
    int unsigned wait_used[];
    int          mismatch_cnt[];
    int unsigned num_reads[];
    bit          extra_data_flag[];

    bit          pass_flags[];
    int          trial_num[];
    int          sorted_idx[];


//==============================================================================================
// Constructor, tag, build
//==============================================================================================

    //=======================
    // Constructor
    //=======================
    function new(string name = "test_FSM_rst_state", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new


    //=============================
    // Tag
    //=============================
    virtual function string base_test_tag();
        return "test_FSM_rst_state";
    endfunction : base_test_tag


    //=======================
    // Build phase
    //=======================
    function void build_phase(uvm_phase phase);

        super.build_phase(phase);
        //-----------------
        // Allocate dynamic arrays
        //-----------------
        wait_used       = new[NUM_TRIALS];
        mismatch_cnt    = new[NUM_TRIALS];
        num_reads       = new[NUM_TRIALS];
        extra_data_flag = new[NUM_TRIALS];

        pass_flags      = new[NUM_TRIALS];
        trial_num       = new[NUM_TRIALS];
        sorted_idx      = new[NUM_TRIALS];
        //-----------------
        // Initialize defaults
        //-----------------
        for (int i = 0; i < NUM_TRIALS; i++) begin
            wait_used[i]       = '0;
            mismatch_cnt[i]    = 0;
            num_reads[i]       = '0;
            extra_data_flag[i] = 1'b0;

            pass_flags[i]      = 1'b0;
            trial_num[i]       = i;
            sorted_idx[i]      = i;
        end

    endfunction : build_phase



//==============================================================================================
// Test case randomization
//==============================================================================================

    //----------------
    // Randomized wait cycles (randc)
    //----------------
    randc int unsigned wait_cycles;

    constraint c_wait_range {
        wait_cycles inside {[MIN_WAIT:MAX_WAIT]};
    }

    /* OBS:
       randomize() with no arguments randomizes the rand/randc members of the current object*/

    //=========================
    // Flow knobs
    //=========================
    virtual function void configure_flow();

        num_trials          = NUM_TRIALS;
        reset_each_trial    = 1;
        sb_reset_each_trial = 1;

    endfunction : configure_flow

    //=========================
    // reset step
    //   - randc pick wait_cycles in [MIN_WAIT:MAX_WAIT]
    //   - apply reset + wait_cycles
    //=========================
    virtual task set_seq_reset(int unsigned trial_idx);

        string tag;
        tag = base_test_tag();
        //-----------------
        `TB_RAND_CHECK(this.randomize())
        //-----------------
        wait_used[trial_idx] = wait_cycles;
        //-----------------
        $display("|  [%s] TRIAL %0d: wait_cycles=%0d",
                 tag, trial_idx, wait_cycles);
        //-----------------
        do_single_reset(1'b1, wait_cycles);

    endtask : set_seq_reset


//==============================================================================================
// Hooks: post-main actions (extend base, then store results)
//==============================================================================================

    //=========================
    //   - Call base for evaluation + report + stop decision
    //   - Then store evaluated outputs into per-trial arrays
    //=========================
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
        mismatch_cnt[trial_idx]    = mismatches;
        num_reads[trial_idx]       = reads;
        extra_data_flag[trial_idx] = extra_flag;

        pass_flags[trial_idx]      = trial_pass;
        trial_num[trial_idx]       = trial_idx;

    endtask : post_main_seq_actions


//==============================================================================================
// Final summary helpers
//==============================================================================================

    //=======================
    // Helper: sort results by wait_used (ascending)
    //=======================
    task automatic sort_results_by_wait;

        int tmp;

        //-----------------
        for (int i = 0; i < NUM_TRIALS; i++) begin
            sorted_idx[i] = i;
        end

        //-----------------
        // Simple insertion sort on indices by wait_used[]
        //-----------------
        for (int i = 1; i < NUM_TRIALS; i++) begin
            int j;

            tmp = sorted_idx[i];
            j   = i - 1;

            while ((j >= 0) && (wait_used[sorted_idx[j]] > wait_used[tmp])) begin
                sorted_idx[j+1] = sorted_idx[j];
                j--;
            end

            sorted_idx[j+1] = tmp;
        end

    endtask : sort_results_by_wait


    //=======================
    // Helper: final summary table (sorted)
    //=======================
    task automatic print_final_summary;

        int          num_pass;
        int          num_fail;
        int unsigned min_wait;
        int unsigned max_wait;
        int unsigned first_pass_wait;
        int unsigned last_fail_wait;

        //-----------------
        num_pass        = 0;
        first_pass_wait = '0;
        last_fail_wait  = '0;

        for (int i = 0; i < NUM_TRIALS; i++) begin
            if (pass_flags[i]) begin
                num_pass++;
            end
        end

        num_fail = NUM_TRIALS - num_pass;

        //-----------------
        sort_results_by_wait();

        min_wait = wait_used[sorted_idx[0]];
        max_wait = wait_used[sorted_idx[NUM_TRIALS-1]];

        //-----------------
        $display("=====================================================================");
        $display("RESET WAIT CYCLES SWEEP SUMMARY");
        $display(" Trial | clks | mismatches | reads | extra | Status");
        $display(" ------+------+-----------+-------+-------+--------");

        //-----------------
        for (int i = 0; i < NUM_TRIALS; i++) begin

            int    k;
            string result_str;

            k = sorted_idx[i];

            if (pass_flags[k]) begin
                result_str = "PASS";

                if (first_pass_wait == 0)
                    first_pass_wait = wait_used[k];

            end else begin
                result_str     = "FAIL";
                last_fail_wait = wait_used[k];
            end

            $display("  %4d | %4d | %9d | %5d |   %0b   | %s",
                     trial_num[k],
                     wait_used[k],
                     mismatch_cnt[k],
                     num_reads[k],
                     extra_data_flag[k],
                     result_str);

        end

        //-----------------
        $display("=====================================================================");

        if (num_pass == 0) begin
            $display("Pass range: [none]");
        end else begin
            $display("Pass range: [%0d - %0d]", first_pass_wait, max_wait);
        end

        if (num_fail == 0) begin
            $display("Fail range: [none]");
        end else begin
            $display("Fail range: [%0d - %0d]", min_wait, last_fail_wait);
        end

        $display("--------------------------------------------------------------");
        $display("Total trials: %0d   PASSES: %0d   FAILS: %0d", NUM_TRIALS, num_pass, num_fail);
        $display("=====================================================================");

    endtask : print_final_summary


    //=======================
    // Post-test summary hook (called once after trial loop)
    //=======================
    virtual task post_test_summary();

        print_final_summary();

    endtask : post_test_summary


//==============================================================================================
// Defaults
//==============================================================================================

    //=========================
    // parallel disturbance step
    //=========================
    virtual task set_seq_parallel_disturbance(int unsigned trial_idx);
        default_set_seq_parallel_disturbance(trial_idx);
    endtask : set_seq_parallel_disturbance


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
    // OFM readback step
    //=========================
    virtual task set_seq_apb_read(int unsigned trial_idx);
       default_set_seq_apb_read(trial_idx);
    endtask : set_seq_apb_read

endclass : test_FSM_rst_state
