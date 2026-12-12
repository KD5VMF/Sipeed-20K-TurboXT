module test;
 reg clk=0,reset=1,busy=0,err=0;
 wire n;
 always #5 clk=~clk;
 hdd_led #(4,2) dut(clk,reset,busy,err,n);
 initial begin
   @(negedge clk);if(!n)$fatal;reset=0;busy=1;
   @(negedge clk);busy=0;
   repeat(3)begin @(negedge clk);if(n)$fatal;end
   @(negedge clk);if(!n)$fatal;err=1;
   repeat(4)@(negedge clk);if(n)$fatal;
   repeat(4)@(negedge clk);if(!n)$fatal;
   $display("PASS activity, stretch, idle and error blink");$finish;
 end
endmodule
