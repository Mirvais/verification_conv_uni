//=================================================================================================
// File: test_sram_walking_bits.svh
// Description:
//   Practical SRAM test:
//     - Small address window (e.g. 16 addresses)
//     - Deterministic patterns: 0, then walking-1 (and optional walking-0)
//     - Read back after each write (fixed latency=1 by default)
//=================================================================================================

class test_sram_walking_bits extends test_sram_base;

  `uvm_component_utils(test_sram_walking_bits)

  // Address window
  localparam int unsigned ADDR_COUNT = 16;

  // Start address (can change if you want)
  logic [10:0] m_base_addr;

  // Enable walking-0 phase (optional; keep simple default off)
  bit m_enable_walking0;

  function new(string name="test_sram_walking_bits", uvm_component parent=null);
    super.new(name, parent);
    m_base_addr        = 11'h040; // any aligned-ish region
    m_enable_walking0  = 1'b0;
  endfunction

  virtual function string base_test_tag();
    return "test_sram_walking_bits";
  endfunction

  virtual function void pre_env_build();
    super.pre_env_build();
    m_top_config.tb_mode = top_config::TB_MODE_SRAM;
  endfunction

  // Flow: single trial, deterministic
  virtual function void configure_flow();
    default_configure_flow();
    num_trials          = 1;
    sb_reset_each_trial = 1;
    settling_delay      = 20ns;
    w_seq_thread_count  = 1;
  endfunction

//==============================================================================================
// Coverage config
//==============================================================================================
virtual function void configure_coverage();
  coverage_component_sram cov;
  if (!uvm_config_db#(coverage_component_sram)::get(null, "", "coverage_handle_sram", cov)) begin
    `uvm_fatal(get_name(), "Cannot get coverage_handle_sram")
  end
  cov.enable_driver_intent_cov(1);
  cov.enable_pin_protocol_cov(0); 
endfunction

  // -------------------------
  // Writes: deterministic fixed_inputs list
  //   For each addr in window:
  //     write 0
  //     write (1<<0) .. (1<<31)
  //     optional: write ~(1<<k)
  // -------------------------
  virtual function void configure_wr_seq_randomization(seq_sram_write s);
    int unsigned idx;
    int unsigned n;
    logic [31:0] w;

    if (s == null) return;

    // Count writes
    n = ADDR_COUNT * (1 + 32 + (m_enable_walking0 ? 32 : 0));

    s.num_writes         = n;
    s.gap_cycles         = 0;

    s.skip_odd           = 1'b0;
    s.skip_even          = 1'b0;

    s.fixed_write_values = 1'b1;
    s.fixed_inputs       = new[n];

    idx = 0;

    for (int unsigned a = 0; a < ADDR_COUNT; a++) begin
      logic [10:0] addr;
      addr = m_base_addr + a[10:0];

      // Phase A: all zeros
      s.fixed_inputs[idx].addr  = addr;
      s.fixed_inputs[idx].wdata = 32'h0000_0000;
      idx++;

      // Phase B: walking-1
      for (int unsigned k = 0; k < 32; k++) begin
        w = 32'h1 << k;
        s.fixed_inputs[idx].addr  = addr;
        s.fixed_inputs[idx].wdata = w;
        idx++;
      end

      // Phase C: walking-0 (optional)
      if (m_enable_walking0) begin
        for (int unsigned k = 0; k < 32; k++) begin
          w = ~(32'h1 << k);
          s.fixed_inputs[idx].addr  = addr;
          s.fixed_inputs[idx].wdata = w;
          idx++;
        end
      end
    end

    // Keep ranges sane (not used in fixed mode)
    s.addr_min  = m_base_addr;
    s.addr_max  = m_base_addr + (ADDR_COUNT-1);
    s.wdata_min = 32'h0000_0000;
    s.wdata_max = 32'hFFFF_FFFF;

    // Writes use 0 latency in your driver model
    s.rd_latency_cycles_min = 0;
    s.rd_latency_cycles_max = 0;
  endfunction

  // Reads: mirror the same address sequence as writes (same count/order),
  // so scoreboard pairs each read with the most recent expected write for that addr.
  virtual function void configure_rd_seq_randomization(seq_sram_read s);
    if (s == null) return;

    // We want to read back after all writes; simplest is to sweep the same window many times.
    // Total reads = total writes (so every write has a corresponding read eventually).
    //
    // The seq_sram_read sweeps deterministically across [addr_min:addr_max] and wraps.
    // So set:
    //   range_sz = ADDR_COUNT
    //   num_reads = total_write_count
    //
    s.gap_cycles = 0;

    s.addr_min   = m_base_addr;
    s.addr_max   = m_base_addr + (ADDR_COUNT-1);

    s.num_reads  = ADDR_COUNT * (1 + 32 + (m_enable_walking0 ? 32 : 0));

    // Fixed latency = 1 (matches your calibrated sweep_all)
    s.rd_latency_cycles_min = 1;
    s.rd_latency_cycles_max = 1;
  endfunction

endclass : test_sram_walking_bits

