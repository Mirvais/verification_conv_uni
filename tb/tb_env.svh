class tb_env extends uvm_env;

    //==========================
    // Factroy Registration
    //==========================
    `uvm_component_utils(tb_env)

    top_config          m_top_config;

    reset_agent         m_reset_agent;

    apb_agent           m_apb_agent; 

    mm_agent            m_main_agent;

    scoreboard          m_scoreboard;

    // waits-per-trial coverage component
    coverage_component  m_cov;

    //==========================
    // SRAM verification components
    //==========================
    sram_agent          m_sram_agent;
    sram_scoreboard     m_sram_scoreboard;
    coverage_component_sram  m_cov_sram;

    //==========================
    // Constructor
    //==========================
    // pulling top_config
    function new(string name = "tb_env", uvm_component parent = null);

        super.new(name, parent);
        //----------------
        if (!uvm_config_db#(top_config)::get(
                null,
                "tb_top",
                "top_config",
                m_top_config
            )) begin
            `uvm_fatal(get_name(), "Cannot find <top_config> TB configuration!")
        end

    endfunction : new

    //==========================
    // Build
    //==========================
    
    /*uses top_config we created in constructor and creates a class of its child:
      m_top_config.m_reset_config*/
    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        //===================
        // Publish top_config for all components
        //===================
        uvm_config_db#(top_config)::set(
            this,
            "*",
            "top_config",
            m_top_config
        );

        //===================
        // Pass reset_config to reset agent
        //===================
        uvm_config_db#(reset_config)::set(
            this,
            "m_reset_agent*",
            "config",
            m_top_config.m_reset_config
        );
        //------------------
        m_reset_agent = reset_agent::type_id::create("m_reset_agent", this);


        //===================
        // APB system mode
        //===================
        if (m_top_config.tb_mode == top_config::TB_MODE_APB) begin

                //===================
                // Pass apb_config to APB agent
                //===================
                uvm_config_db#(apb_config)::set(
                    this,
                    "m_apb_agent*",
                    "config",
                    m_top_config.m_apb_config
                );
                //------------------
                m_apb_agent = apb_agent::type_id::create("m_apb_agent", this);

                //===================
                // Create mm agent
                //===================
                uvm_config_db#(mm_config)::set(
                    this,
                    "m_main_agent*",
                    "config",
                    m_top_config.m_main_config
                );
                m_main_agent = mm_agent::type_id::create("m_main_agent", this);

                //===================
                // Scoreboard config
                //===================
                m_scoreboard = scoreboard   ::type_id::create("m_scoreboard", this);
                //-----------------
                // publish scoreboard handle
                uvm_config_db#(scoreboard)::set(
                    null,      
                    "*",       
                    "scoreboard_handle",
                    m_scoreboard
                );

                //===================
                // Create waits-per-trial coverage component
                //===================
                m_cov = coverage_component::type_id::create("m_cov", this);

        end // if APB mode


        //===================
        // SRAM unit mode
        //===================
        if (m_top_config.tb_mode == top_config::TB_MODE_SRAM) begin

                //===================
                // Pass sram_config to SRAM agent
                //===================
                uvm_config_db#(sram_config)::set(
                    this,
                    "m_sram_agent*",
                    "sram_config",
                    m_top_config.m_sram_config
                );
                //------------------
                m_sram_agent = sram_agent::type_id::create("m_sram_agent", this);

                //===================
                // SRAM scoreboard config
                //===================
                uvm_config_db#(sram_config)::set(
                    this,
                    "m_sram_scoreboard",
                    "sram_config",
                    m_top_config.m_sram_config
                );
                //------------------
                m_sram_scoreboard = sram_scoreboard::type_id::create("m_sram_scoreboard", this);
                //-----------------
                uvm_config_db#(sram_scoreboard)::set(
                    null,
                    "*",
                    "sram_scoreboard_handle",
                    m_sram_scoreboard
                );

m_cov_sram = coverage_component_sram::type_id::create("m_cov_sram", this);

uvm_config_db#(sram_config)::set(this, "m_cov_sram*", "sram_config", m_top_config.m_sram_config);

uvm_config_db#(coverage_component_sram)::set(null, "*", "coverage_handle_sram", m_cov_sram);


        end // if SRAM mode

    endfunction : build_phase



    //==========================
    // Connect
    //==========================
    function void connect_phase(uvm_phase phase);

        super.connect_phase(phase);

        //===================
        // APB system mode connects
        //===================
        if (m_top_config.tb_mode == top_config::TB_MODE_APB) begin

                //===================
                // Reset → scoreboard
                //===================
                m_reset_agent.m_monitor.m_analysis_port.connect(m_scoreboard.m_reset_ap);

                //===================
                // APB → scoreboard
                //===================
                m_apb_agent.m_monitor.m_analysis_port.connect(m_scoreboard.m_apb_ap);

                //===================
                // APB driver → scoreboard
                //===================
                m_apb_agent.m_driver.m_analysis_port.connect(m_scoreboard.m_drv_ap);

                //===================
                // 2-window sequencer → scoreboard
                //===================
                m_apb_agent.m_apb_agent_sequencer.seq_ids_ap.connect(m_scoreboard.m_seq_ids_ap);

                //===================
                // mm_c WDATA → scoreboard
                //===================
                m_main_agent.m_monitor.mm_mon_obs_sram_ap.connect(m_scoreboard.m_mm_obs_sram_data_ap);

        end // if APB mode
        
        if (m_top_config.tb_mode == top_config::TB_MODE_SRAM) begin

            //-----------------
            // SRAM driver → SRAM scoreboard (requests/responses)
            //-----------------
            m_sram_agent.m_driver.driver_analysis_port.connect(m_sram_scoreboard.m_drv_ap);

            // SRAM driver → coverage component (driver-intent coverage: latency/addr/pattern)
            m_sram_agent.m_driver.driver_analysis_port.connect(m_cov_sram.m_drv_imp);

            //-----------------
            // SRAM monitor → SRAM scoreboard (observations)  (disabled for now)
            //-----------------
            // m_sram_agent.m_monitor.m_ap.connect(m_sram_scoreboard.m_obs_ap);

        end // if SRAM mode


        endfunction : connect_phase


endclass : tb_env



