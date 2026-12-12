module test;
 reg sys=0,pclk=0,en=1;
 always #10 sys=~sys;
 always #7 pclk=~pclk;
 reg [10:0] x=0;
 reg [9:0] y=0;
 reg [127:0] line;
 wire grant,busy,ok,active;
 wire [19:0] addr;
 wire [23:0] rgb;
 integer waitcycles=0,cycle=0,n=0,frame=0,i;
 reg [7:0] value=0;
 reg di=0,dd=0;
 wire idle=waitcycles==0 && !grant;
 vga13 dut(sys,pclk,en,x,y,value,di,dd,idle && cycle%4==0,idle,line,grant,busy,addr,ok,active,rgb);
 always @(posedge sys)begin
   cycle<=cycle+1;
   if(grant)begin
     if(waitcycles || addr!==20'ha0000+n*16)$fatal(1,"bad burst %h #%d",addr,n);
     n<=(n+1)%4000;
     waitcycles<=20+cycle%19;
     for(i=0;i<16;i=i+1)line[i*8+:8]<=frame==1 ? 4 : (n*16+i)%2+1;
   end else if(waitcycles)waitcycles<=waitcycles-1;
 end
 always @(posedge pclk)begin
   if(x==1649)begin
     x<=0;
     if(y==749)begin y<=0;frame<=frame+1;end else y<=y+1;
   end else x<=x+1;
   if(frame==1 && y==665 && !ok)$fatal(1,"red frame");
   if(frame==2 && y>=60 && y<660 && x>=4 && x<1284)
     if(rgb!==(x[2] ? 24'hff0000 : 24'h00aa00))$fatal(1,"x=%d y=%d rgb=%h",x,y,rgb);
   if(frame==2 && y==665)begin
     if(n!=0)$fatal;
     $display("PASS 4000 bursts/frame, DAC, red self-check and alternating 4x pixels");$finish;
   end
 end
 initial begin
   @(negedge sys);di=1;value=1;
   @(negedge sys);di=0;dd=1;value=63;
   @(negedge sys);value=0;
   repeat(2)@(negedge sys);dd=0;
 end
endmodule
