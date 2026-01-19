class apb_driver extends uvm_driver #(apb_seq_item);



//=======================================================================================
// build
//=======================================================================================

    // driver gets v-if from here
    apb_config m_apb_config;
    int unsigned pre_wait_clks;

    // analysis port to scoreboard (driver → scoreboard path)
    uvm_analysis_port #(apb_seq_item) m_analysis_port;

    //==========================
    // Factory registration (parameterized)
    //==========================
    `uvm_component_param_utils(apb_driver)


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
            `uvm_fatal(get_name(), "Cannot find <m_apb_config> for APB driver!")
        end

    endfunction : build_phase

//=======================================================================================
// Record
//=======================================================================================

    //==========================
    // Helper: choose recording stream name
    //==========================
    function automatic string get_stream_name(apb_seq_item tr);

        logic [11:0] addr_a;
        bit          is_wr;
        addr_a = tr.addr[11:0];
        is_wr  = tr.write;

        case (addr_a)

            IIN_ADDR: begin
                if (is_wr)  return "apb_ifm";
                else        return "invalid_apb_operation";
            end
            //-----------------
            WA_ADDR,
            WB_ADDR,
            WC_ADDR: begin
                if (is_wr)  return "apb_kernel";
                else        return "invalid_apb_operation";
            end
            //-----------------
            RD_MODE_ADDR: begin
                if (is_wr)  return "apb_rd_mode";
                else        return "invalid_apb_operation";
            end
            //-----------------
            OUT_ADDR: begin
                if (!is_wr) return "apb_read";
                else        return "invalid_apb_operation";
            end
            //-----------------
            default: begin
                return "invalid_apb_operation";
            end

        endcase

    endfunction : get_stream_name

//=======================================================================================
// Pin driving tasks
//=======================================================================================
    
    //==========================
    // Drive write transaction
    //==========================
    task automatic drive_write(apb_seq_item tr);

        @(posedge m_apb_config.m_vif.HCLK);
        //-----------------
        m_apb_config.m_vif.PADDR   <= tr.addr;
        m_apb_config.m_vif.PWDATA  <= tr.wdata;
        m_apb_config.m_vif.PWRITE  <= 1'b1;
        m_apb_config.m_vif.PSEL    <= 1'b1;
        m_apb_config.m_vif.PENABLE <= 1'b0;
        //-----------------
        // Mid-transaction wait
        repeat (tr.mid_tr_delay_wr) @(posedge m_apb_config.m_vif.HCLK);
        //-----------------
        // Access phase
        m_apb_config.m_vif.PENABLE <= 1'b1;
        //-----------------
        // Return to idle
        @(posedge m_apb_config.m_vif.HCLK);
        //-----------------
        m_apb_config.m_vif.PSEL    <= 1'b0;
        m_apb_config.m_vif.PENABLE <= 1'b0;
        m_apb_config.m_vif.PWRITE  <= 1'b0;
        m_apb_config.m_vif.PADDR   <= '0;
        m_apb_config.m_vif.PWDATA  <= '0;

    endtask : drive_write


    //==========================
    // Drive read transaction
    //==========================
    task automatic drive_read(ref apb_seq_item tr);

        // Setup phase
        @(posedge m_apb_config.m_vif.HCLK);
        //-----------------
        m_apb_config.m_vif.PADDR   <= tr.addr;
        m_apb_config.m_vif.PWDATA  <= '0;
        m_apb_config.m_vif.PWRITE  <= 1'b0;
        m_apb_config.m_vif.PSEL    <= 1'b1;
        m_apb_config.m_vif.PENABLE <= 1'b0;
        //-----------------
        // Mid-transaction wait
        repeat (tr.mid_tr_delay_rd) @(posedge m_apb_config.m_vif.HCLK);
        //-----------------
        // Access phase
        m_apb_config.m_vif.PENABLE <= 1'b1;
        //-----------------
        // Wait for prdata delay
        repeat (tr.prdata_delay_rd) @(posedge m_apb_config.m_vif.HCLK);
        //-----------------
        tr.rdata                   = m_apb_config.m_vif.PRDATA;
        //-----------------
        m_apb_config.m_vif.PSEL    <= 1'b0;
        m_apb_config.m_vif.PENABLE <= 1'b0;
        m_apb_config.m_vif.PADDR   <= '0;

    endtask : drive_read

//=======================================================================================
// Run phase
//=======================================================================================

    task run_phase(uvm_phase phase);

        apb_seq_item tr;
        apb_seq_item rsp;
        //-----------------
        string stream_name;
        //-----------------
        // Initialise bus to idle
        m_apb_config.m_vif.PSEL    <= 1'b0;
        m_apb_config.m_vif.PENABLE <= 1'b0;
        m_apb_config.m_vif.PWRITE  <= 1'b0;
        m_apb_config.m_vif.PADDR   <= '0;
        m_apb_config.m_vif.PWDATA  <= '0;
        //-----------------
        // Wait until reset is deasserted
        @(posedge m_apb_config.m_vif.HCLK);
        wait (m_apb_config.m_vif.HRESETn == 1'b1);

        //==========================
        // Main loop
        //==========================
        forever begin

            // Get next transaction from sequencer
            seq_item_port.get_next_item(tr);

            //-----------------
            // Choose stream and begin record
            stream_name = get_stream_name(tr);
            void'(begin_tr(tr, stream_name));

            //-----------------
            // Optional printing
            if (m_apb_config.apb_has_print_transactions) begin
                $display("[%0t] Driver: APB transaction: write=%0d addr=0x%0h wdata=0x%0h",
                        $time, tr.write, tr.addr, tr.wdata);
            end

            //-----------------
            // Determine tr type and apply pre_wait cycles
            pre_wait_clks = tr.write ? tr.pre_tr_delay_wr : tr.pre_tr_delay_rd;
            repeat (pre_wait_clks) @(posedge m_apb_config.m_vif.HCLK);

            //-----------------
            // Transfer transaction on bus
            if (tr.write) begin
                drive_write(tr);

            end else begin
                drive_read(tr);
            end

            //-----------------
            // Respond to sequencer
            rsp = apb_seq_item::type_id::create("rsp", this);
            rsp.copy(tr);
            rsp.set_id_info(tr);

            //-----------------
            // Finish item
            end_tr(tr);
            seq_item_port.item_done();

            //-----------------
            // Send response back to both sequencer and scoreboard
            seq_item_port.put_response(rsp);
            m_analysis_port.write(rsp);

        end

    endtask : run_phase



endclass : apb_driver
