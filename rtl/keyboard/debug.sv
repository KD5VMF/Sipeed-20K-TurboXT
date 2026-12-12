// Diagnostic variant only. Commands are F5 4B <HID usage> <complement>.
// A zero usage releases all keys. Keyboard path remains active.
module debug_keys(input clk,reset,rx, output reg update,output reg [7:0] usage);
 reg [2:0] sync=7;
 reg [3:0] state=0;
 reg [7:0] delay=0, data=0;
 reg [23:0] prev=0;
 always @(posedge clk) begin
   sync<={sync[1:0],rx};update<=0;
   if(reset) begin state<=0;prev<=0;end
   else if(!state) begin
     if(!sync[2]) begin delay<=116;state<=1;end
   end else if(delay!=0) delay<=delay-1;
   else begin
     delay<=233;
     if(state==1) state<=sync[2] ? 0 : 2;
     else if(state<10) begin data<={sync[2],data[7:1]};state<=state+1;end
     else begin
       state<=0;
       if(sync[2]) begin
         if(prev[23:8]==16'hf54b && data==~prev[7:0]) begin
           usage<=prev[7:0];update<=1;
         end
         prev<={prev[15:0],data};
       end
     end
   end
 end
endmodule
