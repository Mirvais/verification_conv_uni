
// ===================================================================================
//  Module: main_module_c
//  Description:
//      Top-level convolution engine. Instantiates two kernel blocks to compute
//      overlapping 3×3 convolutions in parallel, a result_register to pack their
//      outputs into a 32-bit word, an SRAM wrapper for storage, and the
//      control_signals + control_unit pair to orchestrate data flow and address
//      generation.
// ===================================================================================

module main_module_c(
    input  logic        CLK,
    input  logic        RESETn,
    input  logic [7:0]  wa, wb, wc,
    input  logic [7:0]  wd, we, wf,
    input  logic [7:0]  wg, wh, wi,
    input  logic [7:0]  in1, in2, in3, in4,
    input  logic        W,
    input  logic        EN,
    input  logic        SEL,
    input  logic [2:0]  rel_addr,
    input  logic        pwdt0,
    output logic        final_shift,
    output logic [31:0] two_results

    );

// ===================================================================================
//  Signal declerations
// ===================================================================================

    logic        shift;
    logic        WRITEn;
    logic        ry;
    logic        shift_out;
    logic        wr_n;
    logic        display;
    logic        clc;
    logic        addr_increment;

    logic  [4:0]  counter;
    logic [15:0]  outa, outb;
    logic [10:0]  address;
    logic [31:0]  WDATA;

    //TODO
    // added for debug
    logic [1:0]  debug_port_fsm_state; // NEW: from control_unit


// ===================================================================================
//  Kernel instances
// ===================================================================================

    //-----------------
    //  First kernel
    //-----------------
    kernel
    first
    (
        .CLK      (CLK    ),
        .RESETn   (RESETn ),
        .shift    (shift  ),
        .wa       (wa     ),
        .wb       (wb     ),
        .wc       (wc     ),
        .wd       (wd     ),
        .we       (we     ),
        .wf       (wf     ),
        .wg       (wg     ),
        .wh       (wh     ),
        .wi       (wi     ),
        .in_a     (in1    ),
        .in_b     (in2    ),
        .in_c     (in3    ),
        .out_val  (outa   )
    );


    //-----------------
    //  Second kernel
    //-----------------
    kernel
    second
    (
        .CLK      (CLK    ),
        .RESETn   (RESETn ),
        .shift    (shift  ),
        .wa       (wa     ),
        .wb       (wb     ),
        .wc       (wc     ),
        .wd       (wd     ),
        .we       (we     ),
        .wf       (wf     ),
        .wg       (wg     ),
        .wh       (wh     ),
        .wi       (wi     ),
        .in_a     (in2    ),
        .in_b     (in3    ),
        .in_c     (in4    ),
        .out_val  (outb   )
    );

// ===================================================================================
//  Control signal generation
// ===================================================================================

    control_signals
    gen_signals
    (
        .CLK           (CLK           ),
        .RESETn        (RESETn        ),
        .W             (W             ),
        .EN            (EN            ),
        .SEL           (SEL           ),
        .rel_addr      (rel_addr      ),
        .pwdt0         (pwdt0         ),
        .counter       (counter       ),
        .shift         (shift         ),
        .shift_out     (shift_out     ),
        .wr_n          (wr_n          ),
        .display       (display       ),
        .clc           (clc           ),
        .final_shift   (final_shift   ),
        .addr_increment(addr_increment)
    );


// ===================================================================================
//  Control FSM
// ===================================================================================

    control_unit
    fsm
    (
        .CLK           (CLK           ),
        .RESETn        (RESETn        ),

        .wr_n          (wr_n          ),

        .display       (display       ),
        .clc           (clc           ),

        .shift         (shift         ),
        .shift_out     (shift_out     ),

        .addr_increment(addr_increment), // boolean that increments addr
        .ADDR          (address       ), // actual addr

        .WRITEn        (WRITEn        ),
        .counter       (counter       ),

        .debug_port_fsm_state (debug_port_fsm_state) // NEW: debug only - exposed to monitor
    );

// ===================================================================================
//  Result register before SRAM
// ===================================================================================

    result_register
    before_sram
    (
        .CLK       (CLK       ),
        .RESETn    (RESETn    ),
        .shift_out (shift_out ),
        .res_a     (outa      ),
        .res_b     (outb      ),
        .to_sram   (WDATA     )
    );

// ===================================================================================
//  SRAM wrapper
// ===================================================================================

    /*SRAM is permanently ON:
        - so a read only needs addr
        - write needs addr and wen*/
    wrapper_sram
    sram
    (
        .CLK    (CLK         ),
        .WRITEn (WRITEn      ),
        .WDATA  (WDATA       ),
        .ADDR   (address     ),
        .RDATA  (two_results ),
        .READY  (ry          )
    );

endmodule
