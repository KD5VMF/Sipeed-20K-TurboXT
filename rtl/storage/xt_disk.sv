// CHS front end for the XT88 INT 13h ROM. Backend fills/drains one sector
// through the second port and holds done until req is withdrawn.
module xt_disk #(parameter CYLINDERS=16)(input wire clk,reset,io_rd,io_wr,input wire [2:0] port,
 input wire [7:0] wd,output reg [7:0] rd,output reg req,output reg writing,
 output wire [21:0] lba,input wire done,failed,input wire [8:0] offset,
 input wire fill,input wire [7:0] backend_in,output reg [7:0] backend_out);
 reg [7:0] sector[0:511];
 reg [8:0] ptr;
 reg [10:0] cyl;
 reg [7:0] head;
 reg [5:0] sec;
 reg err;
 wire invalid=cyl>=CYLINDERS || head>=64 || sec==0;
 assign lba=(cyl*64+head)*63+sec-1;
 always @(posedge clk) begin
   backend_out<=sector[offset];
   if(reset) begin
    req<=0; writing<=0; err<=0; ptr<=0; cyl<=0; sec<=1; head<=0; rd<=0;
   end else begin
    if(req && !writing && fill) sector[offset]<=backend_in;
    if(req && done) begin req<=0; err<=failed; end
    if(io_rd) case(port)
      0:begin rd<=sector[ptr]; if(!req) ptr<=ptr+1'b1; end
      4:rd<=req ? 8'h80 : err ? 8'h41 : 8'h40;
      default:rd<=8'hff;
    endcase
    if(io_wr && !req) case(port)
      0:begin sector[ptr]<=wd; ptr<=ptr+1'b1; end
      1:begin cyl[7:0]<=wd; cyl[10]<=0; end
      2:begin sec<=wd[5:0]; cyl[9:8]<=wd[7:6]; end
      3:head<=wd;
      4:begin
        ptr<=0; err<=invalid;
        case(wd)
          2,4,5:begin req<=!invalid; writing<=wd==5; end
          3:writing<=1;
          6:if(sec<63) sec<=sec+1'b1;
            else begin sec<=1; if(head<63) head<=head+1'b1;
              else begin head<=0; cyl<=cyl+1'b1; end end
          default:err<=1;
        endcase
      end
    endcase
   end
 end
endmodule
