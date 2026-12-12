module test;
 reg clk=0,reset=1,request=0,wr=0,idle=1;
 reg [19:0] addr;
 reg [7:0] wd;
 wire [7:0] rd,value;
 wire ready,launch,store;
 wire [19:0] target;
 reg [127:0] line=0;
 always #5 clk=~clk;
 cache dut(clk,reset,request,wr,addr,wd,rd,ready,launch,store,target,value,line,idle);
 task access(input [19:0] a,input w,input [7:0] b,input integer waittime);
 begin
   @(negedge clk);addr=a;wr=w;wd=b;request=1;idle=0;
   @(negedge clk);request=0;
   repeat(waittime)begin
     if(launch || ready)$fatal(1,"lost arbitration");
     @(negedge clk);
   end
   idle=1;
   while(!launch)@(negedge clk);
   if(target!==a || store!==w || value!==b)$fatal(1,"payload");
   idle=0;
   repeat(14)begin
     @(negedge clk);
     if(ready || launch)$fatal(1,"premature release");
   end
   line={16{b}};idle=1;
   @(negedge clk);
   if(!ready || (!w && rd!==b))$fatal(1,"wrong completion");
 end endtask
 integer i;
 initial begin
   repeat(4)@(negedge clk);reset=0;
   wait(ready);
   for(i=1;i<=60;i=i+1)begin
     access(20'ha0000+i,1,i,i);
     access(20'ha0000+i,0,i,i);
   end
   $display("PASS 120 contended A0000 reads and writes, 1-60 cycles of video contention");$finish;
 end
 initial #200000 $fatal;
endmodule
