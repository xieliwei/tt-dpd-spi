`default_nettype none
/* verilator lint_off DECLFILENAME */
// sat12((c1<<2) + ((prod+16)>>5)). Only the 12-bit add is combinational;
// the parent applies the saturation mux one cycle later from these
// registered pieces.
module gain12 (
    input  wire signed [19:0] prod,
    input  wire signed [7:0]  c1,
    output wire [12:0] lo,
    output wire        csign,
    output wire [3:0]  top,
    output wire [3:0]  h4
);
    add12 u_lo (
        .a(prod[16:5]),
        .b({{2{c1[7]}}, c1, 2'b00}),
        .cin(prod[4] ^ (|prod[3:0] & 1'b0)),
        .sum(lo)
    );
    assign csign = c1[7];
    assign top = {prod[19], prod[19:17]};
    assign h4 = top + (c1[7] ? 4'hF : 4'h1);
endmodule
`default_nettype wire
