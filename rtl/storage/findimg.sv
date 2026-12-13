// SDHC, 512-byte LBAs. The guest sees only the selected raw image.
// Validate the entire FAT chain before publishing any mapping to the guest.
module findimg(input clk, input req,writing,input [21:0] lba,
 input [7:0] status,data,input [8:0] ix,input fill,
 output reg ask=0,output reg wr=0,output reg [31:0] addr=0,
 output reg mounted=0,output reg rejected=0,output reg done=0,err=0,
 output userfill,output [2:0] stage,
 output reg [7:0] heads=64,output reg [5:0] spt=63,
 output reg [9:0] lastc=0,output reg [22:0] length=0,
 output permit);
 localparam MBR=0,BPB=1,PARSE=2,LAYOUT=3,ROOT=4,DIR=5,LINK=6,FAT=7,
   COPY=8,GET=9,USELINK=10,NEWEXT=11,MAP=12,LOOK=13,FETCH=14,
   INNER=15,BOOT=16,GEOM=17,IDLE=18,GUEST=19,RESULT=20,
   FAILED=21,NEXT=22,BOUND=23,CLADDR=24,DECIDE=25,SCAN=26,PARAM=27;
 reg [4:0] st=MBR;
 reg [2:0] reason=2;
 reg started=0;
 assign stage=rejected ? reason : mounted ? 3'd1:3'd0;
 reg [2:0] part=0;
 reg [31:0] volume=0,limit=0,fat0,fatsz,root0,data0,volend;
 reg [7:0] unit,copies;
 reg [15:0] bps,resv,nroot,total16,fat16,tracks,sides;
 reg [31:0] total32,fat32,root32;
 reg [7:0] spc,nfats,ptype,opcode;
 reg [15:0] sig,flags;
 reg [31:0] rel,plen;
 reg active,gotpart;
 reg [23:0] history;
 wire [31:0] word4={data,history};
 wire [15:0] word2=word4[31:16];
 wire [5:0] pn=ix-9'd446;
 wire inpart=ix>=446 && ix<510;
 wire [1:0] pnum=pn[5:4];
 wire matchpart=(st==MBR && pnum==part[1:0]) ||
    (st==INNER && (active || !gotpart));
 reg [7:0] kind;
 reg [31:0] tmpbase;
 function automatic isfat(input [7:0] t);
  isfat=t==4 || t==6 || t==14 || t==11 || t==12;
 endfunction
 wire [31:0] tot=total16!=0 ? {16'b0,total16}:total32;
 wire signedboot=sig==16'haa55 && (opcode==8'heb || opcode==8'he9);
 wire plausible=signedboot && bps==512 && spc!=0 && (spc&(spc-1'b1))==0 &&
    (nfats==1 || nfats==2) && resv!=0 && tot!=0;
 reg bigfat;
 reg [2:0] shift;
 reg [27:0] cluster,maxcluster;
 reg [31:0] diraddr;
 reg [12:0] dirleft;
 reg [15:0] budget;
 reg [87:0] namebuf;
 reg [15:0] highcl,lowcl;
 reg normal,found,ended,readonly;
 reg [31:0] filebytes;
 reg [27:0] first;
 reg [31:0] clusteraddr;
 
 // Single-sector FAT cache, compared word-for-word with FAT2.
 reg [31:0] cache[0:127],cached;
 reg [31:0] cacheaddr;
 reg valid=0,diff,dirlink;
 wire [31:0] fataddr=fat0+(bigfat ? (cluster>>7):(cluster>>8));
 wire [6:0] slot=bigfat ? cluster[6:0]:cluster[7:1];
 wire [27:0] link=bigfat ? cached[27:0] : {12'b0,cluster[0]?cached[31:16]:cached[15:0]};
 wire eoc=bigfat ? link>=28'hffffff8 : link>=65528;
 wire badlink=link<2 || link>maxcluster || (bigfat ? link>=28'hffffff0 : link>=65520);
 always @(posedge clk)begin
  cached<=cache[st==COPY ? ix[8:2]:slot];
  if(ask && fill && st==FAT && ix[1:0]==3)cache[ix[8:2]]<=word4;
 end
 // One record per contiguous run: first logical sector and physical bias.
 reg [53:0] extents[0:127],run;
 reg [6:0] last=0,scan;
 reg [22:0] offset;
 reg [21:0] logical;
 reg [31:0] inputsector,bootsector,innerend;
 reg [22:0] left;
 reg [15:0] per_cyl;
 reg [10:0] cylinders;
 reg [4:0] purpose;
 always @(posedge clk)begin
  if(st==NEWEXT)extents[last]<={offset[21:0],clusteraddr-offset};
  run<=extents[scan];
 end
 assign userfill=fill && ask && st==GUEST && !wr;
 assign permit=mounted && ask && st==GUEST && wr && !readonly &&
   logical>bootsector && logical<innerend && logical<length &&
   addr>=data0 && addr<volend && addr!=0 &&
   !(volume==6291456 && addr>=12582912 && addr<12648448);
 task automatic request(input [31:0] sector,input [4:0] typecode);
 begin
  addr<=sector;ask<=1;wr<=0;st<=typecode;sig<=0;gotpart<=0;ptype<=0;
 end endtask
 always @(posedge clk)begin
  if(status==64)started<=1;
  // Initial transient SD errors are retried inside sd_rw.
  if(status[7] && started)begin reason<=5;rejected<=1;st<=FAILED;done<=1;err<=1;ask<=0;wr<=0;end
  else if(ask)begin
   if(fill)begin
    history<=word4[31:8];
    case(ix)
     0:opcode<=data;
     12:bps<=word2;
     13:spc<=data;
     15:resv<=word2;
     16:nfats<=data;
     18:nroot<=word2;
     20:total16<=word2;
     23:fat16<=word2;
     25:tracks<=word2;
     27:sides<=word2;
     35:total32<=word4;
     39:fat32<=word4;
     41:flags<=word2;
     47:root32<=word4;
     511:sig<=word2;
    endcase
    if(inpart)case(pn[3:0])
     0:active<=data==128;
     4:kind<=data;
     11:tmpbase<=word4;
     15:if(matchpart && isfat(kind))begin
       gotpart<=1;ptype<=kind;rel<=tmpbase;plen<=word4;
     end
    endcase
    if(st==DIR && !found && !ended)begin
     if(ix[4:0]==0 && data==0)ended<=1;
     if(ix[4:0]<11)namebuf<={namebuf[79:0],data};
     case(ix[4:0])
      11:begin normal<=(data&8'h18)==0;readonly<=data[0];end
      21:highcl<=word2;
      27:lowcl<=word2;
      31:if(normal && namebuf=="DOS622  IMG")begin
       found<=1;filebytes<=word4;first<={bigfat?highcl[11:0]:12'd0,lowcl};
      end
     endcase
    end
    if(st==COPY && ix[1:0]==3 && cached!=word4)diff<=1;
   end
   if(status==65)begin
    ask<=0;wr<=0;
    case(st)
     MBR:st<=DECIDE;
     BPB:st<=PARSE;
     DIR:st<=SCAN;
     FAT:begin valid<=copies==1;st<=copies==1 ? GET:COPY;end
     COPY:begin valid<=!diff;st<=diff ? FAILED:GET;end
     INNER:st<=PARAM;
     BOOT:st<=BOUND;
     GUEST:begin done<=1;st<=RESULT;end
     default:st<=FAILED;
    endcase
   end
  end else if(status==64)case(st)
   MBR:request(0,MBR);
   DECIDE:begin
    if(part==0 && !gotpart && plausible && ((fat16!=0 && nroot!=0) || (fat16==0 && nroot==0)))begin
     volume<=0;limit<=tot;part<=4;st<=PARSE;
    end else if(sig==16'haa55 && gotpart && rel!=0 && plen!=0 && rel+plen>rel)begin
     volume<=rel;limit<=plen;st<=BPB;
    end else st<=NEXT;
   end
   NEXT:if(part>=3)st<=FAILED;else begin part<=part+1'b1;st<=MBR;end
   BPB:request(volume,BPB);
   PARSE:begin
    if(!plausible || tot>limit || volume+tot<=volume ||
       (fat16==0 ? (nroot!=0 || (flags[7] && flags[3:0]!=0) || fat32==0 || fat32>32'h200000) : nroot==0))st<=NEXT;
    else begin
     unit<=spc;copies<=nfats;volend<=volume+tot;fat0<=volume+resv;
     fatsz<=fat16!=0 ? {16'b0,fat16}:fat32;bigfat<=fat16==0;
     cluster<=root32[27:0];valid<=0;budget<=0;found<=0;ended<=0;
     case(spc)
      1:shift<=0;2:shift<=1;4:shift<=2;8:shift<=3;
      16:shift<=4;32:shift<=5;64:shift<=6;128:shift<=7;
     endcase
     st<=LAYOUT;
    end
   end
   LAYOUT:begin
    root0<=fat0+(nfats==2 ? fatsz<<1:fatsz);
    dirleft<=({1'b0,nroot}+17'd15)>>4;
    st<=ROOT;
   end
   ROOT:begin
    data0<=root0+dirleft;diraddr<=root0;
    if(fat0<volume || root0<=fat0 || root0+dirleft<root0 || root0+dirleft>=volend)st<=NEXT;
    else st<=CLADDR;
   end
   CLADDR:begin
    maxcluster<=((volend-data0)>>shift)+1;
    if(((volend-data0)>>shift)<4085 ||
       ((volend-data0)>>shift)>(bigfat ? 32'hfffffee:32'd65524) ||
       ((volend-data0)>>shift)+1 >= (fatsz<<(bigfat?7:8)))st<=NEXT;
    else st<=bigfat ? LINK:DIR;
    dirlink<=1;
   end
   DIR:request(diraddr,DIR);
   SCAN:begin
    if(found)begin
     reason<=3;
     if(filebytes[8:0]!=0 || filebytes<32768 || filebytes>32'h80000000)st<=FAILED;
     else begin
      cluster<=first;length<=filebytes[31:9];last<=0;offset<=0;dirlink<=0;st<=LINK;
     end
    end else if(ended || &budget)st<=NEXT;
    else if(dirleft>1)begin dirleft<=dirleft-1'b1;diraddr<=diraddr+1'b1;budget<=budget+1'b1;st<=DIR;end
    else if(bigfat)begin budget<=budget+1'b1;st<=GET;end
    else st<=NEXT;
   end
   LINK:begin
    clusteraddr<=data0+(({4'b0,cluster}-2)<<shift);
    if(cluster<2 || cluster>maxcluster)st<=FAILED;
    else if(dirlink)begin
     diraddr<=data0+(({4'b0,cluster}-2)<<shift);dirleft<=unit;st<=DIR;
    end else st<=NEWEXT;
   end
   NEWEXT:st<=GET;
   GET:if(!valid || cacheaddr!=fataddr)begin
     cacheaddr<=fataddr;valid<=0;diff<=0;request(fataddr,FAT);
    end else st<=USELINK;
   COPY:request(cacheaddr+fatsz,COPY);
   USELINK:begin
    if(dirlink)begin
     if(eoc)st<=NEXT;
     else if(badlink)st<=FAILED;
     else begin cluster<=link;st<=LINK;end
    end else if(offset+unit>=length)begin
     if(!eoc)st<=FAILED;
     else begin reason<=4;logical<=0;purpose<=INNER;st<=MAP;end
    end else if(badlink)st<=FAILED;
    else begin
     cluster<=link;offset<=offset+unit;
     if(link==cluster+1'b1)st<=GET;
     else if(&last)st<=FAILED;
     else begin last<=last+1'b1;st<=LINK;end
    end
   end
   MAP:begin scan<=last;st<=LOOK;end
   LOOK:st<=FETCH;
   FETCH:if(logical<run[53:32])begin
     if(scan==0)st<=FAILED;else begin scan<=scan-1'b1;st<=LOOK;end
    end else begin inputsector<=run[31:0]+logical;st<=28;end
   PARAM:if(sig!=16'haa55)st<=FAILED;
    else if(gotpart && rel!=0 && plen!=0 && rel+plen>rel && rel+plen<=length)begin
     bootsector<=rel;innerend<=rel+plen;logical<=rel[21:0];purpose<=BOOT;st<=MAP;
    end else if(plausible && tot<=length)begin bootsector<=0;innerend<=tot;st<=BOUND;end
    else st<=FAILED;
   BOUND:begin
    if(!plausible || sides==0 || sides>255 || tracks==0 || tracks>63 ||
       tot>innerend-bootsector || nroot==0 || fat16==0)st<=FAILED;
    else begin
     heads<=sides[7:0];spt<=tracks[5:0];per_cyl<=sides[7:0]*tracks[5:0];
     left<=length;cylinders<=0;st<=GEOM;
    end
   end
   GEOM:if(left>=per_cyl && cylinders<1024)begin
     left<=left-per_cyl;cylinders<=cylinders+1'b1;
    end else if(cylinders==0 || (left>length-innerend && cylinders==1024))st<=FAILED;
    else begin
     // Include the last partial cylinder only if the partition uses it.
     lastc<=left>length-innerend ? cylinders[9:0]:cylinders[9:0]-1'b1;
     mounted<=1;st<=IDLE;
    end
   IDLE:if(req)begin
    logical<=lba;purpose<=GUEST;
    if(lba>=length || (writing && (readonly || lba<=bootsector || lba>=innerend)))begin
     done<=1;err<=1;st<=RESULT;
    end else st<=MAP;
   end
   RESULT:if(!req)begin done<=0;err<=0;st<=IDLE;end
   FAILED:begin rejected<=1;done<=1;err<=1;end
   28:begin
    if(inputsector<data0 || inputsector>=volend)st<=FAILED;
    else begin request(inputsector,purpose);wr<=purpose==GUEST && writing;end
   end
  endcase
 end

endmodule
