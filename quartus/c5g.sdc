# Atari 7800 on the C5G -- timing constraints (milestone 1)

create_clock -name clk50 -period 20.000 [get_ports {CLOCK_50_B5B}]
create_clock -name clk50_b6a -period 20.000 [get_ports {CLOCK_50_B6A}]
derive_pll_clocks
derive_clock_uncertainty

set clk_video [get_clocks {u_pll_video|*}]
set clk_audio [get_clocks {u_pll_audio|*}]

# The three domains share nothing but reset synchronisers and LED outputs.
set_clock_groups -asynchronous \
    -group [get_clocks {clk50 clk50_b6a}] -group $clk_video -group $clk_audio

# Slow or asynchronous I/O: buttons, switches, LEDs, displays, I2C (100 kHz),
# the codec's I2S (3 MHz, all from registers of one clock), HDMI interrupt.
set_false_path -from [get_ports {CPU_RESET_n KEY[*] SW[*] I2C_SCL I2C_SDA HDMI_TX_INT AUD_ADCDAT}]
set_false_path -to   [get_ports {LEDR[*] LEDG[*] HEX0[*] HEX1[*] I2C_SCL I2C_SDA}]
set_false_path -to   [get_ports {AUD_XCK AUD_BCLK AUD_DACLRCK AUD_DACDAT AUD_ADCLRCK}]

# HDMI video to the ADV7513. HDMI_TX_CLK is the pixel clock sent out inverted
# through a DDR output (c5g_top); the ADV7513 samples on its rising edge,
# i.e. half a pixel after the data change. Its input setup 1.8 ns and hold
# 1.3 ns (ADV7513 datasheet, Table 1); board traces taken as equal.
create_generated_clock -name hdmi_tx_clk -invert \
    -source [get_pins {u_pll_video|u_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}] \
    [get_ports {HDMI_TX_CLK}]
set_output_delay -clock hdmi_tx_clk -max  1.8 [get_ports {HDMI_TX_D[*] HDMI_TX_DE HDMI_TX_HS HDMI_TX_VS}]
set_output_delay -clock hdmi_tx_clk -min -1.3 [get_ports {HDMI_TX_D[*] HDMI_TX_DE HDMI_TX_HS HDMI_TX_VS}]
