class sram_driver extends uvm_driver #(sram_seq_item);

    `uvm_component_utils(sram_driver)


//==============================================================================================
// Members
//==============================================================================================

    // driver gets v-if from here
    sram_config m_sram_cfg;

    // analysis port to scoreboard (driver → scoreboard path)
    uvm_analysis_port #(sram_seq_item) driver_analysis_port;

    // Decoded literal pin levels for WRITEn
    logic WEN_ACTIVE;
    logic WEN_OFF;

    // Default local variable (read/idle)
    logic wen;



//==============================================================================================
// Constructor / build
//==============================================================================================

    //=========================
    // Constructor
    //=========================
    function new(string name, uvm_component parent = null);

        super.new(name, parent);
        //-----------------
        driver_analysis_port = new("driver_analysis_port", this);

    endfunction : new


    //=========================
    // Build
    //=========================
    function void build_phase(uvm_phase phase);

        super.build_phase(phase);
        //-----------------
        if (!uvm_config_db#(sram_config)::get(this, "", "sram_config", m_sram_cfg)) begin
            `uvm_fatal(get_name(), "Cannot find <sram_config> for SRAM driver!")
        end
        //-----------------
        if (m_sram_cfg.m_vif == null) begin
            `uvm_fatal(get_name(), "<sram_config.m_vif> is null in SRAM driver!")
        end
        //-----------------
        decode_wen_levels();

    endfunction : build_phase



//==============================================================================================
// Decode
//==============================================================================================

    //=========================
    // Helper: decode WRITEn levels from config associative array
    //=========================
    protected function void decode_wen_levels();

        //-----------------
        if (!m_sram_cfg.signal_active_state.exists("WRITEn")) begin
            `uvm_fatal(get_name(), "sram_config.signal_active_state[\"WRITEn\"] missing!")
        end
        //-----------------
        WEN_ACTIVE = m_sram_cfg.signal_active_state["WRITEn"];
        WEN_OFF    = ~WEN_ACTIVE;
        //-----------------
        // Default local variable to read/idle
        //-----------------
        wen = WEN_OFF;

    endfunction : decode_wen_levels



//==============================================================================================
// Record
//==============================================================================================

    //=========================
    // Helper: choose recording stream name
    //=========================
    function automatic string get_stream_name(sram_seq_item tr);

        if (tr.is_write) begin
            return "sram_write";
        end

        return "sram_read";

    endfunction : get_stream_name



//==============================================================================================
// Pin driving tasks
//==============================================================================================

    //=========================
    // Drive idle
    //=========================
    task automatic drive_idle();

        m_sram_cfg.m_vif.WRITEn <= WEN_OFF;
        m_sram_cfg.m_vif.ADDR   <= '0; 
        m_sram_cfg.m_vif.WDATA  <= 'x;

    endtask : drive_idle


    //=========================
    // Drive write transaction
    //=========================
    task automatic drive_write(sram_seq_item tr);

        int unsigned pulse_cycles;
        //-----------------
        pulse_cycles = (m_sram_cfg.write_pulse_cycles == 0) ? 1 : m_sram_cfg.write_pulse_cycles;

        //-----------------
        // Setup phase
        //-----------------
        @(posedge m_sram_cfg.m_vif.CLK);
        //-----------------
        m_sram_cfg.m_vif.ADDR   <= tr.addr;
        m_sram_cfg.m_vif.WDATA  <= tr.wdata;
        m_sram_cfg.m_vif.WRITEn <= WEN_ACTIVE;

        //-----------------
        // Hold write for N cycles
        //-----------------
        repeat (pulse_cycles) @(posedge m_sram_cfg.m_vif.CLK);

        //-----------------
        // Return to idle
        //-----------------
        drive_idle();

        //-----------------
        // Writes don't have meaningful readback
        //-----------------
        tr.rdata = '0;

    endtask : drive_write


    //=========================
    // Drive read transaction
    //=========================
    task automatic drive_read(ref sram_seq_item tr);

        int unsigned wait_cycles;

        //-----------------
        // Setup before the sampling edge
        //   - stable going into posedge
        //-----------------
        @(negedge m_sram_cfg.m_vif.CLK);
        //-----------------
        m_sram_cfg.m_vif.ADDR   <= tr.addr;
        m_sram_cfg.m_vif.WDATA  <= '0;
        m_sram_cfg.m_vif.WRITEn <= WEN_OFF;

        //-----------------
        // Sampling edge then idle
        // IMPORTANT: deassert address between reads (CS is tied on, so leaving ADDR stable "pre-loads" next transaction)
        //-----------------
        @(posedge m_sram_cfg.m_vif.CLK);
        drive_idle();

        //-----------------
        // Wait for modeled read latency (from seq_item)
        //-----------------
        wait_cycles = tr.rd_latency_cycles;
        repeat (wait_cycles) @(posedge m_sram_cfg.m_vif.CLK);

        // If wait_cycles==0 Add a delta to avoid race (sampling before drive).
        #0;

        //-----------------
        // Optional READY gating (if enabled)
        //-----------------
        if (m_sram_cfg.has_ready && m_sram_cfg.gate_reads_with_ready) begin
            while (m_sram_cfg.m_vif.READY !== 1'b1) begin
                @(posedge m_sram_cfg.m_vif.CLK);
            end
        end

        //-----------------
        // Sample RDATA
        tr.rdata = m_sram_cfg.m_vif.RDATA;

    endtask : drive_read



//==============================================================================================
// Run
//==============================================================================================

    task run_phase(uvm_phase phase);

        sram_seq_item tr;
        sram_seq_item rsp;

        string stream_name;
        int    tr_h;

        super.run_phase(phase);
        //-----------------
        drive_idle();
        //-----------------
        @(posedge m_sram_cfg.m_vif.CLK);

        forever begin

            seq_item_port.get_next_item(tr);
            //-----------------
            // Choose stream and begin record
            //-----------------
            stream_name = get_stream_name(tr);
            tr_h        = begin_tr(tr, stream_name);

            //-----------------
            // Transfer transaction on bus
            //-----------------
            if (tr.is_write) begin
                drive_write(tr);
            end else begin
                drive_read(tr);
            end

            //-----------------
            // Respond to sequencer
            //-----------------
            rsp = sram_seq_item::type_id::create("rsp", this);
            rsp.copy(tr);
            rsp.set_id_info(tr);

            //-----------------
            // Finish item and record
            //-----------------
            end_tr(tr);
            seq_item_port.item_done();

            //-----------------
            // Send response
            //-----------------
            seq_item_port.put_response(rsp);
            driver_analysis_port.write(rsp);

        end

    endtask : run_phase


endclass : sram_driver
