module io_tb;
 reg clk=0,reset=1,scan_valid=0;
 always #4 clk=~clk;
 wire cpuclk,pitclk,intr,spk,ready;
 reg [1:0] mode;
 xt_clocks clocks(clk,reset,mode,cpuclk,pitclk);
 wire [19:0] a; wire [2:0] op; wire [7:0] d,io; wire valid;
 reg [7:0] rom[0:65535],ram[0:655359];
 wire [7:0] rd=op<2 ? io : a>=20'hf0000 ? rom[a[15:0]] : ram[a];
 xt_bus dut(clk,reset,cpuclk,1'b1,intr,1'b0,rd,a,d,op,valid,mode);
 xt_io ports(clk,reset,pitclk,valid,op,a[15:0],d,8'h1e,scan_valid,ready,intr,spk,io);
 integer stage=0,edges=0;
 always @(posedge spk) edges=edges+1;
 always @(posedge clk) begin
   if(scan_valid && ready) scan_valid<=0;
   if(valid && op==6) ram[a]<=d;
   if(valid && op==2 && a[15:0]==128) begin
     $display("stage %h at %t",d,$time);
     case(d)
       8'h11:begin scan_valid<=1; stage<=1; end
       8'h22:if(stage==1) stage<=2;
       8'h33:begin
         if(stage!=2 || edges<2) $fatal(1,"bad interrupt sequence or no audio");
         $display("PASS IRQ1 scan, PPI clear, IRET, PIT IRQ0, speaker %d",edges);
         $finish;
       end
       default:$fatal(1,"guest error, io=%h",io);
     endcase
   end
 end
 initial begin
  if(!$value$plusargs("mode=%d",mode)) mode=0;
  $readmemh("io.hex",rom);
  #1000 reset=0;
  #1500000 $fatal(1,"timeout stage=%d intr=%b addr=%h port=%h",stage,intr,a,ports.pb);
 end
endmodule
