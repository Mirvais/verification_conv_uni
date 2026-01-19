class mm_monitor extends uvm_monitor;

    `uvm_component_utils(mm_monitor)



    //==========================
    // Handles
    //==========================
    virtual mm_if vif;

    // addr + wdata transaction to scoreboard
    uvm_analysis_port #(mm_seq_item) mm_mon_obs_sram_ap;

    mm_config      m_cfg;      

    logic [10:0] prev_addr;
    bit          prev_addr_valid;

    localparam logic [1:0] ST_RESET   = 2'd0;
    localparam logic [1:0] ST_CALC    = 2'd1;
    localparam logic [1:0] ST_DISPLAY = 2'd2;


    /*The prev_addr_valid is just a “have we seen anything yet?” flag so that the first write after reset always passes the check, even though prev_addr doesn’t contain anything meaningful yet.*/


    //==========================
    // Constructor
    //==========================
    function new(string name = "mm_monitor", uvm_component parent = null);

        super.new(name, parent);
        //---------------
        mm_mon_obs_sram_ap = new("mm_mon_obs_sram_ap", this);
        //---------------
        prev_addr_valid  = 1'b0; //initialize

    endfunction : new



    //==========================
    // Build
    //==========================
    function void build_phase(uvm_phase phase);

        super.build_phase(phase);
        //---------------
        if (!uvm_config_db#(virtual mm_if)::get(
                this,
                "",
                "vif",
                vif
            )) begin
            `uvm_fatal(get_name(), "No mm_if vif found in config DB")
        end
        //---------------
        void'(uvm_config_db#(mm_config)::get(
                this,
                "",
                "mm_config",
                m_cfg
        ));

    endfunction : build_phase

    //==========================
    // Helper: choose recording stream name
    //==========================
    function automatic string get_stream_name(mm_seq_item tr);

        // Single stream for observed SRAM writes
        return "mm_obs";

    endfunction : get_stream_name

    //==========================
    // Run
    //==========================
    task run_phase(uvm_phase phase);

        mm_seq_item tr;
        string stream_name;
        //---------------
        forever begin

            @(posedge vif.CLK);
            //---------------
            // Clear history on reset
            if (vif.RESETn == 1'b0) begin
                prev_addr_valid = 1'b0;
            end
            //---------------
            if (vif.RESETn        == 1'b1 && // out of reset
                vif.debug_port_fsm_state == ST_CALC && // while in CALC state
                vif.WRITEn        == 1'b0) 
                begin
                //---------------
                // Fire only when ADDR changes from previous cycle
                if (!prev_addr_valid || vif.ADDR != prev_addr) begin

                    prev_addr        = vif.ADDR;
                    prev_addr_valid  = 1'b1;

                    tr = mm_seq_item::type_id::create("mm_seq_item", this);
                    tr.addr  = vif.ADDR;   // [10:0]
                    tr.wdata = vif.WDATA;

                    //-----------------
                    // Choose stream and begin record
                    stream_name = get_stream_name(tr);
                    void'(begin_tr(tr, stream_name));
                    //-----------------
                    //TODO:
                    // this never triggers because flag doesnt reach here?
                        if (m_cfg != null && m_cfg.mm_monitor_has_tr_print) begin
                            $display("   [MMM_MON]      : SRAM WRITE   mon_key_addr=0x%03h wdata=0x%08h  time=%0t", tr.addr, tr.wdata, $time);
                        end
                        //-----------------
                        mm_mon_obs_sram_ap.write(tr);
                    //-----------------
                    @(posedge vif.CLK);
                    end_tr(tr);
                end
            end
        end

    endtask : run_phase

endclass : mm_monitor
