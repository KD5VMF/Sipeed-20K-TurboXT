module test;
 reg clk=0,reset=1,request=0,wr=0;
 reg [19:0] addr;
 reg [7:0] wd;
 wire [7:0] rd,value;
 wire ready,launch,store;
 wire [19:0] target;
 reg [127:0] line;
 reg [7:0] ram[0:655359];
 reg [3:0] delay=0;
 integer i,n=0;
 always #5 clk=~clk;
 cache dut(clk,reset,request,wr,addr,wd,rd,ready,launch,store,target,value,line,delay==0);
 always @(posedge clk) begin
   if(launch) begin
     n<=n+1;delay<=5;
     if(store) ram[target]<=value;
     else for(i=0;i<16;i=i+1) line[8*i+:8]<=ram[{target[19:4],4'b0}+i];
   end else if(delay!=0) delay<=delay-1;
 end
 task access(input [19:0] a,input w,input [7:0] b,input integer transfers);
 begin
   @(negedge clk);addr=a;wr=w;wd=b;request=1;
   @(negedge clk);request=0;
   @(negedge clk);while(!ready) @(negedge clk);
   if(!w && rd!==b) $fatal(1,"data %x vs %x",rd,b);
   if(n!=transfers)$fatal(1,"transactions %d",n);
 end endtask
 initial begin
   ram[1]=12;ram[15]=34;ram[8193]=56;
   repeat(4)@(negedge clk);reset=0;
   wait(ready);
   access(1,0,12,1);access(15,0,34,1);access(8193,0,56,2);
   access(1,0,12,3);access(1,1,90,4);access(1,0,90,5);access(15,0,34,5);
   $display("PASS line fill, hit, collision, write-through, invalidation");$finish;
 end
 initial #20000 $fatal;
endmodule
