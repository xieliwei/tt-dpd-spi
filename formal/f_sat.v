`default_nettype none
module f_sat(input wire clk, input wire rst_n);
  reg [7:0] ui;
  reg [7:0] uio;
  wire [7:0] uo, uio_o, uio_oe;
  reg [8:0] cyc;
  reg saw_i, saw_q;
  tt_um_xieliwei_microdpd dut(
    .ui_in(ui), .uo_out(uo), .uio_in(uio), .uio_out(uio_o),
    .uio_oe(uio_oe), .ena(1'b1), .clk(clk), .rst_n(rst_n));
  always @(*) begin
    ui = 8'd0; uio = 8'h08;
    case (cyc)
      8'd1: begin ui = 8'd0; uio = 8'h08; end
      8'd2: begin ui = 8'd0; uio = 8'h08; end
      8'd3: begin ui = 8'd0; uio = 8'h00; end
      8'd4: begin ui = 8'd0; uio = 8'h00; end
      8'd5: begin ui = 8'd0; uio = 8'h00; end
      8'd6: begin ui = 8'd0; uio = 8'h20; end
      8'd7: begin ui = 8'd0; uio = 8'h20; end
      8'd8: begin ui = 8'd0; uio = 8'h30; end
      8'd9: begin ui = 8'd0; uio = 8'h30; end
      8'd10: begin ui = 8'd0; uio = 8'h00; end
      8'd11: begin ui = 8'd0; uio = 8'h00; end
      8'd12: begin ui = 8'd0; uio = 8'h10; end
      8'd13: begin ui = 8'd0; uio = 8'h10; end
      8'd14: begin ui = 8'd0; uio = 8'h00; end
      8'd15: begin ui = 8'd0; uio = 8'h00; end
      8'd16: begin ui = 8'd0; uio = 8'h10; end
      8'd17: begin ui = 8'd0; uio = 8'h10; end
      8'd18: begin ui = 8'd0; uio = 8'h20; end
      8'd19: begin ui = 8'd0; uio = 8'h20; end
      8'd20: begin ui = 8'd0; uio = 8'h30; end
      8'd21: begin ui = 8'd0; uio = 8'h30; end
      8'd22: begin ui = 8'd0; uio = 8'h00; end
      8'd23: begin ui = 8'd0; uio = 8'h00; end
      8'd24: begin ui = 8'd0; uio = 8'h10; end
      8'd25: begin ui = 8'd0; uio = 8'h10; end
      8'd26: begin ui = 8'd0; uio = 8'h00; end
      8'd27: begin ui = 8'd0; uio = 8'h00; end
      8'd28: begin ui = 8'd0; uio = 8'h10; end
      8'd29: begin ui = 8'd0; uio = 8'h10; end
      8'd30: begin ui = 8'd0; uio = 8'h00; end
      8'd31: begin ui = 8'd0; uio = 8'h00; end
      8'd32: begin ui = 8'd0; uio = 8'h10; end
      8'd33: begin ui = 8'd0; uio = 8'h10; end
      8'd34: begin ui = 8'd0; uio = 8'h00; end
      8'd35: begin ui = 8'd0; uio = 8'h00; end
      8'd36: begin ui = 8'd0; uio = 8'h10; end
      8'd37: begin ui = 8'd0; uio = 8'h10; end
      8'd38: begin ui = 8'd0; uio = 8'h00; end
      8'd39: begin ui = 8'd0; uio = 8'h00; end
      8'd40: begin ui = 8'd0; uio = 8'h10; end
      8'd41: begin ui = 8'd0; uio = 8'h10; end
      8'd42: begin ui = 8'd0; uio = 8'h20; end
      8'd43: begin ui = 8'd0; uio = 8'h20; end
      8'd44: begin ui = 8'd0; uio = 8'h30; end
      8'd45: begin ui = 8'd0; uio = 8'h30; end
      8'd46: begin ui = 8'd0; uio = 8'h20; end
      8'd47: begin ui = 8'd0; uio = 8'h20; end
      8'd48: begin ui = 8'd0; uio = 8'h30; end
      8'd49: begin ui = 8'd0; uio = 8'h30; end
      8'd50: begin ui = 8'd0; uio = 8'h20; end
      8'd51: begin ui = 8'd0; uio = 8'h20; end
      8'd52: begin ui = 8'd0; uio = 8'h30; end
      8'd53: begin ui = 8'd0; uio = 8'h30; end
      8'd54: begin ui = 8'd0; uio = 8'h20; end
      8'd55: begin ui = 8'd0; uio = 8'h20; end
      8'd56: begin ui = 8'd0; uio = 8'h30; end
      8'd57: begin ui = 8'd0; uio = 8'h30; end
      8'd58: begin ui = 8'd0; uio = 8'h20; end
      8'd59: begin ui = 8'd0; uio = 8'h20; end
      8'd60: begin ui = 8'd0; uio = 8'h30; end
      8'd61: begin ui = 8'd0; uio = 8'h30; end
      8'd62: begin ui = 8'd0; uio = 8'h20; end
      8'd63: begin ui = 8'd0; uio = 8'h20; end
      8'd64: begin ui = 8'd0; uio = 8'h30; end
      8'd65: begin ui = 8'd0; uio = 8'h30; end
      8'd66: begin ui = 8'd0; uio = 8'h20; end
      8'd67: begin ui = 8'd0; uio = 8'h20; end
      8'd68: begin ui = 8'd0; uio = 8'h30; end
      8'd69: begin ui = 8'd0; uio = 8'h30; end
      8'd70: begin ui = 8'd0; uio = 8'h08; end
      8'd71: begin ui = 8'd0; uio = 8'h08; end
      8'd72: begin ui = 8'd0; uio = 8'h08; end
      8'd73: begin ui = 8'd0; uio = 8'h00; end
      8'd74: begin ui = 8'd0; uio = 8'h00; end
      8'd75: begin ui = 8'd0; uio = 8'h00; end
      8'd76: begin ui = 8'd0; uio = 8'h20; end
      8'd77: begin ui = 8'd0; uio = 8'h20; end
      8'd78: begin ui = 8'd0; uio = 8'h30; end
      8'd79: begin ui = 8'd0; uio = 8'h30; end
      8'd80: begin ui = 8'd0; uio = 8'h00; end
      8'd81: begin ui = 8'd0; uio = 8'h00; end
      8'd82: begin ui = 8'd0; uio = 8'h10; end
      8'd83: begin ui = 8'd0; uio = 8'h10; end
      8'd84: begin ui = 8'd0; uio = 8'h00; end
      8'd85: begin ui = 8'd0; uio = 8'h00; end
      8'd86: begin ui = 8'd0; uio = 8'h10; end
      8'd87: begin ui = 8'd0; uio = 8'h10; end
      8'd88: begin ui = 8'd0; uio = 8'h00; end
      8'd89: begin ui = 8'd0; uio = 8'h00; end
      8'd90: begin ui = 8'd0; uio = 8'h10; end
      8'd91: begin ui = 8'd0; uio = 8'h10; end
      8'd92: begin ui = 8'd0; uio = 8'h00; end
      8'd93: begin ui = 8'd0; uio = 8'h00; end
      8'd94: begin ui = 8'd0; uio = 8'h10; end
      8'd95: begin ui = 8'd0; uio = 8'h10; end
      8'd96: begin ui = 8'd0; uio = 8'h00; end
      8'd97: begin ui = 8'd0; uio = 8'h00; end
      8'd98: begin ui = 8'd0; uio = 8'h10; end
      8'd99: begin ui = 8'd0; uio = 8'h10; end
      8'd100: begin ui = 8'd0; uio = 8'h00; end
      8'd101: begin ui = 8'd0; uio = 8'h00; end
      8'd102: begin ui = 8'd0; uio = 8'h10; end
      8'd103: begin ui = 8'd0; uio = 8'h10; end
      8'd104: begin ui = 8'd0; uio = 8'h00; end
      8'd105: begin ui = 8'd0; uio = 8'h00; end
      8'd106: begin ui = 8'd0; uio = 8'h10; end
      8'd107: begin ui = 8'd0; uio = 8'h10; end
      8'd108: begin ui = 8'd0; uio = 8'h00; end
      8'd109: begin ui = 8'd0; uio = 8'h00; end
      8'd110: begin ui = 8'd0; uio = 8'h10; end
      8'd111: begin ui = 8'd0; uio = 8'h10; end
      8'd112: begin ui = 8'd0; uio = 8'h00; end
      8'd113: begin ui = 8'd0; uio = 8'h00; end
      8'd114: begin ui = 8'd0; uio = 8'h10; end
      8'd115: begin ui = 8'd0; uio = 8'h10; end
      8'd116: begin ui = 8'd0; uio = 8'h00; end
      8'd117: begin ui = 8'd0; uio = 8'h00; end
      8'd118: begin ui = 8'd0; uio = 8'h10; end
      8'd119: begin ui = 8'd0; uio = 8'h10; end
      8'd120: begin ui = 8'd0; uio = 8'h00; end
      8'd121: begin ui = 8'd0; uio = 8'h00; end
      8'd122: begin ui = 8'd0; uio = 8'h10; end
      8'd123: begin ui = 8'd0; uio = 8'h10; end
      8'd124: begin ui = 8'd0; uio = 8'h00; end
      8'd125: begin ui = 8'd0; uio = 8'h00; end
      8'd126: begin ui = 8'd0; uio = 8'h10; end
      8'd127: begin ui = 8'd0; uio = 8'h10; end
      8'd128: begin ui = 8'd0; uio = 8'h00; end
      8'd129: begin ui = 8'd0; uio = 8'h00; end
      8'd130: begin ui = 8'd0; uio = 8'h10; end
      8'd131: begin ui = 8'd0; uio = 8'h10; end
      8'd132: begin ui = 8'd0; uio = 8'h00; end
      8'd133: begin ui = 8'd0; uio = 8'h00; end
      8'd134: begin ui = 8'd0; uio = 8'h10; end
      8'd135: begin ui = 8'd0; uio = 8'h10; end
      8'd136: begin ui = 8'd0; uio = 8'h20; end
      8'd137: begin ui = 8'd0; uio = 8'h20; end
      8'd138: begin ui = 8'd0; uio = 8'h30; end
      8'd139: begin ui = 8'd0; uio = 8'h30; end
      8'd140: begin ui = 8'd0; uio = 8'h08; end
      8'd141: begin ui = 8'd0; uio = 8'h08; end
      8'd142: begin ui = 8'd0; uio = 8'h08; end
      8'd143: begin ui = 8'd127; uio = 8'h09; end
      8'd144: begin ui = 8'd127; uio = 8'h0b; end
      8'd145: begin ui = 8'd0; uio = 8'h08; end
      8'd146: begin ui = 8'd0; uio = 8'h08; end
      8'd147: begin ui = 8'd0; uio = 8'h08; end
      8'd148: begin ui = 8'd0; uio = 8'h08; end
      8'd149: begin ui = 8'd0; uio = 8'h08; end
      8'd150: begin ui = 8'd0; uio = 8'h08; end
      8'd151: begin ui = 8'd0; uio = 8'h08; end
      8'd152: begin ui = 8'd0; uio = 8'h08; end
      8'd153: begin ui = 8'd0; uio = 8'h08; end
      8'd154: begin ui = 8'd0; uio = 8'h08; end
      8'd155: begin ui = 8'd0; uio = 8'h08; end
      8'd156: begin ui = 8'd0; uio = 8'h08; end
      8'd157: begin ui = 8'd0; uio = 8'h08; end
      8'd158: begin ui = 8'd0; uio = 8'h08; end
      8'd159: begin ui = 8'd0; uio = 8'h08; end
      8'd160: begin ui = 8'd0; uio = 8'h08; end
      default: begin ui = 8'd0; uio = 8'h08; end
    endcase
  end
  always @(posedge clk) begin
    if (!rst_n) begin cyc <= 0; saw_i <= 0; saw_q <= 0; end
    else begin
      if (uio_o[6] && !uio_o[7] && uo == 8'd127) saw_i <= 1;
      if (uio_o[6] && uio_o[7] && uo == 8'd127 && saw_i) saw_q <= 1;
      cyc <= cyc + 9'd1;
    end
  end
  always @(posedge clk) if (rst_n && cyc == 9'd195) assert (saw_i && saw_q);
endmodule
