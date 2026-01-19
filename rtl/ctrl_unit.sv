
// ===================================================================================
//  Module: control_unit
//  Description:
//      Top-level FSM for sequencing convolution, result write-out, and display
//      phases. Manages a global pixel/address counter and SRAM address pointer,
//      controls WRITEn for the SRAM wrapper, and switches between RESET, CALC,
//      and DISPLAY states in response to control_signals outputs.
// ===================================================================================


module control_unit(
    input  logic            CLK,
    input  logic            RESETn,
    input  logic            wr_n,
    input  logic            display,
    input  logic            clc,
    input  logic            shift,
    input  logic            shift_out,
    input  logic            addr_increment,
    
    output logic            WRITEn,
    output logic      [4:0] counter,
    output logic     [10:0] ADDR,

    // NEW: debug/state exposed to monitor
    output logic      [1:0] debug_port_fsm_state
    );
    


// ===================================================================================
//  State, address, and counter declarations
// ===================================================================================

    //TODO:
    // changed from original for debugging
    typedef enum logic [1:0] {RESET, CALC, DISPLAY} fsm_state_t;
    fsm_state_t curr_state, next_state;

    // original:
    // enum {RESET, CALC, DISPLAY} next_state, curr_state;

    logic [10:0] next_address, curr_address;
    logic  [4:0] next_counter, curr_counter;


// ===================================================================================
//  State, address, and counter registers
// ===================================================================================

    always_ff @(posedge CLK, negedge RESETn) begin

        if (~RESETn) begin
            curr_state   <= RESET;
            curr_address <= 11'b0;
            curr_counter <= 5'b0;

        //-----------------
        end else begin
            curr_state   <= next_state;
            curr_address <= next_address;
            curr_counter <= next_counter;

        end
    end

    
// ===================================================================================
//  Control FSM
// ===================================================================================

    always_comb begin

        WRITEn       = 1'b1;
        next_address = curr_address;
        next_counter = curr_counter;
        next_state   = curr_state;

        //-----------------
        case (curr_state)

            //==================
            //  RESET state
            //==================
            RESET: begin

                /*write 0s to 338 addr (676 words) then move to CALC state*/
                // wr_en permenently ON
                WRITEn       = 1'b0;

                // each cycle increment addr
                next_address = curr_address + 1;

                /* wr data has default 0 so we write 0s */
                //-----------------
                if (curr_address == 338) begin
                    next_state   = CALC;
                    next_address = 11'b0;
                end
            end

            //==================
            //  CALC state
            //==================
            CALC: begin

                WRITEn = wr_n;

                //-----------------
                // increment addr after wr_n
                // wr_n asserted 2 CLKs after every APB write to regx011
                if (~wr_n) begin
                    next_address = curr_address + 1;

                //-----------------
                end else if (shift) begin

                    /*Each APB write --> shift --> incr counter
                        counter cycles : [1-28]*/
                    next_counter = curr_counter + 1;
                    //-----------------
                    if (curr_counter == 5'b11100) begin
                        next_counter = 5'b00001;
                    end

                //-----------------
                /* on display signal:
                    - switch to DISPLAY state
                    - reset addr for reading
                    - rest counter (for future Conv op)
                    display signal is directly controlled by regx100*/
                end else if (display) begin
                    next_address = 11'b0;
                    next_state   = DISPLAY;
                    next_counter = 5'b0;
                end
            end  

            //==================
            //  DISPLAY state
            //==================
            DISPLAY: begin

                // disable write
                WRITEn = 1'b1;

                /* we check 100 and 101 reg
                        On APB write to 101 --> addr incr (read mode)
                   if no APB read:
                        APB write to 100 --> switch to calc for another operation
                   Mututally exclusive registers*/


                //-----------------
                /*addr_inc happens on reading from:
                        rel_addr[2] --> 100 or 101*/
                if (addr_increment) begin
                    next_address = curr_address + 1;

                //-----------------
                // switch to calc state
                end else if (clc) begin
                    next_address = 11'b0;
                    next_state   = CALC;
                end
            end

        endcase
    end

// ===================================================================================
//  Outputs
// ===================================================================================

    assign counter = curr_counter;
    assign ADDR    = curr_address;
    
// ===================================================================================
//  debug part
// ===================================================================================

// 

// NEW: debug/state exposed to monitor
assign debug_port_fsm_state = curr_state;





endmodule
