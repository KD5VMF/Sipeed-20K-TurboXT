module test;
 reg clk=0,wr=0,crtc=0,control=0;
 always #5 clk=!clk;
 reg [13:0] addr;
 reg [7:0] d;
 reg [10:0] x;
 reg [9:0] y;
 wire [10:0] px;wire [9:0] py;wire [23:0] rgb;
 cga dut(clk,clk,wr,crtc,control,1'b1,addr,d,x,y,6'b0,px,py,rgb);
 task write_byte(input [13:0] off,input [7:0] val);
 begin @(negedge clk);wr=1;addr=off;d=val;@(negedge clk);wr=0;end endtask
 task mode(input [7:0] m,input [7:0] p);
 begin @(negedge clk);control=1;addr=0;d=m;@(negedge clk);addr=1;d=p;
 @(negedge clk);control=0;x=0;y=721;repeat(6)@(negedge clk);end endtask
 task pixel(input [10:0] col,input [9:0] row,input [23:0] expected);
 begin x=col;y=row; repeat(6)@(negedge clk);
 if(rgb!==expected) $fatal(1,"(%d,%d) %h expected %h",col,row,rgb,expected);end endtask
 initial begin
  write_byte(0,8'h1b);write_byte(1,8'he4);write_byte(8192,8'hff);
  mode(8'h0a,0);pixel(0,60,0);pixel(4,60,24'h00aa00);pixel(8,60,24'haa0000);
  pixel(12,60,24'haa5500);pixel(16,60,24'haa5500);pixel(0,63,24'haa5500);
  mode(8'h1a,15);pixel(0,60,0);pixel(6,60,24'hffffff);
  write_byte(0,32);write_byte(1,8'h40);write_byte(2,32);write_byte(3,8'h20);
  mode(8'h29,0);pixel(0,60,24'haa0000);pixel(16,60,24'h00aa00);
  mode(8'h28,0);pixel(16,60,24'haa0000);pixel(32,60,24'h00aa00);
  pixel(0,0,0);pixel(100,719,0);
  $display("PASS 40/80 text, CGA 320/640, bank interleave and black borders");$finish;
 end
endmodule
