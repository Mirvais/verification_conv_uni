`ifndef COVERAGE_COMPONENT_SRAM_SVH
`define COVERAGE_COMPONENT_SRAM_SVH


class coverage_component_sram extends uvm_component;

  `uvm_component_utils(coverage_component_sram)

  // config / vif
  protected sram_config     m_cfg;
  protected virtual sram_if m_vif;

  // enables
  protected bit m_en_driver_intent_cov = 1'b1;
  protected bit m_en_pin_protocol_cov  = 1'b1;

  // driver analysis hookup
  uvm_analysis_imp #(sram_seq_item, coverage_component_sram) m_drv_imp;

  typedef enum int unsigned { OP_WRITE=0, OP_READ=1, OP_ILLEGAL=2 } op_kind_e;

  typedef enum int unsigned {
    PAT_OTHER=0,
    PAT_ALL0, PAT_ALL1, PAT_LSB1, PAT_MSB1,
    PAT_AAAA, PAT_5555, PAT_00FF00FF, PAT_FF00FF00,
    PAT_DEADBEEF, PAT_CAFEBABE
  } pat_e;

  //========================
  // Covergroups (instance-style)
  //========================
  covergroup m_cg_driver_intent with function sample(sram_seq_item tr);
    option.per_instance = 1;

    cp_op: coverpoint tr.is_write { bins WRITE={1}; bins READ={0}; }

    cp_addr_parity: coverpoint tr.addr[0] { bins EVEN={0}; bins ODD={1}; }

    cp_addr_blk: coverpoint tr.addr {
      bins BLK0 = {[11'd0   : 11'd255]};
      bins BLK1 = {[11'd256 : 11'd511]};
      bins BLK2 = {[11'd512 : 11'd767]};
      bins BLK3 = {[11'd768 : 11'd1023]};
      bins BLK4 = {[11'd1024: 11'd1279]};
      bins BLK5 = {[11'd1280: 11'd1535]};
      bins BLK6 = {[11'd1536: 11'd1791]};
      bins BLK7 = {[11'd1792: 11'd2047]};
    }

    cp_lat_cfg: coverpoint tr.rd_latency_cycles iff (tr.is_write==0) {
      bins L0_5  = {[0:5]};
      bins L1    = {1};
      bins L6_31 = {[6:31]};
    }

    cp_wpat: coverpoint classify_pattern(tr.wdata) iff (tr.is_write==1) {
      bins ALL0      = {PAT_ALL0};
      bins ALL1      = {PAT_ALL1};
      bins LSB1      = {PAT_LSB1};
      bins MSB1      = {PAT_MSB1};
      bins AAAA      = {PAT_AAAA};
      bins P5555     = {PAT_5555};
      bins P00FF00FF = {PAT_00FF00FF};
      bins PFF00FF00 = {PAT_FF00FF00};
      bins DEAD_BEEF = {PAT_DEADBEEF};
      bins CAFE_BABE = {PAT_CAFEBABE};
      bins OTHER     = {PAT_OTHER};
    }

    cx_read_lat: cross cp_op, cp_lat_cfg;

  endgroup

  covergroup m_cg_pin_protocol with function sample(
    op_kind_e opk, logic writen, logic [10:0] addr, logic [31:0] wdata, logic [31:0] rdata, logic ready
  );
    option.per_instance = 1;

    cp_writen_4s: coverpoint writen { bins W0={1'b0}; bins W1={1'b1}; bins WX={1'bx}; bins WZ={1'bz}; }
    cp_op_kind:   coverpoint opk    { bins WRITE={OP_WRITE}; bins READ={OP_READ}; bins ILLEGAL={OP_ILLEGAL}; }
    cp_ready:     coverpoint ready  { bins R0={1'b0}; bins R1={1'b1}; bins RX={1'bx}; bins RZ={1'bz}; }

    cp_addr_unknown: coverpoint int'($isunknown(addr)) { bins KNOWN={0}; bins HAS_XZ={1}; }
    cp_wdata_unknown_on_wr: coverpoint int'($isunknown(wdata)) iff (opk==OP_WRITE) { bins KNOWN={0}; bins HAS_XZ={1}; }
    cp_rdata_unknown_on_rd: coverpoint int'($isunknown(rdata)) iff (opk==OP_READ)  { bins KNOWN={0}; bins HAS_XZ={1}; }

    cx_op_ready: cross cp_op_kind, cp_ready;
  endgroup

  function new(string name="coverage_component_sram", uvm_component parent=null);
    super.new(name, parent);
    m_drv_imp = new("m_drv_imp", this);
    m_cg_driver_intent = new();
    m_cg_pin_protocol  = new();
  endfunction

  function void enable_driver_intent_cov(bit en);
    m_en_driver_intent_cov = en;
  endfunction

  function void enable_pin_protocol_cov(bit en);
    m_en_pin_protocol_cov = en;
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (!uvm_config_db#(sram_config)::get(this, "", "sram_config", m_cfg))
      `uvm_fatal(get_name(), "Cannot find sram_config for coverage_component_sram (key=\"sram_config\")")

    if (m_cfg == null || m_cfg.m_vif == null)
      `uvm_fatal(get_name(), "sram_config or sram_config.m_vif is null in coverage_component_sram")

    m_vif = m_cfg.m_vif;

    if (!m_cfg.signal_active_state.exists("WRITEn"))
      `uvm_fatal(get_name(), "sram_config.signal_active_state[\"WRITEn\"] missing!")
  endfunction

  protected function automatic op_kind_e decode_pin_op(logic writen);
    logic wen_active;
    wen_active = m_cfg.signal_active_state["WRITEn"]; // expected 0
    if ($isunknown(writen)) return OP_ILLEGAL;
    if (writen === wen_active) return OP_WRITE;
    return OP_READ;
  endfunction

  protected function automatic pat_e classify_pattern(logic [31:0] w);
    if ($isunknown(w)) return PAT_OTHER;
    unique case (w)
      32'h0000_0000: return PAT_ALL0;
      32'hFFFF_FFFF: return PAT_ALL1;
      32'h0000_0001: return PAT_LSB1;
      32'h8000_0000: return PAT_MSB1;
      32'hAAAA_AAAA: return PAT_AAAA;
      32'h5555_5555: return PAT_5555;
      32'h00FF_00FF: return PAT_00FF00FF;
      32'hFF00_FF00: return PAT_FF00FF00;
      32'hDEAD_BEEF: return PAT_DEADBEEF;
      32'hCAFE_BABE: return PAT_CAFEBABE;
      default:       return PAT_OTHER;
    endcase
  endfunction



  function void write(sram_seq_item tr);
    if (!m_en_driver_intent_cov) return;
    if (tr == null) return;
    m_cg_driver_intent.sample(tr);
  endfunction

  task run_phase(uvm_phase phase);
    op_kind_e opk;
    super.run_phase(phase);

    forever begin
      @(m_vif.cb_mon);
      if (!m_en_pin_protocol_cov) continue;

      opk = decode_pin_op(m_vif.cb_mon.WRITEn);

      m_cg_pin_protocol.sample(
        opk,
        m_vif.cb_mon.WRITEn,
        m_vif.cb_mon.ADDR,
        m_vif.cb_mon.WDATA,
        m_vif.cb_mon.RDATA,
        m_vif.cb_mon.READY
      );
    end
  endtask

endclass : coverage_component_sram

`endif

