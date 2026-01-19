interface sram_if (input logic CLK);


    //==========================
    // DUT pins
    //==========================
    logic         WRITEn;
    logic [31:0]  WDATA;
    logic [10:0]  ADDR;

    logic [31:0]  RDATA;
    logic         READY;

    //==========================
    // debug markers (waveform)
    //==========================
    logic [31:0]  TRIAL_ID;
    logic         TRIAL_START;

    //==========================
    // Clocking blocks
    //==========================
    clocking cb_drv @(posedge CLK);

        output WRITEn;
        output WDATA;
        output ADDR;

        input  RDATA;
        input  READY;

        // Debug markers
        output TRIAL_ID;
        output TRIAL_START;

    endclocking : cb_drv


    clocking cb_mon @(posedge CLK);

        input WRITEn;
        input WDATA;
        input ADDR;

        input RDATA;
        input READY;

        // Debug markers (observed)
        input TRIAL_ID;
        input TRIAL_START;

    endclocking : cb_mon


    //==========================
    // Modports
    //==========================
    modport drv (
        input  CLK,
        clocking cb_drv
    );


    modport mon (
        input  CLK,
        clocking cb_mon
    );


endinterface : sram_if
