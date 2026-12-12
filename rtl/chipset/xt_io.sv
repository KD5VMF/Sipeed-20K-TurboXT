// XT base peripherals. One request per maximum-mode bus cycle.
module xt_io(input wire clk,reset,pitclk,strobe,input wire [2:0] op,
 input wire [15:0] port,input wire [7:0] wd, input wire [7:0] scan,
 input wire scan_valid,output wire scan_ready,output wire intr,speaker,
 output reg [7:0] rd);
 wire io_rd=op==1 && strobe,io_wr=op==2 && strobe;
 wire pic_sel=port[9:5]==1,pit_sel=port[9:5]==2,ppi_sel=port[9:5]==3;
 wire [7:0] pic,pit,ppi,pb;
 wire t0,t1,t2;
 reg [7:0] key;
 reg pending;
 assign scan_ready=!pending && !pb[7];
 always @(posedge clk) begin
   if(reset || pb[7]) begin pending<=0; key<=0; end
   else if(scan_valid && scan_ready) begin key<=scan; pending<=1; end
 end
 KF8259 ic(.clock(clk),.reset(reset),.chip_select_n(!pic_sel),
 .read_enable_n(!io_rd),.write_enable_n(!io_wr),.address(port[0]),
 .data_bus_in(wd),.data_bus_out(pic),.cascade_in(3'b0),.slave_program_n(1'b1),
 .interrupt_acknowledge_n(!(strobe && op==0)),.interrupt_to_cpu(intr),
 .interrupt_request({6'b0,pending,t0}));
 KF8253 timer(.clock(clk),.reset(reset),.chip_select_n(!pit_sel),
 .read_enable_n(!io_rd),.write_enable_n(!io_wr),.address(port[1:0]),
 .data_bus_in(wd),.data_bus_out(pit),
 .counter_0_clock(pitclk),.counter_1_clock(pitclk),.counter_2_clock(pitclk),
 .counter_0_gate(1'b1),.counter_1_gate(1'b1),.counter_2_gate(pb[0]),
 .counter_0_out(t0),.counter_1_out(t1),.counter_2_out(t2));
 KF8255 pi(.clock(clk),.reset(reset),.chip_select_n(!ppi_sel),
 .read_enable_n(!io_rd),.write_enable_n(!io_wr),.address(port[1:0]),
 .data_bus_in(wd),.data_bus_out(ppi),.port_a_in(key),.port_b_in(8'b0),
 .port_b_out(pb),.port_c_in({2'b0,t2,t1,pb[3]?4'h2:4'hd}));
 assign speaker=t2 && pb[1];
 always @(posedge clk) begin
   if(reset) rd<=8'hff;
   else if(strobe && op==0) rd<=pic;
   else if(io_rd) rd<=pic_sel?pic:pit_sel?pit:ppi_sel?ppi:8'hff;
 end
endmodule
