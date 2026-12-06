// Positive-edge D flops. Q is a real reg, power-on 0, matching the RTL
// (no initial block; setundef -zero -init). rst_ff is this same cell: it
// has no async reset pin, and while rst_n is held low its D is rst_slow,
// which is rst_n through six inversions, so the reset value is 0.
module gf180mcu_fd_sc_mcu7t5v0__dffq_1(input CLK, input D, output reg Q);
  initial Q = 1'b0;
  always @(posedge CLK) Q <= D;
endmodule
module gf180mcu_fd_sc_mcu7t5v0__dffq_2(input CLK, input D, output reg Q);
  initial Q = 1'b0;
  always @(posedge CLK) Q <= D;
endmodule
module gf180mcu_fd_sc_mcu7t5v0__dffq_4(input CLK, input D, output reg Q);
  initial Q = 1'b0;
  always @(posedge CLK) Q <= D;
endmodule
