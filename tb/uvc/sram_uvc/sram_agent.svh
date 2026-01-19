

class sram_agent extends uvm_agent;

    `uvm_component_utils(sram_agent)


//==============================================================================================
// Members
//==============================================================================================

    sram_config     m_config;

    sram_sequencer  m_sequencer;
    sram_driver     m_driver;
    sram_monitor    m_monitor;



//==============================================================================================
// Constructor
//==============================================================================================

    function new(string name, uvm_component parent = null);

        super.new(name, parent);

    endfunction : new



//==============================================================================================
// Build
//==============================================================================================

    function void build_phase(uvm_phase phase);

        super.build_phase(phase);
        //-----------------
        if (!uvm_config_db#(sram_config)::get(this, "", "sram_config", m_config)) begin
            `uvm_fatal(get_name(), "Cannot find <sram_config> for SRAM agent!")
        end
        //-----------------
        if (m_config.m_vif == null) begin
            `uvm_fatal(get_name(), "<sram_config.m_vif> is null in SRAM agent!")
        end
        //-----------------
        // Create components
        //-----------------
        m_sequencer = sram_sequencer::type_id::create("m_sequencer", this);
        m_driver    = sram_driver   ::type_id::create("m_driver",    this);
        m_monitor   = sram_monitor  ::type_id::create("m_monitor",   this);
        //-----------------
        // Push config down to children
        //-----------------
        uvm_config_db#(sram_config)::set(this, "m_driver",  "sram_config", m_config);
        uvm_config_db#(sram_config)::set(this, "m_monitor", "sram_config", m_config);
        uvm_config_db#(sram_config)::set(this, "m_sequencer", "sram_config", m_config);

    endfunction : build_phase



//==============================================================================================
// Connect
//==============================================================================================

    function void connect_phase(uvm_phase phase);

        super.connect_phase(phase);
        //-----------------
        // Connect sequencer to driver
        m_driver.seq_item_port.connect(m_sequencer.seq_item_export);

    endfunction : connect_phase


endclass : sram_agent
