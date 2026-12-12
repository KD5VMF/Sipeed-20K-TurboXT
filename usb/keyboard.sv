// Adapted from kami4ka/tang_computer gateware/usb_host.py (MIT).
// Low-speed HID through the USB3317 six-pin serial interface.
module keyboard(input clk,ulpi_clk,ulpi_nxt,ulpi_dir,inout [7:0] ulpi_data,
 output ulpi_rst,ulpi_stp,input reset,ready,output [7:0] scan,output valid,output connected);
 reg [16:0] start=0;
 always @(posedge clk) if(!start[16]) start<=start+1;
 assign ulpi_rst=start[16];
 reg [1:0] release_sync=0;
 reg [15:0] delay=0;
 reg [2:0] state=0;
 reg [1:0] idx=0;
 wire [7:0] cmd=idx==0 ? 8'h84 : idx==1 ? 8'h8a : 8'h87;
 wire [7:0] datum=idx==0 ? 8'h45 : idx==1 ? 8'h26 : 8'h09;
 wire [7:0] bus=state==1 ? cmd : state==2 ? datum : 0;
 wire [63:0] packet;
 wire txp,txm,oe,report,err;
 wire [1:0] typ;
 wire [7:0] key,mods;
 reg [2:0] div=0;
 always @(posedge ulpi_clk) div<=div==4 ? 0 : div+1;
 usb_hid_host host(.usbclk(ulpi_clk),.ce(div==4),.usbrst_n(state==5),
 .usb_dp(ulpi_data[4]),.usb_dm(ulpi_data[5]),.txp(txp),.txm(txm),.oe(oe),
 .dbg_hid_report(packet),.typ(typ),.report(report),.conerr(err),.key1(key),.key_modifiers(mods));
 assign ulpi_stp=state==3;
 assign ulpi_data=state==5 ? {5'bzzzzz,~txp & ~txm,txp,oe} : (state==4 || ulpi_dir || !release_sync[1]) ? 8'bz : bus;
 always @(posedge ulpi_clk) begin
   release_sync<={release_sync[0],ulpi_rst};
   if(!release_sync[1]) begin state<=0;delay<=0;idx<=0;end
   else case(state)
    0:begin delay<=delay+1;if(&delay) state<=1;end
    1:if(!ulpi_dir && ulpi_nxt) state<=2;
    2:if(ulpi_dir) state<=1;else if(ulpi_nxt) state<=3;
    3:if(idx==2) state<=4;else begin idx<=idx+1;state<=1;end
    4:begin delay<=delay+1;if(delay==1023) state<=5;end
   endcase
 end
 reg toggle=0,online=0;
 reg [63:0] payload=0;
 always @(posedge ulpi_clk) if(div==4) begin
   online<=typ==1;
   if((typ==1 && report) || (typ!=1 && online)) begin
      payload<=typ==1 ? packet : 0;
      toggle<=!toggle;
   end
 end
 reg [3:0] sync=0;
 reg [1:0] detect=0;
 always @(posedge clk) begin
   sync<={sync[2:0],toggle};
   detect<={detect[0],online};
 end
 assign connected=detect[1];
 wire full,push;
 wire [7:0] code;
 translate convert(clk,reset,sync[3]^sync[2],payload,full,push,code);
 scan_fifo fifo(clk,reset,push,code,full,scan,valid,ready);
endmodule
