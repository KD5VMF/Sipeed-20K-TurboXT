  reg [7:0] rom[0:16383], rom_q;
  initial $readmemh("xt88.hex",rom);
  always @(posedge clk) rom_q<=rom[a[13:0]];
  wire intr,scan_ready,speaker;
  wire [7:0] io;
  reg [31:0] pit=0;
  always @(posedge clk) pit<=pit+32'd189800000;
  xt_io ports(clk,reset,pit[31],valid,op,a[15:0],d,8'b0,1'b0,scan_ready,intr,speaker,io);
  reg [21:0] tick=0;
  always @(posedge clk) tick<=tick+1;
  wire [7:0] rd=op==1 && a[15:0]==16'h3da ? {4'b0,tick[18],2'b0,tick[9]} :
       op<2 ? io : a>=20'hfc000 ? rom_q :
       (a<20'ha0000 || a[19:16]==11) ? ram_q : 8'hff;
  xt_bus dut(clk,reset,phase>=5,ready,intr,1'b0,rd,a,d,op,valid,2'b00);
  reg [7:0] status=255;
  reg [7:0] screen[0:2047],ch;
  reg [11:0] pos=0;
  always @(posedge clk) begin
    if(valid && op==2 && a[15:0]==128) status<=d;
    if(valid && op==6 && a[19:12]==8'hb8 && !a[0]) screen[a[11:1]]<=d;
    ch<=screen[pos[10:0]];
  end
  // one raw POST byte after the delimiter, followed by 2000 text bytes
  reg [7:0] baud=0;
  reg [3:0] bits=0;
  reg [9:0] frame=1023;
  always @(posedge clk) begin
    if(baud==233) begin
      baud<=0;
      if(bits==0) begin
        frame<={1'b1,pos==2046 ? 8'hfe : pos==2047 ? status : ch,1'b0};
        pos<=pos==1999 ? 2046 : pos==2047 ? 0 : pos+1;
        bits<=9;
      end else begin frame<={1'b1,frame[9:1]};bits<=bits-1;end
    end else baud<=baud+1;
  end
  assign uart_txp=frame[0];
