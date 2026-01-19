interface mm_if (input logic CLK);


    //-----------------
    // DUT signals we want to observe
    //-----------------
    logic        RESETn;

    // Control / status
    logic        W;
    logic        EN;
    logic        SEL;
    logic [2:0]  rel_addr;
    logic        pwdt0;

    logic        final_shift;
    logic [31:0] two_results;

    // Frame / convolution control
    logic        display;
    logic        clc;

    // Internal write path to SRAM (tapped via hierarchy)
    logic        WRITEn;
    logic [31:0] WDATA;
    logic [10:0] ADDR;
    
    logic [1:0] debug_port_fsm_state;

    //-----------------
    // Monitor modport
    //-----------------
    modport mon (
        input CLK,
        input RESETn,
        input W,
        input EN,
        input SEL,
        input rel_addr,
        input pwdt0,
        input final_shift,
        input two_results,
        input display,
        input clc,
        input WRITEn,
        input WDATA,
        input ADDR,
        input debug_port_fsm_state
    );


endinterface : mm_if
