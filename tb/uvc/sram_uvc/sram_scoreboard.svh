//=================================================================================================
//
//     Behavioral policy (wrapper-focused):
//       - Writes are EXPECTED transactions  (exp_not_obs queue)
//       - Reads  are OBSERVED transactions  (obs_not_exp queue)
//       - On MATCH:    consume (delete) BOTH write+read; do not retain either
//       - On MISMATCH: consume (delete) BOTH write+read; retain ONLY a compact mismatch record
//       - Remaining writes => expected-but-not-observed
//       - Remaining reads  => observed-but-not-expected
//TODO:
// A write event is “consumed” by one read event (single-use expectation).
//=================================================================================================


`uvm_analysis_imp_decl(_from_drv_analysis_p)


class sram_scoreboard extends uvm_component;

    `uvm_component_utils(sram_scoreboard)


    uvm_analysis_imp_from_drv_analysis_p #(sram_seq_item, sram_scoreboard) m_drv_ap;


    sram_config m_sram_cfg;


//=================================================================================================
// Mismatch record (only thing kept for mismatches)
//=================================================================================================

    typedef struct {
        logic [10:0]  addr;
        logic [31:0]  exp_value;
        logic [31:0]  obs_value;

        int unsigned  exp_tr_id;
        int unsigned  obs_tr_id;

        int unsigned  rd_latency_cycles;
        time          timestamp;
    } mismatch_t;


//=================================================================================================
// Storage (queues)
//=================================================================================================

    // Remaining expected writes (expected-but-not-observed)
    protected sram_seq_item exp_not_obs_q[$];

    // Remaining observed reads (observed-but-not-expected)
    protected sram_seq_item obs_not_exp_q[$];

    // Mismatch records (paired + consumed -> only record kept)
    protected mismatch_t mismatches_q[$];


//=================================================================================================
// Counters + policy knobs
//=================================================================================================

    int unsigned m_num_txn;
    int unsigned m_num_write;
    int unsigned m_num_read;

    // Per-read-event stats (consumed pairs)
    int unsigned match_count;
    int unsigned mismatch_count;

    // Read had no eligible expected candidate (e.g., no write ever issued to that address)
    int unsigned reads_from_unwritten;

    // Policy knobs (default: addr+data)
    bit m_match_requires_addr;
    bit m_match_requires_data;

    // Uninitialized read policy (default OFF):
    //   If 0: NO_PAIR reads stay in obs_not_exp_q
    //   If 1: NO_PAIR reads are converted to mismatch records and consumed
    bit m_check_uninitialized_reads;


