module bench_tb;
 reg clk=0,reset=1;
 always #10 clk=~clk;
 wire cpuclk,pitclk;
 reg [1:0] mode;
 xt_clocks #(.REF50(1)) clocks(clk,reset,mode,cpuclk,pitclk);
 wire [19:0] a; wire [2:0] op; wire [7:0] d; wire valid;
 reg [7:0] rom[0:65535];
 xt_bus dut(clk,reset,cpuclk,1'b1,1'b0,1'b0,rom[a[15:0]],a,d,op,valid,mode);
 integer ticks=0,start=0;
 always @(posedge clk) begin
   ticks<=ticks+1;
   if(valid && op==2 && a[15:0]==128) begin
     if(d==1)start<=ticks;
     else begin
       if(start==0 || d!=168)$fatal(1,"bad result %d",d);
       $display("PASS mode %d count %d ticks %d",mode,d,ticks-start);
       $finish;
     end
   end
   if(ticks==100000000)$fatal;
 end
 initial begin
   if(!$value$plusargs("mode=%d",mode))mode=0;
   $readmemh("bench.hex",rom);
   #1000 reset=0;
 end
endmodule
