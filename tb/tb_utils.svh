//==============================================================================
// Testbench stuff
//==============================================================================

`ifndef TB_UTILS_SVH
`define TB_UTILS_SVH


    //-----------------
    // Geometry
    localparam int K = 3;
    localparam int F = 28;
    localparam int R = 26;

    //-----------------
    // Register map (APB addresses)
    localparam logic [11:0] WA_ADDR  = 12'h000;
    localparam logic [11:0] WB_ADDR  = 12'h004;
    localparam logic [11:0] WC_ADDR  = 12'h008;
    localparam logic [11:0] IIN_ADDR = 12'h00C;
    localparam logic [11:0] RD_MODE_ADDR = 12'h010;
    localparam logic [11:0] OUT_ADDR = 12'h014;
    //-----------------
    // Derived constants
    localparam int NUM_OUT_WORDS = 338;   // 26*26/2
    
    // One logical "row" = 28 IFM transactions (columns 0..27)
    localparam int IFM_ROW_SIZE = 28;

    //==============================================================================
    // Randomization check macro
    //==============================================================================

    `define TB_RAND_CHECK(_expr_)                                      \
        if (!(_expr_)) begin                                           \
            `uvm_fatal("RANDFAIL",                                     \
                    "Randomization failed in TB_RAND_CHECK")        \
        end


    //==============================================================================
    // Quiet report server: suppress end-of-test summary
    //==============================================================================
/*   class quiet_report_server extends uvm_default_report_server;


        //====================
        // Constructor
        //====================
        function new(string name = "quiet_report_server");
            super.new(name);
        endfunction : new


        //====================
        // Disable end-of-test summary completely
        //====================
        virtual function void report_summarize(UVM_FILE file = 0);
            // Do nothing: no "Report counts by severity" or "by id"
        endfunction : report_summarize


    endclass : quiet_report_server*/



`endif // TB_UTILS_SVH
