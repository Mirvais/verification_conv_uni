//==============================================================================
// Reference Model
//   - Provides expected OFM for scoreboard comparisons
//   - Supports two kernel sources:
//       (1) File kernel (preloaded by sequences into WA_from_file/WB_from_file/WC_from_file)
//       (2) Random kernel (captured from DUT programming via scoreboard and injected)
//   - NOTE: random_kernel mode is configured once (top_config.random_kernel) and does not change at runtime.
//==============================================================================


//==============================================================================
// Base reference model API
//==============================================================================

class reference_model extends uvm_object;

    function new(string name = "reference_model");
        super.new(name);
    endfunction : new


    //-----------------
    // Legacy hook (kept for compatibility)
    //-----------------
    virtual task load_from_file();
    endtask : load_from_file


    //-----------------
    virtual function void start_frame();
    endfunction : start_frame


    //-----------------
    // Kernel source mode flag (mirrors top_config.random_kernel)
    //-----------------
    virtual function void set_ref_model_random_flag(bit value);
    endfunction : set_ref_model_random_flag


    //-----------------
    // Inject kernel as DUT receives it (WA/WB/WC packed words)
    //-----------------
    virtual function void set_kernel_words(
        logic [31:0] wa_word,
        logic [31:0] wb_word,
        logic [31:0] wc_word
    );
    endfunction : set_kernel_words


    //-----------------
    virtual function bit has_kernel();
        return 1'b0;
    endfunction : has_kernel


    //-----------------
    // Full-frame API (not used by 2-window model)
    //-----------------
    virtual function logic [31:0] expected_output(int unsigned idx);
        expected_output = '0;
    endfunction : expected_output


    //-----------------
    // 2-window API (override in conv_two_window_model)
    //-----------------
    virtual function logic [31:0] exp_two_words_concatenated(apb_seq_item trs[$]);
        exp_two_words_concatenated = '0;
    endfunction : exp_two_words_concatenated

endclass : reference_model



//==============================================================================
// 2-window stream-based model
//  - Uses kernel from file (S_kernel) when random_kernel=0
//  - Uses injected kernel when random_kernel=1
//  - IFM comes from 3 APB write transactions (trs[0..2].wdata)
//  - Builds two overlapping 3x3 windows out of 12 IFM bytes
//  - Computes two dot products and returns {top[15:0], bot[15:0]}
//==============================================================================

