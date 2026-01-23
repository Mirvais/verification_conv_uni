//=================================================================================================
//
//     Base class for SRAM-focused tests.
//     Provides:
//       - Multi-trial orchestration
//       - Optional scoreboard reset per trial
//       - Hooks for configuring write/read sequences
//       - Default implementations for write/read steps
//       - Evaluation + reporting hooks
//
//     Updated to match current sram_scoreboard public API:
//       - sram_reset()
//       - get_num_reads(), get_num_writes(), get_num_txns()
//       - get_mismatches()
//       - get_obs_not_exp_tr_q()
//       - get_exp_not_obs_tr_q()
//
//=================================================================================================


virtual class test_sram_base extends test_base;

    `uvm_component_utils(test_sram_base)


    //=========================
    // Sequence handles (persist beyond local task scope)
    //=========================
    protected seq_sram_base m_write_seq;
    protected seq_sram_base m_read_seq;

    protected sram_config m_sram_cfg;

    //=========================
    // Write parallelism knob (child sets this; default is single-threaded)
    //=========================
    int unsigned w_seq_thread_count;

    // Optional: keep thread handles
    protected seq_sram_write m_write_seq_threads[];


    //=========================
    // Flow knobs (tests override via configure_flow())
    //=========================
    int unsigned num_trials;
    bit          sb_reset_each_trial;

    // Default settling delay between phases (tests override)
    time         settling_delay;


    localparam time POST_TRIAL_DELAY = 20ns;

    localparam int unsigned PRINT_LIMIT = 10;



//==============================================================================================
// Trial result container
//==============================================================================================

    typedef struct {
        int unsigned mismatches;

        int unsigned obs_not_exp_count;
        int unsigned exp_not_obs_count;

        int unsigned num_reads;
        int unsigned num_writes;

        bit          trial_pass;
    } trial_result_t;


    protected trial_result_t m_last_trial_result;
    protected bit            m_last_stop_now;



//==============================================================================================
// Constructor / tag
//==============================================================================================

    //=========================
    // Constructor
    //=========================
    function new(string name = "test_sram_base", uvm_component parent = null);

        super.new(name, parent);

        //-----------------
        num_trials          = 1;
        sb_reset_each_trial = 1;
        settling_delay      = 20ns;

        w_seq_thread_count  = 1;
        //-----------------
        m_last_trial_result = '{default:'0};
        m_last_stop_now     = 1'b0;

    endfunction : new


    //=========================
    // Tag for printouts (override in child if desired)
    //=========================
    virtual function string base_test_tag();
        return "test_sram_base";
    endfunction : base_test_tag


    //=========================
    // Build
    //=========================
    virtual function void build_phase(uvm_phase phase);

        super.build_phase(phase);
        //-----------------
        configure_flow();
        //-----------------
        m_sram_cfg = m_top_config.m_sram_config;
        //-----------------
        if (m_sram_cfg == null) begin
            `uvm_fatal(get_name(), "m_top_config.m_sram_config is null in test_sram_base!")
        end
        //-----------------
        if (m_sram_cfg.m_vif == null) begin
            `uvm_fatal(get_name(), "<m_top_config.m_sram_config.m_vif> is null in test_sram_base!")
        end
        //-----------------
        //configure_coverage();
    endfunction : build_phase

virtual function void end_of_elaboration_phase(uvm_phase phase);
  super.end_of_elaboration_phase(phase);
  configure_coverage();   
endfunction

//==============================================================================================
// Hooks
//==============================================================================================

    //=========================
    // Hook: flow configuration (tests override)
    //=========================
    virtual function void configure_flow();
        default_configure_flow();
    endfunction : configure_flow


    //=========================
    // Default: configure_flow
    //=========================
    protected function void default_configure_flow();

        num_trials          = 1;
        sb_reset_each_trial = 1;
        settling_delay      = 10ns;

        w_seq_thread_count  = 1;

    endfunction : default_configure_flow


//=========================
// Hook: coverage configuration (tests override)
//=========================
virtual function void configure_coverage();
  coverage_component_sram cov;
  if (!uvm_config_db#(coverage_component_sram)::get(null, "", "coverage_handle_sram", cov)) begin
    `uvm_fatal(get_name(), "Cannot get coverage_handle_sram")
  end
  cov.enable_driver_intent_cov(1);
  cov.enable_pin_protocol_cov(1); 
