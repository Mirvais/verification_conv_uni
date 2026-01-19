/*==============================================================================
  APB agent

  • Pulls `m_apb_config` from DB under key "config" and republishes it as
    "m_apb_config" for driver/monitor.
  • If active: creates sequencer + driver.
  • If has_monitor: creates monitor.
  • Connects sequencer to driver.
==============================================================================*/

class apb_agent extends uvm_agent;


    //-----------------
    // Configuration + components
    //-----------------
    apb_config        m_apb_config;
    apb_sequencer     m_apb_agent_sequencer;
    apb_driver        m_driver;
    apb_monitor       m_monitor;


    //==========================
    // Factory registration
    //==========================
    `uvm_component_utils(apb_agent)


    //===============
    // Constructor
    //===============
    function new(string name, uvm_component parent = null);
        super.new(name, parent);
    endfunction : new


    //==========================
    // Build phase
    //==========================
    function void build_phase(uvm_phase phase);

        super.build_phase(phase);
        //-----------------
        // Pull agent "config"
        if (!uvm_config_db#(apb_config)::get(this, "*", "config", m_apb_config)) begin
            `uvm_fatal(get_name(), "Cannot find <config> for APB agent!")
        end
        //-----------------
        // Re-publish config for children as "m_apb_config"
        uvm_config_db#(apb_config)::set(this, "*", "m_apb_config", m_apb_config);
        //-----------------
        // Create sequencer + driver if active
        if (m_apb_config.is_active == UVM_ACTIVE) begin
            m_apb_agent_sequencer = apb_sequencer::type_id::create(
                              "apb_sequencer", this);
            m_driver    = apb_driver::type_id::create(
                              "apb_driver", this);
        end
        //-----------------
        // Create monitor if enabled
        if (m_apb_config.has_monitor) begin
            m_monitor = apb_monitor::type_id::create(
                            "apb_monitor", this);
        end

    endfunction : build_phase


    //==========================
    // Connect phase
    //==========================
    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        //-----------------
        if (m_apb_config.is_active == UVM_ACTIVE) begin
            m_driver.seq_item_port.connect(m_apb_agent_sequencer.seq_item_export);
        end
    endfunction : connect_phase


    //==========================
    // End of elaboration
    //==========================
    function void end_of_elaboration_phase(uvm_phase phase);
        super.end_of_elaboration_phase(phase);
        //-----------------
        $display("   APB agent is alive.... [%0t]",
                      $time);
    endfunction : end_of_elaboration_phase


endclass : apb_agent
