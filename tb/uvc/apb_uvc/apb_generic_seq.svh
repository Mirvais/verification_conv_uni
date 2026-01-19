/*==============================================================================
  Base APB sequence

  Produces a single `apb_seq_item` (random by default), sends it to the driver
  and waits for the response.
  It’s there so the APB agent is a complete, reusable APB VIP block even if your current project tests don’t use it.
==============================================================================*/

class apb_generic_seq extends uvm_sequence #(apb_seq_item);


    //===============
    // Factory registration
    //===============
    `uvm_object_utils(apb_generic_seq)

    //===============
    // Members
    //===============
    // Config handle so we can see has_print_transactions
    apb_config m_apb_config;

    //===============
    // Constructor
    //===============
    function new(string name = "apb_generic_seq");

        super.new(name);

    endfunction : new


    //===============
    // Body
    //===============
     virtual task body();

        apb_seq_item req;
        apb_seq_item rsp;


        //-----------------
        // Lazily pull m_apb_config once (if available)
        //-----------------
        if (m_apb_config == null) begin
            uvm_sequencer_base seqr = get_sequencer(); // parent sequencer (component)

            if (seqr != null) begin
                void'(uvm_config_db#(apb_config)::get(
                          seqr,          // context = sequencer (child of apb_agent)
                          "",            // empty relative path
                          "m_apb_config",  // same field name agent used
                          m_apb_config
                      ));
                // If this fails, m_apb_config stays null → prints will simply stay off.
            end
        end

        //-----------------
        // Create request
        //-----------------
        req = apb_seq_item::type_id::create("req");

        start_item(req); //blocks until driver is ready

        
        // You can constrain here if you want a specific access
        if (!req.randomize()) begin
            `uvm_fatal(get_name(), "Failed to randomize APB request")
        end else begin
            $display("broooo Item randomized a second time");
        end

        finish_item(req); // done prepareing item drive can now consume

        //-----------------
        // Wait for driver response
        //-----------------
        get_response(rsp, req.get_transaction_id());


         if (m_apb_config != null && m_apb_config.apb_has_print_transactions) begin

            $display("[%0t] %s APB response: write=%0d addr=0x%0h wdata=0x%0h rdata=0x%0h error=%0b",
                    $time, get_name(),
                    rsp.write, rsp.addr, rsp.wdata, rsp.rdata, rsp.error);
            /*`uvm_info(
                get_name(),
                $sformatf("APB response: write=%0d addr=0x%0h wdata=0x%0h rdata=0x%0h error=%0b",
                        rsp.write, rsp.addr, rsp.wdata, rsp.rdata, rsp.error),
                UVM_LOW
            )*/
        end

    endtask : body 

endclass : apb_generic_seq