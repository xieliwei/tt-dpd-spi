`default_nettype none
// Concrete bypass trace. I=16 then Q=-8, DPD off. Non-vacuous.
module f_bypass(input wire clk, input wire rst_n);
  reg [7:0] ui;
  reg [7:0] uio;
  wire [7:0] uo, uio_o, uio_oe;
  reg [7:0] cyc;
  reg saw;
  tt_um_xieliwei_microdpd dut(
    .ui_in(ui), .uo_out(uo), .uio_in(uio), .uio_out(uio_o),
    .uio_oe(uio_oe), .ena(1'b1), .clk(clk), .rst_n(rst_n));

  always @(*) begin
    ui = 8'd0;
    uio = 8'h08;
    // Match formal/lat_tb.v: 4 clocks after reset release are idle (cyc 1..4),
    // then I, then Q. The formal counter is the value during the cycle.
    if (cyc == 8'd5) begin ui = 8'd16; uio = 8'h09; end
    if (cyc == 8'd6) begin ui = 8'hF8; uio = 8'h0B; end
  end

  always @(posedge clk) begin
    if (!rst_n) begin
      cyc <= 0;
      saw <= 0;
    end else begin
      cyc <= cyc + 8'd1;
      if (uio_o[6] && !uio_o[7] && uo == 8'd16) saw <= 1'b1;
    end
  end

  always @(posedge clk) if (rst_n) begin
    if (!rst_n) begin end
    // While reset is low the other block holds outputs quiet after the sync.
    if (cyc < 8'd25) assert (!uio_o[6]);
    if (cyc == 8'd25) begin
      assert (uio_o[6] && !uio_o[7] && uo == 8'd16);
    end
    if (cyc == 8'd26) begin
      assert (uio_o[6] && uio_o[7] && uo == 8'hF8);
    end
    if (cyc == 8'd28) assert (saw);
    assert (uio_oe == 8'b1100_0000);
  end
endmodule
