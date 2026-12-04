`default_nettype none
/* verilator lint_off DECLFILENAME */
// One inverter per module. A chain written as assigns is deleted by abc,
// and the post-route hold check was rst_n into the first synchronizer
// flop, short by 0.47 ns at ss_125C. Six inversions is a buffer, so the
// reset cycle count does not change, and the delay stays inside the
// 4 ns input setup budget.
(* keep_hierarchy *)
module rst_inv(input wire i, output wire o);
    assign o = ~i;
endmodule
(* keep_hierarchy *)
module flush_iso(input wire i, output wire o);
    wire n;
    rst_inv u0(.i(i), .o(n));
    rst_inv u1(.i(n), .o(o));
endmodule
(* keep_hierarchy *)
module rst_pad(input wire i, output wire o);
    wire a, b, c, d, e;
    rst_inv u0(.i(i), .o(a));
    rst_inv u1(.i(a), .o(b));
    rst_inv u2(.i(b), .o(c));
    rst_inv u3(.i(c), .o(d));
    rst_inv u4(.i(d), .o(e));
    rst_inv u5(.i(e), .o(o));
endmodule

// 3-lane memory polynomial, II=8. The A operand is always an 8-bit
// sign-extended value, so each partial is an 8x3 multiply. Sums are a
// 12-bit add. Coefficients are SPI registers. Reset
// leaves DPD off, standalone mode, out_shift 0, and every coefficient 0.
module dpd_s12 #(
    parameter integer M_TAPS = 3,
    parameter [3:0] ARCH_ID = 4'h2
) (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
    assign uio_oe = 8'b1100_0000;
    wire in_valid = uio_in[0];
    wire in_is_q = uio_in[1];
    wire bypass_pin = uio_in[2];
    wire spi_cs_n = uio_in[3];
    wire spi_sclk = uio_in[4];
    wire spi_mosi = uio_in[5];
    localparam [7:0] STATUS_ID = {ARCH_ID, 4'h1};

    reg reg_dpd_en, reg_residual_mode, flush_pulse;
    reg [1:0] reg_out_shift;
    reg signed [7:0] c1_i0, c1_i1, c1_i2, c1_q0, c1_q1, c1_q2;
    // Coefficient presented to the adder. Loaded one cycle before the
    // gain is sampled, so cap4/cap5 are not in series with the 12-bit add.
    reg signed [7:0] c0_r, c1_r, c2_r;
    reg signed [7:0] c3_i0, c3_i1, c3_i2, c3_q0, c3_q1, c3_q2;
    reg signed [7:0] c5_i0, c5_i1, c5_i2, c5_q0, c5_q1, c5_q2;
    reg [1:0] cs_n_sync;
    reg [2:0] sclk_sync;
    reg [1:0] mosi_sync;
    wire cs_active = ~cs_n_sync[1];
    wire sclk_rise = (sclk_sync[2:1] == 2'b01);
    wire sclk_fall = (sclk_sync[2:1] == 2'b10);
    wire mosi_s = mosi_sync[1];
    reg [3:0] spi_bit_cnt;
    reg spi_rw;
    reg [6:0] spi_addr;
    reg [7:0] spi_shift_in, spi_shift_out;
    wire [1:0] addr_tap = spi_addr[2:1];
    wire addr_isq = spi_addr[0];
    reg [7:0] reg_read_val;

    always @(*) begin
        reg_read_val = 8'h00;
        if (spi_addr == 7'h00)
            reg_read_val = {2'b00, reg_out_shift, 2'b00, reg_residual_mode, reg_dpd_en};
        else if (spi_addr == 7'h01)
            reg_read_val = STATUS_ID;
        else if (spi_addr >= 7'h08 && spi_addr < 7'h0E) begin
            case ({addr_isq, addr_tap})
                3'b000: reg_read_val = c1_i0;
                3'b001: reg_read_val = c1_i1;
                3'b010: reg_read_val = c1_i2;
                3'b100: reg_read_val = c1_q0;
                3'b101: reg_read_val = c1_q1;
                default: reg_read_val = c1_q2;
            endcase
        end else if (spi_addr >= 7'h10 && spi_addr < 7'h16) begin
            case ({addr_isq, addr_tap})
                3'b000: reg_read_val = c3_i0;
                3'b001: reg_read_val = c3_i1;
                3'b010: reg_read_val = c3_i2;
                3'b100: reg_read_val = c3_q0;
                3'b101: reg_read_val = c3_q1;
                default: reg_read_val = c3_q2;
            endcase
        end else if (spi_addr >= 7'h18 && spi_addr < 7'h1E) begin
            case ({addr_isq, addr_tap})
                3'b000: reg_read_val = c5_i0;
                3'b001: reg_read_val = c5_i1;
                3'b010: reg_read_val = c5_i2;
                3'b100: reg_read_val = c5_q0;
                3'b101: reg_read_val = c5_q1;
                default: reg_read_val = c5_q2;
            endcase
        end
    end

    wire bypass_eff = bypass_pin | ~reg_dpd_en;

    reg signed [7:0] ar0, ar1, ar2;
    reg signed [11:0] br0, br1, br2;
    reg signed [11:0] t00, t01, t02, t03, t10, t11, t12, t13, t20, t21, t22, t23;
    reg signed [13:0] p0a, p1a, p2a;
    reg signed [19:0] p0b, p1b, p2b, prod0, prod1, prod2;

    reg a0, a1, a2;
    reg [4:0] p0, p1, p2;
    reg signed [7:0] xi0, xi1, xi2, xq0, xq1, xq2;
    reg by0, by1, by2, rs0, rs1, rs2;
    reg [1:0] sh0, sh1, sh2;

    reg signed [11:0] g1i, g2i, g2q, g0i, g0q;
    // Adder result, saturated a cycle later. c1_r[7] -> g0q[1] was the
    // slow path once the saturation mux sat on the adder output.
    reg [12:0] lo0_r, lo1_r, lo2_r;
    reg sg0_r, sg1_r, sg2_r;
    reg [3:0] top0_r, top1_r, top2_r, h40_r, h41_r, h42_r;
    reg [7:0] r2reg;
    reg signed [23:0] acc_i, acc_q;
    reg signed [7:0] dli0, dli1, dlq0, dlq1, xi_hold;
    reg signed [7:0] x2_hold, q2_hold, q2_m2d;
    // Slot selects for the phase-10/11 issue. Captured a cycle early so
    // a1 does not steer ar0/ar1/ar2 in the same cycle.
    reg signed [7:0] xi10_r, xq10_r, xi11_r, xq11_r;
    reg [7:0] dlr0, dlr1, hold_r;
    reg out_valid_r, out_is_q_r;
    reg signed [7:0] out_data_r;
    // Phase strobes for the gain adder. The slot-active bit otherwise
    // fans out through the coefficient mux into the same 12-bit add that
    // writes g0i, which is the post-CTS register-to-register violator.
    reg cap4, cap9;
    // One strobe per issue phase. The accumulator operands are registered
    // a cycle earlier, so these strobes are not in series with u_ai.u_hi1.
    reg st10, st11, st13, st16_a;
    // Issue-phase strobes. a1 must not be combinational into ar0.
    reg st1, st5, st6, st7;
    wire rst_slow;
    rst_pad u_rst(.i(rst_n), .o(rst_slow));
    // flush_pulse used to be the enable of the whole datapath else-branch,
    // so the post-route slow path was flush_pulse -> by2, a buffer tree.
    // Four isolated copies only clear the delay memory.
    wire f0, f1, f2, f3;
    flush_iso u_f0(.i(flush_pulse), .o(f0));
    flush_iso u_f1(.i(flush_pulse), .o(f1));
    flush_iso u_f2(.i(flush_pulse), .o(f2));
    flush_iso u_f3(.i(flush_pulse), .o(f3));
    reg rst_ff, rst_s;
    // Isolated copies. Identical flops get merged (option_6tile_q), so each
    // group is buffered off rst_s through its own keep_hierarchy pair.
    wire rst0, rst1, rst2, rst3, rst4, rst5;
    flush_iso u_r0(.i(rst_s), .o(rst0));
    flush_iso u_r1(.i(rst_s), .o(rst1));
    flush_iso u_r2(.i(rst_s), .o(rst2));
    flush_iso u_r3(.i(rst_s), .o(rst3));
    flush_iso u_r4(.i(rst_s), .o(rst4));
    flush_iso u_r5(.i(rst_s), .o(rst5));
    reg signed [23:0] y_rnd;
    reg signed [7:0] y_x;
    reg y_by, y_res, y_vi, y_vq;
    // One sum register. I is captured, then emitted on the Q cycle while
    // Q overwrites the same register. Two copies put the die at 69.3%.
    reg pend, pend_q;
    reg signed [15:0] st_p;
    reg [1:0] y_sh;
    reg [23:0] opa_i, opb_i, opa_q, opb_q;
    reg cin_i, do_ai, do_aq;
    // Shift/residual for the rounder, captured one cycle early so a0
    // is not in series with u_ri.
    reg res16_r, res17_r;
    reg [1:0] sh16_r, sh17_r;
    // Round window, registered so the 12-bit increment is flop to flop.
    reg [11:0] slice_r;
    reg [1:0] sel_r;
    reg do_i;

    function automatic signed [11:0] s12;
        input signed [7:0] v;
        begin s12 = {{4{v[7]}}, v}; end
    endfunction
    function automatic [11:0] u12;
        input [7:0] v;
        begin u12 = {4'b0, v}; end
    endfunction
    function automatic signed [11:0] mul_u3;
        input signed [7:0] a; input [2:0] b;
        reg signed [7:0] as; reg signed [3:0] bs;
        reg signed [11:0] p;
        begin as = a; bs = {1'b0, b}; p = as * bs; mul_u3 = p; end
    endfunction
    function automatic signed [11:0] mul_s3;
        input signed [7:0] a; input [2:0] b;
        reg signed [7:0] as; reg signed [2:0] bs;
        reg signed [11:0] p;
        begin as = a; bs = b; p = as * bs; mul_s3 = p; end
    endfunction
    function automatic [19:0] sx12;
        input signed [11:0] v;
        begin sx12 = {{8{v[11]}}, v}; end
    endfunction
    function automatic signed [7:0] sat8_24;
        input signed [23:0] v;
        begin
            if (v[23:7] != {17{v[7]}}) sat8_24 = v[23] ? -8'sd128 : 8'sd127;
            else sat8_24 = v[7:0];
        end
    endfunction

    wire [19:0] e02 = sx12(t02) << 6, e03 = sx12(t03) << 9;
    wire [19:0] e12 = sx12(t12) << 6, e13 = sx12(t13) << 9;
    wire [19:0] e22 = sx12(t22) << 6, e23 = sx12(t23) << 9;
    wire [13:0] p0a_w, p1a_w, p2a_w;
    wire [19:0] p0b_w, p1b_w, p2b_w, pr0_w, pr1_w, pr2_w;
    add14s u_p0a(.t0(t00), .t1(t01), .s(p0a_w));
    csadd20 u_p0b(.a(e02), .b(e03), .cin(1'b0), .s(p0b_w));
    add14s u_p1a(.t0(t10), .t1(t11), .s(p1a_w));
    csadd20 u_p1b(.a(e12), .b(e13), .cin(1'b0), .s(p1b_w));
    add14s u_p2a(.t0(t20), .t1(t21), .s(p2a_w));
    csadd20 u_p2b(.a(e22), .b(e23), .cin(1'b0), .s(p2b_w));
    csadd20 u_pr0(.a({{6{p0a[13]}}, p0a}), .b(p0b), .cin(1'b0), .s(pr0_w));
    csadd20 u_pr1(.a({{6{p1a[13]}}, p1a}), .b(p1b), .cin(1'b0), .s(pr1_w));
    csadd20 u_pr2(.a({{6{p2a[13]}}, p2a}), .b(p2b), .cin(1'b0), .s(pr2_w));

    // One compare per phase per slot. The gain coefficient mux is driven
    // by cap4/cap5, which are these compares registered one cycle early,
    // so the slot-active bit is not in series with the gain adder.
    wire s0_3 = a0 && (p0==5'd3), s1_3 = a1 && (p1==5'd3), s2_3 = a2 && (p2==5'd3);
    wire s0_4 = a0 && (p0==5'd4), s1_4 = a1 && (p1==5'd4), s2_4 = a2 && (p2==5'd4);
    wire s0_5 = a0 && (p0==5'd5), s1_5 = a1 && (p1==5'd5), s2_5 = a2 && (p2==5'd5);
    wire s0_6 = a0 && (p0==5'd6), s1_6 = a1 && (p1==5'd6), s2_6 = a2 && (p2==5'd6);
    wire s0_8 = a0 && (p0==5'd8), s1_8 = a1 && (p1==5'd8), s2_8 = a2 && (p2==5'd8);
    wire s0_10 = a0 && (p0==5'd10), s1_10 = a1 && (p1==5'd10), s2_10 = a2 && (p2==5'd10);
    wire s0_11 = a0 && (p0==5'd11), s1_11 = a1 && (p1==5'd11), s2_11 = a2 && (p2==5'd11);
    wire s0_12 = a0 && (p0==5'd12), s1_12 = a1 && (p1==5'd12), s2_12 = a2 && (p2==5'd12);
    wire s0_14 = a0 && (p0==5'd14), s1_14 = a1 && (p1==5'd14), s2_14 = a2 && (p2==5'd14);
    wire s0_15 = a0 && (p0==5'd15), s1_15 = a1 && (p1==5'd15), s2_15 = a2 && (p2==5'd15);
    wire s0_16 = a0 && (p0==5'd16), s1_16 = a1 && (p1==5'd16);
    wire s0_17 = a0 && (p0==5'd17), s1_17 = a1 && (p1==5'd17), s2_17 = a2 && (p2==5'd17);
    wire s0_18 = a0 && (p0==5'd18), s1_18 = a1 && (p1==5'd18), s2_18 = a2 && (p2==5'd18);
    wire ph3 = s0_3 | s1_3 | s2_3;
    wire ph4 = s0_4 | s1_4 | s2_4;
    wire ph5 = s0_5 | s1_5 | s2_5;
    wire ph6 = s0_6 | s1_6 | s2_6;
    wire ph8 = s0_8 | s1_8 | s2_8;
    wire ph10 = s0_10 | s1_10 | s2_10;
    wire ph11 = s0_11 | s1_11 | s2_11;
    wire ph12 = s0_12 | s1_12 | s2_12;
    wire ph14 = s0_14 | s1_14 | s2_14;
    wire ph15 = s0_15 | s1_15 | s2_15;
    wire ph17 = s0_17 | s1_17 | s2_17;
    wire ph18 = s0_18 | s1_18 | s2_18;
    wire [12:0] lo0, lo1, lo2;
    wire sg0, sg1, sg2;
    wire [3:0] top0, top1, top2, h40, h41, h42;
    gain12 u_g0(.prod(prod0), .c1(c0_r), .lo(lo0), .csign(sg0), .top(top0), .h4(h40));
    gain12 u_g1(.prod(prod1), .c1(c1_r), .lo(lo1), .csign(sg1), .top(top1), .h4(h41));
    gain12 u_g2(.prod(prod2), .c1(c2_r), .lo(lo2), .csign(sg2), .top(top2), .h4(h42));
    function automatic [11:0] gsat;
        input [12:0] lo;
        input csign;
        input [3:0] topb;
        input [3:0] h4b;
        reg [3:0] ht;
        begin
            ht = (csign == lo[12]) ? topb : h4b;
            if (ht != {4{lo[11]}}) gsat = ht[3] ? 12'h800 : 12'h7FF;
            else gsat = lo[11:0];
        end
    endfunction
    wire [11:0] gs0 = gsat(lo0_r, sg0_r, top0_r, h40_r);
    wire [11:0] gs1 = gsat(lo1_r, sg1_r, top1_r, h41_r);
    wire [11:0] gs2 = gsat(lo2_r, sg2_r, top2_r, h42_r);

    wire [12:0] r2_lo;
    add12k64 u_r2lo(.a(prod0[11:0]), .b(prod1[11:0]), .sum(r2_lo));
    wire [4:0] r2_h0 = {1'b0, prod0[15:12]} + {1'b0, prod1[15:12]};
    wire [4:0] r2_h1 = {1'b0, prod0[15:12]} + {1'b0, prod1[15:12]} + 5'd1;
    wire [16:0] r2sum = {(r2_lo[12] ? r2_h1 : r2_h0), r2_lo[11:0]};
    wire [7:0] r2_byte = (|{prod0[19:16], prod1[19:16], r2sum[16:15]}) ? 8'hff : r2sum[14:7];

    wire [23:0] ai_sum, aq_sum;
    csadd24 u_ai(.a(opa_i), .b(opb_i), .cin(cin_i), .s(ai_sum));
    csadd24 u_aq(.a(opa_q), .b(opb_q), .cin(1'b0), .s(aq_sum));

    // I is rounded at phase 16, Q at phase 17, through one adder.
    wire [23:0] acc_r = st16_a ? acc_i : acc_q;
    wire res_r = st16_a ? res16_r : res17_r;
    wire [1:0] sh_r = st16_a ? sh16_r : sh17_r;
    wire [1:0] rnd_sel = res_r ? sh_r : 2'd0;
    wire [11:0] rnd_slice =
        (rnd_sel==0) ? acc_r[18:7] :
        (rnd_sel==1) ? acc_r[17:6] :
        (rnd_sel==2) ? acc_r[16:5] : acc_r[15:4];
    wire [12:0] rnd_inc;
    add12 u_ri(.a(slice_r), .b(12'b0), .cin(1'b1), .sum(rnd_inc));
    wire [23:0] acc_p = do_i ? acc_i : acc_q;
    wire [7:0] up = (sel_r==0) ? {3'b0, acc_p[23:19]} :
                    (sel_r==1) ? {2'b0, acc_p[23:18]} :
                    (sel_r==2) ? {1'b0, acc_p[23:17]} : acc_p[23:16];
    wire [7:0] up1 = up + 8'd1;
    function automatic [23:0] pack_round;
        input [23:0] acc;
        input [1:0] sh;
        input [12:0] inc;
        input [7:0] up1b;
        reg [23:0] r;
        begin
            r = acc;
            case (sh)
                2'd0: begin
                    r[18:7] = inc[11:0];
                    if (inc[12]) r[23:19] = up1b[4:0];
                end
                2'd1: begin
                    r[17:6] = inc[11:0];
                    if (inc[12]) r[23:18] = up1b[5:0];
                end
                2'd2: begin
                    r[16:5] = inc[11:0];
                    if (inc[12]) r[23:17] = up1b[6:0];
                end
                default: begin
                    r[15:4] = inc[11:0];
                    if (inc[12]) r[23:16] = up1b;
                end
            endcase
            pack_round = r;
        end
    endfunction
    wire [23:0] rnd_w = pack_round(acc_p, sel_r, rnd_inc, up1);

    // Output adder inputs are flops loaded the cycle before emit, so the
    // phase counter is not in series with u_y.
    wire do_res = y_res && !y_by;
    wire [12:0] ylo;
    add12 u_y(.a(y_rnd[19:8]), .b({{4{y_x[7]}}, y_x}), .cin(1'b0), .sum(ylo));
    wire [3:0] yhi0 = y_rnd[23:20] + {4{y_x[7]}};
    wire [3:0] yhi1 = y_rnd[23:20] + {4{y_x[7]}} + 4'd1;
    wire [3:0] yhi = ylo[12] ? yhi1 : yhi0;
    wire signed [15:0] st = {yhi, ylo[11:0]};
    function automatic signed [7:0] sat8_16;
        input signed [15:0] v;
        begin
            if (v[15:7] != {9{v[7]}}) sat8_16 = v[15] ? -8'sd128 : 8'sd127;
            else sat8_16 = v[7:0];
        end
    endfunction
    // Four windows in parallel. y_sh only muxes the already-compared
    // bytes. A 17-bit compare of a shifted y_rnd was y_sh[0] -> uo_out[6],
    // -10.3 ns at ss_125C on option_6tile_u.
    wire [7:0] yb0 = y_rnd[15:8];
    wire [7:0] yb1 = y_rnd[14:7];
    wire [7:0] yb2 = y_rnd[13:6];
    wire [7:0] yb3 = y_rnd[12:5];
    wire ov0 = (y_rnd[23:16] != {8{y_rnd[15]}});
    wire ov1 = (y_rnd[23:15] != {9{y_rnd[14]}});
    wire ov2 = (y_rnd[23:14] != {10{y_rnd[13]}});
    wire ov3 = (y_rnd[23:13] != {11{y_rnd[12]}});
    wire [7:0] yb = (y_sh == 0) ? yb0 : (y_sh == 1) ? yb1 : (y_sh == 2) ? yb2 : yb3;
    wire ov = (y_sh == 0) ? ov0 : (y_sh == 1) ? ov1 : (y_sh == 2) ? ov2 : ov3;
    wire [7:0] ysat = ov ? (y_rnd[23] ? 8'h80 : 8'h7F) : yb;

    wire [1:0] free = !a0 ? 2'd0 : !a1 ? 2'd1 : 2'd2;
    wire busyf = (free==0 && a0) || (free==1 && a1) || (free==2 && a2);
    wire can = in_valid && in_is_q && !busyf;
    // One-hot issue operands. The strobes are mutually exclusive (the
    // write phases differ by less than 8, and slots are spaced by 8), so
    // this is an AND-OR, not the priority chain that made st6 -> br1[6]
    // miss by 11 ns.
    wire [7:0] ar0_n = ({8{can}} & xi_hold) | ({8{st1}} & c3_q1) | ({8{st5}} & c3_i0)
        | ({8{st6}} & dlq1) | ({8{st7}} & x2_hold) | ({8{st10}} & q2_m2d) | ({8{st11}} & xi11_r);
    wire [7:0] ar1_n = ({8{can}} & ui_in) | ({8{st1}} & c3_i2) | ({8{st5}} & c3_q0)
        | ({8{st6}} & dli1) | ({8{st7}} & q2_hold) | ({8{st10}} & xi10_r) | ({8{st11}} & xq11_r);
    wire [7:0] ar2_n = ({8{can}} & c3_i1) | ({8{st1}} & c3_q2) | ({8{st5}} & dli1)
        | ({8{st6}} & dlq1) | ({8{st7}} & x2_hold) | ({8{st10}} & xq10_r);
    wire [11:0] br0_n = ({12{can}} & s12(xi_hold)) | ({12{st1}} & u12(dlr0)) | ({12{st5}} & u12(r2reg))
        | ({12{st6}} & gs0) | ({12{st7}} & g2i) | ({12{st10}} & g2i) | ({12{st11}} & g0q);
    wire [11:0] br1_n = ({12{can}} & s12(ui_in)) | ({12{st1}} & u12(dlr1)) | ({12{st5}} & u12(r2reg))
        | ({12{st6}} & gs0) | ({12{st7}} & g2q) | ({12{st10}} & gs0) | ({12{st11}} & g0i);
    wire [11:0] br2_n = ({12{can}} & u12(hold_r)) | ({12{st1}} & u12(dlr1)) | ({12{st5}} & gs2)
        | ({12{st6}} & g1i) | ({12{st7}} & g2q) | ({12{st10}} & gs1);
    wire _unused = &{1'b0, ena, uio_in[7:6], M_TAPS[31:0], r2sum[6:0], spi_shift_in[7],
                     acc_r[23:19], acc_r[3:0], y_rnd[4:0]};

    integer s;
    always @(posedge clk) begin
        rst_ff <= rst_slow;
        rst_s <= rst_ff;
        if (!rst0) begin
            cs_n_sync <= 2'b11; sclk_sync <= 0; mosi_sync <= 0;
            spi_bit_cnt <= 0; spi_rw <= 0; spi_addr <= 0; spi_shift_in <= 0; spi_shift_out <= 0;
            reg_dpd_en <= 0; reg_residual_mode <= 0; reg_out_shift <= 0; flush_pulse <= 0;
            c1_i0 <= 0; c1_i1 <= 0; c1_i2 <= 0; c1_q0 <= 0; c1_q1 <= 0; c1_q2 <= 0;
            c0_r <= 0; c1_r <= 0; c2_r <= 0;
            c3_i0 <= 0; c3_i1 <= 0; c3_i2 <= 0; c3_q0 <= 0; c3_q1 <= 0; c3_q2 <= 0;
            c5_i0 <= 0; c5_i1 <= 0; c5_i2 <= 0; c5_q0 <= 0; c5_q1 <= 0; c5_q2 <= 0;
        end else begin
            cs_n_sync <= {cs_n_sync[0], spi_cs_n};
            sclk_sync <= {sclk_sync[1:0], spi_sclk};
            mosi_sync <= {mosi_sync[0], spi_mosi};
            flush_pulse <= 0;
            if (!cs_active) spi_bit_cnt <= 0;
            if (cs_active && sclk_rise) begin
                if (spi_bit_cnt == 0) spi_rw <= mosi_s;
                else if (spi_bit_cnt <= 7) spi_addr <= {spi_addr[5:0], mosi_s};
                else begin
                    spi_shift_in <= {spi_shift_in[6:0], mosi_s};
                    if (spi_bit_cnt == 15 && spi_rw) begin
                        if (spi_addr == 7'h00) begin
                            reg_dpd_en <= mosi_s;
                            reg_residual_mode <= spi_shift_in[0];
                            flush_pulse <= spi_shift_in[1];
                            reg_out_shift <= spi_shift_in[4:3];
                        end else if (spi_addr >= 7'h08 && spi_addr < 7'h0E) begin
                            case ({addr_isq, addr_tap})
                                3'b000: c1_i0 <= {spi_shift_in[6:0], mosi_s};
                                3'b001: c1_i1 <= {spi_shift_in[6:0], mosi_s};
                                3'b010: c1_i2 <= {spi_shift_in[6:0], mosi_s};
                                3'b100: c1_q0 <= {spi_shift_in[6:0], mosi_s};
                                3'b101: c1_q1 <= {spi_shift_in[6:0], mosi_s};
                                default: c1_q2 <= {spi_shift_in[6:0], mosi_s};
                            endcase
                        end else if (spi_addr >= 7'h10 && spi_addr < 7'h16) begin
                            case ({addr_isq, addr_tap})
                                3'b000: c3_i0 <= {spi_shift_in[6:0], mosi_s};
                                3'b001: c3_i1 <= {spi_shift_in[6:0], mosi_s};
                                3'b010: c3_i2 <= {spi_shift_in[6:0], mosi_s};
                                3'b100: c3_q0 <= {spi_shift_in[6:0], mosi_s};
                                3'b101: c3_q1 <= {spi_shift_in[6:0], mosi_s};
                                default: c3_q2 <= {spi_shift_in[6:0], mosi_s};
                            endcase
                        end else if (spi_addr >= 7'h18 && spi_addr < 7'h1E) begin
                            case ({addr_isq, addr_tap})
                                3'b000: c5_i0 <= {spi_shift_in[6:0], mosi_s};
                                3'b001: c5_i1 <= {spi_shift_in[6:0], mosi_s};
                                3'b010: c5_i2 <= {spi_shift_in[6:0], mosi_s};
                                3'b100: c5_q0 <= {spi_shift_in[6:0], mosi_s};
                                3'b101: c5_q1 <= {spi_shift_in[6:0], mosi_s};
                                default: c5_q2 <= {spi_shift_in[6:0], mosi_s};
                            endcase
                        end
                    end
                end
                spi_bit_cnt <= (spi_bit_cnt == 15) ? 0 : spi_bit_cnt + 1;
            end else if (sclk_fall) begin
                if (spi_bit_cnt == 8) spi_shift_out <= reg_read_val;
                else if (spi_bit_cnt > 8) spi_shift_out <= {spi_shift_out[6:0], 1'b0};
            end

            if (ph3) c2_r <= c1_i1;
            else if (ph4) c2_r <= c1_q2;
            if (ph4) begin
                c0_r <= c1_q1;
                c1_r <= c1_i2;
            end else if (ph8) begin
                c0_r <= c1_i0;
                c1_r <= c1_q0;
            end
        end

        if (!rst1) begin
            t00 <= 0; t01 <= 0; t02 <= 0; t03 <= 0; t10 <= 0; t11 <= 0; t12 <= 0; t13 <= 0;
            t20 <= 0; t21 <= 0; t22 <= 0; t23 <= 0;
            p0a <= 0; p0b <= 0; p1a <= 0; p1b <= 0; p2a <= 0; p2b <= 0;
            prod0 <= 0; prod1 <= 0; prod2 <= 0;
        end else begin
            t00 <= mul_u3(ar0, br0[2:0]);
            t01 <= mul_u3(ar0, br0[5:3]);
            t02 <= mul_u3(ar0, br0[8:6]);
            t03 <= mul_s3(ar0, br0[11:9]);
            t10 <= mul_u3(ar1, br1[2:0]);
            t11 <= mul_u3(ar1, br1[5:3]);
            t12 <= mul_u3(ar1, br1[8:6]);
            t13 <= mul_s3(ar1, br1[11:9]);
            t20 <= mul_u3(ar2, br2[2:0]);
            t21 <= mul_u3(ar2, br2[5:3]);
            t22 <= mul_u3(ar2, br2[8:6]);
            t23 <= mul_s3(ar2, br2[11:9]);
            p0a <= p0a_w; p1a <= p1a_w; p2a <= p2a_w;
            p0b <= p0b_w; p1b <= p1b_w; p2b <= p2b_w;
            prod0 <= pr0_w; prod1 <= pr1_w; prod2 <= pr2_w;
        end

        if (!rst2) begin
            ar0 <= 0; ar1 <= 0; ar2 <= 0; br0 <= 0; br1 <= 0; br2 <= 0;
            acc_i <= 0; acc_q <= 0;
            opa_i <= 0; opb_i <= 0; opa_q <= 0; opb_q <= 0; cin_i <= 0;
            do_ai <= 0; do_aq <= 0;
        end else begin
            do_ai <= 0; do_aq <= 0;
            if (cap9) begin
                opa_i <= {{4{prod2[19]}}, prod2};
                opb_i <= ~{{4{pr0_w[19]}}, pr0_w};
                cin_i <= 1;
                opa_q <= {{4{pr1_w[19]}}, pr1_w};
                opb_q <= {{4{pr2_w[19]}}, pr2_w};
                do_ai <= 1; do_aq <= 1;
            end else if (ph10) begin
                opa_i <= ai_sum; opb_i <= {{4{pr0_w[19]}}, pr0_w}; cin_i <= 0;
                opa_q <= aq_sum; opb_q <= {{4{pr2_w[19]}}, pr2_w};
                do_ai <= 1; do_aq <= 1;
            end else if (ph11) begin
                opa_i <= ai_sum; opb_i <= ~{{4{prod1[19]}}, prod1}; cin_i <= 1;
                do_ai <= 1;
            end else if (st13) begin
                opa_i <= acc_i; opb_i <= {{4{pr1_w[19]}}, pr1_w}; cin_i <= 0;
                opa_q <= acc_q; opb_q <= {{4{pr0_w[19]}}, pr0_w};
                do_ai <= 1; do_aq <= 1;
            end else if (ph14) begin
                opa_i <= ai_sum; opb_i <= ~{{4{prod2[19]}}, prod2}; cin_i <= 1;
                opa_q <= aq_sum; opb_q <= {{4{pr0_w[19]}}, pr0_w};
                do_ai <= 1; do_aq <= 1;
            end else if (ph15) begin
                opa_q <= aq_sum; opb_q <= {{4{prod1[19]}}, prod1};
                do_aq <= 1;
            end
            if (do_ai) acc_i <= ai_sum;
            if (do_aq) acc_q <= aq_sum;
            ar0 <= ar0_n; br0 <= br0_n;
            ar1 <= ar1_n; br1 <= br1_n;
            ar2 <= ar2_n; br2 <= br2_n;
        end

        if (!rst3) begin
            a0 <= 0; a1 <= 0; a2 <= 0; p0 <= 0; p1 <= 0; p2 <= 0;
            dli0 <= 0; dli1 <= 0; dlq0 <= 0; dlq1 <= 0; dlr0 <= 0; dlr1 <= 0; hold_r <= 0; xi_hold <= 0;
            x2_hold <= 0; q2_hold <= 0; q2_m2d <= 0;
            xi10_r <= 0; xq10_r <= 0; xi11_r <= 0; xq11_r <= 0;
            cap4 <= 0; cap9 <= 0; r2reg <= 0;
            st1 <= 0; st5 <= 0; st6 <= 0; st7 <= 0;
            st10 <= 0; st11 <= 0; st13 <= 0; st16_a <= 0;
        end else begin
            if (in_valid && !in_is_q) xi_hold <= $signed(ui_in);
            cap4 <= ph3; cap9 <= ph8;
                if (ph8) begin
                    xi10_r <= s0_8 ? xi0 : s1_8 ? xi1 : xi2;
                    xq10_r <= s0_8 ? xq0 : s1_8 ? xq1 : xq2;
                end
                if (ph10) begin
                    xi11_r <= s0_10 ? xi0 : s1_10 ? xi1 : xi2;
                    xq11_r <= s0_10 ? xq0 : s1_10 ? xq1 : xq2;
                end
                st1 <= can; st5 <= ph4; st6 <= ph5; st7 <= ph6;
                st10 <= cap9; st11 <= ph10; st13 <= ph12; st16_a <= ph15;
                if (st7) q2_m2d <= q2_hold;
                for (s = 0; s < 3; s = s + 1) begin
                    if (can && s[1:0] == free) begin
                        if (s == 0) begin
                            a0 <= 1; p0 <= 1; xi0 <= xi_hold; xq0 <= $signed(ui_in);
                            by0 <= bypass_eff; rs0 <= reg_residual_mode; sh0 <= reg_out_shift;
                        end else if (s == 1) begin
                            a1 <= 1; p1 <= 1; xi1 <= xi_hold; xq1 <= $signed(ui_in);
                            by1 <= bypass_eff; rs1 <= reg_residual_mode; sh1 <= reg_out_shift;
                        end else begin
                            a2 <= 1; p2 <= 1; xi2 <= xi_hold; xq2 <= $signed(ui_in);
                            by2 <= bypass_eff; rs2 <= reg_residual_mode; sh2 <= reg_out_shift;
                        end
                    end else if ((s==0 && a0) || (s==1 && a1) || (s==2 && a2)) begin
                        if (s==0) begin if (p0==19) a0 <= 0; else p0 <= p0 + 1; end
                        else if (s==1) begin if (p1==19) a1 <= 0; else p1 <= p1 + 1; end
                        else begin if (p2==19) a2 <= 0; else p2 <= p2 + 1; end
                    end
                end
                if (cap4) begin
                    r2reg <= r2_byte; hold_r <= r2_byte;
                end
                if (can) begin
                    x2_hold <= dli1; q2_hold <= dlq1;
                    dlr1 <= dlr0;
                    dli1 <= dli0; dlq1 <= dlq0; dli0 <= xi_hold; dlq0 <= $signed(ui_in); dlr0 <= hold_r;
                end
                if (f0) begin
                    a0 <= 0; a1 <= 0; a2 <= 0;
                end
                if (f1) begin
                    dli0 <= 0; dli1 <= 0; dlq0 <= 0; dlq1 <= 0;
                end
                if (f2) begin
                    dlr0 <= 0; dlr1 <= 0; hold_r <= 0;
                end
                if (f3) begin
                    x2_hold <= 0; q2_hold <= 0; q2_m2d <= 0;
                end
        end

        if (!rst4) begin
            g1i <= 0; g2i <= 0; g2q <= 0; g0i <= 0; g0q <= 0;
            lo0_r <= 0; lo1_r <= 0; lo2_r <= 0;
            sg0_r <= 0; sg1_r <= 0; sg2_r <= 0;
            top0_r <= 0; top1_r <= 0; top2_r <= 0;
            h40_r <= 0; h41_r <= 0; h42_r <= 0;
            res16_r <= 0; res17_r <= 0; sh16_r <= 0; sh17_r <= 0;
            slice_r <= 0; sel_r <= 0; do_i <= 0;
        end else begin
            sh16_r <= s0_15 ? sh0 : s1_15 ? sh1 : sh2;
            res16_r <= s0_15 ? rs0 : s1_15 ? rs1 : rs2;
            sh17_r <= s0_16 ? sh0 : s1_16 ? sh1 : sh2;
            res17_r <= s0_16 ? rs0 : s1_16 ? rs1 : rs2;
            slice_r <= rnd_slice;
            sel_r <= rnd_sel;
            do_i <= st16_a;
            lo0_r <= lo0; sg0_r <= sg0; top0_r <= top0; h40_r <= h40;
            lo1_r <= lo1; sg1_r <= sg1; top1_r <= top1; h41_r <= h41;
            lo2_r <= lo2; sg2_r <= sg2; top2_r <= top2; h42_r <= h42;
            if (st5) g1i <= gs2;
            if (st6) begin
                g2i <= gs1; g2q <= gs2;
            end
            if (st10) begin
                g0i <= gs0; g0q <= gs1;
            end
        end

        if (!rst5) begin
            out_valid_r <= 0; out_is_q_r <= 0; out_data_r <= 0;
            y_rnd <= 0; y_x <= 0; y_by <= 0; y_res <= 0; y_sh <= 0; y_vi <= 0; y_vq <= 0;
            pend <= 0; pend_q <= 0; st_p <= 0;
        end else begin
            out_valid_r <= 0; out_is_q_r <= 0;
            if (ph17) begin
                y_rnd <= rnd_w;
                y_x <= s0_17 ? xi0 : s1_17 ? xi1 : xi2;
                y_by <= s0_17 ? by0 : s1_17 ? by1 : by2;
                y_res <= s0_17 ? rs0 : s1_17 ? rs1 : rs2;
                y_sh <= s0_17 ? sh0 : s1_17 ? sh1 : sh2;
                y_vi <= 1;
            end else y_vi <= 0;
            if (ph18) begin
                y_rnd <= rnd_w;
                y_x <= s0_18 ? xq0 : s1_18 ? xq1 : xq2;
                y_by <= s0_18 ? by0 : s1_18 ? by1 : by2;
                y_res <= s0_18 ? rs0 : s1_18 ? rs1 : rs2;
                y_sh <= s0_18 ? sh0 : s1_18 ? sh1 : sh2;
                y_vq <= 1;
            end else y_vq <= 0;
                if (y_vi && (y_by || do_res)) begin
                    out_valid_r <= 1; out_is_q_r <= 0;
                    out_data_r <= y_by ? y_x : ysat;
                end
                if (y_vq && (y_by || do_res)) begin
                    out_valid_r <= 1; out_is_q_r <= 1;
                    out_data_r <= y_by ? y_x : ysat;
                end
                if (y_vi && !y_by && !do_res) begin
                    st_p <= st; pend <= 1; pend_q <= 0;
                end else if (y_vq && !y_by && !do_res) begin
                    st_p <= st; pend <= 1; pend_q <= 1;
                end else if (pend) pend <= 0;
                if (pend && !(y_vi && (y_by || do_res)) && !(y_vq && (y_by || do_res))) begin
                    out_valid_r <= 1; out_is_q_r <= pend_q;
                    out_data_r <= sat8_16(st_p);
                end
        end
    end

    assign uo_out = out_data_r;
    assign uio_out = {cs_active ? spi_shift_out[7] : out_is_q_r, out_valid_r, 6'b0};
endmodule
`default_nettype wire