//=================================================================================================
// Constructor / build
//=================================================================================================

    //=========================
    // Constructor
    //=========================
    function new(string name = "sram_scoreboard", uvm_component parent = null);

        super.new(name, parent);

        //-----------------
        m_drv_ap = new("m_drv_ap", this);

    endfunction : new


    //=========================
    // Build
    //=========================
    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        //-----------------
        if (!uvm_config_db#(sram_config)::get(this, "", "sram_config", m_sram_cfg)) begin
            `uvm_fatal(get_name(), "Cannot find <sram_config> for SRAM scoreboard!")
        end

        //-----------------
        if (m_sram_cfg.m_vif == null) begin
            `uvm_fatal(get_name(), "<sram_config.m_vif> is null in SRAM scoreboard!")
        end

        //-----------------
        // Default policy: addr+data match
        //-----------------
        m_match_requires_addr = 1'b1;
        m_match_requires_data = 1'b1;

        //-----------------
        m_check_uninitialized_reads = 1'b0;

        //-----------------
        sram_reset();

    endfunction : build_phase


//=================================================================================================
// Policy helpers
//=================================================================================================

    //=========================
    // Compare policy (default: addr+data)
    //=========================
    protected function automatic bit compare_policy(
        sram_seq_item obs,
        sram_seq_item exp
    );

        if (m_match_requires_addr) begin
            if (!(obs.addr === exp.addr)) begin
                return 1'b0;
            end
        end
        //-----------------
        if (m_match_requires_data) begin
            if (!(obs.rdata === exp.wdata)) begin
                return 1'b0;
            end
        end
        //-----------------
        return 1'b1;

    endfunction : compare_policy


    //=========================
    // Find one expected candidate index for this read
    //   - If addr matching enabled: first exp with same addr
    //   - Else: first exp entry
    //=========================
    protected function automatic bit find_exp_candidate_idx(
        sram_seq_item obs,
        output int unsigned exp_idx
    );

        exp_idx = '0;
        //-----------------
        if (exp_not_obs_q.size() == 0) begin
            return 1'b0;
        end
        //-----------------
        if (!m_match_requires_addr) begin
            exp_idx = 0;
            return 1'b1;
        end
        //-----------------
        for (int unsigned i = 0; i < exp_not_obs_q.size(); i++) begin
            if (exp_not_obs_q[i].addr === obs.addr) begin
                exp_idx = i;
                return 1'b1;
            end
        end
        //-----------------
        return 1'b0;

    endfunction : find_exp_candidate_idx


//=================================================================================================
// Consume / mismatch record creation
//=================================================================================================

    //=========================
    // Consume a match (delete both sides, update counters)
    //=========================
    protected function automatic void consume_match(int unsigned exp_idx);

        match_count++;
        //-----------------
        // Remove expected write
        exp_not_obs_q.delete(exp_idx);

    endfunction : consume_match


    //=========================
    // Consume a mismatch (delete both sides, store mismatch record)
    //=========================
    protected function automatic void consume_mismatch(
        sram_seq_item  obs,
        sram_seq_item  exp,
        int unsigned   exp_idx
    );

        mismatch_t mm;

        mismatch_count++;

        mm.addr              = obs.addr;
        mm.exp_value         = exp.wdata;
        mm.obs_value         = obs.rdata;

        mm.exp_tr_id         = exp.tr_id;
        mm.obs_tr_id         = obs.tr_id;

        mm.rd_latency_cycles = obs.rd_latency_cycles;
        mm.timestamp         = $time;

        mismatches_q.push_back(mm);

        // Remove expected write (consumed)
        exp_not_obs_q.delete(exp_idx);

    endfunction : consume_mismatch


    //=========================
    // Handle one observed read (either match/mismatch/obs_not_exp)
    //=========================
    protected function automatic void handle_read(sram_seq_item obs);

        int unsigned exp_idx;
        bit          has_exp;

        //-----------------
        // Find a candidate expected write
        //-----------------
        has_exp = find_exp_candidate_idx(obs, exp_idx);
        //-----------------
        if (!has_exp) begin

            reads_from_unwritten++;
            //-----------------
            if (m_check_uninitialized_reads) begin
                mismatch_t mm;

                mismatch_count++;

                mm.addr              = obs.addr;
                mm.exp_value         = 32'hXXXX_XXXX;
                mm.obs_value         = obs.rdata;

                mm.exp_tr_id         = '0;
                mm.obs_tr_id         = obs.tr_id;

                mm.rd_latency_cycles = obs.rd_latency_cycles;
                mm.timestamp         = $time;

                mismatches_q.push_back(mm);

            end else begin
                // Keep as observed-but-not-expected
                obs_not_exp_q.push_back(obs);
            end

            return;

        end

        //-----------------
        // Candidate exists: compare, then consume both sides
        //-----------------
        if (compare_policy(obs, exp_not_obs_q[exp_idx])) begin
            consume_match(exp_idx);

        end else begin
            consume_mismatch(obs, exp_not_obs_q[exp_idx], exp_idx);
        end

        // Read is always consumed on candidate-exists path (match or mismatch),
        // so we do NOT store it in obs_not_exp_q.

    endfunction : handle_read


//=================================================================================================
// Analysis imp: SRAM driver
//=================================================================================================

    function void write_from_drv_analysis_p(sram_seq_item tr);

        sram_seq_item tr_copy;

        tr_copy = sram_seq_item::type_id::create("tr_copy", this);
        tr_copy.copy(tr);
        //-----------------
        m_num_txn++;

        //-----------------
        if (tr_copy.is_write) begin

            m_num_write++;
            exp_not_obs_q.push_back(tr_copy);

        end else begin

            m_num_read++;
            handle_read(tr_copy);

        end

    endfunction : write_from_drv_analysis_p


//=================================================================================================
// Reset
//=================================================================================================

    //=========================
    // Reset per-test state
    //=========================
    function void sram_reset();

        exp_not_obs_q.delete();
        obs_not_exp_q.delete();
        mismatches_q.delete();

        m_num_txn             = 0;
        m_num_write           = 0;
        m_num_read            = 0;

        match_count           = 0;
        mismatch_count        = 0;

        reads_from_unwritten  = 0;

    endfunction : sram_reset


//=================================================================================================
// Public getters (ONLY these)
//=================================================================================================


    function int unsigned get_num_reads();
        return m_num_read;
    endfunction : get_num_reads


    function int unsigned get_num_writes();
        return m_num_write;
    endfunction : get_num_writes


    function int unsigned get_num_txns();
        return m_num_txn;
    endfunction : get_num_txns

    //=========================
    // Get mismatch records (copy)
    //=========================
    task automatic get_mismatches(ref mismatch_t q[$]);
        q = mismatches_q;
    endtask : get_mismatches


    //=========================
    // Get observed-but-not-expected READ transactions (deep copies)
    //=========================
    task automatic get_obs_not_exp_tr_q(ref sram_seq_item q[$]);

        q.delete();

        foreach (obs_not_exp_q[i]) begin
            sram_seq_item c;
            c = sram_seq_item::type_id::create($sformatf("obs_not_exp_copy_%0d", i), this);
            c.copy(obs_not_exp_q[i]);
            q.push_back(c);
        end

    endtask : get_obs_not_exp_tr_q


    //=========================
    // Get expected-but-not-observed WRITE transactions (deep copies)
    //=========================
    task automatic get_exp_not_obs_tr_q(ref sram_seq_item q[$]);

        q.delete();

        foreach (exp_not_obs_q[i]) begin
            sram_seq_item c;
            c = sram_seq_item::type_id::create($sformatf("exp_not_obs_copy_%0d", i), this);
            c.copy(exp_not_obs_q[i]);
            q.push_back(c);
        end

    endtask : get_exp_not_obs_tr_q


//=================================================================================================
// Check phase summary (similar style, but now based on the 3 queues)
//=================================================================================================

    function void check_phase(uvm_phase phase);

        super.check_phase(phase);

        $display("*****************************************************");
        $display("SRAM SCOREBOARD SUMMARY");
        $display("  SRAM txns seen              : %0d", m_num_txn);
        $display("-----------------------------------------------------");
        $display("  Writes requested            : %0d", m_num_write);
        $display("  Reads  requested            : %0d", m_num_read);
        $display("-----------------------------------------------------");
        $display("  Read compare stats (consumed pairs):");
        $display("    Matches                   : %0d", match_count);
        $display("    Mismatches                : %0d", mismatch_count);
        $display("-----------------------------------------------------");
        $display("  Queues:");
        $display("    Observed but not expected : %0d", obs_not_exp_q.size());
        $display("    Expected but not observed : %0d", exp_not_obs_q.size());
        $display("    Mismatch records          : %0d", mismatches_q.size());
        $display("    Reads from unwritten      : %0d", reads_from_unwritten);
        $display("-----------------------------------------------------");
        $display("  Policy:");
        $display("    match_requires_addr       : %0d", m_match_requires_addr);
        $display("    match_requires_data       : %0d", m_match_requires_data);
        $display("    check_uninitialized_reads : %0d", m_check_uninitialized_reads);
        $display("*****************************************************");

        if (m_num_txn == 0) begin
            `uvm_error(get_name(), "No SRAM transactions observed – driver path not connected?")
        end

    endfunction : check_phase


endclass : sram_scoreboard
