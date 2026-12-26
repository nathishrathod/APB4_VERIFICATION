// Environment: builds the agent and scoreboard and connects them
class apb4_environment;
  virtual apb4_if vif;
  mailbox #(apb4_transaction) mon2scb;
  apb4_agent      agent;
  apb4_scoreboard scb;

  function new(virtual apb4_if vif);
    this.vif = vif;
    mon2scb = new();
    agent = new(vif, mon2scb);
    scb   = new(mon2scb);
  endfunction

  task start();
    agent.start();
    fork
      scb.run();
      forever begin @(negedge vif.PRESETn); scb.reset(); end
    join_none
  endtask

  task wait_done();    // until every command sent has been checked
    wait (scb.checked == agent.gen.sent);
    repeat (2) @(posedge vif.PCLK);
  endtask
endclass
