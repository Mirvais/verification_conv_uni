/*==============================================================================
  Simple APB interface

  Wraps the APB bus for the apb_timer DUT.

  Signals (APB3-like, single master, single slave):
    - HCLK, HRESETn  : clock + reset
    - PADDR          : address (12 bits)
    - PWDATA, PRDATA : write / read data (32 bits)
    - PWRITE         : 1 = write, 0 = read
    - PSEL           : slave select
    - PENABLE        : enable phase
    - PREADY         : ready (from slave)
    - PSLVERR        : error (from slave)
    - irq_o[3:0]     : interrupt outputs (from DUT)
==============================================================================*/

interface apb_if (
    input  logic HCLK,
    input  logic HRESETn
);


    //-----------------
    // APB signals
    //-----------------
    logic [11:0] PADDR;
    logic [31:0] PWDATA;
    logic [31:0] PRDATA;
    logic        PWRITE;
    logic        PSEL;
    logic        PENABLE;
    logic        PREADY;
    logic        PSLVERR;
    logic [3:0]  irq_o;


    //-----------------
    // Driver clocking block
    //-----------------
    clocking drv_cb @(posedge HCLK);
        default input #1step output #1step;

        output PADDR;
        output PWDATA;
        output PWRITE;
        output PSEL;
        output PENABLE;

        input  PRDATA;
        input  PREADY;
        input  PSLVERR;
        input  irq_o;
    endclocking


    //-----------------
    // Monitor clocking block
    //-----------------
    clocking mon_cb @(posedge HCLK);
        default input #1step output #1step;

        input PADDR;
        input PWDATA;
        input PWRITE;
        input PSEL;
        input PENABLE;
        input PRDATA;
        input PREADY;
        input PSLVERR;
        input irq_o;
    endclocking


    //-----------------
    // Modports
    //-----------------
    // For driver
    modport DRV (clocking drv_cb, input HCLK, input HRESETn);

    // For monitor
    modport MON (clocking mon_cb, input HCLK, input HRESETn);


endinterface : apb_if
