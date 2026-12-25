// Driver: gives commands to the MASTER (signals change on the negative edge)
class apb4_driver;
  virtual apb4_if vif;
  mailbox #(apb4_transaction) gen2drv;

  function new(virtual apb4_if vif, mailbox #(apb4_transaction) gen2drv);
    this.vif = vif;
    this.gen2drv = gen2drv;
  endfunction

  task run();
    apb4_transaction tr;
    forever begin
      gen2drv.get(tr);                               // wait for work
      if (vif.PCLK !== 1'b0) @(negedge vif.PCLK);    // line up with the clock
      vif.cmd_valid <= 1;
      vif.cmd_write <= tr.write;
      vif.cmd_addr  <= tr.addr;
      vif.cmd_wdata <= tr.wdata;
      vif.cmd_strb  <= tr.strb;
      vif.cmd_prot  <= tr.prot;
      do @(posedge vif.PCLK); while (vif.cmd_ready !== 1'b1);  // until master accepts
      @(negedge vif.PCLK);
      if (gen2drv.num() == 0) vif.cmd_valid <= 0;    // nothing more: go idle
    end
  endtask
endclass
