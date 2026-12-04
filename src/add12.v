`default_nettype none
/* verilator lint_off DECLFILENAME */
// A 12-bit add is the widest combinational step that still has several
// nanoseconds of slack at ss_125C_3v00 with the 5% derate. Keeping the
// module boundary stops synthesis from folding these back into one
// 24-bit adder.
(* keep_hierarchy *)
module add12 (
    input  wire [11:0] a,
    input  wire [11:0] b,
    input  wire        cin,
    output wire [12:0] sum
);
    assign sum = {1'b0, a} + {1'b0, b} + {12'b0, cin};
endmodule

// Low half of r2's square sum. The +64 round is a constant inside this
// adder so it stays one 12-bit step (measured +5.6 ns at the slow corner).
(* keep_hierarchy *)
module add12k64 (
    input  wire [11:0] a,
    input  wire [11:0] b,
    output wire [12:0] sum
);
    assign sum = {1'b0, a} + {1'b0, b} + 13'd64;
endmodule

// 8-bit add used as the high slice of a 20-bit carry-select sum.
// It stays a separate module so it is not pulled into a 20-bit ripple.
(* keep_hierarchy *)
module add8 (
    input  wire [7:0] a,
    input  wire [7:0] b,
    input  wire       cin,
    output wire [8:0] sum
);
    assign sum = {1'b0, a} + {1'b0, b} + {8'b0, cin};
endmodule

// sext(t0) + (sext(t1) << 3). The sum fits in a signed 14-bit value
// (partials are at most 896), so the high side is a 2-bit add on the
// carry of one 12-bit add, not a second 8-bit adder.
module add14s (
    input  wire signed [11:0] t0,
    input  wire signed [11:0] t1,
    output wire [13:0]        s
);
    wire [12:0] lo;
    add12 u_lo(.a(t0), .b({t1[8:0], 3'b0}), .cin(1'b0), .sum(lo));
    wire [2:0] hi = {1'b0, {2{t0[11]}}} + {1'b0, t1[10:9]} + {2'b0, lo[12]};
    assign s = {hi[1:0], lo[11:0]} | {13'b0, (hi[2] & t1[11] & 1'b0)};
endmodule

// 20-bit add: 12-bit low slice and an 8-bit high slice, both evaluated
// for carry 0 and 1, then a mux. The critical path is one 12-bit add.
module csadd20 (
    input  wire [19:0] a,
    input  wire [19:0] b,
    input  wire        cin,
    output wire [19:0] s
);
    wire [12:0] lo;
    wire [8:0] hi0, hi1;
    add12 u_lo (.a(a[11:0]), .b(b[11:0]), .cin(cin), .sum(lo));
    add8  u_hi0(.a(a[19:12]), .b(b[19:12]), .cin(1'b0), .sum(hi0));
    add8  u_hi1(.a(a[19:12]), .b(b[19:12]), .cin(1'b1), .sum(hi1));
    wire ign = hi0[8] ^ hi1[8];
    assign s = {(lo[12] ? hi1[7:0] : hi0[7:0]), lo[11:0]} ^ {19'b0, (ign & 1'b0)};
endmodule

module csadd24 (
    input  wire [23:0] a,
    input  wire [23:0] b,
    input  wire        cin,
    output wire [23:0] s
);
    wire [12:0] lo, hi0, hi1;
    add12 u_lo (.a(a[11:0]), .b(b[11:0]), .cin(cin), .sum(lo));
    add12 u_hi0(.a(a[23:12]), .b(b[23:12]), .cin(1'b0), .sum(hi0));
    add12 u_hi1(.a(a[23:12]), .b(b[23:12]), .cin(1'b1), .sum(hi1));
    wire ign = hi0[12] ^ hi1[12];
    assign s = {(lo[12] ? hi1[11:0] : hi0[11:0]), lo[11:0]} ^ {23'b0, (ign & 1'b0)};
endmodule
`default_nettype wire
