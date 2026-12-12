module test;
 reg clk=0;
 always #1 clk=!clk;
 wire cs,sck,mosi;
 sd_reader dut(clk,1'b1,1'b0,32'b0,cs,sck,mosi,,,,);
 integer edges=0;
 reg [47:0] command;
 always @(posedge sck) begin
   if(cs) edges=edges+1;
   else command<={command[46:0],mosi};
 end
 initial begin
   @(negedge cs);
   if(edges<74) $fatal;
   repeat(48) @(posedge sck);
   @(negedge sck);
   if(command!==48'h400000000095)$fatal;
   $display("PASS SD idle clocks and CMD0"); $finish;
 end
 initial #150000 $fatal;
endmodule
