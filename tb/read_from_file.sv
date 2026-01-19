//==============================================================================
// Golden data loader + local packing (file-based reference)
//   - Loads IFM, kernel, OFM from stimuli/*.h
//   - Builds packed kernel words (WA/WB/WC) with selectable row/col-major
//   - Builds packed IFM words as in sequence_conv.write_ifm
//==============================================================================


//   0 -> row-major 
//   1 -> column-major
bit kernel_flip_col_row_major = 1'b0;

//==============================================================================
// GLOBAL DATA ARRAYS
//==============================================================================

// Optional
int frame_from_file        [0:F-1][0:F-1];   // 28x28 IFM
int S_kernel_from_file     [0:K-1][0:K-1];   // 3x3 kernel
int expected_ofm_from_file [0:R-1][0:R-1];   // 26x26 OFM

int WA_from_file;
int WB_from_file;
int WC_from_file;

int ifm_words_from_file [0:12][0:27];

/*- Packed kernel words
  Row-major mode (default) matches sequence_conv.write_kernel:
    WA = {S_kernel[0][0], S_kernel[0][1], S_kernel[0][2]}
    WB = {S_kernel[1][0], S_kernel[1][1], S_kernel[1][2]}
    WC = {S_kernel[2][0], S_kernel[2][1], S_kernel[2][2]}

  Col-major mode (optional) reinterprets 3x3 as columns:
    WA = {S_kernel[0][0], S_kernel[1][0], S_kernel[2][0]}
    WB = {S_kernel[0][1], S_kernel[1][1], S_kernel[2][1]}
    WC = {S_kernel[0][2], S_kernel[1][2], S_kernel[2][2]}
------------------------------------------------------------
- Packed IFM words (same as sequence_conv.write_ifm)

  for (j = 0; j < 13; j++)
    for (i = 0; i < 28; i++) {
      p0 = frame[0 + j*2][i];
      p1 = frame[1 + j*2][i];
      p2 = frame[2 + j*2][i];
      p3 = frame[3 + j*2][i];
      word = {p0,p1,p2,p3};
    }
------------------------------------------------------------
- ifm_words_from_file[j][i] = packed word for group j, column i*/



//==============================================================================
// Helper: pack kernel → WA/WB/WC, controlled by kernel_flip_col_row_major
//==============================================================================

task automatic pack_kernel_words(input int S_kernel [0:2][0:2]);

    //-----------------
    // Row-major packing (default, original behavior)
    //-----------------
        WA_from_file =
            (S_kernel[0][0] << 16) +
            (S_kernel[0][1] <<  8) +
             S_kernel[0][2];

        WB_from_file =
            (S_kernel[1][0] << 16) +
            (S_kernel[1][1] <<  8) +
             S_kernel[1][2];

        WC_from_file =
            (S_kernel[2][0] << 16) +
            (S_kernel[2][1] <<  8) +
             S_kernel[2][2];

endtask : pack_kernel_words

//==============================================================================
// Standalone wrapper: load + pack into globals
//==============================================================================

task automatic load_arrays_from_file();

    load_arrays_from_file_with_arg(
        frame_from_file,
        S_kernel_from_file,
        expected_ofm_from_file
    );

endtask : load_arrays_from_file

//==============================================================================
// Standalone task: load + pack
//==============================================================================


task automatic load_arrays_from_file_with_arg (
    output int frame        [0:27][0:27],   // 28x28 IFM
    output int S_kernel     [0:2][0:2],     // 3x3 kernel
    output int expected_ofm [0:25][0:25]    // 26x26 OFM
);

    int    fd_ifm0, fd_ker0, fd_ofm0;
    int    value, idx;
    string line;



    //-----------------
    // IFM: stimuli/ifm0.h -> frame[row][col]
    //-----------------
    fd_ifm0 = $fopen("stimuli/ifm0.h", "r");
    if (!fd_ifm0) $fatal("Cannot open stimuli/ifm0.h");

    idx = 0;
    while (!$feof(fd_ifm0) && idx < F*F) begin
        void'($fgets(line, fd_ifm0));
        if ($sscanf(line, "%d", value) == 1) begin
            int row = idx / F;
            int col = idx % F;
            frame[row][col] = value;
            idx++;
        end
    end
    $fclose(fd_ifm0);



    //-----------------
    // Kernel: stimuli/w0.h -> S_kernel[row][col]
    //-----------------
    fd_ker0 = $fopen("stimuli/w0.h", "r");
    if (!fd_ker0) $fatal("Cannot open stimuli/w0.h");

    idx = 0;
    while (!$feof(fd_ker0) && idx < K*K) begin
        void'($fgets(line, fd_ker0));
        if ($sscanf(line, "%d", value) == 1) begin
            int row = idx / K;
            int col = idx % K;
            S_kernel[row][col] = value;
            idx++;
        end
    end
    $fclose(fd_ker0);



    //-----------------
    // OFM: stimuli/ofm0.h -> expected_ofm[row][col]
    //-----------------
    fd_ofm0 = $fopen("stimuli/ofm0.h", "r");
    if (!fd_ofm0) $fatal("Cannot open stimuli/ofm0.h");

    idx = 0;
    while (!$feof(fd_ofm0) && idx < R*R) begin
        void'($fgets(line, fd_ofm0));
        if ($sscanf(line, "%d", value) == 1) begin
            int row = idx / R;
            int col = idx % R;
            expected_ofm[row][col] = value;
            idx++;
        end
    end
    $fclose(fd_ofm0);



    //-----------------
    // Local packing: kernel → WA/WB/WC
    //   Controlled by kernel_flip_col_row_major
    //-----------------
    pack_kernel_words(S_kernel);


    //-----------------
    // Local packing: IFM → ifm_words_from_file[j][i]
    //   Same as sequence_conv.write_ifm
    //-----------------
    for (int j = 0; j < 13; j++) begin
        for (int i = 0; i < 28; i++) begin

            int p0, p1, p2, p3;
            int word;

            p0 = frame[0 + j*2][i];
            p1 = frame[1 + j*2][i];
            p2 = frame[2 + j*2][i];
            p3 = frame[3 + j*2][i];

            word = (p0 << 24) |
                   (p1 << 16) |
                   (p2 <<  8) |
                    p3;

            ifm_words_from_file[j][i] = word;

        end
    end

endtask : load_arrays_from_file_with_arg
