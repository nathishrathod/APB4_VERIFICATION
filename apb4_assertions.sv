// Protocol assertions
`timescale 1ns/1ps
module apb4_assertions (apb4_if bus);
  int errors = 0;

  function void fail(string msg);
    errors++;
    $display("[%0t] ASSERTION FAILED: %s", $time, msg);
  endfunction

`ifdef FULL_SV
  // Concurrent SVA: NOT SUPPORTED in ModelSim Intel Starter.
  default clocking cb @(posedge bus.PCLK); endclocking
  default disable iff (!bus.PRESETn);

  assert property (bus.PENABLE |-> bus.PSEL) else fail("SVA PENABLE without PSEL");
  assert property (bus.PSEL && !bus.PENABLE |=> bus.PENABLE) else fail("SVA SETUP not followed by ACCESS");
  assert property (bus.PSEL && !(bus.PENABLE && bus.PREADY) |=>
                   $stable({bus.PSEL, bus.PWRITE, bus.PADDR, bus.PWDATA, bus.PSTRB, bus.PPROT}))
                   else fail("SVA signals not stable");
  assert property (bus.PSEL && bus.PENABLE && !bus.PREADY |=> bus.PENABLE) else fail("SVA PENABLE dropped in wait");
  assert property (bus.PSEL && bus.PENABLE && bus.PREADY |=> !bus.PENABLE && bus.rsp_done)
                   else fail("SVA bad end of transfer");
  assert property (bus.PSLVERR |-> bus.PSEL && bus.PENABLE && bus.PREADY) else fail("SVA PSLVERR early");
  assert property (bus.PSEL && !bus.PWRITE |-> bus.PSTRB == 4'h0) else fail("SVA PSTRB on read");
`endif

  // ModelSim Starter method: immediate assertions with "last cycle" flags
  logic was_setup = 0, was_wait = 0, was_done = 0;
  logic [48:0] last, now;
  assign now = {bus.PSEL, bus.PWRITE, bus.PADDR, bus.PWDATA, bus.PSTRB, bus.PPROT};

  always @(posedge bus.PCLK) begin
    if (bus.PRESETn !== 1'b1) begin
      was_setup <= 0; was_wait <= 0; was_done <= 0;
    end else begin
      assert (!(bus.PENABLE && !bus.PSEL))               else fail("PENABLE without PSEL");
      if (was_setup) assert (bus.PENABLE && now == last) else fail("SETUP not followed by stable ACCESS");
      if (was_wait)  assert (bus.PENABLE && now == last) else fail("signals changed during wait state");
      if (was_done)  assert (!bus.PENABLE && bus.rsp_done) else fail("bad end of transfer");
      if (bus.PSLVERR) assert (bus.PSEL && bus.PENABLE && bus.PREADY) else fail("PSLVERR outside last cycle");
      if (bus.PSEL && !bus.PWRITE) assert (bus.PSTRB == 4'h0) else fail("PSTRB not zero on read");

      was_setup <= bus.PSEL && !bus.PENABLE;
      was_wait  <= bus.PSEL && bus.PENABLE && !bus.PREADY;
      was_done  <= bus.PSEL && bus.PENABLE && bus.PREADY;
      last      <= now;
    end
  end
endmodule
