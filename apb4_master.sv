// apb4_master.sv : turns a user command into APB4 SETUP and ACCESS phases
`timescale 1ns/1ps

module apb4_master (apb4_if.MASTER bus);

  typedef enum logic [1:0] {IDLE, SETUP, ACCESS} state_t;
  state_t state;

  logic accept;   // a new command is taken at this clock edge

  // Ready when idle, or in the last cycle of a transfer (allows back-to-back)
  assign bus.cmd_ready = (state == IDLE) || (state == ACCESS && bus.PREADY);
  assign accept        = bus.cmd_valid && bus.cmd_ready;

  always_ff @(posedge bus.PCLK) begin
    if (!bus.PRESETn) begin
      state         <= IDLE;
      bus.PSEL      <= 1'b0;
      bus.PENABLE   <= 1'b0;
      bus.PWRITE    <= 1'b0;
      bus.PADDR     <= '0;
      bus.PWDATA    <= '0;
      bus.PSTRB     <= '0;
      bus.PPROT     <= '0;
      bus.rsp_done  <= 1'b0;
      bus.rsp_rdata <= '0;
      bus.rsp_err   <= 1'b0;
    end else begin
      bus.rsp_done <= 1'b0;                 // default: done is only a pulse

      // Copy the command to the bus. It then stays stable until the next command.
      if (accept) begin
        bus.PWRITE <= bus.cmd_write;
        bus.PADDR  <= bus.cmd_addr;
        bus.PWDATA <= bus.cmd_wdata;
        bus.PSTRB  <= bus.cmd_write ? bus.cmd_strb : 4'h0;  // reads need PSTRB = 0
        bus.PPROT  <= bus.cmd_prot;
      end

      case (state)
        IDLE: if (accept) begin
          bus.PSEL <= 1'b1;                 // SETUP: PSEL=1, PENABLE=0
          state    <= SETUP;
        end

        SETUP: begin
          bus.PENABLE <= 1'b1;              // SETUP always lasts one clock
          state       <= ACCESS;
        end

        ACCESS: if (bus.PREADY) begin       // while PREADY=0 we simply wait here
          bus.rsp_done  <= 1'b1;            // report the result to the user
          bus.rsp_rdata <= bus.PRDATA;
          bus.rsp_err   <= bus.PSLVERR;
          bus.PENABLE   <= 1'b0;
          if (accept) state <= SETUP;       // next transfer immediately
          else begin
            bus.PSEL <= 1'b0;
            state    <= IDLE;
          end
        end

        default: state <= IDLE;
      endcase
    end
  end
endmodule
