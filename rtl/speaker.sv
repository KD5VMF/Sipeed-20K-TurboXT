// PT8211 stereo, two identical 16-bit samples. Low-level square wave.
module speaker_dac(input clk,reset,speaker,output bck,ws,din,amp);
 reg [9:0] phase=0;
 reg [15:0] word_out=0;
 always @(posedge clk) begin
   if(reset) begin phase<=0;word_out<=0;end
   else begin
     phase<=phase+1;
     if(phase[8:0]==511) word_out<=speaker ? 16'h0800 : 0;
     else if(phase[4:0]==31) word_out<={word_out[14:0],1'b0};
   end
 end
 assign bck=phase[4];
 assign ws=phase[9];
 assign din=word_out[15];
 assign amp=!reset;
endmodule
