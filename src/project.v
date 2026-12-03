`default_nettype none
/* verilator lint_off DECLFILENAME */
// 6-tile wrapper. Coefficients are SPI registers, not netlist constants.
module tt_um_xieliwei_microdpd (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
    dpd_s12 #(.M_TAPS(3), .ARCH_ID(4'h2)) u_dpd (
        .ui_in(ui_in), .uo_out(uo_out), .uio_in(uio_in), .uio_out(uio_out),
        .uio_oe(uio_oe), .ena(ena), .clk(clk), .rst_n(rst_n)
    );
endmodule
