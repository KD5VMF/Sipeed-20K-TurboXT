// SD SPI device model starting at initialized idle. Deliberately inject
// rejection, CMD13 errors, CRC errors and internally consistent wrong data.
module test;
 reg clk=0,miso=1,req=0;
 always #1 clk=!clk;
 wire cs,sck,mosi;
 wire [8:0] addr;
 wire [7:0] status;
 reg [7:0] payload;
 function automatic [7:0] pattern(input [8:0] a);
  pattern=a[7:0]^8'ha5^{8{a[8]}};
 endfunction
 always @(posedge clk) payload<=pattern(addr);
 sd_rw dut(clk,miso,req,1'b1,payload,32'd4032552,cs,sck,mosi,status,addr,,);
 reg [7:0] got;
 task octet(input [7:0] b);
 integer i;
 begin
   for(i=7;i>=0;i=i-1) begin
     miso=b[i];
     @(posedge sck);got[i]=mosi;
     @(negedge sck);
   end
 end
 endtask
 task command(input [5:0] cmd,input [31:0] arg);
 integer j;
 reg [47:0] bits;
 begin
   @(negedge cs);
   for(j=0;j<6;j=j+1) begin octet(255);bits={bits[39:0],got};end
   if(bits!=={2'b01,cmd,arg,8'd1})$fatal(1,"unexpected command %h",bits);
   octet(255);octet(0);
 end
 endtask
 function automatic [15:0] crc(input [15:0] c,input [7:0] b);
 integer i;
 begin
   c=c^{b,8'd0};
   for(i=0;i<8;i=i+1)c=c[15] ? (c<<1)^16'h1021 : c<<1;
   crc=c;
 end
 endfunction
 integer mode,k;
 reg [15:0] sum;
 reg [7:0] value;
 task outcome(input [7:0] expected);
 begin
    repeat(2) @(posedge clk);
    if(status!==expected || !cs)$fatal(1,"mode %d status %h",mode,status);
    req=0;miso=1;
 end
 endtask
 initial begin
   for(mode=0;mode<5;mode=mode+1) begin
     @(negedge clk);
     dut.fast=1;dut.state=5;dut.status=64;req=1;
     command(24,4032552);
     octet(255);octet(255);
     if(got!==254)$fatal;
     sum=0;
     for(k=0;k<512;k=k+1) begin
       octet(255);if(got!==pattern(k))$fatal(1,"write mismatch %d",k);
       sum=crc(sum,got);
     end
     octet(255);if(got!==sum[15:8])$fatal;
     octet(255);if(got!==sum[7:0])$fatal;
     octet(mode==1 ? 11 : 5);
     if(mode==1)outcome(8'hf4);
     else begin
       repeat(10)octet(0);
       octet(255);octet(255);
       command(13,0);
       octet(mode==2 ? 1 : 0);
       if(mode==2)outcome(8'hf6);
       else begin
         command(17,4032552);
         octet(254);sum=0;
         for(k=0;k<512;k=k+1)begin
           value=pattern(k)^(mode==3 && k==511);
           sum=crc(sum,value);octet(value);
         end
         octet(sum[15:8]);octet(sum[7:0]^(mode==4));
         outcome(mode==3 ? 8'hf7 : mode==4 ? 8'hf3 : 8'h41);
       end
     end
   end
   $display("PASS CMD24 payload, CRC16, busy, CMD13, readback and four injected failures");
   $finish;
 end
 initial #2000000 $fatal;
endmodule
