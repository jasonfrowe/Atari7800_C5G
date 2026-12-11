// Empty stand-ins for Intel primitives, so Verilator can lint c5g_top.
module altera_pll #(parameter fractional_vco_multiplier="", reference_clock_frequency="", operation_mode="",
  number_of_clocks=1, output_clock_frequency0="", phase_shift0="", duty_cycle0=50,
  output_clock_frequency1="", phase_shift1="", duty_cycle1=50, output_clock_frequency2="", phase_shift2="", duty_cycle2=50,
  output_clock_frequency3="", phase_shift3="", duty_cycle3=50, output_clock_frequency4="", phase_shift4="", duty_cycle4=50,
  output_clock_frequency5="", phase_shift5="", duty_cycle5=50, output_clock_frequency6="", phase_shift6="", duty_cycle6=50,
  output_clock_frequency7="", phase_shift7="", duty_cycle7=50, output_clock_frequency8="", phase_shift8="", duty_cycle8=50,
  output_clock_frequency9="", phase_shift9="", duty_cycle9=50, output_clock_frequency10="", phase_shift10="", duty_cycle10=50,
  output_clock_frequency11="", phase_shift11="", duty_cycle11=50, output_clock_frequency12="", phase_shift12="", duty_cycle12=50,
  output_clock_frequency13="", phase_shift13="", duty_cycle13=50, output_clock_frequency14="", phase_shift14="", duty_cycle14=50,
  output_clock_frequency15="", phase_shift15="", duty_cycle15=50, output_clock_frequency16="", phase_shift16="", duty_cycle16=50,
  output_clock_frequency17="", phase_shift17="", duty_cycle17=50, pll_type="", pll_subtype="")
  (input rst, output [number_of_clocks-1:0] outclk, output locked, output fboutclk, input fbclk, input refclk);
  assign outclk = {number_of_clocks{refclk}}; assign locked = 1'b1; assign fboutclk = 1'b0;
endmodule
module altddio_out #(parameter extend_oe_disable="", intended_device_family="", invert_output="", lpm_hint="",
  lpm_type="", oe_reg="", power_up_high="", width=1)
  (input [width-1:0] datain_h, datain_l, input outclock, output [width-1:0] dataout,
   input aclr, aset, oe, outclocken, sclr, sset);
  assign dataout = outclock ? datain_h : datain_l;
endmodule
