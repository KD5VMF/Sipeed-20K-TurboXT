  // Find DOS622.IMG on partition two and verify all 64000 clusters in both
  // copies of its FAT. Timestamps and unrelated directory entries may change.
  reg [2:0] stage=0;
  reg checking=0,mounted=0,rejected=0;
  reg [8:0] page=0;
  reg [31:0] probe_sector,expected;
  reg [31:0] digest=32'hffffffff;
  function automatic [31:0] crc32step(input [31:0] prior,input [7:0] octet);
    integer j; reg [31:0] c;
    begin
      c=prior^octet;
      for(j=0;j<8;j=j+1)c=(c>>1)^(c[0] ? 32'hedb88320 : 0);
      crc32step=c;
    end
  endfunction
  always @* begin
    expected=0;
    case(stage)
      0:begin probe_sector=0;expected=@MBR@;end
      1:begin probe_sector=6291456;expected=@BPB@;end
      2:probe_sector=6292032+page;
      3:probe_sector=6291520+page;
      4:begin probe_sector=6292096;expected=@VM@;end
      default:begin probe_sector=6292159;expected=@VBR@;end
    endcase
  end
  reg [87:0] filename;
  reg [15:0] first;
  reg [23:0] sz;
  reg [7:0] lo;
  reg found=0,badmap=0,regular;
  wire [15:0] cluster={page[7:0],index[8:1]};
  wire [15:0] linkvalue={sd_byte,lo};
  always @(posedge sys) begin
    if(!mounted && !rejected) begin
      if(fill) begin
        digest<=crc32step(digest,sd_byte);
        if(stage==2)begin
          if(index[4:0]<11)filename<={filename[79:0],sd_byte};
          if(index[4:0]==11)regular<=(sd_byte & 8'h19)==0;
          if(index[4:0]==26 || index[4:0]==27)first<={sd_byte,first[15:8]};
          if(index[4:0]>=28)sz<={sd_byte,sz[23:8]};
          if(index[4:0]==31 && regular && filename=="DOS622  IMG" &&
             first==2 && {sd_byte,sz}==32'h7d000000)found<=1;
        end
        if(stage==3)begin
          lo<=sd_byte;
          if(index[0] && cluster>=2 && cluster<=64001 &&
            (cluster==64001 ? linkvalue<65528 : linkvalue!=cluster+1'b1))badmap<=1;
        end
      end
      if(sd_status==64 && !checking) begin checking<=1;digest<=32'hffffffff;end
      if(checking && sd_status==65) begin
        checking<=0;
        if(stage==2)begin
          if(found)begin stage<=3;page<=0;end
          else if(page==63)rejected<=1;else page<=page+1'b1;
        end else if(stage==3)begin
          if(badmap)rejected<=1;
          else if(page==511)stage<=4;else page<=page+1'b1;
        end else if(~digest!=expected)rejected<=1;
        else if(stage==5)mounted<=1;
        else stage<=stage+1'b1;
      end
    end
  end
  wire failed=sd_status[7] || rejected;
  wire done=failed || (mounted && sd_status==65);
  wire [7:0] outbound;
  sd_rw reader(sys,miso,checking || (mounted && req),mounted && writing,
       outbound,mounted ? {10'b0,lba}+32'd6292096 : probe_sector,
       cs,sck,mosi,sd_status,index,sd_byte,fill);
