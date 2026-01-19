/*==============================================================================
simple reset interface

Interface wrapper around the DUT reset
physical pin reset_n 
plus a clock.
==============================================================================*/

interface reset_if (input logic clk);

    logic reset_n;

endinterface : reset_if
