
// ===================================================================================
/*  
    Forms a shift register of depth 2.
        - Every clock cycle clks shifts input in
        - Every clock cycle these values exist:
            - 3 raw unshifted inputs from APB
            - 3 singly shifted values
            - 3 doubly shifted values
    
        - Combinationally multiplies and accumulates each cycle
        - data is valid on some cycles only

        there is a single control signal:
        -- shift: 
                its job is to simply slide window
                it is asserted when APB write to input register is asserted so not every cycle
       
// ===================================================================================*/


module kernel(
    input  logic        CLK,
    input  logic        RESETn,
    input  logic        shift,
    input  logic [7:0]  wa, wb, wc,
    input  logic [7:0]  wd, we, wf,
    input  logic [7:0]  wg, wh, wi,
    input  logic [7:0]  in_a, in_b, in_c,
    output logic [15:0] out_val
);

// ===================================================================================
//  Signal declerations
// ===================================================================================

    logic [7:0] d_0, q_0;
    logic [7:0] d_1, q_1;
    logic [7:0] d_2, q_2;
    logic [7:0] d_3, q_3;
    logic [7:0] d_4, q_4;
    logic [7:0] d_5, q_5;

    logic [17:0] n0, n1, n2;
    logic [18:0] n3;
    logic [19:0] n4;



// ===================================================================================
//  Registers
// ===================================================================================

    always_ff @(posedge CLK, negedge RESETn) begin

        if (~RESETn) begin
            q_0 <= 8'b0;
            q_1 <= 8'b0;
            q_2 <= 8'b0;
            q_3 <= 8'b0;
            q_4 <= 8'b0;
            q_5 <= 8'b0;

        end else begin
            q_0 <= d_0;
            q_1 <= d_1;
            q_2 <= d_2;
            q_3 <= d_3;
            q_4 <= d_4;
            q_5 <= d_5;
        end
    end



// ===================================================================================
//  Shift datapath
// ===================================================================================

    always_comb begin

        d_0 = q_0;
        d_1 = q_1;
        d_2 = q_2;
        d_3 = q_3;
        d_4 = q_4;
        d_5 = q_5;

        if (shift == 1'b1) begin
            d_0 = in_a;
            d_1 = q_0;

            d_2 = in_b;
            d_3 = q_2;

            d_4 = in_c;
            d_5 = q_4;
        end
    end



// ===================================================================================
//  Multiply-accumulate
// ===================================================================================

    /* in there valid clock cycle these values are used:
         - raw 3 input from APB
         - 3 shifted values from previous cycle
         - 3 double shifted values
    */
    always_comb begin
        n0 = wc * in_a + wb * q_0 + wa * q_1;
        n1 = wf * in_b + we * q_2 + wd * q_3;
        n2 = wi * in_c + wh * q_4 + wg * q_5;
    end

    assign n3 = n0 + n1;
    assign n4 = n3 + n2;



// ===================================================================================
//  Output
// ===================================================================================

    //assign out_val = n4[19:4]; // truncated to 16 bits
    //TODO:
    // changed it since truncation destroys small values entirely
    assign out_val = n4[15:0]; // truncated to 16 bits


endmodule
