

class sram_monitor extends uvm_monitor;

    `uvm_component_utils(sram_monitor)


    uvm_analysis_port #(sram_seq_item) m_ap;

    sram_config  m_config;

    logic WEN_ACTIVE;



//==============================================================================================
// Constructor / build
//==============================================================================================

    //=========================
    // Constructor
    //=========================
    function new(string name, uvm_component parent = null);

        super.new(name, parent);
        //-----------------
        m_ap = new("m_ap", this);

    endfunction : new


    //=========================
    // Build
    //=========================
    function void build_phase(uvm_phase phase);

        super.build_phase(phase);
        //-----------------
        if (!uvm_config_db#(sram_config)::get(this, "", "sram_config", m_config)) begin
            `uvm_fatal(get_name(), "Cannot find <sram_config> for SRAM monitor!")
        end
        //-----------------
        if (m_config.m_vif == null) begin
            `uvm_fatal(get_name(), "<sram_config.m_vif> is null in SRAM monitor!")
        end
        //-----------------
        if (!m_config.signal_active_state.exists("WRITEn")) begin
            `uvm_fatal(get_name(), "sram_config.signal_active_state[\"WRITEn\"] missing!")
        end
        //-----------------
        WEN_ACTIVE = m_config.signal_active_state["WRITEn"];

    endfunction : build_phase



//==============================================================================================
// Run
//==============================================================================================

    //=========================
    // Run
    //=========================
    task run_phase(uvm_phase phase);

        sram_seq_item tr;

        int unsigned  running_id;

        logic [10:0]  last_addr;
        bit           have_last;

        super.run_phase(phase);
        //-----------------
        running_id = 0;
        have_last  = 1'b0;
        //-----------------
        forever begin

            @(m_config.m_vif.cb_mon);

            //-----------------
            // Optional READY gating
            //-----------------
            if (m_config.has_ready && m_config.gate_reads_with_ready) begin
                if (m_config.m_vif.cb_mon.READY !== 1'b1) begin
                    continue;
                end
            end

            //-----------------
            // Trigger only when ADDR changes (sampled on cb_mon)
            //-----------------
            if (have_last && (m_config.m_vif.cb_mon.ADDR === last_addr)) begin
                continue;
            end

            //-----------------
            // Update last addr
            //-----------------
            last_addr = m_config.m_vif.cb_mon.ADDR;
            have_last = 1'b1;

            //-----------------
            // Create observation transaction
            //-----------------
            tr = sram_seq_item::type_id::create("tr");
            tr.tr_id = running_id;
            running_id++;

            tr.addr  = m_config.m_vif.cb_mon.ADDR;
            tr.wdata = m_config.m_vif.cb_mon.WDATA;
            tr.rdata = m_config.m_vif.cb_mon.RDATA;

            //-----------------
            // Decode write intent from literal WRITEn level vs active state
            //-----------------
            tr.is_write = (m_config.m_vif.cb_mon.WRITEn === WEN_ACTIVE);

            //-----------------
            // Publish observation
            //-----------------
            m_ap.write(tr);

        end

    endtask : run_phase


endclass : sram_monitor
