`timescale 1ns/1ps


module tb_top;

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    import apb_tb_pkg::*;



//=====================================================================================
// Clock / reset nets
//=====================================================================================

    logic HCLK;
    logic HRESETn;



//=====================================================================================
// Reset interface
//=====================================================================================

    reset_if i_reset_if (.clk(HCLK));

    assign HRESETn = i_reset_if.reset_n;


//=====================================================================================
// APB interface
//=====================================================================================

    apb_if i_apb_if (
        .HCLK   (HCLK),
        .HRESETn(HRESETn)
    );


//=====================================================================================
// Main-module observe interface (taps into apb_timer.convolver)
//=====================================================================================

    mm_if main_if (.CLK(HCLK));


    /* taps (observe-only)
    - These are internal signals (one level down) inside the APB.
    - main_if is used only as an observation point. */

    assign main_if.RESETn        = dut.convolver.RESETn;
    assign main_if.WRITEn        = dut.convolver.WRITEn;
    assign main_if.WDATA         = dut.convolver.WDATA;
    assign main_if.ADDR          = dut.convolver.address;

    //-----------------
    // Debug
    //-----------------
    assign main_if.debug_port_fsm_state = dut.convolver.debug_port_fsm_state;

//=====================================================================================
// SRAM wrapper interface (direct unit DUT)
//=====================================================================================

    sram_if i_sram_if (.CLK(HCLK));


//=====================================================================================
// DUT: System / APB top
//=====================================================================================

    apb_timer dut (
        .HCLK    (HCLK),
        .HRESETn (HRESETn),

        .PADDR   (i_apb_if.PADDR),
        .PWDATA  (i_apb_if.PWDATA),
        .PWRITE  (i_apb_if.PWRITE),
        .PSEL    (i_apb_if.PSEL),
        .PENABLE (i_apb_if.PENABLE),

        .PRDATA  (i_apb_if.PRDATA),
        .PREADY  (i_apb_if.PREADY),
        .PSLVERR (i_apb_if.PSLVERR),
        .irq_o   (i_apb_if.irq_o)
    );



//=====================================================================================
// DUT: Unit / SRAM wrapper
//=====================================================================================

    wrapper_sram dut_sram (
        .CLK    (HCLK),

        .WRITEn (i_sram_if.WRITEn),
        .WDATA  (i_sram_if.WDATA),
        .ADDR   (i_sram_if.ADDR),

        .RDATA  (i_sram_if.RDATA),
        .READY  (i_sram_if.READY)
    );


//=====================================================================================
// Clock generation
//=====================================================================================

    initial begin
        HCLK = 1'b0;
        forever #5 HCLK = ~HCLK;   // 100 MHz
    end



//=====================================================================================
// Safe idle defaults
// Notes:
//   - APB bus is idled here until the APB driver takes over.
//   - SRAM wrapper has no reset and CSN is tied active inside wrapper_sram, so keep it benign at t=0.
//=====================================================================================

    initial begin

        //-----------------
        // APB idle
        //-----------------
        i_apb_if.PSEL    = 1'b0;
        i_apb_if.PENABLE = 1'b0;
        i_apb_if.PWRITE  = 1'b0;
        i_apb_if.PADDR   = '0;
        i_apb_if.PWDATA  = '0;


        //-----------------
        // SRAM idle
        //-----------------
        i_sram_if.WRITEn = 1'b1;   // inactive (assumes active-low write enable)
        i_sram_if.ADDR   = '0;
        i_sram_if.WDATA  = '0;

    end



//=====================================================================================
// UVM configuration seed
//=====================================================================================

    initial begin
        top_config cfg;

        //-----------------
        cfg = new("cfg");
        //-----------------
        uvm_config_db#(top_config)::set(
            null,
            "tb_top",
            "top_config",
            cfg
        );
        //-----------------
        // Bind virtual interfaces
        //-----------------
        cfg.m_reset_config.m_vif = i_reset_if;
        cfg.m_apb_config.m_vif   = i_apb_if;
        cfg.m_main_config.m_vif  = main_if;
        cfg.m_sram_config.m_vif  = i_sram_if;

    end



//=====================================================================================
// Start UVM
//=====================================================================================

    initial begin

        run_test(); // test name comes from +UVM_TESTNAME or defaults to base
    end


endmodule : tb_top