endfunction

    //=========================
    // Hook: SRAM write randomization
    //=========================
    virtual function void configure_wr_seq_randomization(seq_sram_write s);

        if (s == null) return;
        //-----------------
        s.addr_min  = 11'd0;
        s.addr_max  = 11'd2047;

        s.wdata_min = 32'h0000_0000;
        s.wdata_max = 32'hFFFF_FFFF;

        // writes keep deterministic in base rand_write
        s.rd_latency_cycles_min = 0;
        s.rd_latency_cycles_max = 0;

    endfunction : configure_wr_seq_randomization


    //=========================
    // Hook: SRAM read randomization
    //=========================
    virtual function void configure_rd_seq_randomization(seq_sram_read s);

        if (s == null) return;
        //-----------------
        s.addr_min  = 11'd0;
        s.addr_max  = 11'd2047;

        // latency sweep tests override these
        s.rd_latency_cycles_min = 0;
        s.rd_latency_cycles_max = 5;

    endfunction : configure_rd_seq_randomization


    //=========================
    // Hook: number of write threads for this trial
    //=========================
    virtual function int unsigned get_w_seq_thread_count(int unsigned trial_idx);
        return w_seq_thread_count;
    endfunction : get_w_seq_thread_count


    //=========================
    // Hook: per-thread write configuration
    //   - default: reuse existing single-seq hook
    //=========================
    virtual function void configure_wr_seq_randomization_thread(
        seq_sram_write s,
        int unsigned   trial_idx,
        int unsigned   thread_idx
    );
        configure_wr_seq_randomization(s);
    endfunction : configure_wr_seq_randomization_thread


    //=========================
    // Hook: pre-trial actions (tests override)
    //=========================
    virtual task pre_main_seq_actions(int unsigned trial_idx);

        //-----------------
        // Waveform trial markers (in sram_if)
        //-----------------
        m_sram_cfg.m_vif.cb_drv.TRIAL_ID    <= trial_idx;
        m_sram_cfg.m_vif.cb_drv.TRIAL_START <= 1'b1;
        @(posedge m_sram_cfg.m_vif.CLK);
        m_sram_cfg.m_vif.cb_drv.TRIAL_START <= 1'b0;


        //-----------------
        // Optional scoreboard reset per trial
        //-----------------
        if (sb_reset_each_trial && (m_sram_scoreboard != null)) begin
            m_sram_scoreboard.sram_reset();
        end

    endtask : pre_main_seq_actions


    //=========================
    // Hook: end-of-test summary (tests override)
    //=========================
    virtual task post_test_summary();
    endtask : post_test_summary


    //=========================
    // Hook: parallel disturbance step (optional)
    //=========================
    virtual task set_seq_parallel_disturbance(int unsigned trial_idx);
        default_set_seq_parallel_disturbance(trial_idx);
    endtask : set_seq_parallel_disturbance


    //=========================
    // Hook: write step
    //=========================
    virtual task set_seq_write(int unsigned trial_idx);
        default_set_seq_write(trial_idx);
    endtask : set_seq_write


    //=========================
    // Hook: read step
    //=========================
    virtual task set_seq_read(int unsigned trial_idx);
        default_set_seq_read(trial_idx);
    endtask : set_seq_read



//==============================================================================================
// Default step implementations
//==============================================================================================

    //=========================
    // Default: parallel disturbance step
    //=========================
    protected task automatic default_set_seq_parallel_disturbance(int unsigned trial_idx);

        string tag;
        tag = base_test_tag();
        //-----------------
        $display("|  [%s] TRIAL %0d: No parallel disturbance actions", tag, trial_idx);

    endtask : default_set_seq_parallel_disturbance


    //=========================
    // Default: write step (always multithreaded; N=1 works naturally)
    //=========================
    protected task automatic default_set_seq_write(int unsigned trial_idx);

        string       tag;
        int unsigned n;

        tag = base_test_tag();
        //-----------------
        n = get_w_seq_thread_count(trial_idx);
        if (n == 0) n = 1;

        //-----------------
        // Create N sequences
        //-----------------
        m_write_seq_threads = new[n];

        for (int unsigned t = 0; t < n; t++) begin
            seq_sram_write s;

            s = seq_sram_write::type_id::create($sformatf("m_write_seq_t%0d", t), this);
            //-----------------
            configure_wr_seq_randomization_thread(s, trial_idx, t);
            //-----------------
            m_write_seq_threads[t] = s;
        end

        //-----------------
        // Start all threads (sequencer will interleave items)
        //-----------------
        for (int unsigned t = 0; t < n; t++) begin
            automatic int unsigned tt = t;

            fork
                begin
                    m_write_seq_threads[tt].start(m_tb_env.m_sram_agent.m_sequencer);
                end
            join_none
        end

        wait fork;

        //-----------------
        $display("|  [%s] TRIAL %0d: Finished SRAM write sequences (threads=%0d) at time=%0t",
                tag, trial_idx, n, $time);

    endtask : default_set_seq_write


    //=========================
    // Default: read step
    //=========================
    protected task automatic default_set_seq_read(int unsigned trial_idx);

        string        tag;
        seq_sram_read s;

        tag = base_test_tag();
        //-----------------
        s = seq_sram_read::type_id::create("m_read_seq", this);
        //-----------------
        configure_rd_seq_randomization(s);
        //-----------------
        m_read_seq = s;
        //-----------------
        m_read_seq.start(m_tb_env.m_sram_agent.m_sequencer);
        //-----------------
        $display("|  [%s] TRIAL %0d: Finished SRAM read sequence at time=%0t", tag, trial_idx, $time);

    endtask : default_set_seq_read



