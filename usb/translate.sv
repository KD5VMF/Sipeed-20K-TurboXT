// Compare complete boot reports and emit one make or break at a time.
// Collapsed XT keypad codes for extended keys and combined left/right Ctrl, Alt.
module translate #(parameter FIRST=13500000, AGAIN=1350000)(
 input clk,reset,update,input [63:0] packet,input full,output reg push,output reg [7:0] code);
 reg [63:0] prior=0,current=0;
 reg [6:0] key=100,held=0;
 reg [23:0] timer=0;
 function automatic present(input [63:0] pkt,input [6:0] k);
   integer j;
   begin
    case(k)
     0:present=pkt[0]|pkt[4];
     1:present=pkt[1];
     2:present=pkt[2]|pkt[6];
     3:present=pkt[5];
     default:begin
       present=0;
       for(j=2;j<8;j=j+1) if(pkt[j*8+:8]==k) present=1;
     end
    endcase
   end
 endfunction
 function automatic [6:0] scan(input [6:0] k);
 begin
 case(k)
 0:scan=29;
 1:scan=42;
 2:scan=56;
 3:scan=54;
 4:scan=30;
 5:scan=48;
 6:scan=46;
 7:scan=32;
 8:scan=18;
 9:scan=33;
 10:scan=34;
 11:scan=35;
 12:scan=23;
 13:scan=36;
 14:scan=37;
 15:scan=38;
 16:scan=50;
 17:scan=49;
 18:scan=24;
 19:scan=25;
 20:scan=16;
 21:scan=19;
 22:scan=31;
 23:scan=20;
 24:scan=22;
 25:scan=47;
 26:scan=17;
 27:scan=45;
 28:scan=21;
 29:scan=44;
 30:scan=2;
 31:scan=3;
 32:scan=4;
 33:scan=5;
 34:scan=6;
 35:scan=7;
 36:scan=8;
 37:scan=9;
 38:scan=10;
 39:scan=11;
 40:scan=28;
 41:scan=1;
 42:scan=14;
 43:scan=15;
 44:scan=57;
 45:scan=12;
 46:scan=13;
 47:scan=26;
 48:scan=27;
 49:scan=43;
 50:scan=43;
 51:scan=39;
 52:scan=40;
 53:scan=41;
 54:scan=51;
 55:scan=52;
 56:scan=53;
 57:scan=58;
 58:scan=59;
 59:scan=60;
 60:scan=61;
 61:scan=62;
 62:scan=63;
 63:scan=64;
 64:scan=65;
 65:scan=66;
 66:scan=67;
 67:scan=68;
 68:scan=87;
 69:scan=88;
 70:scan=55;
 71:scan=70;
 72:scan=0;
 73:scan=82;
 74:scan=71;
 75:scan=73;
 76:scan=83;
 77:scan=79;
 78:scan=81;
 79:scan=77;
 80:scan=75;
 81:scan=80;
 82:scan=72;
 83:scan=69;
 84:scan=53;
 85:scan=55;
 86:scan=74;
 87:scan=78;
 88:scan=28;
 89:scan=79;
 90:scan=80;
 91:scan=81;
 92:scan=75;
 93:scan=76;
 94:scan=77;
 95:scan=71;
 96:scan=72;
 97:scan=73;
 98:scan=82;
 99:scan=83;
 default:scan=0;
 endcase
 end endfunction
 wire now=present(current,key);
 wire before_key=present(prior,key);
 wire changed=now!=before_key && scan(key)!=0;
 always @(posedge clk) begin
   push<=0;
   if(reset) begin prior<=0;current<=0;key<=100;held<=0;timer<=0;end
   else begin
     if(timer!=0) timer<=timer-1;
     if(update && packet[23:16]!=1) begin prior<=current;current<=packet;key<=0;end
     else if(key<100 && !full && !push) begin
       key<=key+1;
       if(changed) begin
         push<=1;code<={!now,scan(key)};
         if(now && key>=4 && key!=57 && key!=83) begin held<=key;timer<=FIRST;end
         if(!now && held==key) held<=0;
       end
     end else if(key==100 && held!=0 && timer==0 && !full && !push) begin
       code<={1'b0,scan(held)};push<=1;timer<=AGAIN;
     end
   end
 end
endmodule
