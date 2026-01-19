/*==============================================================================

  • Pull `reset_config` from DB under key "config" and stores it under key "reset_config".
  • If active, create sequencer + driver; 
  • if has_monitor, create monitor.
  • Connect sequencer to driver.

==============================================================================*/

class reset_agent  extends uvm_agent;


    reset_config  m_config; 
    // DUT virtual interface

    uvm_sequencer #(reset_seq_item) reset_sequencer;
    // acts as a mailbox

    reset_driver  m_driver; 
    // drives pins based on transactions

    reset_monitor m_monitor;
    // observes pins and creates transactions


    //==========================
    // Factroy Registration (parameterized)
    //==========================
    `uvm_component_param_utils(reset_agent)


    //==========================
    // Constructor
    //==========================
    function new(string name = "", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new
    

    //==========================
    // Build phase
    //==========================

    /* How/what we build:
       – Create sequencer/driver if active; monitor if enabled. */
    function void build_phase(uvm_phase phase);

        super.build_phase(phase);
        
        //----------------
        /*the agent:
         - first retrieves the config object from the uvm_config_db
         - then stores the same object back into the uvm_config_db under a new key.
           So the config object has two keys pointing to it:
            - "config" (used by the agent itself)
            - "reset_config" (used by the driver/monitor)*/

        // Pull agent "config"
        if (!uvm_config_db #(reset_config)::get(this,"*","config",m_config)) begin
            `uvm_fatal(get_name(),"Cannot find <config> agent configuration!")
        end

        // Re-publish it as "reset_config".
        uvm_config_db #(reset_config)::set(this,"*","reset_config",m_config);

        //----------------
        // Create uVC sequencer and driver
        if (m_config.is_active == UVM_ACTIVE) begin
            reset_sequencer = uvm_sequencer #(reset_seq_item)::type_id::create("reset_sequencer", this);
            m_driver    = reset_driver::type_id::create("reset_driver", this);
        end

        //----------------
        // Create uVC monitor
        if (m_config.has_monitor) begin
            m_monitor = reset_monitor::type_id::create("reset_monitor", this);
        end

    endfunction : build_phase

    //==========================
    // Connect phase
    //==========================

    /* If active: connect then sequencer to the driver.*/
    function void connect_phase(uvm_phase phase);

        super.connect_phase(phase);
        //----------------
        if (m_config.is_active == UVM_ACTIVE) begin
            m_driver.seq_item_port.connect(reset_sequencer.seq_item_export);
        end

    endfunction : connect_phase

    //==========================
    // End of elaboration
    //==========================

    function void end_of_elaboration_phase(uvm_phase phase);

        super.end_of_elaboration_phase(phase);
        //----------------
        $display("   RESET agent is alive.... [%0t]",
                      $time);
    endfunction : end_of_elaboration_phase
  
endclass: reset_agent
