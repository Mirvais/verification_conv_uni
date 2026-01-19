
/*==============================================================================
 Purpose:
  • Produces a single `reset_seq_item` with programmable `delay` and `length`.
  • Sends the item to the driver and waits for the driver's response.

==============================================================================*/

class reset_seq extends uvm_sequence #(reset_seq_item);

    //===============
    // Factroy Registration
    //===============
    `uvm_object_utils(reset_seq)


    rand int unsigned delay;
    rand int unsigned length;
    constraint delay_c  { delay  < 256; }
    constraint length_c { length inside {[1:255]}; } 
    //TODO: 
    // changed to min 1

    //===============
    // Constructor
    //===============
    function new(string name="reset_seq");

        super.new(name);
        
    endfunction : new


    //===============
    // helper: run one randomized reset when needed
    //===============
    static task run_one(
        uvm_sequencer_base seqr,
        uvm_component      parent,
        string             inst_name = "reset_s"
    );
        reset_seq reset_s;
        //----------------
        reset_s = reset_seq::type_id::create(inst_name, parent);
        //----------------
        if (!reset_s.randomize()) begin
            $display("[%0t] reset_seq::run_one ERROR: randomization failed for '%s'", $time, inst_name);
            return;
        end
        //----------------
        reset_s.start(seqr);

    endtask : run_one

    //==========================
    // Body task
    //==========================
    task body();

        // Create sequence via factory
        req = reset_seq_item::type_id::create("req");

        //----------------
        // Wait for sequencer ready to synchronize with driver
        start_item(req);

        //----------------
        // Randomize req using local fields
        if (!(req.randomize() with {

            req.reset_delay  == local::delay;
            req.reset_length == local::length;
            req.reset_length >= 1; 

        })) `uvm_fatal(get_name(), "Failed to randomize")

        //----------------
        // Send to driver through the sequencer
        finish_item(req);

        //----------------
        // Wait until request is completed
        get_response(rsp, req.get_transaction_id());

    endtask : body

endclass : reset_seq
