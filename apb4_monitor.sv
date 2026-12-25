// Monitor: only watches. Collects command, bus activity and master result.
class apb4_monitor;
  virtual apb4_if vif;
  mailbox #(apb4_transaction) mon2scb;

  function new(virtual apb4_if vif, mailbox #(apb4_transaction) mon2scb);
    this.vif = vif;
    this.mon2scb = mon2scb;
  endfunction

  task run();
    apb4_transaction current;    // accepted, now on the bus
    apb4_transaction finished;   // bus done, waiting for master result
    forever begin
      @(posedge vif.PCLK);
      if (vif.PRESETn !== 1'b1) begin
        current = null; finished = null;
        continue;
      end

      // 1) Master result (one clock after the bus transfer ends)
      if (vif.rsp_done === 1'b1 && finished != null) begin
        finished.m_rdata = vif.rsp_rdata;
        finished.m_err   = vif.rsp_err;
        mon2scb.put(finished);
        finished = null;
      end

      // 2) APB bus: count waits, capture on completion
      if (vif.PSEL === 1'b1 && vif.PENABLE === 1'b1 && current != null) begin
        if (vif.PREADY !== 1'b1) current.waits++;
        else begin
          current.p_write = vif.PWRITE;  current.p_addr = vif.PADDR;
          current.p_wdata = vif.PWDATA;  current.p_strb = vif.PSTRB;
          current.p_prot  = vif.PPROT;
          current.s_rdata = vif.PRDATA;  current.s_err  = vif.PSLVERR;
          finished = current;
          current  = null;
        end
      end

      // 3) New command accepted by the master
      if (vif.cmd_valid === 1'b1 && vif.cmd_ready === 1'b1) begin
        current = new();
        current.write = vif.cmd_write;  current.addr = vif.cmd_addr;
        current.wdata = vif.cmd_wdata;  current.strb = vif.cmd_strb;
        current.prot  = vif.cmd_prot;
      end
    end
  endtask
endclass
