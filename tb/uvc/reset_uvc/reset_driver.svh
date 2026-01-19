/*==============================================================================
drives reset_n according to reset sequence items
==============================================================================*/

class reset_driver extends uvm_driver #(reset_seq_item);


    // RESET uVC configuration object.
    reset_config  m_config;

    //==========================
    // Factroy Registration (parameterized)
    //==========================
    `uvm_component_param_utils(reset_driver)


    //==========================
    // Constructor
    //==========================
    function new(string name, uvm_component parent = null);
    /* Retrieves configuration (key "reset_config"); fatal if missing. */

        super.new(name, parent);
        //----------------
        if (!uvm_config_db #(reset_config)::get(this,"","reset_config", m_config)) begin
            `uvm_fatal(get_name(),"Cannot find the VC configuration!")
        end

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
    virtual task run_phase(uvm_phase phase);

        reset_seq_item seq_item;
        string stream_name;
        //----------------
        // Start with reset asserted
        m_config.m_vif.reset_n <= 0;        
        //----------------
        forever begin
            //----------------
            // Wait for new sequence item and Log its configurations
            seq_item_port.get(seq_item);
            $display("   [reset driver]: RESET transaction delay=%0d length=%0d", seq_item.reset_delay, seq_item.reset_length);
            //----------------
            // Choose stream and begin record
            stream_name = "reset";
            void'(begin_tr(seq_item, stream_name));
            //----------------
            // delay then assert reset
            repeat (seq_item.reset_delay) @(posedge m_config.m_vif.clk);
            m_config.m_vif.reset_n <= 0;
            //----------------
            // length then deassert reset
            repeat (seq_item.reset_length) @(posedge m_config.m_vif.clk);
            m_config.m_vif.reset_n <= 1;

            //----------------
            // Close the recording and done
            end_tr(seq_item);
            seq_item_port.put(seq_item);

        end

    endtask : run_phase

endclass : reset_driver
