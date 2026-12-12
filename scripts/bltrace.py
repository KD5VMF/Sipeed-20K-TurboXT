from pathlib import Path as P
p=P('cga.sv')
s=p.read_text().replace('module cga(','module cga(input [12:0] probe,output reg [15:0] sample,')
s=s.replace('pos<=start+offset;',"""pos<=x==1320 ? q2 : start+offset;
   if(x==1322)sample<={a,c};
   q1<=probe;q2<=q1;""").replace(' reg [12:0] pos;', ' reg [12:0] pos,q1,q2;')
p.write_text(s)
p=P('monitor.sv')
p.write_text(p.read_text().replace('module monitor (','module monitor (input [12:0] probe,output [15:0] sample,').replace('renderer(sys','renderer(probe,sample,sys'))
p=P('board.sv')
s=p.read_text()
s=s.replace('  monitor display(clk', '  monitor display(probe[13:1],sample,clk')
s=s.replace('  reg [8:0] baud=0;',"""  wire [15:0] sample;
  reg [15:0] v1,v2;
  reg [13:0] probe=0;
  reg [19:0] ip=0;
  reg [15:0] portnum=0,vwrites=0,gwrites=0,polls=0;
  reg [7:0] mode=0,color=0,bdamode=0,reads=0,acks=0,kbd=0;
  reg [191:0] snap=0;
  reg graphics=0;
  reg [8:0] baud=0;""")
s=s.replace('    if(baud==431) begin',"""    v1<=sample;v2<=v1;
    if(valid && op==4)ip<=a;
    if(valid && op==1)begin
      portnum<=a[15:0];
      if(a[15:0]==16'h3da)polls<=polls+1'b1;
      if(a[15:0]==16'h60)kbd<=kbd+1'b1;
    end
    if(valid && op==0)acks<=acks+1'b1;
    if(req && done)reads<=reads+1'b1;
    if(valid && op==6)begin
      if(a[19:14]==6'h2e)vwrites<=vwrites+1'b1;
      if(a[19:16]==10)gwrites<=gwrites+1'b1;
      if(a==20'h449)bdamode<=d;
    end
    if(valid && op==2 && a[15:0]==16'h3d8)mode<=d;
    if(valid && op==2 && a[15:0]==16'h3d9)color<=d;
    if(baud==431) begin""")
s=s.replace("pos==2047 ? telemetry : ch","pos==2047 ? telemetry : pos>=1976 ? snap[7:0] : graphics ? (probe[0] ? v2[15:8] : v2[7:0]) : ch")
s=s.replace('        bits<=9;',"""        if(pos==2047)begin
          graphics<=mode[1];
          snap<={kbd,acks,reads,bdamode,color,mode,polls,gwrites,vwrites,portnum,4'd0,ip,2'b0,probe,32'h424c5452};
        end else if(pos>=1976 && pos<2000)snap<={8'b0,snap[191:8]};
        else if(pos<1976 && graphics)probe<=probe+1'b1;
        bits<=9;""")
p.write_text(s)
