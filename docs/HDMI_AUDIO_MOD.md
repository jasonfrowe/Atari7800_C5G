# HDMI audio mod: three wires to the ADV7513

The ADV7513's audio inputs are not wired to the FPGA on the C5G; they end
at unfitted test-point pads (schematic Rev B, sheet 14). This mod feeds
them I2S from three green-LED pins (DECISIONS.md D7). No MCLK wire is
needed: the ADV7513 makes its own.

## Wires

| From (FPGA side of RN33) | FPGA pin | To | ADV7513 pin |
|---|---|---|---|
| RN33 pin 2 (LEDG5) | B6 | **TP10** (HDMI_SCLK) | 9 |
| RN33 pin 3 (LEDG6) | H8 | **TP11** (HDMI_LRCLK) | 10 |
| RN33 pin 4 (LEDG7) | H9 | **TP6** (HDMI_I2S0) | 5 |
| GND (any ground) | | **TP3** (GND) | |

* **Done this way (2026-12-12): remove RN33** and solder to its bare
  FPGA-side pads. Tacking a wire onto the fitted array bridged it every
  time; with it off (flood all eight pads with solder and flux, slide it
  off, wick the pads flat) the pads take a wire easily, and the I2S lines
  carry no LED load. LEDG4-7 stay dark afterwards. The test points are
  labelled TP10/TP11/TP6/TP3 on top and SCLK/LRCLK/I2S0 on the bottom.
  Check that none of the three wired pads beeps to its neighbour before
  power-up.
* **RN33** is the 4 x 120 ohm resistor array for LEDG4-7 (schematic sheet
  19). Pins 1-4 face the FPGA (LEDG4, 5, 6, 7), pins 8-5 face the LEDs.
  Solder to the **FPGA side (pins 2, 3, 4)**: the LED side sits at the LED's
  forward voltage, not a full logic level.
* The test points are bare pads near the ADV7513 (U5); find them by their
  silkscreen labels. Neither the schematic nor the manual gives their
  position.
* Leave TP4 (SPDIF), TP5 (MCLK) and TP7-TP9 (I2S1-3) unconnected.

## How

* Thin wire (30 AWG wire-wrap or enamelled), each under about 10 cm. SCLK
  is 3.07 MHz, so length is not critical, but keep the three together with
  the ground wire.
* Board unpowered while soldering. RN33 is a small surface-mount array: tack
  the wire to the pad, do not bridge to the neighbouring pin.
* LEDG5-7 keep working and glow dimly with the audio. That is normal.

## Check before and after

* **Before soldering**, with the milestone 1 bitstream running, a meter on
  each RN33 FPGA-side pad to ground should read roughly half of 2.5 V for
  SCLK and LRCLK (about 1.2 V: 50% square waves), and something lower for the data pad.
  This confirms the right pads.
* **After**: the 1 kHz tone through HDMI (the capture card's audio input),
  SW0 up silencing the right channel there too. Report and it goes into
  `docs/M1_TEST.md`.
