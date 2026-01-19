
// ===================================================================================
//  Module: control_signals
//  Description:
//      Generates internal control signals for the convolution accelerator based on
//      APB write transactions. Detects programming of the control register and
//      produces shift, shift_out, display, clear, final_shift, write enable, and
//      address-increment signals used by the datapath and control_unit FSM.
// ===================================================================================


module control_signals(
    input  logic            CLK,
    input  logic            RESETn,
    input  logic            W,
    input  logic            EN,
    input  logic            SEL,
    input  logic     [2:0]  rel_addr,
    input  logic            pwdt0,
    input  logic     [4:0]  counter,

    output  logic           shift,
    output  logic           shift_out,
    output  logic           wr_n,
    output  logic           display,
    output  logic           clc,
    output  logic           final_shift,
    output  logic           addr_increment
    );

// ===================================================================================
//  Signal declerations
// ===================================================================================

    logic wensel;
    logic shift_sig, shift_out_sig;

    logic d_0, q_0;
    logic d_1, q_1;
    logic d_2, q_2;
    logic d_3, q_3;
    logic d_4, q_4;


    //-----------------
    //  Static assigns
    //-----------------

    assign wensel = W & EN & SEL;

// ===================================================================================
//  Registers
// ===================================================================================

    always_ff @(posedge CLK, negedge RESETn) begin

        if (~RESETn) begin
                  q_0 <= 1'b0;
                  q_1 <= 1'b0;
                  q_2 <= 1'b0;
                  q_3 <= 1'b0;
                  q_4 <= 1'b0;

        end else begin
                  q_0 <= d_0;
                  q_1 <= d_1;
                  q_2 <= d_2;
                  q_3 <= d_3;
                  q_4 <= d_4;
        end
    end

// ===================================================================================
//  Internal next-state wiring
// ===================================================================================

    always_comb begin

        /* on APB write to regx101 or 100 
               2 clk delay --> final_shift
               Simply opens access to read register with 2 clk delay after a read req*/
        d_3         = rel_addr[2];
        d_4         = q_3;
        final_shift = q_4;

        // APB write slides kernel window
        shift       = shift_sig;

        // APB write with 2 clk delay generates shift_out
        d_0         = shift_sig;
        d_1         = q_0;

        // shift_out is directly sent outside
        shift_out   = shift_out_sig;

        // shift_out with 1 clk delay enable RAM write
        d_2         = shift_out_sig;

        /* RAM write_en signal:
                on every APB write:
                        - 2 clk delay --> shift_out_sig
                                -shift_out_sig = d2
                                                 d2 --> q2
                        so 1 clk after shift_out is generated wr_en for RAM is enabled*/
        wr_n        = ~q_2;
    end

// ===================================================================================
//  Shift-out window generation
// ===================================================================================

    always_comb begin

        shift_out_sig = 1'b0;

        //-----------------
        /* valid pixels column 3:28
           On every APB write to regx011:
                        shift_sig = d_0 = 1'b1 
                                    d_0 --> q_0;
                                    q_0 --> q_1;
                                    
           So every cycle q1 is 2 cycle delayed version of shift_sig 
            
            So on valid writes (3:28) and with 2 cycle delay we generate shift_out_sig*/

        if (q_1 && ((counter >= 5'b00011) && (counter <= 5'b11100))) begin
            shift_out_sig = 1'b1;
        end
    end
    

// ===================================================================================
//  Display / clear control
// ===================================================================================

always_comb begin

    display = 1'b0;
    clc     = 1'b0;

    // on APB write to 100 use first bit to switch between FSM states
    //-----------------
    if (wensel && (rel_addr == 3'b100)) begin

        if (pwdt0) begin
            display = 1'b1;
        //-----------------    
        end else begin
            clc = 1'b1;
        end
    end
end

// ===================================================================================
//  Shift_en generation for Kernel Module
// ===================================================================================

    always_comb begin

        shift_sig = 1'b0;

        //-----------------
        // on every APB write to regx011:
        //               - shift in values in kernel module
        if (wensel && (rel_addr == 3'b011)) begin
            shift_sig = 1'b1;
        end
    end


// ===================================================================================
//  Address increment control
// ===================================================================================

    always_comb begin

        addr_increment = 1'b0;

        /*increments addr on read when read request is done on reg: 100 or 101
          100 is FSM control reg, why is it incrementing addr? 
          Is the assumption that we will never read from 100 during read and never
          accidentally increment addr
          
          Effecitvely increments addr on read from 101*/
        //-----------------
        if ((!W) && EN && SEL && (rel_addr[2])) begin
            addr_increment = 1'b1;
        end
    end
    
endmodule
