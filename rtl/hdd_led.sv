// Dock Orange_LED5, active low. Hold 80 ms after the last sector.
// SD initialization or read errors blink at about 2.4 Hz.
module hdd_led #(parameter HOLD=3186000,parameter BIT=23)(
 input clk,reset,busy,error,output led_n);
 reg [21:0] linger=0;
 reg [BIT:0] blink=0;
 always @(posedge clk) begin
   if(reset) begin linger<=0;blink<=0;end
   else begin
     blink<=blink+1;
     if(busy) linger<=HOLD;
     else if(linger!=0) linger<=linger-1;
   end
 end
 assign led_n=reset || (error ? blink[BIT] : !busy && linger==0);
endmodule
