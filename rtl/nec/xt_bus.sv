// SPDX-License-Identifier: GPL-2.0
// Serialize NEC native-mode cycles for the XT motherboard. Advance the
// core only on acknowledged cycles. Unaligned words are split by the BCU.
module xt_bus(input wire clk,reset,cpu_clk,ready,intr,nmi,input [7:0] rdata,
 output reg [19:0] address,output reg [7:0] wdata,output reg [2:0] op,
 output reg strobe,input [1:0] speed);
 wire [23:0] a;
 wire [15:0] q;
 wire ube,rw,mem,b0,b1,bc;
 reg phase=0;
 reg [2:0] state=0;
 reg [15:0] din;
 reg second,high;
 wire run_cpu=state==0;
 V33 core(.clk(clk),.ce_1(run_cpu && !phase),.ce_2(run_cpu && phase),.reset(reset),
 .hldrq(1'b0),.n_ready(1'b0),.bs16(1'b0),.n_ube(ube),.r_w(rw),
 .m_io(mem),.busst0(b0),.busst1(b1),.n_bcyst(bc),.intreq(intr),
 .n_nmi(!nmi),.n_cpbusy(1'b1),.n_cperr(1'b1),.cpreq(1'b0),
 .addr(a),.dout(q),.din(din),.turbo(1'b1));
 always @(posedge clk)begin
   strobe<=0;
   if(reset)begin phase<=0;state<=0;op<=7;address<=0;end
   else case(state)
    0:begin
      phase<=!phase;
      if(phase && !bc && !b1)begin
        op<=mem ? (!rw ? 6 : b0 ? 5 : 4) : !b0 ? 0 : rw ? 1 : 2;
        address<=(!mem && !b0) ? 0 : a[19:0];
        high<=(mem || b0) && a[0];
        second<=(mem || b0) && !a[0] && !ube;
        wdata<=a[0] ? q[15:8] : q[7:0];
        strobe<=1;state<=1;
      end
    end
    1:state<=2;
    2:if(ready)begin
      if(high)din[15:8]<=rdata;else din[7:0]<=rdata;
      if(second)begin
        second<=0;high<=1;address<=address+1'b1;
        wdata<=q[15:8];strobe<=1;state<=1;
      end else state<=0;
    end
   endcase
 end
endmodule
