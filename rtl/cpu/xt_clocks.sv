// 125 or 50 MHz reference. Phase bits are sampled data, never fabric clocks.
// Mode is a reset strap. 11 deliberately aliases 12 MHz pending qualification.
module xt_clocks #(parameter REF50=0)(input wire clk,reset,input wire [1:0] mode,output wire cpuclk,pitclk);
 reg [31:0] cpu=0,pit=0,step=0;
 always @(posedge clk) begin
   if(reset) begin
     cpu<=0; pit<=0;
     case(mode)
       0:step<=(REF50 ? 32'd409974100 : 32'd163989640);
       1:step<=(REF50 ? 32'd687194768 : 32'd274877907);
       default:step<=(REF50 ? 32'd1030792151 : 32'd412316860);
     endcase
   end else begin cpu<=cpu+step; pit<=pit+(REF50 ? 32'd102493525 : 32'd40997410); end
 end
 assign cpuclk=cpu[31];
 assign pitclk=pit[31];
endmodule
