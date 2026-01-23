//=================================================================================================
// File: test_sram_smoke.svh
// Description:
//     Writes a single value once, then reads the same address 5 times.
//     Read latency randomized in [0:5] cycles (via test_sram_base hook).
//=================================================================================================

class test_sram_smoke extends test_sram_base;

    `uvm_component_utils(test_sram_smoke)


//==============================================================================================
// Members (fixed stimulus for this test)
//==============================================================================================

    logic [10:0] m_addr;
    logic [31:0] m_data;



//==============================================================================================
// Constructor / tag
//==============================================================================================

    //=========================
    // Constructor
    //=========================
    function new(string name = "test_sram_smoke", uvm_component parent = null);

        super.new(name, parent);
        //-----------------
        m_addr = 11'd17;
        m_data = 32'h6;

    endfunction : new


    //=========================
    // Tag
    //=========================
    virtual function string base_test_tag();
        return "test_sram_smoke";
    endfunction : base_test_tag


    //==========================
    // Pre-env hook (runs before tb_env is created)
    //==========================
    virtual function void pre_env_build();
        super.pre_env_build();
        //-----------------
        m_top_config.tb_mode = top_config::TB_MODE_SRAM;
    endfunction : pre_env_build



//==============================================================================================
// Flow config
//==============================================================================================

    //=========================
    // configure_flow
    //=========================
    virtual function void configure_flow();

        default_configure_flow();
        //-----------------
        num_trials          = 1;
        sb_reset_each_trial = 1;
        settling_delay      = 20ns;

    endfunction : configure_flow


//==============================================================================================
// Coverage config
//==============================================================================================
virtual function void configure_coverage();
  coverage_component cov;
  if (uvm_config_db#(coverage_component)::get(null, "", "coverage_handle", cov)) begin
    cov.enable_driver_intent_cov(1);
    cov.enable_pin_protocol_cov(0);
  end
endfunction



//==============================================================================================
// Randomization knobs
//==============================================================================================

    //=========================
    // configure_wr_seq_randomization
    //=========================
    virtual function void configure_wr_seq_randomization(seq_sram_write s);

        if (s == null) return;
        //-----------------
        s.num_writes = 1;
        s.gap_cycles = 0;
        //-----------------
        s.addr_min   = m_addr;
        s.addr_max   = m_addr;
        //-----------------
        s.wdata_min  = m_data;
        s.wdata_max  = m_data;
        //-----------------
        s.rd_latency_cycles_min = 0;
        s.rd_latency_cycles_max = 0;

    endfunction : configure_wr_seq_randomization


    //=========================
    // configure_rd_seq_randomization
    //=========================
    virtual function void configure_rd_seq_randomization(seq_sram_read s);

        if (s == null) return;
        //-----------------
        s.num_reads  = 6;
        s.gap_cycles = 0;
        //-----------------
        s.addr_min   = m_addr;
        s.addr_max   = m_addr;
        //-----------------
        s.rd_latency_cycles_min = 0;
        s.rd_latency_cycles_max = 5;

    endfunction : configure_rd_seq_randomization


//==============================================================================================
// Reporting (override: only latency columns)
//==============================================================================================

    //=========================
    // reporting_policy
    //=========================
    virtual task reporting_policy(
        int unsigned trial_idx,
        input trial_result_t result
    );

        localparam int COLS = 8;

        string       tag;
        int          col;

        int unsigned ids[$];

        int unsigned match_lat_q[$];
        int unsigned mismatch_lat_q[$];
        int unsigned no_pair_lat_q[$];

        tag = base_test_tag();

        //-----------------
        // Compact summary
        //-----------------
        $display("   [%s] writes=%0d reads=%0d mism=%0d", tag, result.num_writes, result.num_reads, result.mismatches);
        $display("   [%s] %s", tag, (result.trial_pass ? "PASS" : "FAIL"));

        //-----------------
        // Build latency buckets from scoreboard observed reads
        //-----------------
        if (m_sram_scoreboard != null) begin

            m_sram_scoreboard.get_obs_read_ids(ids);

            foreach (ids[i]) begin

                sram_seq_item                   tr;
                sram_scoreboard::compare_state_e st;

                tr = m_sram_scoreboard.get_obs_read_tr(ids[i]);
                st = m_sram_scoreboard.get_obs_read_state(ids[i]);

                if (tr == null) begin
                    continue;
                end

                case (st)
                    sram_scoreboard::MATCH_SB:    match_lat_q.push_back(tr.rd_latency_cycles);
                    sram_scoreboard::MISMATCH_SB: mismatch_lat_q.push_back(tr.rd_latency_cycles);
                    default:                      no_pair_lat_q.push_back(tr.rd_latency_cycles);
                endcase

            end
        end

        //-----------------
        // MATCH rd_latency_cycles
        //-----------------
        $display("   [%s] MATCH rd_latency_cycles:", tag);

        if (match_lat_q.size() == 0) begin
            $display("     (none)");
        end else begin
            col = 0;
            foreach (match_lat_q[i]) begin
                if (col == 0) $write("     ");
                $write("%0d  ", match_lat_q[i]);
                col++;
                if (col == COLS) begin
                    $display("");
                    col = 0;
                end
            end
            if (col != 0) $display("");
        end

        //-----------------
        // MISMATCH rd_latency_cycles
        //-----------------
        $display("   [%s] MISMATCH rd_latency_cycles:", tag);

        if (mismatch_lat_q.size() == 0) begin
            $display("     (none)");
        end else begin
            col = 0;
            foreach (mismatch_lat_q[i]) begin
                if (col == 0) $write("     ");
                $write("%0d  ", mismatch_lat_q[i]);
                col++;
                if (col == COLS) begin
                    $display("");
                    col = 0;
                end
            end
            if (col != 0) $display("");
        end

        //-----------------
        // Optional: NO_PAIR rd_latency_cycles
        //-----------------
        if (no_pair_lat_q.size() != 0) begin

            $display("   [%s] NO_PAIR rd_latency_cycles:", tag);

            col = 0;
            foreach (no_pair_lat_q[i]) begin
                if (col == 0) $write("     ");
                $write("%0d  ", no_pair_lat_q[i]);
                col++;
                if (col == COLS) begin
                    $display("");
                    col = 0;
                end
            end
            if (col != 0) $display("");
        end

    endtask : reporting_policy




endclass : test_sram_smoke
