`timescale 1ns/1ps
module ftwo_tb;
  reg clk=0, rst_n=0;
  f_two u(.clk(clk), .rst_n(rst_n));
  always #5 clk=~clk;
  always @(posedge clk) if (rst_n && u.uio_o[6] && !u.uio_o[7])
    $display("I cyc %0d data %0d saw80 %0d saw64 %0d", u.cyc, u.uo, u.saw80, u.saw64);
  initial begin
    repeat (4) @(posedge clk);
    rst_n = 1;
    repeat (520) @(posedge clk);
    $display("end cyc %0d saw80 %0d saw64 %0d", u.cyc, u.saw80, u.saw64);
    $finish;
  end
endmodule
