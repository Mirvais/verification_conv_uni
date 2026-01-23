package apb_tb_pkg;

    import uvm_pkg::*;
    `include "uvm_macros.svh"


    //==================  
    // IMPORTANT!!!
    // TODO: the order of these includes matters! (otherwise blabla not defined errors)
    //================== 
      
    `include "tb_utils.svh"  
    `include "read_from_file.sv"


    //==================
    // Reset agent 
    //==================
    `include "reset_config.svh"
    `include "reset_seq_item.svh"
    `include "reset_seq.svh"
    `include "reset_driver.svh"
    `include "reset_monitor.svh"
    `include "reset_agent.svh"


    //==================
    // Main module (MM) agent
    //==================  
    // mm_seq_item must come before mm_monitor (mm_monitor creates mm_seq_item)
    `include "mm_seq_item.svh"
    `include "mm_config.svh"
    `include "mm_monitor.svh"

    `include "mm_agent.svh"


    //==================
    // APB agent 
    //==================
    `include "apb_config.svh"
    `include "apb_seq_item.svh"
    `include "apb_generic_seq.svh"
    `include "seq_ids.svh"
    `include "apb_sequencer.svh"
    `include "apb_driver.svh"
    `include "apb_monitor.svh"
    `include "apb_agent.svh"
    `include "coverage_component.svh"

    //==================
    // SRAM agent
    //==================
    `include "sram_config.svh"
    `include "sram_seq_item.svh"
    `include "sram_sequencer.svh"
    `include "sram_driver.svh"
    `include "sram_monitor.svh"
    `include "sram_agent.svh"
    `include "sram_scoreboard.svh"
    `include "seq_sram_base.svh"
    `include "seq_sram_write.svh"
    `include "seq_sram_read.svh"
    `include "coverage_component_sram.svh"


    //==================
    // GEO reference models
    // (scoreboard uses these types)
    //==================
    `include "reference_model.svh"


    //==================
    // TB env + scoreboard
    // (env uses scoreboard, configs; scoreboard now sees seq_ids + reference_model)
    //==================
    `include "top_config.svh"
    `include "scoreboard.svh"
    `include "tb_env.svh"
    
    //==================
    // Seq IDs + base / derived seqs
    // (scoreboard uses seq_ids, seqs use base, etc.)
    //==================

    `include "seq_base.svh"
    `include "seq_apb_read.svh"
    `include "seq_kernel.svh"
    `include "seq_ifm.svh"


    //==================
    // Tests
    //==================
    `include "test_base.svh"
    `include "test_conv_base.svh"
    `include "test_two_window.svh"
    `include "test_tr_delays.svh"
    //`include "test_reset_signal.svh"

    `include "test_FSM_rst_state.svh"
    `include "test_sram_base.svh"
    //`include "test_sram_smoke.svh"
    `include "test_sram_sweep_all.sv"
    `include "test_sram_corner_cases.svh"
    `include "test_sram_walking_bits.svh"


endpackage : apb_tb_pkg
