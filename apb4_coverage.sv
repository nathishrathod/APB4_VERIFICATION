// Functional coverage: which cases did we actually test?
class apb4_coverage;
  apb4_transaction tr;

`ifdef FULL_SV
  // NOT SUPPORTED in ModelSim Intel Starter (covergroup licence).
  covergroup cg;
    cp_addr : coverpoint tr.addr { bins reg_addr[] = {8'h00, 8'h04, 8'h08, 8'h0C};
                                   bins invalid = default; }
    cp_dir  : coverpoint tr.write;
    cp_strb : coverpoint tr.strb iff (tr.write);
    cp_prot : coverpoint tr.prot;
    cp_err  : coverpoint tr.s_err;
    cp_wait : coverpoint tr.waits { bins none = {0}; bins two = {2}; }
    addr_x_dir : cross cp_addr, cp_dir;
  endgroup
`endif

  // ModelSim Starter method: simple hit counters
  int addr_dir [5][2];   // 4 registers + invalid, x read/write
  int strb_hit [16];
  int prot_hit [8];
  int err_hit  [2];
  int wait_hit [2];

  function new();
`ifdef FULL_SV
    cg = new();
`endif
  endfunction

  function void sample(apb4_transaction t);
    int a;
    tr = t;
    a = (t.addr inside {8'h00, 8'h04, 8'h08, 8'h0C}) ? int'(t.addr[3:2]) : 4;
    addr_dir[a][t.write]++;
    if (t.write) strb_hit[t.strb]++;
    prot_hit[t.prot]++;
    err_hit[t.s_err === 1'b1]++;
    wait_hit[t.waits > 0]++;
`ifdef FULL_SV
    cg.sample();
`endif
  endfunction

  function void line(string name, int hit, int total);
    $display("  %-28s %0d / %0d", name, hit, total);
  endfunction

  function void report();
    int a = 0, s = 0, p = 0, e = 0, w = 0;
    foreach (addr_dir[i, j]) if (addr_dir[i][j] > 0) a++;
    foreach (strb_hit[i])    if (strb_hit[i] > 0) s++;
    foreach (prot_hit[i])    if (prot_hit[i] > 0) p++;
    foreach (err_hit[i])     if (err_hit[i] > 0) e++;
    foreach (wait_hit[i])    if (wait_hit[i] > 0) w++;
    $display("\n================ FUNCTIONAL COVERAGE ================");
    line("Address x Read/Write", a, 10);
    line("PSTRB values (writes)", s, 16);
    line("PPROT values", p, 8);
    line("Response OK / ERROR", e, 2);
    line("No wait / With wait", w, 2);
    $display("  TOTAL                        %0d%%", (a + s + p + e + w) * 100 / 38);
  endfunction
endclass
