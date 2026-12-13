from pathlib import Path
p=Path('tmds.sv')
s=p.read_text()
a,b=s.split(' always @(posedge clk) begin')
a=a.replace('reg [8:0] q;', 'reg [8:0] q;').replace('   balance=-8;', ''' end
 reg [8:0] encoded,word_q;
 reg [1:0] ctl1,ctl2;
 reg de1,de2;
 reg signed [5:0] bal;
 integer j;
 always @* begin
   balance=-8;''').replace('for(i=0;i<8;i=i+1)balance=balance+2*q[i]','for(j=0;j<8;j=j+1)balance=balance+2*encoded[j]')
b=b.replace('q[','word_q[').replace('1\'b0,q}',"1'b0,word_q}").replace('balance','bal').replace('!de)','!de2)').replace(': ctl)',': ctl2)')
p.write_text(a+''' always @(posedge clk) begin
   encoded<=q;word_q<=encoded;bal<=balance;
   ctl1<=ctl;ctl2<=ctl1;de1<=de;de2<=de1;'''+b)
