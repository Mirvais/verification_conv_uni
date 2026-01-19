
// ===================================================================================
//  Module: apb_timer
//  Description:
//      APB slave wrapper for the convolution accelerator. Exposes weight registers,
//      input pixel packing register, and result register on the APB bus. Captures
//      APB writes into internal registers, feeds them to the main_module_c
//      convolver, and returns status/result data on APB reads.
// ===================================================================================

module apb_timer(
    input  logic                      HCLK,
    input  logic                      HRESETn,
    input  logic               [11:0] PADDR,
    input  logic               [31:0] PWDATA,
    input  logic                      PWRITE,
    input  logic                      PSEL,
    input  logic                      PENABLE,
    output logic               [31:0] PRDATA,
    output logic                      PREADY,
    output logic                      PSLVERR,
    output logic               [3:0]  irq_o 
    );

// ===================================================================================
//  Signal declerations
// ===================================================================================

    // kernel signals
    // 3 words each: 24 bits at once
    logic [31:0] dw1, qw1;
    logic [31:0] dw2, qw2;
    logic [31:0] dw3, qw3;

    // input signals
    // 4 words: 32 bits at once
    logic [31:0] d_inp, q_inp;

    // output signals
    logic        final_shift;
    logic [31:0] d_out, q_out;
    logic [31:0] two_results;

    // apb address
    logic [2:0]       rel_addr;
    assign rel_addr = PADDR[4:2];

    // unused
    assign PREADY   = 1'b1;
    assign PSLVERR  = 1'b0;
    assign irq_o    = 4'b0;

// ===================================================================================
//  Kernel Registers: 
// ===================================================================================

always_ff @(posedge HCLK, negedge HRESETn) begin

    if (~HRESETn) begin
        qw1    <= 32'b0;
        qw2    <= 32'b0;
        qw3    <= 32'b0;

        q_inp  <= 32'b0;

        q_out  <= 32'b0;

    end else begin
        qw1    <= dw1; // holds kernel 3 values 8-bit-sliced
        qw2    <= dw2;
        qw3    <= dw3;

        q_inp  <= d_inp;

        q_out  <= d_out;
    end
end

// ===================================================================================
//  APB Read Path
// ===================================================================================

    always_comb begin
        PRDATA = 32'b0;

        // when APB read is triggered:
        // check what read register is selected
        if (PSEL && PENABLE && !PWRITE) begin
            case (rel_addr)
                3'b000:
                //TODO:
                // why are kernel values provided as read data?
                    PRDATA = qw1;

                3'b001:
                    PRDATA = qw2;

                3'b010:
                    PRDATA = qw3;

                3'b011:
                    PRDATA = q_inp;

                // actual read data
                3'b101:
                    PRDATA = q_out;
            endcase
        end
    end

// ===================================================================================
//  APB Write Path
// ===================================================================================

    always_comb begin

        dw1   = qw1;
        dw2   = qw2;
        dw3   = qw3;
        d_inp = q_inp;

        if (PSEL && PENABLE && PWRITE) begin
            case (rel_addr)
                3'b000:
                    dw1 = PWDATA;

                3'b001:
                    dw2 = PWDATA;

                3'b010:
                    dw3 = PWDATA;

                3'b011:
                    d_inp = PWDATA;
            endcase
        end
    end    
    
// ===================================================================================
//  Output datapath
// ===================================================================================

    always_comb begin

        d_out = q_out;

        //-----------------
        if (final_shift) begin
            d_out = two_results;
        end

    end
//-->
    
// ===================================================================================
//  Convolver instance
// ===================================================================================

    main_module_c
    convolver
    (
        .CLK         (HCLK          ),
        .RESETn      (HRESETn       ),

        // kernel inputs
        .wa          (qw1[23:16]    ),
        .wb          (qw1[15:8]     ),
        .wc          (qw1[7:0]      ),

        .wd          (qw2[23:16]    ),
        .we          (qw2[15:8]     ),
        .wf          (qw2[7:0]      ),

        .wg          (qw3[23:16]    ),
        .wh          (qw3[15:8]     ),
        .wi          (qw3[7:0]      ),

        // ifm inputs 4 rows: 1 col
        .in1         (q_inp[31:24]  ),
        .in2         (q_inp[23:16]  ),
        .in3         (q_inp[15:8]   ),
        .in4         (q_inp[7:0]    ), 
        //TODO:
        // this was:         .in4         (q_inp[8:0]    ), 


        // APB signals
        .W           (PWRITE        ),
        .EN          (PENABLE       ),
        .SEL         (PSEL          ),
        .rel_addr    (rel_addr      ),
        .pwdt0       (PWDATA[0]     ),

        // output signals
        .final_shift (final_shift   ),
        .two_results (two_results   )
    );

endmodule

