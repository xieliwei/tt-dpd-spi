`timescale 1ns/1ps
module fs_tb;
  reg clk=0, rst_n=0;
  f_sat u(.clk(clk), .rst_n(rst_n));
  always #5 clk=~clk;
  initial begin
    repeat (3) @(posedge clk);
    rst_n = 1;
    repeat (200) @(posedge clk);
    $display("cyc %0d saw_i %0d saw_q %0d", u.cyc, u.saw_i, u.saw_q);
    $finish;
  end
endmodule
