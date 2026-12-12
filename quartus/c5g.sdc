# Atari 7800 on the C5G -- timing constraints (milestone 1)

create_clock -name clk50 -period 20.000 [get_ports {CLOCK_50_B5B}]
create_clock -name clk50_b6a -period 20.000 [get_ports {CLOCK_50_B6A}]
create_clock -name clk50_b7a -period 20.000 [get_ports {CLOCK_50_B7A}]
derive_pll_clocks
derive_clock_uncertainty

set clk_video [get_clocks {u_pll_video|*}]
set clk_audio [get_clocks {u_pll_audio|*}]
# clk_sys and clk_vid come from one PLL and are analysed together
# (vcart_sram passes data between them on aligned edges)
set clk_core  [get_clocks {u_pll_core|*}]

# The domains meet only through synchronisers, handshakes (audio_bridge)
# and the frame buffer's dual-clock RAM.
set_clock_groups -asynchronous \
    -group [get_clocks {clk50 clk50_b6a clk50_b7a}] -group $clk_video -group $clk_audio -group $clk_core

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

# SRAM (IS61WV25616, 10 ns): vcart_sram puts the address out on one clk_vid
# edge and samples the data two edges (34.9 ns) later. Budget: 10 ns from
# the address register to the pins, 10 ns access, 10 ns from the pins to
# the data register. Writes hold address and data for a whole clk_vid
# around the WE pulse.
set_max_delay -to   [get_ports {SRAM_A[*] SRAM_D[*] SRAM_CE_n SRAM_OE_n SRAM_WE_n SRAM_LB_n SRAM_UB_n}] 10.0
set_min_delay -to   [get_ports {SRAM_A[*] SRAM_D[*] SRAM_CE_n SRAM_OE_n SRAM_WE_n SRAM_LB_n SRAM_UB_n}] 0.0
set_max_delay -from [get_ports {SRAM_D[*]}] 10.0
set_min_delay -from [get_ports {SRAM_D[*]}] 0.0

# micro SD in SPI mode: SCK at most 3.6 MHz from registers, MISO resampled
# by a flip-flop in sd_spi.v
set_false_path -to   [get_ports {SD_CLK SD_CMD SD_DAT3}]
set_false_path -from [get_ports {SD_DAT0}]
