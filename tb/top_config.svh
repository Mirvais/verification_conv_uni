/*==============================================================================
Top_config:
    - creates sub-configs for reset, APB and mm
    - activates driver and monitor where appropriate
==============================================================================*/

class top_config extends uvm_object;


    typedef enum int unsigned {
        TB_MODE_APB  = 0,
        TB_MODE_SRAM = 1
    } tb_mode_e;

    //tb_mode_e tb_mode = TB_MODE_APB;
    tb_mode_e tb_mode = TB_MODE_SRAM;

    //==========================
    // Global transaction-print flags
    //==========================
    bit sb_has_tr_print;
    bit mm_monitor_has_tr_print;
    bit seq_has_tr_print;
    bit apb_has_print_transactions;


    //==========================
    // Sequence selection
    //==========================
    bit random_ifm;
    bit random_kernel;
    bit random_delays; // for future
    bit random_control; // for future


    //==========================
    // Sequence shared params
    //==========================
    int unsigned num_rows;
    int unsigned window_id_offset;


    //==========================
    // Sub-configs
    //==========================
    // will have driver, monitor, virtual interface
    reset_config        m_reset_config;
    apb_config          m_apb_config;
    mm_config           m_main_config;
    sram_config         m_sram_config;

    /*OBS:
    The macros must come after memebers otherwise compile error:
    (vlog-2730) Undefined variable: 'm_reset_config'.*/



    //==========================
    // Factory / field registration
    //==========================
    `uvm_object_utils_begin(top_config)
        `uvm_field_int   (sb_has_tr_print,             UVM_DEFAULT | UVM_DEC)
        `uvm_field_int   (mm_monitor_has_tr_print,     UVM_DEFAULT | UVM_DEC)
        `uvm_field_int   (seq_has_tr_print,            UVM_DEFAULT | UVM_DEC)
        `uvm_field_int   (apb_has_print_transactions,  UVM_DEFAULT | UVM_DEC)

        `uvm_field_int   (random_ifm,                  UVM_DEFAULT | UVM_DEC)
        `uvm_field_int   (random_kernel,               UVM_DEFAULT | UVM_DEC)
        `uvm_field_int   (random_delays,               UVM_DEFAULT | UVM_DEC)
        `uvm_field_int   (random_control,              UVM_DEFAULT | UVM_DEC)

        `uvm_field_int   (num_rows,                    UVM_DEFAULT | UVM_DEC)
        `uvm_field_int   (window_id_offset,            UVM_DEFAULT | UVM_DEC)

        `uvm_field_object(m_reset_config,              UVM_DEFAULT)
        `uvm_field_object(m_apb_config,                UVM_DEFAULT)
        `uvm_field_object(m_main_config,               UVM_DEFAULT)
        `uvm_field_object(m_sram_config,               UVM_DEFAULT)
    `uvm_object_utils_end



    //==========================
    // Constructor
    //==========================
    function new(string name = "top_config");

        super.new(name);
        //-----------------
        sb_has_tr_print             = 0;
        mm_monitor_has_tr_print     = 0;
        seq_has_tr_print            = 0;
        apb_has_print_transactions  = 0;
        //-----------------
        random_ifm                  = 1'b0;
        random_kernel               = 1'b0;
        random_delays               = 1'b0;
        random_control              = 1'b0;
        //-----------------
        num_rows                    = 13;
        window_id_offset            = 0;
        //-----------------
        m_reset_config      = new("m_reset_config");
        m_apb_config        = new("m_apb_config");
        m_main_config       = new("m_main_config");
        m_sram_config       = new("m_sram_config");
        //-----------------
        m_reset_config.is_active    = UVM_ACTIVE;
        m_reset_config.has_monitor  = 1;
        //-----------------
        m_apb_config.is_active      = UVM_ACTIVE;
        m_apb_config.has_monitor    = 1;
        m_apb_config.apb_has_print_transactions = apb_has_print_transactions;
        //-----------------
        m_main_config.is_active     = UVM_PASSIVE;
        m_main_config.has_monitor   = 1;
        m_main_config.mm_monitor_has_tr_print = 0;

    endfunction : new


endclass : top_config
