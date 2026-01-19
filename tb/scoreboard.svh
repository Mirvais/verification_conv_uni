`uvm_analysis_imp_decl(_apb_reset)
`uvm_analysis_imp_decl(_filter_tr_from_driver)
`uvm_analysis_imp_decl(_mm_obs_sram_data)
`uvm_analysis_imp_decl(_calc_exp_ofm)
`uvm_analysis_imp_decl(_apb_bus)

class scoreboard extends uvm_component;

    `uvm_component_utils(scoreboard)

//=================================================================================================
// Analysis inputs
//=================================================================================================

    // From reset monitor / agent
    uvm_analysis_imp_apb_reset  #(reset_seq_item,  scoreboard) m_reset_ap;

    // From APB driver (intended transactions, with IDs)
    uvm_analysis_imp_filter_tr_from_driver    #(apb_seq_item,    scoreboard) m_drv_ap;

    // From mm_monitor (SRAM WDATA + ADDR)
    uvm_analysis_imp_mm_obs_sram_data #(mm_seq_item,     scoreboard) m_mm_obs_sram_data_ap;

    // From 2-window sequencer: window_id + 3 IFM tr_ids (seq_ids objects)
    uvm_analysis_imp_calc_exp_ofm    #(seq_ids,         scoreboard) m_seq_ids_ap;

    // From APB bus monitor (observed APB transactions)
    uvm_analysis_imp_apb_bus    #(apb_seq_item,    scoreboard) m_apb_ap;


//=================================================================================================
// variables
//=================================================================================================

    reference_model m_reference_model;
    top_config      m_top_cfg;
    bit             sb_has_tr_print;

    // Transactions as seen from the driver, keyed by tr_id
    apb_seq_item ifm_tr_by_id[int unsigned];

    // Ordered list of IFM IDs (legacy conv_seq path)
    int unsigned m_ifm_id_q[$];

    //-----------------
    // Kernel capture (from driver path)
    //-----------------
    logic [31:0] m_wa_word;
    logic [31:0] m_wb_word;
    logic [31:0] m_wc_word;

    bit          m_have_wa;
    bit          m_have_wb;
    bit          m_have_wc;

    bit          m_kernel_ready;




    localparam int          GEO_R             = 26;
    localparam int          GEO_NUM_OUT       = 338;      // 26*26/2
    localparam logic [11:0] GEO_OUT_ADDR      = 12'h014;  // same as OUT_ADDR in seq
    localparam logic [11:0] GEO_IIN_ADDR      = 12'h00C;  // IFM input DATA address
    localparam logic [10:0] SRAM_BASE_ADDR    = 11'd0;


    //=======================
    // Compare state + per-address entries
    //=======================

    typedef enum int unsigned {
        NO_PAIR_SB  = 0,
        MATCH_SB    = 1,
        MISMATCH_SB = 2
    } compare_state_e;

    typedef struct packed {
        logic   [31:0] data;
        //-----------------
        compare_state_e       exp_comp_status_sram;      // expected vs mm_monitor SRAM write
        compare_state_e       exp_comp_status_apb_read;  // expected vs APB read-back
    } exp_tr_meta_t;

    typedef struct packed {
        logic   [31:0] data;
        //-----------------
        compare_state_e       obs_compare_status;    // observed vs expected
    } obs_tr_meta_t;


    // Expected words from reference model
    // key: OFM SRAM addr = SRAM_BASE_ADDR + window_id
    exp_tr_meta_t exp_ofm_data_at_addr   [logic [10:0]];

    // Observed words from mm_monitor (DUT writes)
    obs_tr_meta_t obs_sram_at_addr [logic [10:0]];

    // Observed words from APB readback (driver path, keyed via has_sram_key + sram_addr_key)
    obs_tr_meta_t obs_apb_read_at_addr [logic [10:0]];


    // 2-window comparison statistics
    int unsigned total_sram_ofm_writes;
    int unsigned match_count;
    int unsigned mismatch_count;

    int unsigned total_dut_ofm_reads;
    int unsigned apb_read_match_count;
    int unsigned apb_read_mismatch_count;

    int unsigned apb_txn_count;
    int unsigned apb_bus_txn_count;


