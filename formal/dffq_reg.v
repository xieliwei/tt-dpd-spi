// Positive-edge D flops. Q is a real reg, not a UDP output left at 1'x.
module gf180mcu_fd_sc_mcu7t5v0__dffq_1(input CLK, input D, output reg Q);
  always @(posedge CLK) Q <= D;
endmodule
module gf180mcu_fd_sc_mcu7t5v0__dffq_2(input CLK, input D, output reg Q);
  always @(posedge CLK) Q <= D;
endmodule
module gf180mcu_fd_sc_mcu7t5v0__dffq_4(input CLK, input D, output reg Q);
  always @(posedge CLK) Q <= D;
endmodule
