module test;
 reg clk=0,reset=1,req=0,wr=0,idle=1;
 reg [19:0] addr;
 wire ready,launch,store;
 wire [19:0] target;
 wire [7:0] rd,wd;
 wire [31:0] latch,wordout;
 wire [3:0] lanes;
 reg [127:0] line;
 always #5 clk=~clk;
 cache dut(clk,reset,req,wr,addr,8'h56,rd,ready,launch,store,target,wd,line,idle,
 32'h1234abcd,4'b1010,latch,wordout,lanes);
 task send(input [19:0] a,input w);
 begin
 @(negedge clk);addr=a;req=1;wr=w;
 @(negedge clk);req=0;#1;
 end endtask
 initial begin
 #20;reset=0;wait(ready);
 send('h124,0);wait(launch);idle=0;
 repeat(10)@(negedge clk);line={16{8'hc3}};idle=1;wait(ready);
 send('hc0004,1);
 if(!ready || !launch || target!='hc0004 || wordout!='h1234abcd || lanes!=10)$fatal;
 idle=0;send('h124,0);@(negedge clk);
 if(!ready || rd!='hc3 || launch)$fatal;
 send('hc0004,0);
 repeat(8)begin @(negedge clk);if(launch || ready)$fatal;end
 idle=1;wait(launch);idle=0;
 repeat(5)@(negedge clk);line={4{32'h1200ab00}};idle=1;wait(ready);#1;
 if(latch!=='h1200ab00)$fatal;
 send('h125,1);
 if(!launch || lanes!=2 || wordout!='h56565656)$fatal;
 $display("PASS posted plane stores, instruction hit under write, ordered readback, byte lane");
 $finish;
 end
 initial #20000 $fatal;
endmodule
