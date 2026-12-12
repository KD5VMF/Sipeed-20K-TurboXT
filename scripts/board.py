from pathlib import Path
src=Path('src/ddr3_syn_top.v').read_text()
start=src.index('  tester test(')
end=src.index('  Gowin_rPLL pll')
src=src[:start]+'''
  wire ddr_cs1;
  wire [15:0] byte_mask;
  reg [11:0] start_count=0;
  always @(posedge clk) if(!rst_n) start_count<=start_count+1;
  assign rst_n=start_count[11];
  reg [3:0] init_sync=0;
  always @(posedge clk) init_sync<={init_sync[2:0],init_calib_complete};
  wire reset=!init_sync[3];
  wire [19:0] a;
  wire [7:0] d,ram_q;
  wire [2:0] op;
  wire valid,ready;
  wire mem_access=valid && (op==4 || op==5 || op==6) && a<20'ha0000;
  assign app_burst_number=0;
  assign app_data_end=app_wren;
  ddr_bridge bridge(clk,clk_x1,reset,init_calib_complete,
    mem_access,op==6,a,d,ram_q,ready,app_addr,app_cmd,app_cmd_en,app_cmd_rdy,
    app_data,byte_mask,app_wren,app_data_rdy,app_rdata,app_rdata_valid);
  reg [3:0] phase=0;
  always @(posedge clk) phase<=phase==9 ? 0 : phase+1;
  reg [7:0] rom[0:255];
  initial $readmemh("probe.hex",rom);
  wire [7:0] rd=op==1 ? (a[15:0]==129 ? 8'h42 : 0) :
               a[19:16]==15 ? rom[a[7:0]] : ram_q;
  xt_bus dut(clk,reset,phase>=5,ready,1'b0,1'b0,rd,a,d,op,valid,2'b00);
  reg [7:0] status=0;
  reg first=0;
  always @(posedge clk) begin
    if(reset) status<=8'h10;
    else if(valid && op==2 && a[15:0]==128) begin
      if(d==90) first<=1;
      status<=d==165 && !first ? 8'hfd : d;
    end
  end
  reg [22:0] count=0;
  reg [7:0] baud=0;
  reg [9:0] frame=1023;
  always @(posedge clk) begin
    count<=count+1;
    if(count==0) begin frame<={1'b1,status,1'b0};baud<=0;end
    else if(baud==233) begin baud<=0; frame<={1'b1,frame[9:1]};end
    else baud<=baud+1;
  end
  assign uart_txp=frame[0];
''' +src[end:]
Path('board.sv').write_text(src.replace(".wr_data_mask    (16'h0000)",".wr_data_mask    (byte_mask)"))
if Path('post.inc').exists():
    src=Path('board.sv').read_text()
    src=src[:src.index('  reg [7:0] rom')]+Path('post.inc').read_text()+src[src.index('  Gowin_rPLL pll'):]
    Path('board.sv').write_text(src.replace("&& a<20'ha0000","&& (a<20'ha0000 || a[19:16]==11)"))
if Path('monitor.sv').exists():
    p=Path('board.sv')
    p.write_text(p.read_text().replace('    uart_txp\n','    uart_txp,tmds_d_p,tmds_d_n,tmds_clk_p,tmds_clk_n\n').replace('  wire ddr_cs1;', '''  output [2:0] tmds_d_p,tmds_d_n;
  output tmds_clk_p,tmds_clk_n;
  wire ddr_cs1;''').replace('  Gowin_rPLL pll(','''  monitor display(clk,rst_n,tmds_d_p,tmds_d_n,tmds_clk_p,tmds_clk_n,
     valid && op==6 && a[19:12]==8'hb8,a[11:0],d,valid && op==2 && a[15:1]==15'h1ea);
  Gowin_rPLL pll('''))
if Path('boot.inc').exists():
    p=Path('board.sv')
    src=p.read_text().replace('    uart_txp,tmds','    miso,cs,sck,mosi,uart_txp,tmds')
    src=src.replace('  wire ddr_cs1;', '  input miso; output cs,sck,mosi; wire ddr_cs1;')
    src=src.replace('  wire [7:0] rd=',Path('boot.inc').read_text()+'  wire [7:0] rd=op==1 && selected ? disk : ')
    src=src.replace("rom_q :","rom_q : a[19:11]==9'h190 ? ext_q :")
    p.write_text(src)
    auto=b'@ECHO OFF\r\nPROMPT $P$G\r\nPATH C:\\;C:\\DOS;C:\\UTIL\r\nCLS\r\nECHO FigTroniX Turbo XT\r\nECHO MicroSD read only\r\nVER\r\n'
    config=Path('../../dos/CONFIG.SYS').read_bytes()
    assert len(auto)<188 and len(config)<152
    Path('settings.hex').write_text(''.join(f'{b:02x}\n' for b in auto.ljust(512,b'\x1a')+config.ljust(512,b'\x1a')))
if Path('keyboard.sv').exists():
    p=Path('board.sv')
    src=p.read_text().replace('    miso,cs,','    ulpi_clk,ulpi_dir,ulpi_nxt,ulpi_rst,ulpi_stp,ulpi_data,miso,cs,')
    src=src.replace('  input miso;', '''  input ulpi_clk,ulpi_dir,ulpi_nxt;
  output ulpi_rst,ulpi_stp;
  inout [7:0] ulpi_data;
  input miso;''')
    src=src.replace("d,8'b0,1'b0,scan_ready","d,scan,scan_valid,scan_ready")
    src=src.replace('  xt_io ports','''  wire [7:0] scan;
  wire scan_valid,online;
  keyboard kb(clk,ulpi_clk,ulpi_nxt,ulpi_dir,ulpi_data,ulpi_rst,ulpi_stp,
      reset,scan_ready,scan,scan_valid,online);
  xt_io ports''')
    p.write_text(src)
if Path('debug.sv').exists():
    p=Path('board.sv')
    p.write_text(p.read_text().replace('    ulpi_clk,','    uart_rx,ulpi_clk,').replace('  input ulpi_clk','  input uart_rx;\n  input ulpi_clk').replace('keyboard kb(clk,','keyboard kb(uart_rx,clk,'))
    k=Path('keyboard.sv')
    k.write_text(k.read_text().replace('keyboard(input clk,','keyboard(input uart_rx,clk,').replace(' translate convert(clk,reset,sync[3]^sync[2],payload,',''' wire debug_valid;
 wire [7:0] usage;
 debug_keys injector(clk,reset,uart_rx,debug_valid,usage);
 translate convert(clk,reset,debug_valid || (sync[3]^sync[2]),debug_valid ? {40'b0,usage,16'b0} : payload,'''))
if Path('keyboard.sv').exists():
    p=Path('board.sv')
    s=p.read_text().replace('  reg [7:0] status=255;', '''  reg [7:0] status=255;
  reg [5:0] consumed=0;
  always @(posedge clk) if(scan_valid && scan_ready) consumed<=consumed+1;
  wire [7:0] telemetry=status==0 ? {1'b1,online,consumed} : status;''')
    p.write_text(s.replace('pos==2047 ? status : ch','pos==2047 ? telemetry : ch'))
if Path('hdd_led.sv').exists():
    p=Path('board.sv')
    s=p.read_text().replace('    miso,cs,','    hdd_n,miso,cs,').replace('    uart_rx,ulpi_clk,','    hdd_n,uart_rx,ulpi_clk,')
    s=s.replace('  input miso;', '  output hdd_n; input miso;')
    s=s.replace('  xt_disk #','  hdd_led activity(clk,reset,req || fill,sd_status[7],hdd_n);\n  xt_disk #')
    p.write_text(s)
