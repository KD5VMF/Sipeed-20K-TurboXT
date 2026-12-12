  reg [7:0] extension[0:2047],ext_q;
  initial $readmemh("disk.hex",extension);
  always @(posedge clk) ext_q<=extension[a[10:0]];
  wire selected=a[15:3]==13'h60;
  wire [7:0] disk,sd_byte,sd_status;
  wire req,writing,fill;
  wire [8:0] index;
  wire [21:0] lba;
  wire failed=sd_status[7] || writing;
  wire done=failed || sd_status==8'h41;
  // The inspected FAT16 chain is contiguous, clusters 4 through 31267.
  // The physical card is always read-only. Substitute boot settings in flight.
  sd_reader reader(clk,miso,req && !writing,{10'b0,lba}+32'd2600,
       cs,sck,mosi,sd_status,index,sd_byte,fill);
  reg [7:0] settings[0:1023];
  initial $readmemh("settings.hex",settings);
  wire [7:0] source=lba==544527 || lba==1398351 ?
          settings[{lba==1398351,index}] : sd_byte;
  xt_disk #(.CYLINDERS(991)) drive(clk,reset,valid && op==1 && selected,
    valid && op==2 && selected,a[2:0],d,disk,req,writing,lba,done,failed,index,fill,source,);
