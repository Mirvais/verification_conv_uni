class coverage_component extends uvm_component;

    `uvm_component_utils(coverage_component)



    //==============================================================================================
    // Covergroup: GEO APB waits (pre/mid) vs PASS/FAIL
    //==============================================================================================

    // Sample variables: GEO waits per trial
    int cov_pre_w;
    int cov_pre_r;
    int cov_mid_w;
    int cov_mid_r;
    bit cov_waits_test_pass_flag;

    //-----------------
    covergroup coverage_tr_waits_inst;

        option.per_instance = 1;

        cp_pre_w : coverpoint cov_pre_w  { bins all[] = {0}; }
        cp_pre_r : coverpoint cov_pre_r  { bins all[] = {1}; }
        cp_mid_w : coverpoint cov_mid_w  { bins all[] = {[0:3]}; }
        cp_mid_r : coverpoint cov_mid_r  { bins all[] = {[0:3]}; }

        cp_pass  : coverpoint cov_waits_test_pass_flag {
            bins pass = {1};
            bins fail = {0};
        }

        cross_all  : cross cp_pre_w, cp_pre_r, cp_mid_w, cp_mid_r;
        cross_pass : cross cp_pre_w, cp_pre_r, cp_mid_w, cp_mid_r
                     iff (cov_waits_test_pass_flag);
        cross_fail : cross cp_pre_w, cp_pre_r, cp_mid_w, cp_mid_r
                     iff (!cov_waits_test_pass_flag);

    endgroup



    //-----------------
    // API: sample one GEO trial (pre/mid waits)
    //-----------------
    function void sample_tr_waits(
        int pre_w,
        int pre_r,
        int mid_w,
        int mid_r,
        bit pass_flag
    );

        cov_pre_w                = pre_w;
        cov_pre_r                = pre_r;
        cov_mid_w                = mid_w;
        cov_mid_r                = mid_r;
        cov_waits_test_pass_flag = pass_flag;

        coverage_tr_waits_inst.sample();

    endfunction : sample_tr_waits



    //-----------------
    // API: GEO waits coverage
    //-----------------
    function real get_tr_wait_coverage();

        return coverage_tr_waits_inst.get_coverage();

    endfunction : get_tr_wait_coverage



    //==============================================================================================
    // Covergroup: reset wait cycles vs PASS/FAIL
    //==============================================================================================

    // Sample variables: reset wait vs PASS/FAIL
    int unsigned cov_reset_wait;
    bit          cov_reset_pass_flag;

    //-----------------
    covergroup coverage_rst_st_busy_time_inst;

        option.per_instance = 1;

        cp_reset_wait : coverpoint cov_reset_wait;

        cp_reset_pass : coverpoint cov_reset_pass_flag {
            bins pass = {1};
            bins fail = {0};
        }

        cross_reset : cross cp_reset_wait, cp_reset_pass;

    endgroup



    //-----------------
    // API: sample one RESET-wait trial
    //-----------------
    function void sample_rst_st_busy_time(
        int unsigned wait_cycles,
        bit          pass_flag
    );

        cov_reset_wait      = wait_cycles;
        cov_reset_pass_flag = pass_flag;

        coverage_rst_st_busy_time_inst.sample();

    endfunction : sample_rst_st_busy_time



    //-----------------
    // API: RESET-wait coverage
    //-----------------
    function real get_rst_st_busy_time_coverage();

        return coverage_rst_st_busy_time_inst.get_coverage();

    endfunction : get_rst_st_busy_time_coverage



    //==============================================================================================
    // Constructor
    //==============================================================================================
    function new(string name, uvm_component parent);
        super.new(name, parent);
        coverage_tr_waits_inst          = new();
        coverage_rst_st_busy_time_inst  = new();
    endfunction : new



endclass : coverage_component
