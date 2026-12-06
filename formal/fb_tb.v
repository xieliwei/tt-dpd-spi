`timescale 1ns/1ps
module fb_tb;
  reg clk=0, rst_n=0;
  f_bypass u(.clk(clk), .rst_n(rst_n));
  always #5 clk=~clk;
  initial begin
    repeat (3) @(posedge clk);
    rst_n = 1;
    repeat (30) @(posedge clk) begin
      if (u.uio_o[6]) $display("VALID cyc %0d q %0d data %0d", u.cyc, u.uio_o[7], u.uo);
    end
    $display("done cyc %0d saw %0d", u.cyc, u.saw);
    $finish;
  end
endmodule
