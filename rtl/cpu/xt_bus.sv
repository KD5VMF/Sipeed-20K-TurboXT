// Sample the maximum-mode status and latch the multiplexed address in T1.
module xt_bus(input logic clk,reset,cpu_clk,ready,intr,nmi,
 input logic [7:0] rdata, output logic [19:0] address,
 output logic [7:0] wdata,output logic [2:0] op,output logic strobe,input wire [1:0] speed);
 // MCL86 timing budget is measured in 50 MHz core ticks at XT speed.
 wire [7:0] divider=speed==0 ? 0 : speed==1 ? 2 : 9;
 wire [7:0] decrement=speed==0 ? 1 : speed==1 ? 5 : 21;
 wire [19:0] ad;
 wire [2:0] status;
 wire mux;
 logic prev;
 i8088 cpu(.CORE_CLK(clk),.CLK(cpu_clk),.RESET(reset),.READY(ready),
 .INTR(intr),.NMI(nmi),.ad_out(ad),.din(rdata),.dout(wdata),
 .s6_3_mux(mux),.s2_s0_out(status),.cycle_accrate(1'b1),
 .clock_cycle_counter_division_ratio(divider),.clock_cycle_counter_decrement_value(decrement),
 .shift_read_timing(1'b0),.is8086(1'b0),.fake286_flags(1'b0),.data_bus_word(16'b0),.word_access_possible(1'b0));
 always_ff @(posedge clk) begin
   if(reset) begin address<=0; op<=7; prev<=0; strobe<=0; end
   else begin
     prev<=mux;
     strobe<=mux && !prev && op!=7;
     if(!mux && status!=7) begin address<=ad; op<=status; end
   end
 end
endmodule