//==============================================================================================
// Evaluation
//==============================================================================================

    //=========================
    // Hook: PASS/FAIL policy (tests override)
    //=========================
    virtual function bit evaluation_policy(
        int unsigned trial_idx,
        int unsigned mismatches,
        int unsigned obs_not_exp_count,
        int unsigned exp_not_obs_count
    );

        return ((mismatches == 0) &&
                (obs_not_exp_count == 0) &&
                (exp_not_obs_count == 0));

    endfunction : evaluation_policy


    //=========================
    // Evaluate a trial (uses current sram_scoreboard API)
    //=========================
    protected task automatic evaluate_trial(
        int unsigned          trial_idx,
        output trial_result_t result
    );

        sram_scoreboard::mismatch_t mism_q[$];
        sram_seq_item              obs_not_exp_q[$];
        sram_seq_item              exp_not_obs_q[$];

        #POST_TRIAL_DELAY;
        //-----------------
        result = '{default:'0};

        if (m_sram_scoreboard != null) begin

            //-----------------
            // Traffic counters (purely ingress counts)
            //-----------------
            result.num_reads  = m_sram_scoreboard.get_num_reads();
            result.num_writes = m_sram_scoreboard.get_num_writes();

            //-----------------
            // Behavioral queues / records (via public getters)
            //-----------------
            m_sram_scoreboard.get_mismatches(mism_q);
            m_sram_scoreboard.get_obs_not_exp_tr_q(obs_not_exp_q);
            m_sram_scoreboard.get_exp_not_obs_tr_q(exp_not_obs_q);

            result.mismatches        = mism_q.size();
            result.obs_not_exp_count = obs_not_exp_q.size();
            result.exp_not_obs_count = exp_not_obs_q.size();

        end

        //-----------------
        result.trial_pass = evaluation_policy(
            trial_idx,
            result.mismatches,
            result.obs_not_exp_count,
            result.exp_not_obs_count
        );

        m_last_trial_result = result;

    endtask : evaluate_trial



