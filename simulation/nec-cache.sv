// Prime benchmark in conventional memory. Vary miss latency to exercise
// READY across both phases. This models a bridge, not physical DDR timing.
module bench_cache;
 reg clk=0,reset=1;
 always #5 clk=~clk;
 wire [19:0] a,target;
 wire [7:0] data,rd,value;
 wire [2:0] op;
 wire valid,ready,launch,store;
 reg [7:0] bytes[0:65535];
 reg [127:0] line;
 reg [5:0] delay_count=0;
 wire [31:0] latch,wordout;
 wire [3:0] lanes;
 wire [7:0] following;
 wire ram=a<20'ha0000;
 cache l1(clk,reset,valid && ram && op==4,1'b0,a,8'd0,rd,ready,launch,store,target,value,line,
          delay_count==0 && !launch,32'b0,4'b0,latch,wordout,lanes
`ifdef PAIRS
          ,following
`endif
 );
 xt_bus cpu(clk,reset,1'b0,ready,1'b0,1'b0,ram ? rd : bytes[a[15:0]],a,data,op,valid,2'd0
`ifdef PAIRS
          ,ram ? following : bytes[a[15:0]|1]
`endif
 );
 integer i,ticks=0,started=0,misses=0,accesses=0;
 always @(posedge clk)begin
   ticks<=ticks+1;
   if(launch)begin
     if(delay_count!=0 || store)$fatal;
     delay_count<=12+(misses%17);misses<=misses+1;
     for(i=0;i<16;i=i+1)line[8*i+:8]<=bytes[{target[15:4],4'b0}+i];
   end else if(delay_count!=0)delay_count<=delay_count-1;
   if(valid && ram && op==4)accesses<=accesses+1;
   if(valid && op==2 && a[15:0]==128)begin
      if(data==1)started<=ticks;
      else begin
        if(started==0 || data!=168 || misses==0)$fatal;
        $display("PASS primes=%0d ticks=%0d requests=%0d misses=%0d",data,ticks-started,accesses,misses);
        $finish;
      end
   end
   if(ticks>3000000)$fatal;
 end
 initial begin
   $readmemh("bench.hex",bytes);
   bytes[65524]=8'h10; // reset far jump to 1000:0000
   #10000 reset=0;
 end
endmodule
