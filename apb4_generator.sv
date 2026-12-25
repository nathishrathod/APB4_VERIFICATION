// Generator: decides WHAT to send, never touches signals
class apb4_generator;
  mailbox #(apb4_transaction) gen2drv;
  int sent = 0;

  function new(mailbox #(apb4_transaction) gen2drv);
    this.gen2drv = gen2drv;
  endfunction

  task send(apb4_transaction tr);
    gen2drv.put(tr);
    sent++;
  endtask

  task write(bit [7:0] addr, bit [31:0] data, bit [3:0] strb = 4'hF, bit [2:0] prot = 3'b001);
    apb4_transaction tr = new();
    tr.write = 1; tr.addr = addr; tr.wdata = data; tr.strb = strb; tr.prot = prot;
    send(tr);
  endtask

  task read(bit [7:0] addr, bit [2:0] prot = 3'b001);
    apb4_transaction tr = new();
    tr.write = 0; tr.addr = addr; tr.prot = prot;
    send(tr);
  endtask

  task random_traffic(int n);
    repeat (n) begin
      apb4_transaction tr = new();
      tr.random_fields();
      send(tr);
    end
  endtask
endclass
