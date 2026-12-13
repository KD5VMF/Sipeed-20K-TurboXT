module post_tb;
 reg clk=0,reset=1;
 always #4 clk=~clk;
 wire cpuclk,pitclk,intr,spk,ready;
 xt_clocks clocks(clk,reset,2'd0,cpuclk,pitclk);
 wire [19:0] a; wire [2:0] op; wire [7:0] d,io; wire valid;
 reg [7:0] rom[0:16383],ram[0:655359],vram[0:65535];
 reg [31:0] cycles=0;
 reg [7:0] post=255;
 reg [19:0] fetch;
 wire video=(a[19:16]==11);
 wire [7:0] rd=op==1 && a[15:0]==16'h3da ? {4'b0,cycles[20],2'b0,cycles[11]} :
     op<2 ? io : a>=20'hfc000 ? rom[a[13:0]] : video ? vram[a[15:0]] :
     a<20'ha0000 ? ram[a] : 8'hff;
 xt_bus dut(clk,reset,cpuclk,1'b1,intr,1'b0,rd,a,d,op,valid,2'd0);
 xt_io ports(clk,reset,pitclk,valid,op,a[15:0],d,8'b0,1'b0,ready,intr,spk,io);
 always @(posedge clk) begin
   cycles<=cycles+1;
   if(valid && op==4) fetch<=a;
   if(valid && op==6 && a<20'ha0000) ram[a]<=d;
   if(valid && op==6 && video) vram[a[15:0]]<=d;
   if(valid && op==2 && a[15:0]==128) begin
     $display("POST %h cycles=%d fetch=%h",d,cycles,fetch);$fflush();
     post<=d;
     if(d>=8'h50) $fatal(1,"POST failure");
     if(d==0) begin $display("POST reached bootstrap"); $finish; end
   end
   if(cycles!=0 && cycles%100000000==0) begin
    $display("progress %d %h %h",cycles,post,fetch);$fflush();
   end
   if(cycles==2000000000) $fatal(1,"POST timeout");
 end
 initial begin
  $readmemh("xt88.hex",rom);
  #1000 reset=0;
 end
endmodule
