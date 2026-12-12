module monitor (
    input  wire       clk,
    input  wire       rst_n,
    output wire [2:0] tmds_d_p,
    output wire [2:0] tmds_d_n,
    output wire       tmds_clk_p,
    output wire       tmds_clk_n,
    input wire wr, input wire [11:0] addr, input wire [7:0] value,input wire crtc
);
    wire fclk, lock, pclk;

    rPLL #(
        .FCLKIN("27"), .DEVICE("GW2A-18C"),
        .IDIV_SEL(3),
        .FBDIV_SEL(54),
        .ODIV_SEL(2),
        .DYN_IDIV_SEL("false"), .DYN_FBDIV_SEL("false"), .DYN_ODIV_SEL("false"),
        .CLKFB_SEL("internal"), .DYN_SDIV_SEL(2)
    ) pll (
        .CLKIN(clk), .CLKFB(1'b0), .RESET(~rst_n), .RESET_P(1'b0),
        .FBDSEL(6'b0), .IDSEL(6'b0), .ODSEL(6'b0), .PSDA(4'b0), .DUTYDA(4'b0), .FDLY(4'b0),
        .CLKOUT(fclk), .LOCK(lock), .CLKOUTP(), .CLKOUTD(), .CLKOUTD3()
    );

    CLKDIV #(.DIV_MODE("5")) div5 (.HCLKIN(fclk), .RESETN(lock), .CALIB(1'b0), .CLKOUT(pclk));

    // reset released two pixel clocks after lock
    reg [1:0] rst_sync = 2'b00;
    always @(posedge pclk or negedge lock)
        if (!lock) rst_sync <= 2'b00;
        else       rst_sync <= {rst_sync[0], 1'b1};
    wire hdmi_rst_n = rst_sync[1];
 reg [10:0] x=0;
 reg [9:0] y=0;
 reg [5:0] frames=0;
 reg [7:0] font[0:2047];
 reg [4:0] selected=0;
 reg [10:0] cursor=0,latched=0;
 reg disabled=0,hidden=0;
 always @(posedge clk) if(crtc) begin
   if(!addr[0]) selected<=value[4:0];
   else case(selected)
     10:disabled<=value[5];
     14:cursor[10:8]<=value[2:0];
     15:cursor[7:0]<=value;
   endcase
 end
 reg [10:0] cur1=0,cur2=0;
 reg [1:0] dis=0;
 reg cur0=0,draw=0;
 always @(posedge pclk) begin
   cur1<=cursor;cur2<=cur1;dis<={dis[0],disabled};
   if(x==0 && y==721) begin latched<=cur2;hidden<=dis[1];end
   cur0<=cell_addr==latched && gy>=6 && frames[4] && !hidden;
   draw<=cur0;
 end
 reg [7:0] chars[0:2047],attrs[0:2047];
 always @(posedge clk) begin
   if(wr && !addr[0]) chars[addr[11:1]]<=value;
   if(wr && addr[0]) attrs[addr[11:1]]<=value;
 end
 initial $readmemh("font.hex",font);
 wire [9:0] sy=y-10'd60;
 wire [4:0] row=sy/24;
 wire [2:0] gy=(sy%24)/3;
 wire [10:0] cell_addr=row*80+x[10:4];
 reg [7:0] code,at0,attr,glyph;
 reg [2:0] scan;
 reg [10:0] x1,px;
 reg [9:0] y1,py;
 always @(posedge pclk) begin
   if(!hdmi_rst_n) begin x<=0;y<=0;frames<=0;end
   else if(x==1649) begin
     x<=0;
     if(y==749) begin y<=0;frames<=frames+1;end
     else y<=y+1;
   end else x<=x+1;
   code<=chars[cell_addr];at0<=attrs[cell_addr];scan<=gy;
   glyph<=font[{code,scan}];attr<=at0;
   x1<=x;y1<=y;px<=x1;py<=y1;
 end
 wire fg=draw || glyph[7-px[3:1]] && !(attr[7] && frames[5]);
 wire [3:0] idx=py<60 || py>=660 ? 4'd0 : fg ? attr[3:0] : {1'b0,attr[6:4]};
 wire [39:0] sym;
 for(genvar k=0;k<3;k=k+1) begin
   wire [7:0] intensity=(k==1 && idx==6) ? 8'h55 : {4{idx[k],idx[3]}};
   tmds encoder(pclk,!hdmi_rst_n,px<1280 && py<720,
       k==0 ? {py>=725 && py<730,px>=1390 && px<1430} : 2'b00,
       intensity,sym[10*k+:10]);
 end
    assign sym[39:30] = 10'b0000011111;     // TMDS clock lane

    genvar i;
    generate
        for (i = 0; i < 4; i = i + 1) begin : lane
            wire q;
            OSER10 s (
                .Q(q), .PCLK(pclk), .FCLK(fclk), .RESET(~hdmi_rst_n),
                .D0(sym[10*i+0]), .D1(sym[10*i+1]), .D2(sym[10*i+2]), .D3(sym[10*i+3]), .D4(sym[10*i+4]),
                .D5(sym[10*i+5]), .D6(sym[10*i+6]), .D7(sym[10*i+7]), .D8(sym[10*i+8]), .D9(sym[10*i+9])
            );
            if (i < 3) begin : d
                TLVDS_OBUF b (.I(q), .O(tmds_d_p[i]), .OB(tmds_d_n[i]));
            end else begin : c
                TLVDS_OBUF b (.I(q), .O(tmds_clk_p), .OB(tmds_clk_n));
            end
        end
    endgenerate


endmodule