//=================================================================================================
// Constructor / build
//=================================================================================================

    //=======================
    // Constructor
    //=======================
    function new(string name = "scoreboard", uvm_component parent = null);

        super.new(name, parent);

        //-----------------
        m_reset_ap       = new("m_reset_ap",       this);
        m_drv_ap         = new("m_drv_ap",         this);
        m_mm_obs_sram_data_ap  = new("m_mm_obs_sram_data_ap",  this);
        m_seq_ids_ap     = new("m_seq_ids_ap",     this);
        m_apb_ap         = new("m_apb_ap",         this);

    endfunction : new



    //=======================
    // Build
    //=======================
    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        //-----------------
        // Get top_config
        if (!uvm_config_db#(top_config)::get(this, "", "top_config", m_top_cfg)) begin
            `uvm_fatal(get_name(), "Cannot find <top_config> for scoreboard!")
        end

        //-----------------
        // get flag from top config
        sb_has_tr_print = m_top_cfg.sb_has_tr_print;

        //-----------------
        // Create reference model instance
        if (m_reference_model == null) begin
            m_reference_model = conv_two_window_model::type_id::create(
                                    "m_reference_model", this);
        end
        //-----------------
        m_reference_model.set_ref_model_random_flag(m_top_cfg.random_kernel);

    endfunction : build_phase


//=================================================================================================
/* Analysis imp: APB
   Purpose:  */
//=================================================================================================
    function void write_apb_bus(apb_seq_item tr);

        // Count observed APB transactions (bus monitor path)
        apb_bus_txn_count++;

    endfunction : write_apb_bus

//=================================================================================================
/* Analysis imp: RESET
   Purpose: reset reporting + reset coverage */
//=================================================================================================

    function void write_apb_reset(reset_seq_item item);

        if (sb_has_tr_print) begin
            $display("   [%s] RESET_MONITOR:\n%s", get_name(), item.sprint());
        end

    endfunction : write_apb_reset


//=================================================================================================
// Helpers: create entries + maintain counters when states change
//=================================================================================================


    //=======================
    /*do not delete entries during compare, just mark states.*/
    //=======================

    function automatic void ensure_expected_entry(logic [10:0] addr);
        // reset expected entry to defaults if not present
        if (!exp_ofm_data_at_addr.exists(addr)) begin
            exp_ofm_data_at_addr[addr].data       = '0;
            exp_ofm_data_at_addr[addr].exp_comp_status_sram = NO_PAIR_SB;
            exp_ofm_data_at_addr[addr].exp_comp_status_apb_read  = NO_PAIR_SB;
        end
    endfunction : ensure_expected_entry

    //=======================
    /*do not delete entries during compare, just mark states.*/
    //=======================

    function automatic void ensure_sram_obs_entry(logic [10:0] addr);
        // reset observed entry to defaults if not present
        if (!obs_sram_at_addr.exists(addr)) begin
            obs_sram_at_addr[addr].data      = '0;
            obs_sram_at_addr[addr].obs_compare_status = NO_PAIR_SB;
        end
    endfunction : ensure_sram_obs_entry

    //=======================
    /*do not delete entries during compare, just mark states.*/
    //=======================

    function automatic void ensure_apb_obs_entry(logic [10:0] addr);
        // reset observed entry to defaults if not present
        if (!obs_apb_read_at_addr.exists(addr)) begin
            obs_apb_read_at_addr[addr].data      = '0;
            obs_apb_read_at_addr[addr].obs_compare_status = NO_PAIR_SB;
        end
    endfunction : ensure_apb_obs_entry

    //=======================
    // Update expected SRAM compare state and maintain counters
    //=======================
    function automatic void set_exp_ofm_data_compare_sram(logic [10:0] addr, compare_state_e new_state);

        compare_state_e old_state;
        //-----------------
        ensure_expected_entry(addr);
        //-----------------
        old_state = exp_ofm_data_at_addr[addr].exp_comp_status_sram;

            if (old_state == new_state)
                return;
            //-----------------
            // Remove old contribution
            case (old_state)
                MATCH_SB:    if (match_count > 0) match_count--;
                MISMATCH_SB: if (mismatch_count > 0) mismatch_count--;
            endcase
            //-----------------
            // Apply new contribution
            case (new_state)
                MATCH_SB:    match_count++;
                MISMATCH_SB: mismatch_count++;
            endcase

        //-----------------
        exp_ofm_data_at_addr[addr].exp_comp_status_sram = new_state;

    endfunction : set_exp_ofm_data_compare_sram

    //=======================
    // Update expected APB readback compare state
    //=======================
    function automatic void set_exp_ofm_data_cmp_st_apb(logic [10:0] addr,
                                                        compare_state_e new_state);

        compare_state_e old_state;
        //-----------------
        ensure_expected_entry(addr);
        //-----------------
        old_state = exp_ofm_data_at_addr[addr].exp_comp_status_apb_read;

            if (old_state == new_state)
                return;
            //-----------------
            // Remove old contribution
            case (old_state)
                MATCH_SB:    if (apb_read_match_count > 0) apb_read_match_count--;
                MISMATCH_SB: if (apb_read_mismatch_count > 0) apb_read_mismatch_count--;
            endcase
            //-----------------
            // Apply new contribution
            case (new_state)
                MATCH_SB:    apb_read_match_count++;
                MISMATCH_SB: apb_read_mismatch_count++;
            endcase

        //-----------------
        exp_ofm_data_at_addr[addr].exp_comp_status_apb_read = new_state;

    endfunction : set_exp_ofm_data_cmp_st_apb

    //=======================
    // Update observed SRAM compare state
    //=======================
    function automatic void set_obs_ofm_compare_sram(logic [10:0] addr, compare_state_e new_state);

        ensure_sram_obs_entry(addr);
        //-----------------
        obs_sram_at_addr[addr].obs_compare_status = new_state;

    endfunction : set_obs_ofm_compare_sram

    //=======================
    // Update observed APB readback compare state
    //=======================
    function automatic void set_obs_ofm_compare_apb(logic [10:0] addr, compare_state_e new_state);

        ensure_apb_obs_entry(addr);
        //-----------------
        obs_apb_read_at_addr[addr].obs_compare_status = new_state;

    endfunction : set_obs_ofm_compare_apb


//=================================================================================================
// Helpers  (ADD THESE)
//=================================================================================================

    //-----------------
    // Capture kernel words from WA/WB/WC writes
    //-----------------
    function automatic void capture_kernel_write(apb_seq_item tr);

        bit old_ready;

        if (tr.write != 1'b1)
            return;

        if (!(tr.addr inside { WA_ADDR, WB_ADDR, WC_ADDR }))
            return;

        old_ready = m_kernel_ready;

        case (tr.addr)
            WA_ADDR: begin
                m_wa_word = tr.wdata;
                m_have_wa = 1'b1;
            end

            WB_ADDR: begin
                m_wb_word = tr.wdata;
                m_have_wb = 1'b1;
            end

            WC_ADDR: begin
                m_wc_word = tr.wdata;
                m_have_wc = 1'b1;
            end
        endcase

        //-----------------
        // Mark kernel ready once all three regs are seen
        //-----------------
        if (m_have_wa && m_have_wb && m_have_wc) begin
            m_kernel_ready = 1'b1;
        end

        //-----------------
        // If we're in RANDOM-KERNEL mode, inject into ref model exactly once
        //-----------------
        if (m_top_cfg.random_kernel) begin
            if (!old_ready && m_kernel_ready) begin
                m_reference_model.set_kernel_words(m_wa_word, m_wb_word, m_wc_word);

                if (sb_has_tr_print) begin
                    $display("   [SCOREBOARD] kernel injected into ref model (WA/WB/WC) time=%0t", $time);
                end
            end
        end

    endfunction : capture_kernel_write


//=================================================================================================
// 2-window helper: compare by SRAM address key
//=================================================================================================

    function void try_sram_compare(logic [10:0] addr);

        logic   [31:0]  got_val;
        logic   [31:0]  exp_val;
        compare_state_e new_state;
        //-----------------
        // Need both sides present
        if (!exp_ofm_data_at_addr.exists(addr) || !obs_sram_at_addr.exists(addr))
            return;
        //-----------------
        exp_val = exp_ofm_data_at_addr[addr].data;
        got_val = obs_sram_at_addr[addr].data;
        //-----------------
        if (got_val === exp_val) begin
            new_state = MATCH_SB;

        end else begin
            new_state = MISMATCH_SB;
            //-----------------
            if (sb_has_tr_print) begin
                $display("   [SCOREBOARD]  : MISMATCH     addr=0x%03h got=0x%08h exp=0x%08h time=%0t",
                         addr, got_val, exp_val, $time);
            end
        end
        //-----------------
        set_exp_ofm_data_compare_sram(addr, new_state);
        set_obs_ofm_compare_sram(addr, new_state);

    endfunction : try_sram_compare


//=================================================================================================
// 2-window helper: compare APB readback by SRAM address key
//=================================================================================================

    function void try_apb_read_compare(logic [10:0] addr);

        logic   [31:0]  got_val;
        logic   [31:0]  exp_val;
        compare_state_e new_state;
        //-----------------
        // Need both sides present
        if (!exp_ofm_data_at_addr.exists(addr) || !obs_apb_read_at_addr.exists(addr))
            return;
        //-----------------
        exp_val = exp_ofm_data_at_addr[addr].data;
        got_val = obs_apb_read_at_addr[addr].data;
        //-----------------
        if (got_val === exp_val) begin
            new_state = MATCH_SB;

        end else begin
            new_state = MISMATCH_SB;
            //-----------------
            if (sb_has_tr_print) begin
                $display("   [SCOREBOARD]  : APB_READ MISMATCH addr=0x%03h got=0x%08h exp=0x%08h time=%0t",
                         addr, got_val, exp_val, $time);
            end
        end
        //-----------------
        set_exp_ofm_data_cmp_st_apb(addr, new_state);
        set_obs_ofm_compare_apb(addr, new_state);

    endfunction : try_apb_read_compare


//=================================================================================================
/* Analysis imp: mm_monitor
        - Receives the transactions from the mm_monitor
        - adds them to the associated array
        - immediately compares */
//=================================================================================================

    function void write_mm_obs_sram_data(mm_seq_item tr);

        logic [10:0] addr;
        addr = tr.addr[10:0];
        //-----------------
        total_sram_ofm_writes++;
        //-----------------
        ensure_sram_obs_entry(addr);
        obs_sram_at_addr[addr].data = tr.wdata;
        //-----------------
        // Try compare immediately (safe even if expected isn't there yet)
        try_sram_compare(addr);

    endfunction : write_mm_obs_sram_data


//=================================================================================================
/* Analysis imp: driver
        - Receives the transactions from the driver and counts them
        - stores the actual IFM transactions in an associative array keyed by tr_id
        - filtering criteria:
                - only write transactions
                - only IFM transactions */
//=================================================================================================

    function void write_filter_tr_from_driver(apb_seq_item tr);

        apb_txn_count++;

        //-----------------
        // IFM writes: store by tr_id (used later by seq_ids)
        //-----------------
        if (tr.write == 1'b1 && tr.addr == GEO_IIN_ADDR) begin
            ifm_tr_by_id[tr.tr_id] = tr;
        end

        //-----------------
        // Kernel writes: capture WA/WB/WC programming words
        //-----------------
        capture_kernel_write(tr);

        //-----------------
        // OFM APB reads: observe + compare (keyed via sram_addr_key)
        //-----------------
        if (tr.write == 1'b0 && tr.addr == GEO_OUT_ADDR && tr.has_sram_key == 1'b1) begin

            logic [10:0] addr_key;
            addr_key = tr.sram_addr_key[10:0];
            //-----------------
            total_dut_ofm_reads++;
            //-----------------
            ensure_apb_obs_entry(addr_key);
            obs_apb_read_at_addr[addr_key].data = tr.rdata;
            //-----------------
            // Try compare immediately (safe even if expected isn't there yet)
            try_apb_read_compare(addr_key);

        end

    endfunction : write_filter_tr_from_driver


//=================================================================================================
// 2-window: seq_ids → expected OFM associative array
//=================================================================================================

    function void write_calc_exp_ofm(seq_ids sid);

        apb_seq_item     trs[$];
        int unsigned     ids[3];
        logic [31:0]     exp_ofm_data;
        logic [10:0]     exp_ofm_addr;
        //-----------------
        // Fetch the 3 IFM transactions from ifm_tr_by_id
        ids[0] = sid.tr_id_word0;
        ids[1] = sid.tr_id_word1;
        ids[2] = sid.tr_id_word2;
        //-----------------
        foreach (ids[i]) begin
            if (!ifm_tr_by_id.exists(ids[i])) begin
                `uvm_warning(get_name(),
                             $sformatf("seq_ids %s: tr_id %0d not found (order/race issue?)", sid.convert2string(), ids[i]))
                return;
            end
            //-----------------
            trs.push_back(ifm_tr_by_id[ids[i]]);
        end
        //-----------------
        // If RANDOM kernel mode, kernel must be ready before computing expected OFM
        //-----------------
        if (m_top_cfg.random_kernel && !m_kernel_ready) begin
            `uvm_error(get_name(), "random_kernel=1 but kernel is not ready (WA/WB/WC not captured yet)")
            return;
        end
        //-----------------
        /* Use reference model to:
                -calculate expected word
                -expected SRAM address
                -store in associative array */
        exp_ofm_data = m_reference_model.exp_two_words_concatenated(trs);
        //-----------------
        exp_ofm_addr = SRAM_BASE_ADDR + sid.window_id;
        //-----------------
        ensure_expected_entry(exp_ofm_addr);
        exp_ofm_data_at_addr[exp_ofm_addr].data = exp_ofm_data;
        //-----------------
        // Try compare immediately (safe even if SRAM write isn't there yet)
        try_sram_compare(exp_ofm_addr);
        //-----------------
        // Try compare immediately (safe even if APB read isn't there yet)
        try_apb_read_compare(exp_ofm_addr);
        //-----------------
        if (sb_has_tr_print) begin
            $display("   [SCOREBOARD] %s -- trs.size()=%0d \n                reference model expects 0x%08h at address [0x%0h]",
                     sid.convert2string(), trs.size(), exp_ofm_data, exp_ofm_addr );
        end

    endfunction : write_calc_exp_ofm


//=================================================================================================
// Getters and setters for convolution tests
//=================================================================================================

    function void conv_reset();

        //-----------------
        // Reset kernel capture state
        //-----------------
        m_wa_word      = '0;
        m_wb_word      = '0;
        m_wc_word      = '0;

        m_have_wa      = 1'b0;
        m_have_wb      = 1'b0;
        m_have_wc      = 1'b0;

        m_kernel_ready = 1'b0;

        //-----------------
        // Re-assert kernel source selection in model
        //-----------------
        m_reference_model.set_ref_model_random_flag(m_top_cfg.random_kernel);

        //-----------------
        // IFM bookkeeping
        //-----------------
        ifm_tr_by_id.delete();

        //-----------------
        // Expected/observed maps (wipe per full convolution)
        //-----------------
        exp_ofm_data_at_addr.delete();
        obs_sram_at_addr.delete();
        obs_apb_read_at_addr.delete();

        //-----------------
        // Statistics
        //-----------------
        apb_txn_count              = 0;
        apb_bus_txn_count          = 0;
        total_sram_ofm_writes      = 0;
        total_dut_ofm_reads        = 0;
        match_count                = 0;
        mismatch_count             = 0;
        apb_read_match_count       = 0;
        apb_read_mismatch_count    = 0;

    endfunction : conv_reset

    //=======================
    // Getters (must reflect real counters)
    //=======================
    function int get_mismatch_count();
        return mismatch_count;
    endfunction : get_mismatch_count
    //-----------------
    function int unsigned get_read_count();
        return total_dut_ofm_reads;
    endfunction : get_read_count
    //-----------------
    function bit get_extra_data_flag();
        logic [10:0] addr;
        //-----------------
        foreach (obs_sram_at_addr[addr]) begin
            if (obs_sram_at_addr[addr].obs_compare_status == NO_PAIR_SB)
                return 1'b1;
        end
        //-----------------
        foreach (exp_ofm_data_at_addr[addr]) begin
            if (exp_ofm_data_at_addr[addr].exp_comp_status_sram == NO_PAIR_SB)
                return 1'b1;
        end
        //-----------------
        return 1'b0;
    endfunction : get_extra_data_flag
    //-----------------
    // Extra/unpaired counts (for per-trial reporting)
    //-----------------
    function int unsigned get_obs_not_exp_count();
        logic [10:0] addr;
        int unsigned cnt;
        //-----------------
        cnt = 0;
        //-----------------
        foreach (obs_sram_at_addr[addr]) begin
            if (obs_sram_at_addr[addr].obs_compare_status == NO_PAIR_SB)
                cnt++;
        end
        //-----------------
        return cnt;
    endfunction : get_obs_not_exp_count


    //-----------------
    function int unsigned get_exp_not_obs_count();
        logic [10:0] addr;
        int unsigned cnt;
        //-----------------
        cnt = 0;
        //-----------------
        foreach (exp_ofm_data_at_addr[addr]) begin
            if (exp_ofm_data_at_addr[addr].exp_comp_status_sram == NO_PAIR_SB)
                cnt++;
        end
        //-----------------
        return cnt;
    endfunction : get_exp_not_obs_count


    //-----------------
    function int unsigned get_apb_obs_not_exp_count();
        logic [10:0] addr;
        int unsigned cnt;
        //-----------------
        cnt = 0;
        //-----------------
        foreach (obs_apb_read_at_addr[addr]) begin
            if (obs_apb_read_at_addr[addr].obs_compare_status == NO_PAIR_SB)
                cnt++;
        end
        //-----------------
        return cnt;
    endfunction : get_apb_obs_not_exp_count


    //-----------------
    function int unsigned get_apb_exp_not_obs_count();
        logic [10:0] addr;
        int unsigned cnt;
        //-----------------
        cnt = 0;
        //-----------------
        foreach (exp_ofm_data_at_addr[addr]) begin
            if (exp_ofm_data_at_addr[addr].exp_comp_status_apb_read == NO_PAIR_SB)
                cnt++;
        end
        //-----------------
        return cnt;
    endfunction : get_apb_exp_not_obs_count


    //-----------------
    // Optional totals (sometimes useful in logs)
    //-----------------
    function int unsigned get_exp_total_count();
        return exp_ofm_data_at_addr.num();
    endfunction : get_exp_total_count


    //-----------------
    function int unsigned get_obs_total_count();
        return obs_sram_at_addr.num();
    endfunction : get_obs_total_count


    //-----------------
    function int unsigned get_apb_obs_total_count();
        return obs_apb_read_at_addr.num();
    endfunction : get_apb_obs_total_count


    //-----------------
    // Trial-detail print helpers
    //-----------------

    task automatic print_trial_compare_details(
        string caller_tag = "",
        int    cols       = 2
    );

        logic [10:0] addr;
        int          col;
        logic [31:0] got_val;
        logic [31:0] exp_val;
        int unsigned obs_no_pair;
        int unsigned exp_no_pair;

        int unsigned apb_obs_no_pair;
        int unsigned apb_exp_no_pair;

        //-----------------
        // Cache counts once
        //-----------------
        obs_no_pair = get_obs_not_exp_count();
        exp_no_pair = get_exp_not_obs_count();

        apb_obs_no_pair = get_apb_obs_not_exp_count();
        apb_exp_no_pair = get_apb_exp_not_obs_count();


        //-----------------
        // Mismatches list (addr → GOT/EXP)
        //-----------------
        if (mismatch_count > 0) begin
            $display("   [%s] Mismatches (addr → GOT/EXP):", caller_tag);

            col = 0;

            foreach (exp_ofm_data_at_addr[addr]) begin
                if (exp_ofm_data_at_addr[addr].exp_comp_status_sram == MISMATCH_SB) begin

                    exp_val = exp_ofm_data_at_addr[addr].data;
                    got_val = (obs_sram_at_addr.exists(addr)) ? obs_sram_at_addr[addr].data : 32'hx;

                    if (col == 0)
                        $write("     ");

                    $write("[0x%03h]=(0x%08h)/(0x%08h)  ", addr, got_val, exp_val);

                    col++;

                    if (col == cols) begin
                        $display("");
                        col = 0;
                    end
                end
            end

            if (col != 0)
                $display("");
        end


        //-----------------
        // Observed but not expected list (addr → GOT)
        //-----------------
        if (obs_no_pair > 0) begin
            $display("   [%s] Observed but not expected (addr → GOT):", caller_tag);

            col = 0;

            foreach (obs_sram_at_addr[addr]) begin
                if (obs_sram_at_addr[addr].obs_compare_status == NO_PAIR_SB) begin

                    if (col == 0)
                        $write("     ");

                    $write("[0x%03h]=0x%08h  ", addr, obs_sram_at_addr[addr].data);

                    col++;

                    if (col == cols) begin
                        $display("");
                        col = 0;
                    end
                end
            end

            if (col != 0)
                $display("");
        end


        //-----------------
        // Expected but not observed list (addr → EXP)
        //-----------------
        if (exp_no_pair > 0) begin
            $display("   [%s] Expected but not observed (addr → EXP):", caller_tag);

            col = 0;

            foreach (exp_ofm_data_at_addr[addr]) begin
                if (exp_ofm_data_at_addr[addr].exp_comp_status_sram == NO_PAIR_SB) begin

                    if (col == 0)
                        $write("     ");

                    $write("[0x%03h]=0x%08h  ", addr, exp_ofm_data_at_addr[addr].data);

                    col++;

                    if (col == cols) begin
                        $display("");
                        col = 0;
                    end
                end
            end

            if (col != 0)
                $display("");
        end


        //-----------------
        // APB readback mismatches list (addr → GOT/EXP)
        //-----------------
        if (apb_read_mismatch_count > 0) begin
            $display("   [%s] APB readback mismatches (addr → GOT/EXP):", caller_tag);

            col = 0;

            foreach (exp_ofm_data_at_addr[addr]) begin
                if (exp_ofm_data_at_addr[addr].exp_comp_status_apb_read == MISMATCH_SB) begin

                    exp_val = exp_ofm_data_at_addr[addr].data;
                    got_val = (obs_apb_read_at_addr.exists(addr)) ? obs_apb_read_at_addr[addr].data : 32'hx;

                    if (col == 0)
                        $write("     ");

                    $write("[0x%03h]=(0x%08h)/(0x%08h)  ", addr, got_val, exp_val);

                    col++;

                    if (col == cols) begin
                        $display("");
                        col = 0;
                    end
                end
            end

            if (col != 0)
                $display("");
        end


        //-----------------
        // APB observed but not expected list (addr → GOT)
        //-----------------
        if (apb_obs_no_pair > 0) begin
            $display("   [%s] APB observed but not expected (addr → GOT):", caller_tag);

            col = 0;

            foreach (obs_apb_read_at_addr[addr]) begin
                if (obs_apb_read_at_addr[addr].obs_compare_status == NO_PAIR_SB) begin

                    if (col == 0)
                        $write("     ");

                    $write("[0x%03h]=0x%08h  ", addr, obs_apb_read_at_addr[addr].data);

                    col++;

                    if (col == cols) begin
                        $display("");
                        col = 0;
                    end
                end
            end

            if (col != 0)
                $display("");
        end


        //-----------------
        // APB expected but not observed list (addr → EXP)
        //-----------------
        if (apb_exp_no_pair > 0) begin
            $display("   [%s] APB expected but not observed (addr → EXP):", caller_tag);

            col = 0;

            foreach (exp_ofm_data_at_addr[addr]) begin
                if (exp_ofm_data_at_addr[addr].exp_comp_status_apb_read == NO_PAIR_SB) begin

                    if (col == 0)
                        $write("     ");

                    $write("[0x%03h]=0x%08h  ", addr, exp_ofm_data_at_addr[addr].data);

                    col++;

                    if (col == cols) begin
                        $display("");
                        col = 0;
                    end
                end
            end

            if (col != 0)
                $display("");
        end

    endtask : print_trial_compare_details


//=================================================================================================
// Check phase summary
//=================================================================================================
    function void check_phase(uvm_phase phase);

        int unsigned observed_not_expected;
        int unsigned expected_not_observed;
        int unsigned total_expected_entries;
        int unsigned total_observed_entries;

        int unsigned apb_observed_not_expected;
        int unsigned apb_expected_not_observed;
        int unsigned apb_total_observed_entries;

        logic [10:0] addr;
        int          col;

        super.check_phase(phase);

        //-----------------
        // Derive "no-pair" counts from flags (no valid arrays needed)
        //-----------------
        observed_not_expected  = 0;
        expected_not_observed  = 0;

        apb_observed_not_expected  = 0;
        apb_expected_not_observed  = 0;

        total_expected_entries     = exp_ofm_data_at_addr.num();
        total_observed_entries     = obs_sram_at_addr.num();
        apb_total_observed_entries = obs_apb_read_at_addr.num();

        foreach (obs_sram_at_addr[addr]) begin
            if (obs_sram_at_addr[addr].obs_compare_status == NO_PAIR_SB)
                observed_not_expected++;
        end

        foreach (exp_ofm_data_at_addr[addr]) begin
            if (exp_ofm_data_at_addr[addr].exp_comp_status_sram == NO_PAIR_SB)
                expected_not_observed++;
        end

        foreach (obs_apb_read_at_addr[addr]) begin
            if (obs_apb_read_at_addr[addr].obs_compare_status == NO_PAIR_SB)
                apb_observed_not_expected++;
        end

        foreach (exp_ofm_data_at_addr[addr]) begin
            if (exp_ofm_data_at_addr[addr].exp_comp_status_apb_read == NO_PAIR_SB)
                apb_expected_not_observed++;
        end

        //-----------------
        $display("*****************************************************");
        $display("APB SCOREBOARD SUMMARY");
        $display("  APB  txns seen : %0d", apb_txn_count);
        $display("  APB  txns seen (bus monitor): %0d", apb_bus_txn_count);
        $display("-----------------------------------------------------");
        $display("  2-window OFM stats (DUT vs expected):");
        $display("-----------------------------------------------------");
        $display("    DUT OFM writes (SRAM)          : %0d", total_sram_ofm_writes);
        $display("    APB OFM reads  (readback)      : %0d", total_dut_ofm_reads);
        $display("    Expected OFM entries (total)   : %0d", total_expected_entries);
        $display("-----------------------------------------------------");
        $display("    Observed SRAM entries          : %0d", total_observed_entries);
        $display("    Matches                        : %0d", match_count);
        $display("    Mismatches                     : %0d", mismatch_count);
        $display("    Observed but not expected      : %0d", observed_not_expected);
        $display("    Expected but not observed      : %0d", expected_not_observed);
        $display("-----------------------------------------------------");
        $display("  APB readback entries:");
        $display("    Observed OFM entries (APB)     : %0d", apb_total_observed_entries);
        $display("    Matches                        : %0d", apb_read_match_count);
        $display("    Mismatches                     : %0d", apb_read_mismatch_count);
        $display("    Observed but not expected      : %0d", apb_observed_not_expected);
        $display("    Expected but not observed      : %0d", apb_expected_not_observed);

        //-----------------
        // Observed but not expected list (addr, value)  [SRAM path]
        //-----------------
        if (observed_not_expected > 0) begin
            $display("  Observed but not expected (addr → GOT):");
            col = 0;
            foreach (obs_sram_at_addr[addr]) begin
                if (obs_sram_at_addr[addr].obs_compare_status == NO_PAIR_SB) begin
                    if (col == 0)
                        $write("    ");
                    $write("[0x%03h]=0x%08h  ", addr, obs_sram_at_addr[addr].data);
                    col++;
                    if (col == 4) begin
                        $display("");
                        col = 0;
                    end
                end
            end
            if (col != 0)
                $display("");
        end

        //-----------------
        // Expected but not observed list (addr, value)  [SRAM path]
        //-----------------
        if (expected_not_observed > 0) begin
            $display("  Expected but not observed (addr → EXP):");
            col = 0;
            foreach (exp_ofm_data_at_addr[addr]) begin
                if (exp_ofm_data_at_addr[addr].exp_comp_status_sram == NO_PAIR_SB) begin
                    if (col == 0)
                        $write("    ");
                    $write("[0x%03h]=0x%08h  ", addr, exp_ofm_data_at_addr[addr].data);
                    col++;
                    if (col == 4) begin
                        $display("");
                        col = 0;
                    end
                end
            end
            if (col != 0)
                $display("");
        end

        //-----------------
        // APB observed but not expected list (addr, value)
        //-----------------
        if (apb_observed_not_expected > 0) begin
            $display("  APB observed but not expected (addr → GOT):");
            col = 0;
            foreach (obs_apb_read_at_addr[addr]) begin
                if (obs_apb_read_at_addr[addr].obs_compare_status == NO_PAIR_SB) begin
                    if (col == 0)
                        $write("    ");
                    $write("[0x%03h]=0x%08h  ", addr, obs_apb_read_at_addr[addr].data);
                    col++;
                    if (col == 4) begin
                        $display("");
                        col = 0;
                    end
                end
            end
            if (col != 0)
                $display("");
        end

        //-----------------
        // APB expected but not observed list (addr, value)
        //-----------------
        if (apb_expected_not_observed > 0) begin
            $display("  APB expected but not observed (addr → EXP):");
            col = 0;
            foreach (exp_ofm_data_at_addr[addr]) begin
                if (exp_ofm_data_at_addr[addr].exp_comp_status_apb_read == NO_PAIR_SB) begin
                    if (col == 0)
                        $write("    ");
                    $write("[0x%03h]=0x%08h  ", addr, exp_ofm_data_at_addr[addr].data);
                    col++;
                    if (col == 4) begin
                        $display("");
                        col = 0;
                    end
                end
            end
            if (col != 0)
                $display("");
        end

        //-----------------
        $display("*****************************************************");

        if (apb_txn_count == 0) begin
            `uvm_error(
                get_name(),
                "No APB transactions observed – possible handshake / PSEL / PENABLE issue"
            )
        end

    endfunction : check_phase


endclass : scoreboard
