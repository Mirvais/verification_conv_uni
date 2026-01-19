class mm_agent extends uvm_agent;

    `uvm_component_utils(mm_agent)



    //==========================
    // Components
    //==========================
    mm_config m_config;
    mm_monitor m_monitor;


    //==========================
    // Constructor
    //==========================
    function new(string name = "mm_agent",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction : new



    //==========================
    // Build
    //==========================
    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        if (!uvm_config_db#(mm_config)::get(
                this,
                "",
                "config",
                m_config
            )) begin
            `uvm_fatal(get_name(), "Cannot find mm_config for mm_agent!")
        end

        if (m_config.has_monitor) begin
            m_monitor = mm_monitor::type_id::create("m_monitor", this);

            // Pass the vif down to the monitor
            uvm_config_db#(virtual mm_if)::set(
                this,
                "m_monitor",
                "vif",
                m_config.m_vif
            );
        end

    endfunction : build_phase



    //==========================
    // Connect
    //==========================
    function void connect_phase(uvm_phase phase);

        super.connect_phase(phase);
        // Nothing yet; monitor only has analysis_port

    endfunction : connect_phase


    //==========================
    // End of elaboration
    //==========================
    function void end_of_elaboration_phase(uvm_phase phase);

        super.end_of_elaboration_phase(phase);
        //-----------------
        /*`uvm_info(get_name(),
                  $sformatf("APB agent is alive...."),
                  UVM_LOW)*/
        $display("   Main Mode agent is alive.... [%0t]",
                      $time);

    endfunction : end_of_elaboration_phase


endclass : mm_agent
