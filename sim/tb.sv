module tb;
 reg clk=0,reset=1;
 always #5 clk=~clk;
 reg [31:0] phase=0;
 always @(posedge clk) phase<=phase+32'd204989154;
 wire [19:0] addr; wire [2:0] op; wire [7:0] data; wire valid;
 reg [7:0] rom[0:65535],ram[0:655359];
 wire [7:0] rd=op==1?8'h42:addr>=20'hf0000 ? rom[addr[15:0]]:ram[addr];
 xt_bus dut(clk,reset,phase[31],1'b1,1'b0,1'b0,rd,addr,data,op,valid,2'd0);
 integer writes=0;
 always @(posedge clk) if(valid) begin
  if(op==6) begin ram[addr]<=data; writes<=writes+1; end
  if(op==2) begin
   $display("OUT %h %h",addr,data);
   if(data==8'hee) $fatal(1,"guest failed");
   if(data==8'ha5) begin
    if(writes!=2 || ram['h12397]!==8'hef || ram['h12398]!==8'hbe) $fatal(1,"bus failure");
    $display("PASS reset, carry, zero, segment, odd word, I/O"); $finish;
   end
  end
 end
 initial begin
   $readmemh("test.hex",rom);
   #1000 reset=0;
   #2000000 $fatal(1,"timeout %h %h",addr,op);
 end
endmodule
