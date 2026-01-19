

class seq_ifm extends seq_base;

    `uvm_object_utils(seq_ifm)


    bit random_ifm = 1'b1;

    //-----------------
    // Configuration
    //-----------------
    int unsigned num_rows;

    //-----------------
    // ID queues for scoreboard
    //-----------------
    int unsigned ifm_write_ids[$];

    //-----------------
    // Configuration / State (IFM-specific)
    //-----------------
    int unsigned ifm_tx_count;

    // Window index (0,1,2,...) – used together with window_id_offset
    int unsigned window_index;

    /* Queue of transaction IDs used for window-ID generation
       - Holds ONLY tr_id values
       - Represents the sliding window over IFM transactions*/
    int unsigned win_q[$];



    //=================
    // Constructor
    //=================
    function new(string name = "seq_ifm");
        super.new(name);
        //-----------------
        window_id_offset = 0;
        num_rows         = 1;   // default: override in test if needed
    endfunction : new


    //=========================
    // Tag for printouts
    //=========================
    virtual function string seq_tag();
        return random_ifm ? "seq_ifm_rand" : "seq_ifm_file";
    endfunction : seq_tag

//=================================================================================================
// Helpers
//=================================================================================================

    //=========================
    // pre_run:
    //   - For FILE mode, ensure IFM arrays are loaded
    //=========================
    virtual task automatic pre_run();

        super.pre_run();
        //-----------------
        if (!random_ifm) begin
            load_arrays_if_needed();
        end

    endtask : pre_run


//=================================================================================================
// Write path
//=================================================================================================

    //=========================
    // Randomization hook
    //=========================
    virtual function void rand_write(
        ref apb_seq_item tr,
        logic [11:0]    a_addr,
        logic [31:0]    a_data
    );

        if (a_addr == IIN_ADDR) begin

            //-----------------
            // Always randomize (bytes + delays)
            //-----------------
            `TB_RAND_CHECK( tr.randomize() with {

                write     inside { 1 };
                addr      inside { a_addr };

                byte0 inside { [var0_min : var0_max] };
                byte1 inside { [var1_min : var1_max] };
                byte2 inside { [var2_min : var2_max] };
                byte3 inside { [var3_min : var3_max] };

                pre_tr_delay_wr inside { [pre_tr_delay_wr_min : pre_tr_delay_wr_max] };
                pre_tr_delay_rd inside { [pre_tr_delay_rd_min : pre_tr_delay_rd_max] };
                mid_tr_delay_wr inside { [mid_tr_delay_wr_min : mid_tr_delay_wr_max] };
                mid_tr_delay_rd inside { [mid_tr_delay_rd_min : mid_tr_delay_rd_max] };
            } )

            //-----------------
            // FILE mode: override data afterwards
            //-----------------
            if (!random_ifm) begin
                tr.wdata = a_data;

            end

        end else begin
            //-----------------
            // Non-IFM writes: deterministic base
            //-----------------
            super.rand_write(tr, a_addr, a_data);
        end

    endfunction : rand_write


    //=========================
    // Hook: IFM word provider
    //   - Default: 0 (RAND sequence ignores a_data for IFM)
    //=========================
    virtual function logic [31:0] get_next_file_based_word(
        int unsigned row_group_idx,
        int unsigned col
    );

        if (random_ifm) begin

            // For RANDOM IFM mode we don't care about a_data; rand_write()
            // randomizes the IFM bytes. Safe to return 0 here.
            return 32'd0;

        end else begin

            string tag;
            tag = seq_tag();
            //-----------------
            if (row_group_idx > 12) begin
                $display("[%s] row_group_idx=%0d out of range – driving 0",
                        tag, row_group_idx);
                return 32'd0;
            //-----------------
            end else begin
                return ifm_words_from_file[row_group_idx][col];
            end

        end

    endfunction : get_next_file_based_word


    //=========================
    // HELPER:
    /* Single IFM "row":
         - 28 IFM transactions driven to DUT via do_write()
         - get_next_file_based_word(row,col) -> a_data to rand_write()
         - win_q holds last 3 tr_ids: generates window-IDs from the queue */
    //=========================
    protected task automatic drive_single_ifm_row(int unsigned row_group_idx);

        int unsigned prev_q_size;
        int unsigned new_tr_id;
        string       tag;
        logic [31:0] ifm_word;
        tag = seq_tag();

        //-----------------
        for (int col = 0; col < IFM_ROW_SIZE; col++) begin

            // Ask child/base for IFM word (RAND child can ignore and randomize)
            ifm_word = get_next_file_based_word(row_group_idx, col);

            //-----------------
            // Remember queue size in the base sequence's IFM ID queue
            prev_q_size = ifm_write_ids.size();

            //-----------------
            do_write(IIN_ADDR, ifm_word);
            //-----------------
            ifm_tx_count++;
            //-----------------
            // Enforce a limit of 1 IFM id from the driver
            if (ifm_write_ids.size() != prev_q_size + 1) begin
                $display("[%s] IFM ID queue size mismatch row_grp=%0d col=%0d (before=%0d after=%0d)",
                         tag, row_group_idx, col, prev_q_size, ifm_write_ids.size());
                //-----------------
                continue;
            end
            //-----------------
            // Take the last pushed IFM tr_ID from the base queue
            new_tr_id = ifm_write_ids[ifm_write_ids.size()-1];
            //-----------------
            // Push the new transaction ID
            win_q.push_back(new_tr_id);
            //-----------------
            // Generate window-id from the *current* queue when size >= 3
            if (win_q.size() >= 3) begin
                make_window_id_from_queue();
            end
            //-----------------
            // Slide: keep only the last 3 IDs
            if (win_q.size() > 3) begin
                void'(win_q.pop_front());
                /* we just removed the oldest ID to slide window and dont care about return value
                so its cast as void to silence implicit VOID cast warnings */
            end
        end // for col

    endtask : drive_single_ifm_row



    //=========================
    // Helper: create a single window-id from the last 3 IDs in win_q
    //=========================
    protected function void make_window_id_from_queue();

        seq_ids seq_ids_m;
        //-----------------
        // requires a minimum 3-deep history
        if (win_q.size() < 3)
            return;
        //-----------------
        // creates a seq_ids object: defined by the *last* 3 tr_IDs
        seq_ids_m = seq_ids::type_id::create(
                  $sformatf("win_ids_%0d", window_id_offset + window_index));
        //-----------------
        /* This allocates an object that will carry:
                If IDs arrive: 360, 361, 362, 363, 364...You’ll generate windows:
                {360,361,362}
                {361,362,363}
                {362,363,364} etc.*/
        seq_ids_m.window_id   = window_id_offset + window_index;
        seq_ids_m.tr_id_word0 = win_q[win_q.size()-3];
        seq_ids_m.tr_id_word1 = win_q[win_q.size()-2];
        seq_ids_m.tr_id_word2 = win_q[win_q.size()-1];
        //-----------------
        // sends mapping to scoreboard through analysis port declared in p_sequencer
        p_sequencer.seq_ids_ap.write(seq_ids_m);
        //-----------------
        if (seq_has_tr_print) begin
            $display("   [%s] window_idx=%0d (global=%0d), tr_ids={%0d,%0d,%0d} time=%0t",
                     seq_tag(), window_index, seq_ids_m.window_id,
                     seq_ids_m.tr_id_word0, seq_ids_m.tr_id_word1, seq_ids_m.tr_id_word2, $time);
        end
        //-----------------
        window_index++;

    endfunction : make_window_id_from_queue


    //=========================
    // on_write_rsp:
    //   - Capture IFM write IDs for window-ID generation
    //=========================
    virtual function void on_write_rsp(apb_seq_item rsp);

        if (rsp.addr == IIN_ADDR) begin
            ifm_write_ids.push_back(rsp.tr_id);
        end

    endfunction : on_write_rsp


//=================================================================================================
// Run
//=================================================================================================

    //=========================
    // Main payload
    //=========================
    virtual task run_main();

        string tag;
        tag = seq_tag();

        //------------------
        ifm_tx_count = 0;
        window_index = 0;
        //------------------
        /* Generate x rows
                13 steps × 28 columns = 364 IFM transactions
                this will produce 338 ofms (26x26/2)*/
        for (int row = 0; row < num_rows; row++) begin
            win_q.delete();

            //-----------------
            if (seq_has_tr_print) begin
                $display("   [%s] ROW %0d start (time %0t)", tag, row, $time);
            end
            //-----------------
            drive_single_ifm_row(row);

        end

    endtask : run_main


endclass : seq_ifm