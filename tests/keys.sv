module test;
 reg clk=0,reset=1,update=0;
 always #5 clk=~clk;
 reg [63:0] packet=0;
 wire push;
 wire [7:0] code;
 translate #(.FIRST(500),.AGAIN(200)) t(clk,reset,update,packet,1'b0,push,code);
 task send(input [7:0] mods,input [7:0] key);
 begin @(negedge clk);packet={40'b0,key,8'b0,mods};update=1;@(negedge clk);update=0;end
 endtask
 task check(input [7:0] x);
 begin
   @(negedge clk);while(!push) @(negedge clk);
   if(code!==x) $fatal(1,"got %h expected %h",code,x);
 end endtask
 initial begin
   repeat(5)@(negedge clk);reset=0;
   send(2,4);check(42);check(30);check(30);
   send(0,0);check(170);check(158);repeat(105)@(negedge clk);
   send(5,76);check(29);check(56);check(83);
   repeat(105)@(negedge clk);send(0,0);check(157);check(184);check(211);
   repeat(105)@(negedge clk);send(0,82);check(72);
   $display("PASS Shift A, repeat, release, Ctrl Alt Del, up");$finish;
 end
 initial #50000 $fatal;
endmodule
