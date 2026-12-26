// Test: the scenarios
class apb4_test;
  virtual apb4_if vif;
  apb4_environment env;
  apb4_generator   gen;
  int fails_before = 0;

  function new(virtual apb4_if vif);
    this.vif = vif;
    env = new(vif);
    gen = env.agent.gen;
  endfunction

  task reset_dut();
    @(negedge vif.PCLK); vif.PRESETn <= 0;
    repeat (3) @(negedge vif.PCLK);
    vif.PRESETn <= 1;
    $display("\n[%0t] RESET applied: all registers must be 0", $time);
  endtask

  function void title(string name);
    $display("\n################ TEST: %s ################", name);
  endfunction

  task end_test(string name);
    env.wait_done();
    $display("\n>>> %s : %s", name, (env.scb.failed == fails_before) ? "PASSED" : "FAILED");
    fails_before = env.scb.failed;
  endtask

  task run();
    env.start();
    reset_dut();

    title("1 reset values");
    for (int a = 0; a < 16; a += 4) gen.read(8'(a));
    end_test("1 reset values");

    title("2 write then read every register");
    for (int a = 0; a < 16; a += 4) begin
      gen.write(8'(a), 32'hA5A50000 + a);
      gen.read(8'(a));
    end
    end_test("2 write then read every register");

    title("3 byte strobes (full, single, partial, none)");
    gen.write(8'h04, 32'hFFFFFFFF, 4'b1111);  gen.read(8'h04);
    gen.write(8'h04, 32'h11223344, 4'b0001);  gen.read(8'h04);
    gen.write(8'h04, 32'h55667788, 4'b1010);  gen.read(8'h04);
    gen.write(8'h04, 32'h00000000, 4'b0000);  gen.read(8'h04);
    end_test("3 byte strobes");

    title("4 wait states (register 0x08)");
    gen.write(8'h08, 32'hCAFEF00D);  gen.read(8'h08);
    end_test("4 wait states");

    title("5 protection error (0x0C needs privileged write)");
    gen.write(8'h0C, 32'h12345678, 4'hF, 3'b000);  gen.read(8'h0C);
    end_test("5 protection error");

    title("6 invalid and unaligned address");
    gen.write(8'h10, 32'h11111111);
    gen.read(8'h02);
    gen.read(8'hFC);
    end_test("6 invalid address");

    title("7 reset recovery");
    reset_dut();
    gen.read(8'h00);
    gen.write(8'h00, 32'h600D600D);
    gen.read(8'h00);
    end_test("7 reset recovery");

    title("8 random back-to-back (500 transfers, only failures printed)");
    env.scb.verbose = 0;
    gen.random_traffic(500);
    end_test("8 random");

    env.scb.cov.report();
    $display("\n================ SCOREBOARD SUMMARY ================");
    $display("  Transfers checked : %0d", env.scb.checked);
    $display("  Passed            : %0d", env.scb.passed);
    $display("  Failed            : %0d", env.scb.failed);
  endtask
endclass
