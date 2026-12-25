// Top: clock, interface, master, slave, assertions and test
`timescale 1ns/1ps
module top;
  import apb4_pkg::*;

  logic PCLK = 0;
  always #5 PCLK = ~PCLK;              // 100 MHz

  apb4_if         bus (PCLK);
  apb4_master     u_master (bus);
  apb4_slave      u_slave  (bus);
  apb4_assertions u_assert (bus);

  initial begin
    apb4_test test;
    bus.PRESETn <= 0;
    bus.cmd_valid <= 0;
    test = new(bus);
    test.run();
    $display("  Assertion errors  : %0d", u_assert.errors);
    $display("  FINAL RESULT      : %s",
             (test.env.scb.failed == 0 && u_assert.errors == 0) ? "PASS" : "FAIL");
    $stop;
  end

  initial begin                        // watchdog
    #200_000;
    $display("TIMEOUT: simulation hung");
    $stop;
  end
endmodule
