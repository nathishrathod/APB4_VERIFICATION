// apb4_slave.sv
// An APB4 slave with four 32-bit registers (0x00, 0x04, 0x08, 0x0C).
// Design choices (APB4 leaves these to the designer):
//   - 0x08 is a "slow" register: it inserts SLOW_WAITS wait states
//   - 0x0C can be written only by a privileged access (PPROT[0] = 1)
//   - a bad or unaligned address gives PSLVERR and reads as 0
`timescale 1ns/1ps

module apb4_slave #(parameter int SLOW_WAITS = 2) (apb4_if.SLAVE bus);

  logic [31:0] regs [4];   // the register bank
  logic [3:0]  wait_cnt;   // wait states already spent in this ACCESS phase

  logic [1:0]  idx;        // which register
  logic        addr_ok, prot_ok, access;
  logic [3:0]  waits_needed;

  // Decode: purely combinational
  always_comb begin
    idx          = bus.PADDR[3:2];                     // word index
    addr_ok      = (bus.PADDR[7:4] == 4'h0) && (bus.PADDR[1:0] == 2'b00);
    prot_ok      = !(bus.PWRITE && (idx == 2'd3) && !bus.PPROT[0]);
    access       = bus.PSEL && bus.PENABLE;            // ACCESS phase
    waits_needed = (addr_ok && idx == 2'd2) ? 4'(SLOW_WAITS) : 4'd0;
  end

  // Response: PSLVERR is raised only in the completing cycle
  always_comb begin
    bus.PREADY  = access && (wait_cnt == waits_needed);
    bus.PSLVERR = bus.PREADY && !(addr_ok && prot_ok);
    bus.PRDATA  = (bus.PSEL && !bus.PWRITE && addr_ok) ? regs[idx] : 32'h0;
  end

  // State: registers and wait counter, synchronous active-low reset
  always_ff @(posedge bus.PCLK) begin
    if (!bus.PRESETn) begin
      for (int i = 0; i < 4; i++) regs[i] <= 32'h0;
      wait_cnt <= '0;
    end else begin
      if (access && !bus.PREADY) wait_cnt <= wait_cnt + 4'd1;
      else                       wait_cnt <= '0;

      // Write only when the transfer completes without error
      if (bus.PREADY && bus.PWRITE && !bus.PSLVERR)
        for (int b = 0; b < 4; b++)
          if (bus.PSTRB[b]) regs[idx][8*b +: 8] <= bus.PWDATA[8*b +: 8];  // one byte lane
    end
  end

endmodule
