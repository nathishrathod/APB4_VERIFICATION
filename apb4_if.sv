// apb4_if.sv : all signals between testbench, master and slave
`timescale 1ns/1ps

interface apb4_if (input logic PCLK);
  logic        PRESETn;     // active-low synchronous reset

  // USER side: testbench <-> master
  logic        cmd_valid;   // testbench has a command
  logic        cmd_ready;   // master can accept it now
  logic        cmd_write;   // 1 = write, 0 = read
  logic [7:0]  cmd_addr;
  logic [31:0] cmd_wdata;
  logic [3:0]  cmd_strb;
  logic [2:0]  cmd_prot;
  logic        rsp_done;    // 1-clock pulse: transfer finished
  logic [31:0] rsp_rdata;   // read data returned by the master
  logic        rsp_err;     // error returned by the master

  // APB4 bus: master <-> slave
  logic        PSEL, PENABLE, PWRITE;
  logic [7:0]  PADDR;
  logic [31:0] PWDATA;
  logic [3:0]  PSTRB;
  logic [2:0]  PPROT;
  logic [31:0] PRDATA;
  logic        PREADY;
  logic        PSLVERR;

  modport MASTER (input  PCLK, PRESETn, cmd_valid, cmd_write, cmd_addr, cmd_wdata,
                         cmd_strb, cmd_prot, PRDATA, PREADY, PSLVERR,
                  output cmd_ready, rsp_done, rsp_rdata, rsp_err,
                         PSEL, PENABLE, PWRITE, PADDR, PWDATA, PSTRB, PPROT);

  modport SLAVE  (input  PCLK, PRESETn, PSEL, PENABLE, PWRITE, PADDR, PWDATA, PSTRB, PPROT,
                  output PRDATA, PREADY, PSLVERR);
endinterface
