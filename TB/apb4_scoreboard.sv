// Scoreboard: holds the expected registers (reference model) and checks results
class apb4_scoreboard;
  mailbox #(apb4_transaction) mon2scb;
  apb4_coverage cov;
  bit [31:0] exp_reg [4];      // reference model
  int checked = 0, passed = 0, failed = 0;
  bit verbose = 1;             // 1 = detailed print for every transfer

  function new(mailbox #(apb4_transaction) mon2scb);
    this.mon2scb = mon2scb;
    cov = new();
    reset();
  endfunction

  function void reset();
    foreach (exp_reg[i]) exp_reg[i] = 0;
  endfunction

  function void check(apb4_transaction t);
    bit valid, e_err, master_bus_ok, slave_ok, master_rsp_ok, ok;
    bit [31:0] e_rdata, old_val;
    int e_waits, idx;
    string kind;

    // ---- Expected behaviour ----
    valid   = t.addr inside {8'h00, 8'h04, 8'h08, 8'h0C};
    idx     = int'(t.addr[3:2]);
    e_waits = (t.addr == 8'h08) ? 2 : 0;
    e_err   = !valid || (t.write && t.addr == 8'h0C && !t.prot[0]);
    e_rdata = (!t.write && valid) ? exp_reg[idx] : 32'h0;
    old_val = exp_reg[idx];
    if (t.write && !e_err)
      for (int b = 0; b < 4; b++)
        if (t.strb[b]) exp_reg[idx][8*b +: 8] = t.wdata[8*b +: 8];

    // ---- Three checks ----
    master_bus_ok = (t.p_write === t.write) && (t.p_addr === t.addr) && (t.p_prot === t.prot)
                    && (t.p_strb === (t.write ? t.strb : 4'h0))
                    && (!t.write || t.p_wdata === t.wdata);
    slave_ok      = (t.s_err === e_err) && (t.waits == e_waits)
                    && (t.write || t.s_rdata === e_rdata);
    master_rsp_ok = (t.m_err === t.s_err) && (t.write || t.m_rdata === t.s_rdata);
    ok = master_bus_ok && slave_ok && master_rsp_ok;

    checked++;
    if (ok) passed++; else failed++;

    // ---- Print ----
    if (verbose || !ok) begin
      kind = t.write ? "WRITE" : "READ ";
      $display("\n---------------- TRANSFER %0d  (time %0t) ----------------", checked, $time);
      $display("  COMMAND GIVEN : %s addr=0x%h wdata=0x%h strb=%b prot=%b",
               kind, t.addr, t.wdata, t.strb, t.prot);
      $display("  MASTER OUTPUT : PWRITE=%b PADDR=0x%h PWDATA=0x%h PSTRB=%b PPROT=%b",
               t.p_write, t.p_addr, t.p_wdata, t.p_strb, t.p_prot);
      $display("  SLAVE OUTPUT  : PRDATA=0x%h PSLVERR=%b wait_states=%0d", t.s_rdata, t.s_err, t.waits);
      $display("  MASTER RESULT : rsp_rdata=0x%h rsp_err=%b", t.m_rdata, t.m_err);
      $display("  EXPECTED      : PRDATA=0x%h PSLVERR=%b wait_states=%0d", e_rdata, e_err, e_waits);
      if (t.write && valid)
        $display("  REGISTER      : reg[%0d] 0x%h -> 0x%h", idx, old_val, exp_reg[idx]);
      $display("  CHECKS        : master_bus=%s slave=%s master_result=%s  ==> %s",
               master_bus_ok ? "OK" : "BAD", slave_ok ? "OK" : "BAD",
               master_rsp_ok ? "OK" : "BAD", ok ? "PASS" : "FAIL");
    end
    cov.sample(t);
  endfunction

  task run();
    apb4_transaction t;
    forever begin
      mon2scb.get(t);
      check(t);
    end
  endtask
endclass
