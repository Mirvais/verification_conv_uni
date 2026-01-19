/*==============================================================================
 observes reset behavior
 Creates transactions out of the observations
 sends them away
==============================================================================*/

class reset_monitor  extends uvm_monitor;

    // need access to DUT interface and anlysis port
    reset_config m_config;
    uvm_analysis_port #(reset_seq_item)  m_analysis_port;

    //==========================
    // Factroy Registration (parameterized)
    //==========================
    `uvm_component_param_utils(reset_monitor)


    //==========================
    // Constructor
    //==========================

    /* Fetches config (key "reset_config") 
       constructs the analysis port.
       Fatal if config is missing (vif and settings live there). */
    function new(string name, uvm_component parent = null);

        super.new(name, parent);
        //----------------
        if (!uvm_config_db #(reset_config)::get(this,"","reset_config", m_config)) begin
            `uvm_fatal(get_name(),"Cannot find the VC configuration!")
        end
        //----------------
        m_analysis_port = new("m_reset_analysis_port", this);

    endfunction

    //==========================
    // Build phase
    //==========================
    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

    endfunction : build_phase

    //==========================
    // Run phase
    //==========================

    /* Constantly observes the reset pin of the interface:
        - records current value or reset
        - counts for how many cycles it remains the same
        - makes a transaction out of them and sends away

        - edge detector for reset signal as boundary between transactions
        - to avoid race:
            - driver  drives  at posedge 
            - monitor samples at negedge*/
    task run_phase(uvm_phase phase);

        reset_seq_item  seq_item;
        int unsigned    clocks;
        logic           reset_n;

        //----------------
        forever begin
        /* each iteration of this loop takes a varied number of clock cycles. 
          a full transcation is created in each loop and as many clk cycles as needed are spent*/

            //===============
            // detect value, change, count cycles
            //===============

            // sample at the start of loop
            reset_n = m_config.m_vif.reset_n;

            // wait 1 neg edge
            @(negedge m_config.m_vif.clk);

            // loop clk cycles (neg edge) until reset changes
            while (reset_n == m_config.m_vif.reset_n) begin
                @(negedge m_config.m_vif.clk);
                clocks++;
            end

            //===============
            // Create a new reset sequence item
            //===============
            seq_item              = reset_seq_item::type_id::create("seq_item");
            seq_item.reset_value  = m_config.m_vif.reset_n;
            seq_item.clocks       = clocks;

            //===============
            // send off and reset cycles
            //===============
            m_analysis_port.write(seq_item);
            clocks = 1;
            
        end
    endtask : run_phase
endclass : reset_monitor
