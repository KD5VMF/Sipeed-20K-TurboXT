module disk_tb;
 reg clk=0,rst=1,r=0,w=0,done=0,failed=0,fill=0;
 reg [2:0] port;
 reg [7:0] d,src;
 reg [8:0] idx;
 wire [7:0] q,dst;
 wire req,writing;
 wire [21:0] lba;
 integer i;
 always #5 clk=~clk;
 xt_disk #(.CYLINDERS(1024)) dut(clk,rst,r,w,port,d,q,req,writing,lba,done,failed,idx,fill,src,dst);
 task put(input [2:0] p,input [7:0] val);
 begin port=p;w=1;d=val;@(negedge clk);w=0;end endtask
 task get(input [2:0] p,input [7:0] val);
 begin port=p;r=1;@(negedge clk);r=0;if(q!==val)$fatal(1,"port %h got %h expected %h",p,q,val);end endtask
 task ack(input bit error);
 begin done=1;failed=error;@(negedge clk);done=0;failed=0;end endtask
 initial begin
  @(negedge clk);rst=0;
  put(2,0);put(4,2);get(4,65);
  put(2,63);put(3,64);put(4,2);get(4,65);
  put(3,63);put(4,6);put(4,2);
  if(!req||writing||lba!==4032)$fatal;
  get(4,128);
  for(i=0;i<512;i=i+1)begin idx=i;src=i^90;fill=1;@(negedge clk);end
  fill=0;ack(0);get(4,64);
  for(i=0;i<512;i=i+1)get(0,i^90);
  put(1,255);put(2,255);put(3,63);put(4,3);
  for(i=0;i<512;i=i+1)put(0,i^165);
  put(4,5);
  if(!req||!writing||lba!==4128767)$fatal;
  for(i=0;i<512;i=i+1)begin idx=i;@(negedge clk);if(dst!==(idx[7:0]^8'ha5))$fatal;end
  ack(1);get(4,65);put(4,6);put(4,2);get(4,65);
  if(req)$fatal(1,"wrapped disk");
  $display("PASS sector read/write, geometry, end of media and backend error");
  $finish;
 end
endmodule