//==============================================================================================
// Reporting
//==============================================================================================

    //=========================
    // Helper: print per-trial compare details (uses current sram_scoreboard API)
    //=========================
    protected task automatic print_trial_compare_details(string tag);

        sram_scoreboard::mismatch_t mism_q[$];
        sram_seq_item              obs_not_exp_q[$];
        sram_seq_item              exp_not_obs_q[$];

        int unsigned lim;

        if (m_sram_scoreboard == null) begin
            return;
        end


        //-----------------
        m_sram_scoreboard.get_mismatches(mism_q);
        m_sram_scoreboard.get_obs_not_exp_tr_q(obs_not_exp_q);
        m_sram_scoreboard.get_exp_not_obs_tr_q(exp_not_obs_q);


        //-----------------
        // Mismatches (compact records)
        //-----------------
        lim = (mism_q.size() < PRINT_LIMIT) ? mism_q.size() : PRINT_LIMIT;

        if (lim != 0) begin
            $display("   [%s] MISMATCH DETAILS (showing %0d/%0d):", tag, lim, mism_q.size());
            for (int unsigned i = 0; i < lim; i++) begin
                $display("     [%s] mm[%0d] addr=0x%0h exp=0x%08h obs=0x%08h  exp_id=%0d obs_id=%0d lat=%0d t=%0t",
                         tag, i,
                         mism_q[i].addr,
                         mism_q[i].exp_value,
                         mism_q[i].obs_value,
                         mism_q[i].exp_tr_id,
                         mism_q[i].obs_tr_id,
                         mism_q[i].rd_latency_cycles,
                         mism_q[i].timestamp);
            end
        end


        //-----------------
        // Observed reads with no eligible expected candidate
        //-----------------
        lim = (obs_not_exp_q.size() < PRINT_LIMIT) ? obs_not_exp_q.size() : PRINT_LIMIT;

        if (lim != 0) begin
            $display("   [%s] OBS_NOT_EXP READS (showing %0d/%0d):", tag, lim, obs_not_exp_q.size());
            for (int unsigned i = 0; i < lim; i++) begin
                $display("     [%s] obs[%0d] addr=0x%0h rdata=0x%08h  obs_id=%0d lat=%0d",
                         tag, i,
                         obs_not_exp_q[i].addr,
                         obs_not_exp_q[i].rdata,
                         obs_not_exp_q[i].tr_id,
                         obs_not_exp_q[i].rd_latency_cycles);
            end
        end


        //-----------------
        // Expected writes that were never consumed by a read
        //-----------------
        lim = (exp_not_obs_q.size() < PRINT_LIMIT) ? exp_not_obs_q.size() : PRINT_LIMIT;

        if (lim != 0) begin
            $display("   [%s] EXP_NOT_OBS WRITES (showing %0d/%0d):", tag, lim, exp_not_obs_q.size());
            for (int unsigned i = 0; i < lim; i++) begin
                $display("     [%s] exp[%0d] addr=0x%0h wdata=0x%08h  exp_id=%0d",
                         tag, i,
                         exp_not_obs_q[i].addr,
                         exp_not_obs_q[i].wdata,
                         exp_not_obs_q[i].tr_id);
            end
        end

    endtask : print_trial_compare_details


    //=========================
    // Hook: per-trial reporting (tests override)
    //=========================
    virtual task reporting_policy(
        int unsigned trial_idx,
        input trial_result_t result
    );

        string       tag;
        int unsigned unpaired_total;

        tag = base_test_tag();
        unpaired_total = result.obs_not_exp_count + result.exp_not_obs_count;

        $display("   [%s] writes=%0d reads=%0d mism=%0d  unpaired=%0d (obs_not_exp=%0d exp_not_obs=%0d)",
                 tag,
                 result.num_writes,
                 result.num_reads,
                 result.mismatches,
                 unpaired_total,
                 result.obs_not_exp_count,
                 result.exp_not_obs_count);

        $display("   [%s] %s", tag, (result.trial_pass ? "PASS" : "FAIL"));

        if (m_sram_scoreboard != null) begin
            print_trial_compare_details(tag);
        end

    endtask : reporting_policy


    //=========================
    // Hook: report a trial
    //=========================
    protected task automatic report_trial(
        int unsigned          trial_idx,
        input  trial_result_t result
    );

        reporting_policy(trial_idx, result);

    endtask : report_trial



//==============================================================================================
// Stop decision
//==============================================================================================

    //=========================
    // Hook: early-stop policy (tests override)
    //=========================
    virtual function bit early_stop_policy(
        int unsigned trial_idx,
        input trial_result_t result
    );

        return 1'b0;

    endfunction : early_stop_policy


    //=========================
    // Hook: stop now
    //=========================
    protected task automatic decide_stop_now(
        int unsigned          trial_idx,
        input  trial_result_t result,
        output bit            stop_now
    );

        stop_now = early_stop_policy(trial_idx, result);
        //-----------------
        m_last_stop_now = stop_now;

    endtask : decide_stop_now



//==============================================================================================
// Run
//==============================================================================================

    virtual task run_phase(uvm_phase phase);

        string tag;
        bit    stop_now;

        tag = base_test_tag();

        //-----------------
        phase.raise_objection(this);

        for (int unsigned trial_idx = 0; trial_idx < num_trials; trial_idx++) begin

            event main_done;

            $display("================================================");
            $display("  [%s] TRIAL %0d  (time %0t)", tag, trial_idx, $time);
            $display("================================================");

            //-----------------
            // Pre actions
            //-----------------
            pre_main_seq_actions(trial_idx);

            //-----------------
            // Write + disturbance in parallel
            //-----------------
            fork
                begin : main_thread
                    set_seq_write(trial_idx);
                    -> main_done;
                end

                begin : disturb_thread
                    set_seq_parallel_disturbance(trial_idx);
                end
            join_none

            //-----------------
            @main_done;
            disable disturb_thread;
            wait fork;

            //-----------------
            // Settling time before reads
            //-----------------
            #settling_delay;

            //-----------------
            // Read step
            //-----------------
            set_seq_read(trial_idx);

            //-----------------
            // Settling time before evaluation
            //-----------------
            #settling_delay;

            //-----------------
            // Evaluate + report + stop decision
            //-----------------
            begin
                trial_result_t result;

                evaluate_trial(trial_idx, result);
                report_trial(trial_idx, result);
                decide_stop_now(trial_idx, result, stop_now);
            end

            if (stop_now) begin
                break;
            end

        end

        //-----------------
        post_test_summary();
        //-----------------
        phase.drop_objection(this);

    endtask : run_phase



endclass : test_sram_base
