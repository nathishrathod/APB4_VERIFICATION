// One transfer: what we asked for, what appeared on the bus, what came back
class apb4_transaction;
  // Command (random fields)
  rand bit        write;
  rand bit [7:0]  addr;
  rand bit [31:0] wdata;
  rand bit [3:0]  strb;
  rand bit [2:0]  prot;

  // Master output seen on the APB bus
  logic        p_write;
  logic [7:0]  p_addr;
  logic [31:0] p_wdata;
  logic [3:0]  p_strb;
  logic [2:0]  p_prot;
  // Slave output
  logic [31:0] s_rdata;
  logic        s_err;
  int          waits;
  // Master result returned to the user
  logic [31:0] m_rdata;
  logic        m_err;

`ifdef FULL_SV
  // NOT SUPPORTED in ModelSim Intel Starter (needs randomize licence).
  // Enable with +define+FULL_SV on a full simulator.
  constraint c_addr { addr dist { 8'h00 := 20, 8'h04 := 20, 8'h08 := 20, 8'h0C := 20,
                                  8'h02 := 5,  8'h10 := 5,  8'h80 := 5,  8'hFC := 5 }; }
`endif

  function void random_fields();
`ifdef FULL_SV
    if (this.randomize() == 0) $error("randomize failed");
`else
    // ModelSim Starter method: $urandom
    write = 1'($urandom_range(1, 0));
    if ($urandom_range(99, 0) < 80) addr = 8'($urandom_range(3, 0) * 4);  // valid register
    else                            addr = 8'($urandom_range(255, 16));   // invalid
    wdata = $urandom();
    strb  = 4'($urandom_range(15, 0));
    prot  = 3'($urandom_range(7, 0));
`endif
  endfunction
endclass
