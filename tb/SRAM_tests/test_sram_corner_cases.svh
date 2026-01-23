//=================================================================================================
//
//     test_sram_corner_cases
//
//     - Each TRIAL performs exactly:
//         1) One deterministic write (addr,wdata)
//         2) One deterministic read  (same addr)
//
//     - The child test owns a case table; trial_idx selects the entry.
//     - A helper task prepares both sequences (write+read) from only (addr,wdata).
//
//=================================================================================================


class test_sram_corner_cases extends test_sram_base;

    `uvm_component_utils(test_sram_corner_cases)


    typedef struct {
        logic [10:0] addr;
        logic [31:0] wdata;
        string       name;

        bit          force_writen_x;   // when 1: force WRITEn to X during write phase
    } wr_rd_case_t;


    protected wr_rd_case_t m_cases[$];

    protected logic [10:0] m_curr_addr;
    protected logic [31:0] m_curr_wdata;
    protected string       m_curr_name;

    protected bit          m_curr_force_writen_x;

    protected seq_sram_write m_one_wr_seq;
    protected seq_sram_read  m_one_rd_seq;


    //-----------------
    // HDL force path for WRITEn (set from tb_top via config_db if desired)
    // Example expected path: "tb_top.sram_if.WRITEn"
    //-----------------
    protected string m_writen_hdl_path = "tb_top.sram_if.WRITEn";


//=================================================================================================
// Constructor / tag
//=================================================================================================
    
    //=========================
    // Constructor
    //=========================

    function new(string name = "test_sram_corner_cases", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new

    //=========================
    // base_test_tag
    //=========================

    virtual function string base_test_tag();
        return "test_sram_corner_cases";
    endfunction : base_test_tag

    //=========================
    // pre_env_build
    //=========================

    virtual function void pre_env_build();
        super.pre_env_build();
        //-----------------
        m_top_config.tb_mode = top_config::TB_MODE_SRAM;
    endfunction : pre_env_build

    //=========================
    // build_phase  
    //=========================
    virtual function void build_phase(uvm_phase phase);

        super.build_phase(phase);
        //-----------------
        // Optional: override HDL path for WRITEn from tb_top
        //-----------------
        void'(uvm_config_db#(string)::get(this, "", "sram_writen_hdl_path", m_writen_hdl_path));

    endfunction : build_phase

//=================================================================================================
// Case table
//=================================================================================================

    protected function void build_case_table();

        m_cases.delete();

        //-----------------
        // Known-value corner cases
        //-----------------
        m_cases.push_back('{addr:11'h010, wdata:32'h0000_0000, name:"all_zeros",                  force_writen_x:1'b0});
        m_cases.push_back('{addr:11'h010, wdata:32'hFFFF_FFFF, name:"all_ones",                   force_writen_x:1'b0});

        m_cases.push_back('{addr:11'h010, wdata:32'h0000_0001, name:"lsb_only",                   force_writen_x:1'b0});
        m_cases.push_back('{addr:11'h010, wdata:32'h8000_0000, name:"msb_only",                   force_writen_x:1'b0});

        m_cases.push_back('{addr:11'h010, wdata:32'hAAAA_AAAA, name:"alt_A",                      force_writen_x:1'b0});
        m_cases.push_back('{addr:11'h010, wdata:32'h5555_5555, name:"alt_5",                      force_writen_x:1'b0});

        m_cases.push_back('{addr:11'h010, wdata:32'h00FF_00FF, name:"byte_lane_00FF",             force_writen_x:1'b0});
        m_cases.push_back('{addr:11'h010, wdata:32'hFF00_FF00, name:"byte_lane_FF00",             force_writen_x:1'b0});

        m_cases.push_back('{addr:11'h010, wdata:32'hDEAD_BEEF, name:"marker_deadbeef",            force_writen_x:1'b0});


        //-----------------
        // WDATA with X/Z (simulation-only behavior)
        //-----------------
        m_cases.push_back('{addr:11'h010, wdata:32'h11XX_11XX, name:"wdata_mixed_11xx",            force_writen_x:1'b0});
        m_cases.push_back('{addr:11'h010, wdata:32'hXXXX_0000, name:"wdata_leading_X_upper16",     force_writen_x:1'b0});
        m_cases.push_back('{addr:11'h010, wdata:32'h0000_XXXX, name:"wdata_trailing_X_lower16",    force_writen_x:1'b0});
        m_cases.push_back('{addr:11'h010, wdata:32'hXXXX_XXXX, name:"wdata_all_X",                 force_writen_x:1'b0});

        m_cases.push_back('{addr:11'h010, wdata:32'hZZZZ_0000, name:"wdata_leading_Z_upper16",     force_writen_x:1'b0});
        m_cases.push_back('{addr:11'h010, wdata:32'hZZZZ_ZZZZ, name:"wdata_all_Z",                 force_writen_x:1'b0});


        //-----------------
        // ADDR unknown (X/Z/mixed) — can cause undefined macro behavior
        //-----------------
        m_cases.push_back('{addr:{11{1'bx}}, wdata:32'h1234_5678, name:"addr_all_X",               force_writen_x:1'b0});
        m_cases.push_back('{addr:{11{1'bz}}, wdata:32'h1234_5678, name:"addr_all_Z",               force_writen_x:1'b0});
        m_cases.push_back('{addr:11'b10x1_0x01_1x0, wdata:32'h1234_5678, name:"addr_mixed_X",       force_writen_x:1'b0});


        //-----------------
        // WRITEn forced to X (keep LAST)
        //-----------------
        m_cases.push_back('{addr:11'h010, wdata:32'hCAFEBABE, name:"writen_forced_X",              force_writen_x:1'b1});

    endfunction : build_case_table



//=================================================================================================
// Flow config
//=================================================================================================

    virtual function void configure_flow();

        default_configure_flow();
        //-----------------
        build_case_table();

        num_trials          = (m_cases.size() == 0) ? 1 : m_cases.size();
        sb_reset_each_trial = 1;
        settling_delay      = 10ns;

        // Not used (we override set_seq_write), but keep sane.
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
  cov.enable_pin_protocol_cov(1); 
endfunction



//=================================================================================================
// Helper task: prepare 1-write + 1-read sequences from (addr,wdata)
//=================================================================================================

    protected task automatic prepare_one_wr_one_rd(
        input logic [10:0] a_addr,
        input logic [31:0] a_wdata
    );

        //-----------------
        // Cache current stimulus (useful for prints/debug)
        //-----------------
        m_curr_addr  = a_addr;
        m_curr_wdata = a_wdata;


        //-----------------
        // Build WRITE sequence (single deterministic write)
        //-----------------
        m_one_wr_seq = seq_sram_write::type_id::create("m_one_wr_seq", this);

        m_one_wr_seq.num_writes         = 1;
        m_one_wr_seq.gap_cycles         = 0;

        m_one_wr_seq.skip_odd           = 1'b0;
        m_one_wr_seq.skip_even          = 1'b0;

        m_one_wr_seq.fixed_write_values = 1'b1;

        m_one_wr_seq.fixed_inputs       = new[1];
        m_one_wr_seq.fixed_inputs[0].addr  = a_addr;
        m_one_wr_seq.fixed_inputs[0].wdata = a_wdata;

        // Optional: keep ranges consistent (not required in fixed mode)
        m_one_wr_seq.addr_min           = a_addr;
        m_one_wr_seq.addr_max           = a_addr;
        m_one_wr_seq.wdata_min          = a_wdata;
        m_one_wr_seq.wdata_max          = a_wdata;

        m_one_wr_seq.rd_latency_cycles_min = 0;
        m_one_wr_seq.rd_latency_cycles_max = 0;


        //-----------------
        // Build READ sequence (single deterministic read of same address)
        //-----------------
        m_one_rd_seq = seq_sram_read::type_id::create("m_one_rd_seq", this);

        m_one_rd_seq.num_reads          = 1;
        m_one_rd_seq.gap_cycles         = 0;

        m_one_rd_seq.fixed_read_values  = 1'b1;

        // read sweep will hit addr_min (1 item), so set both to the target
        m_one_rd_seq.addr_min           = a_addr;
        m_one_rd_seq.addr_max           = a_addr;

        // Fixed latency (adjust if your calibrated value differs)
        m_one_rd_seq.rd_latency_cycles_min = 1;
        m_one_rd_seq.rd_latency_cycles_max = 1;

    endtask : prepare_one_wr_one_rd



//=================================================================================================
// Pre-trial: choose case and prepare sequences
//=================================================================================================

    virtual task pre_main_seq_actions(int unsigned trial_idx);

        super.pre_main_seq_actions(trial_idx);
        //-----------------
        if (m_cases.size() == 0) begin
            m_curr_name            = "default_case";
            m_curr_force_writen_x  = 1'b0;
            prepare_one_wr_one_rd(11'h000, 32'h0000_0000);
            return;
        end

        //-----------------
        m_curr_name            = m_cases[trial_idx].name;
        m_curr_force_writen_x  = m_cases[trial_idx].force_writen_x;

        prepare_one_wr_one_rd(m_cases[trial_idx].addr, m_cases[trial_idx].wdata);

        $display("|  [%s] TRIAL %0d: case=%s  addr=0x%0h  wdata=0x%08h  force_writen_x=%0d",
                 base_test_tag(), trial_idx, m_curr_name, m_curr_addr, m_curr_wdata, m_curr_force_writen_x);

    endtask : pre_main_seq_actions



//=================================================================================================
// Override write/read steps to run the prepared single-op sequences
//=================================================================================================

    //=========================
    // set_seq_write
    //=========================
    virtual task set_seq_write(int unsigned trial_idx);

        bit ok;

        if (m_one_wr_seq == null) begin
            `uvm_fatal(get_name(), "m_one_wr_seq is null (prepare_one_wr_one_rd was not called?)")
        end


        //-----------------
        // Direct force of WRITEn (no parallel disturbance)
        //-----------------
        if (m_curr_force_writen_x) begin

            ok = uvm_pkg::uvm_hdl_check_path(m_writen_hdl_path);
            if (!ok) begin
                `uvm_fatal(get_name(),
                           $sformatf("Invalid WRITEn HDL path for force: %s (set sram_writen_hdl_path)", m_writen_hdl_path))
            end

            ok = uvm_pkg::uvm_hdl_force(m_writen_hdl_path, 1'bx);
            if (!ok) begin
                `uvm_fatal(get_name(),
                           $sformatf("uvm_hdl_force failed for path: %s", m_writen_hdl_path))
            end
        end


        //-----------------
        // Run the write sequence (single op)
        //-----------------
        m_one_wr_seq.start(m_tb_env.m_sram_agent.m_sequencer);


        //-----------------
        // Release force after write step
        //-----------------
        if (m_curr_force_writen_x) begin
            void'(uvm_pkg::uvm_hdl_release(m_writen_hdl_path));
        end

    endtask : set_seq_write


    //=========================
    // set_seq_read
    //=========================
    virtual task set_seq_read(int unsigned trial_idx);

        if (m_one_rd_seq == null) begin
            `uvm_fatal(get_name(), "m_one_rd_seq is null (prepare_one_wr_one_rd was not called?)")
        end
        //-----------------
        m_one_rd_seq.start(m_tb_env.m_sram_agent.m_sequencer);

    endtask : set_seq_read



endclass : test_sram_corner_cases



/*
Results:
    - The wrapper does not sanitize WDATA. 
      Partially unknown patterns 11xx11... propagate into the SRAM and are returned as unknowns 11xx11...
*/
