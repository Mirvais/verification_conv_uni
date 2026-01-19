//==============================================================================
// OFM window → IFM transaction ID mapping
//------------------------------------------------------------------------------
// Purpose:
//   For each OFM word (window_id), we have exactly 3 IFM APB write transactions
//   that carry the 12 IFM bytes used by the DUT to compute that OFM word.
//==============================================================================

class seq_ids extends uvm_object;

    `uvm_object_utils(seq_ids)


    //-----------------
    // Fields
    //-----------------

    // Unique ID of the OFM word / window (0, 1, 2, ...)
    int unsigned window_id;

    // APB transaction IDs of the 3 IFM words for this window
    int unsigned tr_id_word0;
    int unsigned tr_id_word1;
    int unsigned tr_id_word2;



    //=================
    // Constructor
    //=================
    function new(string name = "seq_ids");
        super.new(name);
        window_id   = '0;
        tr_id_word0 = '0;
        tr_id_word1 = '0;
        tr_id_word2 = '0;
    endfunction : new



    //=================
    // Optional: pretty-print
    //=================
    function string convert2string();
        return $sformatf("window_id=%0d tr_ids={%0d,%0d,%0d}",
                         window_id,
                         tr_id_word0,
                         tr_id_word1,
                         tr_id_word2);
    endfunction : convert2string



endclass : seq_ids
