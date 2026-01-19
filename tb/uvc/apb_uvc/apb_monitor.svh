class apb_monitor extends uvm_monitor;


    apb_config m_apb_config;

    uvm_analysis_port #(apb_seq_item) m_analysis_port;


    //==========================
    // Factory registration (parameterized)
    //==========================
    `uvm_component_param_utils(apb_monitor)


    //==========================
    // Constructor
    //==========================
    function new(string name, uvm_component parent = null);

        super.new(name, parent);
        //-----------------
        m_analysis_port = new("m_analysis_port", this);

    endfunction : new


    //==========================
    // Build phase
    //==========================
    function void build_phase(uvm_phase phase);

        super.build_phase(phase);
        //-----------------
        if (!uvm_config_db#(apb_config)::get(this, "", "m_apb_config", m_apb_config)) begin
            `uvm_fatal(get_name(), "Cannot find <m_apb_config> for APB monitor!")
        end

    endfunction : build_phase


    //==========================
    // Run phase
    //==========================
    task run_phase(uvm_phase phase);

        apb_seq_item  tr;

        // Wait for reset deassertion
        @(negedge m_apb_config.m_vif.HRESETn);
        @(posedge m_apb_config.m_vif.HCLK);
        wait (m_apb_config.m_vif.HRESETn == 1'b1);

        forever begin

            @(posedge m_apb_config.m_vif.HCLK);

            if (m_apb_config.m_vif.PSEL    == 1'b1 &&
                m_apb_config.m_vif.PENABLE == 1'b1 &&
                m_apb_config.m_vif.PREADY  == 1'b1) begin

                //-----------------
                // Normal analysis transaction (scoreboard/coverage)
                //-----------------
                tr = apb_seq_item::type_id::create("tr", this);

                tr.write = m_apb_config.m_vif.PWRITE;
                tr.addr  = m_apb_config.m_vif.PADDR;
                tr.wdata = m_apb_config.m_vif.PWDATA;
                tr.rdata = m_apb_config.m_vif.PRDATA;
                tr.error = m_apb_config.m_vif.PSLVERR;

                m_analysis_port.write(tr);

            end
        end

    endtask : run_phase


endclass : apb_monitor