class conv_two_window_model extends reference_model;

    `uvm_object_utils(conv_two_window_model)


    //==============================================================================
    // Stored kernel state
    //==============================================================================

    int S_kernel [0:K-1][0:K-1];  // 3x3 weights

    bit golden_loaded;            // file-kernel unpacked into S_kernel[][]
    bit kernel_flip_col_row_major;

    logic [31:0] kernel_wa;
    logic [31:0] kernel_wb;
    logic [31:0] kernel_wc;

    bit random_kernel;            // mirrors top_config.random_kernel
    bit random_kernel_ready;      // asserted only when injected kernel is ready


    //==============================================================================
    // Constructor
    //==============================================================================

    function new(string name = "conv_two_window_model");
        super.new(name);

        golden_loaded         = 1'b0;
        random_kernel         = 1'b0;
        random_kernel_ready   = 1'b0;

        kernel_wa = '0;
        kernel_wb = '0;
        kernel_wc = '0;

        kernel_flip_col_row_major = 1'b1;
    endfunction : new



    //==============================================================================
    // Mode control (set once by scoreboard build/reset)
    //==============================================================================

    virtual function void set_ref_model_random_flag(bit value);

        random_kernel = value;

        $display("   [REF_MODEL] set_ref_model_random_flag(random_kernel)=%0b time=%0t",
                 random_kernel, $time);

    endfunction : set_ref_model_random_flag



    //==============================================================================
    // Kernel injection path (RANDOM kernel mode)
    //==============================================================================

    virtual function void set_kernel_words(
        logic [31:0] wa_word,
        logic [31:0] wb_word,
        logic [31:0] wc_word
    );

        kernel_wa = wa_word;
        kernel_wb = wb_word;
        kernel_wc = wc_word;

        unpack_kernel_words_into_matrix(kernel_wa, kernel_wb, kernel_wc);

        random_kernel_ready = 1'b1;
        golden_loaded       = 1'b1;   // S_kernel[][] is now valid (regardless of source)

        $display("   [REF_MODEL] kernel injected time=%0t", $time);
        $display("   [REF_MODEL]   WA=0x%08h WB=0x%08h WC=0x%08h",
                 kernel_wa, kernel_wb, kernel_wc);
        $display("   [REF_MODEL]   S_kernel:");
        $display("   [REF_MODEL]     [%0d %0d %0d]",
                 S_kernel[0][0], S_kernel[0][1], S_kernel[0][2]);
        $display("   [REF_MODEL]     [%0d %0d %0d]",
                 S_kernel[1][0], S_kernel[1][1], S_kernel[1][2]);
        $display("   [REF_MODEL]     [%0d %0d %0d]",
                 S_kernel[2][0], S_kernel[2][1], S_kernel[2][2]);

    endfunction : set_kernel_words



    //==============================================================================
    // Kernel availability query
    //==============================================================================

    virtual function bit has_kernel();

        bit ret;
        ret = random_kernel ? random_kernel_ready : golden_loaded;
        return ret;

    endfunction : has_kernel



    //==============================================================================
    // EXACT inverse of pack_kernel_words()
    //   WA = (S[0][0]<<16) + (S[0][1]<<8) + S[0][2];
    //   WB = (S[1][0]<<16) + (S[1][1]<<8) + S[1][2];
    //   WC = (S[2][0]<<16) + (S[2][1]<<8) + S[2][2];
    //==============================================================================

    protected function void unpack_kernel_words_into_matrix(
        input int wa,
        input int wb,
        input int wc
    );

        S_kernel[0][0] = wa[23:16];
        S_kernel[0][1] = wa[15:8];
        S_kernel[0][2] = wa[7:0];

        S_kernel[1][0] = wb[23:16];
        S_kernel[1][1] = wb[15:8];
        S_kernel[1][2] = wb[7:0];

        S_kernel[2][0] = wc[23:16];
        S_kernel[2][1] = wc[15:8];
        S_kernel[2][2] = wc[7:0];

    endfunction : unpack_kernel_words_into_matrix



    //==============================================================================
    // Kernel readiness (FILE mode)
    //   - No file I/O here
    //   - Assumes WA_from_file/WB_from_file/WC_from_file were already loaded by sequences
    //==============================================================================

    protected function void ensure_file_kernel_ready();

        //-----------------
        if (golden_loaded)
            return;
        //-----------------
        unpack_kernel_words_into_matrix(WA_from_file, WB_from_file, WC_from_file);
        //-----------------
        golden_loaded = 1'b1;
        //-----------------
        $display("   [REF_MODEL] ensure_file_kernel_ready kernel time=%0t", $time);
        $display("   [REF_MODEL]   WA_from_file=0x%08h WB_from_file=0x%08h WC_from_file=0x%08h",
                 WA_from_file, WB_from_file, WC_from_file);
        $display("   [REF_MODEL]   S_kernel:");
        $display("   [REF_MODEL]     [%0d %0d %0d]",
                 S_kernel[0][0], S_kernel[0][1], S_kernel[0][2]);
        $display("   [REF_MODEL]     [%0d %0d %0d]",
                 S_kernel[1][0], S_kernel[1][1], S_kernel[1][2]);
        $display("   [REF_MODEL]     [%0d %0d %0d]",
                 S_kernel[2][0], S_kernel[2][1], S_kernel[2][2]);

    endfunction : ensure_file_kernel_ready



    //==============================================================================
    // Per-frame hook (currently unused)
    //==============================================================================

    virtual function void start_frame();
        // Nothing to reset yet
    endfunction : start_frame



    //==============================================================================
    // Helper: flatten S_kernel into 9-element queue (row-major)
    //==============================================================================

    protected function void build_kernel_stream_row_major(output int ker_q[$]);

        ker_q.delete();

        for (int row = 0; row < K; row++) begin
            for (int col = 0; col < K; col++) begin
                ker_q.push_back(S_kernel[row][col]);
            end
        end

    endfunction : build_kernel_stream_row_major



    //==============================================================================
    // Helper: flatten S_kernel into 9-element queue (column-major)
    //==============================================================================

    protected function void build_kernel_stream_col_major(output int ker_q[$]);

        ker_q.delete();

        for (int col = 0; col < K; col++) begin
            for (int row = 0; row < K; row++) begin
                ker_q.push_back(S_kernel[row][col]);
            end
        end

    endfunction : build_kernel_stream_col_major



    //==============================================================================
    // Unified helper: choose row/column order by flag
    //==============================================================================

    protected function void build_kernel_stream(output int ker_q[$]);

        if (kernel_flip_col_row_major) begin
            build_kernel_stream_col_major(ker_q);
        end
        else begin
            build_kernel_stream_row_major(ker_q);
        end

    endfunction : build_kernel_stream



    //==============================================================================
    // Helper: from 12-byte IFM stream → two 9-element window streams
    //==============================================================================

    protected function void build_window_streams(
        const ref int pix_q[$],
        output int    win1_q[$],
        output int    win2_q[$]
    );

        win1_q.delete();
        win2_q.delete();

        if (pix_q.size() < 12) begin
            return;
        end

        for (int i = 0; i < 9; i++) begin
            int row   = i / 3;
            int col   = i % 3;

            int base0 = row*4 + col;
            int base1 = base0 + 1;

            win1_q.push_back(pix_q[base0]);
            win2_q.push_back(pix_q[base1]);
        end

    endfunction : build_window_streams



    //==============================================================================
    // Helper: dot product of two length-9 integer streams
    //==============================================================================

    protected function int dot_product_9(
        const ref int a_q[$],
        const ref int b_q[$]
    );

        int acc;
        acc = 0;

        for (int i = 0; i < 9; i++) begin
            acc += a_q[i] * b_q[i];
        end

        return acc;

    endfunction : dot_product_9



    //==============================================================================
    // Helper: compute OFM word from streams (with 16-bit saturation)
    //==============================================================================

    protected function logic [31:0] ref_model_exp_out_both(
        const ref int ker_q[$],
        const ref int win1_q[$],
        const ref int win2_q[$]
    );

        int          sum_top;
        int          sum_bot;
        logic [15:0] top16;
        logic [15:0] bot16;
        logic [31:0] word;

        sum_top = dot_product_9(ker_q, win1_q);
        sum_bot = dot_product_9(ker_q, win2_q);

        if (sum_top > 16'hFFFF) sum_top = 16'hFFFF;
        if (sum_bot > 16'hFFFF) sum_bot = 16'hFFFF;
        if (sum_top < 0)        sum_top = 0;
        if (sum_bot < 0)        sum_bot = 0;

        top16 = sum_top[15:0];
        bot16 = sum_bot[15:0];

        word  = {top16, bot16};
        return word;

    endfunction : ref_model_exp_out_both



    //==============================================================================
    // Main 2-window API used by the scoreboard
    //==============================================================================

    virtual function logic [31:0] exp_two_words_concatenated(apb_seq_item trs[$]);

        logic [31:0] a, b, c;
        bit   [7:0]  a0, a1, a2, a3;
        bit   [7:0]  b0, b1, b2, b3;
        bit   [7:0]  c0, c1, c2, c3;

        int          pix_q[$];
        int          ker_q[$];
        int          win1_q[$];
        int          win2_q[$];

        logic [31:0] result;

        result = '0;

        //-----------------
        if (trs.size() != 3) begin
            `uvm_warning(
                get_name(),
                $sformatf("exp_two_words_concatenated: trs.size()=%0d (expected 3) – returning 0", trs.size())
            )
            return result;
        end


        //-----------------
        // Ensure kernel is ready (mode is configured once; no runtime mode-switch logic here)
        //-----------------
        if (!random_kernel) begin
            ensure_file_kernel_ready();
        end

        if (!has_kernel()) begin
            `uvm_fatal(
                get_name(),
                $sformatf("Kernel not ready: random_kernel=%0b random_kernel_ready=%0b golden_loaded=%0b",
                          random_kernel, random_kernel_ready, golden_loaded)
            )
            return '0;
        end


        //-----------------
        // Extract the three 32-bit IFM words
        //-----------------
        a = trs[0].wdata;
        b = trs[1].wdata;
        c = trs[2].wdata;

        {a0, a1, a2, a3} = a;
        {b0, b1, b2, b3} = b;
        {c0, c1, c2, c3} = c;

        pix_q.delete();

        pix_q.push_back(int'(a0));
        pix_q.push_back(int'(a1));
        pix_q.push_back(int'(a2));
        pix_q.push_back(int'(a3));

        pix_q.push_back(int'(b0));
        pix_q.push_back(int'(b1));
        pix_q.push_back(int'(b2));
        pix_q.push_back(int'(b3));

        pix_q.push_back(int'(c0));
        pix_q.push_back(int'(c1));
        pix_q.push_back(int'(c2));
        pix_q.push_back(int'(c3));


        //-----------------
        // Build kernel + windows
        //-----------------
        build_kernel_stream(ker_q);
        build_window_streams(pix_q, win1_q, win2_q);

        if (ker_q.size() < 9 || win1_q.size() < 9 || win2_q.size() < 9) begin
            `uvm_warning(
                get_name(),
                "exp_two_words_concatenated: one of the streams is too short – returning 0"
            )
            return '0;
        end


        //-----------------
        result = ref_model_exp_out_both(ker_q, win1_q, win2_q);
        return result;

    endfunction : exp_two_words_concatenated

endclass : conv_two_window_model
