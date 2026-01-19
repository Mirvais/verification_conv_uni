class test_base extends uvm_test;

    `uvm_component_utils(test_base)

    //==========================
    // Members
    //==========================
    top_config          m_top_config;
    tb_env              m_tb_env;
    scoreboard          m_scoreboard;
    sram_scoreboard     m_sram_scoreboard;


    //==========================
    // Constructor
    //==========================
    function new(string name = "test_base", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new

    //=========================
    // Tag for printouts (override in child)
    //=========================
    virtual function string base_test_tag();
        return "test_base";
    endfunction : base_test_tag

    //==========================
    // Build
    //==========================
    virtual function void build_phase(uvm_phase phase);

        //quiet_report_server qrs;
        //-----------------
        super.build_phase(phase);
        //-----------------
        // Get the TB top_config (set from tb_top)
        if (!uvm_config_db#(top_config)::get(
                null,
                "tb_top",
                "top_config",
                m_top_config
            )) begin
            `uvm_fatal(get_name(), "Cannot find <top_config> in test_base!")
        end
        //-----------------
        /* Publish top_config globally
         so sequences (uvm_object) can get it via:
         uvm_config_db#(top_config)::get(null, "", "top_config", ...)*/
        //-----------------
        uvm_config_db#(top_config)::set(null, "",  "top_config", m_top_config);
        uvm_config_db#(top_config)::set(null, "*", "top_config", m_top_config);

        //-----------------
        // Hook: child can tweak config BEFORE env creation
        pre_env_build();
        //-----------------
        // Create env (has scoreboard)
        m_tb_env = tb_env::type_id::create("m_tb_env", this);

        //-----------------
        // Quiet report server (optional)
/*        qrs = new("qrs");
        uvm_report_server::set_server(qrs);*/

        //-----------------
        m_top_config.m_apb_config.apb_has_print_transactions = 1;


    endfunction : build_phase


    //=========================
    // Hook: override in child to tweak config BEFORE env creation
    //=========================
    virtual function void pre_env_build();
            //TODO:
        // This must happene
        uvm_config_db#(int)::set(null, "*", "recording_detail", UVM_FULL);
    endfunction : pre_env_build

    //==========================
    // Connect
    //==========================
    // pulled here, apparantly because scoreboard is created in env build phase so this must wait till then

    virtual function void connect_phase(uvm_phase phase);

        super.connect_phase(phase);

        //-----------------
        // APB mode: pull APB scoreboard handle
        //-----------------
        if (m_top_config.tb_mode == top_config::TB_MODE_APB) begin

            if (!uvm_config_db#(scoreboard)::get(
                    this,
                    "",
                    "scoreboard_handle",
                    m_scoreboard
                )) begin
                `uvm_fatal(get_name(), "Cannot find <scoreboard_handle> in test_base! (env did not publish it?)")
            end
            //-----------------
            uvm_config_db#(scoreboard)::set(null, "",  "scoreboard_handle", m_scoreboard);
            uvm_config_db#(scoreboard)::set(null, "*", "scoreboard_handle", m_scoreboard);

        end

        //-----------------
        // SRAM mode: pull SRAM scoreboard handle
        //-----------------
        if (m_top_config.tb_mode == top_config::TB_MODE_SRAM) begin

            if (!uvm_config_db#(sram_scoreboard)::get(
                    this,
                    "",
                    "sram_scoreboard_handle",
                    m_sram_scoreboard
                )) begin
                `uvm_fatal(get_name(), "Cannot find <sram_scoreboard_handle> in test_base! (env did not publish it?)")
            end
            //-----------------
            uvm_config_db#(sram_scoreboard)::set(null, "",  "sram_scoreboard_handle", m_sram_scoreboard);
            uvm_config_db#(sram_scoreboard)::set(null, "*", "sram_scoreboard_handle", m_sram_scoreboard);

        end

    endfunction : connect_phase



    //==========================
    // Helper: reset + wait N cycles before using convolution
    //==========================
    localparam int CONV_INIT_MIN_CYCLES = 350;
    //----------------
    virtual task do_single_reset(
        bit          trigger_reset = 1'b1,
        int unsigned cycles       = CONV_INIT_MIN_CYCLES
    );

        virtual apb_if apb_vif;
        string         tag;
        tag = base_test_tag();
        //----------------
        if (!trigger_reset) begin
            return;
        end
        //----------------
        reset_seq::run_one(
            m_tb_env.m_reset_agent.reset_sequencer,
            this,
            $sformatf("single_reset_done")
        );
        //----------------
        apb_vif = m_top_config.m_apb_config.m_vif;
        //----------------
        $display("   [%s] Waiting %0d cycles before convolution",
                  tag, cycles);
        //----------------
        repeat (cycles) @(posedge apb_vif.HCLK);

    endtask : do_single_reset

    //=========================
    /* Helper: Sort array by 4 criteria (priority order)
       gives each member of an array a unique sorted index
        - sort_id[] : dynamic array of indices (will be permuted)
        - key0..3   : dynamic array of integer keys - sort criteria (not modified)
        - size      : number of valid entries
        Sorting priority:
            key0 (highest), then key1, then key2, then key3 (lowest) */
    //=========================
    static task automatic sort_indices_by_4keys(
        ref   int          sort_id[],
        input int unsigned key0[],
        input int unsigned key1[],
        input int unsigned key2[],
        input int unsigned key3[],
        input int          size
    );

        for (int i = 0; i < size-1; i++) begin
            for (int j = i+1; j < size; j++) begin

                int unsigned k0_i;
                int unsigned k0_j;

                int unsigned k1_i;
                int unsigned k1_j;

                int unsigned k2_i;
                int unsigned k2_j;

                int unsigned k3_i;
                int unsigned k3_j;

                bit          do_swap;
                //------------------
                k0_i = key0[sort_id[i]];
                k0_j = key0[sort_id[j]];

                k1_i = key1[sort_id[i]];
                k1_j = key1[sort_id[j]];

                k2_i = key2[sort_id[i]];
                k2_j = key2[sort_id[j]];

                k3_i = key3[sort_id[i]];
                k3_j = key3[sort_id[j]];
                //------------------
                do_swap = 1'b0;
                //------------------
                if (k0_j < k0_i) begin
                    do_swap = 1'b1;

                end else if (k0_j == k0_i) begin
                    //------------------
                    if (k1_j < k1_i) begin
                        do_swap = 1'b1;

                    end else if (k1_j == k1_i) begin
                        //------------------
                        if (k2_j < k2_i) begin
                            do_swap = 1'b1;

                        end else if (k2_j == k2_i) begin
                            //------------------
                            if (k3_j < k3_i) begin
                                do_swap = 1'b1;
                            end
                        end
                    end
                end
                //------------------
                if (do_swap) begin
                    int tmp_sort_id;
                    //------------------
                    tmp_sort_id  = sort_id[i];
                    sort_id[i]   = sort_id[j];
                    sort_id[j]   = tmp_sort_id;
                end
            end
        end

    endtask : sort_indices_by_4keys


    //==========================
    // Run
    //==========================
    virtual task run_phase(uvm_phase phase);

        super.run_phase(phase);
        //-----------------
        phase.raise_objection(this);
        //-----------------
        // Default reset: always run one reset sequence at the start
        do_single_reset();
        //-----------------
        phase.drop_objection(this);

    endtask : run_phase



endclass : test_base
