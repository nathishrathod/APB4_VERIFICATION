// Agent: groups the three components that deal with the DUT signals
class apb4_agent;
  apb4_generator gen;
  apb4_driver    drv;
  apb4_monitor   mon;
  mailbox #(apb4_transaction) gen2drv;

  function new(virtual apb4_if vif, mailbox #(apb4_transaction) mon2scb);
    gen2drv = new();
    gen = new(gen2drv);
    drv = new(vif, gen2drv);
    mon = new(vif, mon2scb);
  endfunction

  task start();
    fork
      drv.run();
      mon.run();
    join_none
  endtask
endclass
