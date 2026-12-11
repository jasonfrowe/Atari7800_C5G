# Terasic C5G (Cyclone V GX Starter Kit): board facts and pin tables

FPGA: **5CGXFC5C6F27C7N** (Cyclone V GX C5: 29,080 ALMs, 446 M10K blocks
(4,460 Kbit), 150 DSP blocks, 6 PLLs including the transceiver PLLs; fabric
speed grade 7, transceiver speed grade 6). Device numbers: Cyclone V device
overview, cv_51001 (System CD `Datasheet/FPGA`), Cyclone V GX table.

## Sources

| Document | Where it came from | SHA-256 |
|---|---|---|
| C5G User Manual, Terasic, June 5, 2014, 103 pages | Terasic's download for the kit (`C5G_User_Manual.pdf`); byte-identical to `User_Manaul/C5G_User_Manual.pdf` in the System CD | `92c1ce2e066cf28c43a05b8ec01c8bd7ca352af8622ce9d91cbe608c97045c15` |
| C5G schematic, Rev B, 23 sheets (title "c5g_ver_03_b_release", sheets dated Aug-Nov 2013) | **Not from Terasic directly:** the Internet Archive's copy (2025-03-20) of an Intel Community forum attachment, `c5g_rev_B.pdf`. The System CD has no schematic. Check that the board is Rev B (silkscreen). | `480d74a51e822060fe3694767ddd755224fda3f0005f9d96404b5abcff5128e3` |
| C5G System CD v1.3.0 (`C5G_v.1.3.0_SystemCD.zip`) | download.terasic.com/downloads/cd-rom/c5g/ | `dafb629159a6b36fa6e7c2e40ed7ce1ef50af78e73060883b5b8b5d90bd9a9b1` |
| ADV7513 datasheet, hardware user's guide, programming guide; SSM2603, LTC2308, IS61WV25616 datasheets | System CD, `Datasheet/` | |

The PDFs are Terasic's and the chip makers' copyright (the schematic forbids
reproduction), so they are **not committed**: keep them in `docs/vendor/`,
which git ignores.

**Page numbers** are the manual's printed page numbers (the PDF page is one
more). Schematic references are sheet numbers.

**Cross-check:** every pin in the tables below is taken from Terasic's own
project `Demonstrations/C5G_Default/C5G_Default.qsf` (System CD), with the
I/O bank from its `.pin` report. The manual's tables were compared with that
file automatically: 282 pins compared (plus the 28 7-segment pins by hand),
**0 mismatches**. The manual's `KEN3` (Table 3-2) is a typo for `KEY3`
(Y16).

## I/O bank voltages

Schematic sheet 9 (FPGA power): VCCIO is fixed by the board, with no jumper.

| Bank | VCCIO | What is on it (from Terasic's .pin report) |
|---|---|---|
| 3A | 3.3 V | SD card; 10 GPIO header pins |
| 3B | 1.2 V | LPDDR2 command/address and clock, KEY0/KEY1, SW (7 of 10), ADC SDI/SDO, HDMI_TX_INT (through an SN74AVC1T45, sheet 14) |
| 4A | 1.2 V | LPDDR2 data, HEX0/HEX1, KEY2/KEY3, SW (3 of 10), ADC SCK/CONVST |
| 5A | 3.3 V | 15 GPIO header pins, CPU_RESET_n |
| 5B | 3.3 V | HDMI video, CLOCK_50_B5B, 3 GPIO header pins |
| 6A | 3.3 V | SRAM, CLOCK_50_B6A, 8 GPIO header pins |
| 7A | 2.5 V | HSMC, I2C_SDA, CLOCK_50_B7A |
| 8A | 2.5 V | HSMC, LEDs, audio codec, I2C_SCL, UART, CLOCK_50_B8A |

The HSMC's single-ended pins are **2.5 V only**. The "1.5 V" in the manual
is the transceiver pins (1.5-V PCML), which are not general I/O.

## The 2x20 GPIO header (JP9) and the Arduino header

Manual section 3.11, Table 3-19 (pp. 52-53) and Table 3-21 (p. 56);
schematic sheet 17. Pin numbering of JP9 from sheet 17.

* **36 FPGA pins in total.** The Arduino header's 16 digital pins
  (Arduino_IO0-IO15) are **the same FPGA pins as GPIO3-GPIO18** (each with
  its own 47 ohm resistor, RN11-RN14). They are not extra pins.
* **GPIO22-GPIO35 are the HEX2/HEX3 display pins.** DIP switches S1 and S2
  on the back connect the segments and the display anodes (`VCC_HEX2`,
  `VCC_HEX3`) to these nets. **S1 and S2 OFF** = displays disconnected,
  header pins free.
* Every header pin has a **47 ohm series resistor** (RN1-RN9) and a
  **BAT54S clamp to 3.3 V and GND** (sheet 17, manual Figure 3-26). The
  clamp is not a 5 V level shifter: 5 V on a pin forces current into the
  3.3 V rail.
* GPIO0 and GPIO2 are dedicated clock inputs; GPIO16 and GPIO18 are PLL
  clock outputs (manual Table 3-19).
* `Arduino_Reset_n` (Arduino header) is `CPU_RESET_n`, the KEY4 button
  input (AB24), through R222, not a free pin.
* Arduino_IO14/IO15 reach the Arduino header only with JP15/JP16 on 2-3;
  the default (1-2) routes analog inputs AD4/AD5 there instead (manual
  Tables 3-20, 3-22, pp. 55-57).
* Power on the header: 5 V at 1 A and 3.3 V at 1.5 A maximum (Table 3-18).

| Header pin | Signal | FPGA pin | Bank | Shared with | Note |
|---|---|---|---|---|---|
| 1 | GPIO0 | T21 | 5B |  | dedicated clock input |
| 2 | GPIO1 | D26 | 6A |  |  |
| 3 | GPIO2 | K25 | 6A |  | dedicated clock input |
| 4 | GPIO3 | E26 | 6A | Arduino IO0 |  |
| 5 | GPIO4 | K26 | 6A | Arduino IO1 |  |
| 6 | GPIO5 | M26 | 6A | Arduino IO2 |  |
| 7 | GPIO6 | M21 | 6A | Arduino IO3 |  |
| 8 | GPIO7 | P20 | 5B | Arduino IO4 |  |
| 9 | GPIO8 | T22 | 5B | Arduino IO5 |  |
| 10 | GPIO9 | T19 | 5A | Arduino IO6 |  |
| 11 | VCC5 | | | | 5 V, 1 A max (Table 3-18) |
| 12 | GND | | | |  |
| 13 | GPIO10 | U19 | 5A | Arduino IO7 |  |
| 14 | GPIO11 | U22 | 5A | Arduino IO8 |  |
| 15 | GPIO12 | P8 | 3A | Arduino IO9 |  |
| 16 | GPIO13 | R8 | 3A | Arduino IO10 |  |
| 17 | GPIO14 | R9 | 3A | Arduino IO11 |  |
| 18 | GPIO15 | R10 | 3A | Arduino IO12 |  |
| 19 | GPIO16 | F26 | 6A | Arduino IO13 | PLL clock output |
| 20 | GPIO17 | Y9 | 3A | Arduino IO14 | Arduino SDA when JP15 = 2-3 |
| 21 | GPIO18 | G26 | 6A | Arduino IO15 | PLL clock output; Arduino SCL when JP16 = 2-3 |
| 22 | GPIO19 | Y8 | 3A |  |  |
| 23 | GPIO20 | AA7 | 3A |  |  |
| 24 | GPIO21 | AA6 | 3A |  |  |
| 25 | GPIO22 | AD7 | 3A | HEX2 segment 0 (via S1) |  |
| 26 | GPIO23 | AD6 | 3A | HEX2 segment 1 (via S1) |  |
| 27 | GPIO24 | U20 | 5A | HEX2 segment 2 (via S1) |  |
| 28 | GPIO25 | V22 | 5A | HEX2 segment 3 (via S1) |  |
| 29 | VCC3P3 | | | | 3.3 V, 1.5 A max (Table 3-18) |
| 30 | GND | | | |  |
| 31 | GPIO26 | V20 | 5A | HEX2 segment 4 (via S1) |  |
| 32 | GPIO27 | W21 | 5A | HEX2 segment 5 (via S1) |  |
| 33 | GPIO28 | W20 | 5A | HEX2 segment 6 (via S1) |  |
| 34 | GPIO29 | Y24 | 5A | HEX3 segment 0 (via S2) |  |
| 35 | GPIO30 | Y23 | 5A | HEX3 segment 1 (via S2) |  |
| 36 | GPIO31 | AA23 | 5A | HEX3 segment 2 (via S2) |  |
| 37 | GPIO32 | AA22 | 5A | HEX3 segment 3 (via S2) |  |
| 38 | GPIO33 | AC24 | 5A | HEX3 segment 4 (via S2) |  |
| 39 | GPIO34 | AC23 | 5A | HEX3 segment 5 (via S2) |  |
| 40 | GPIO35 | AC22 | 5A | HEX3 segment 6 (via S2) |  |

## HDMI audio: the ADV7513's audio pins

Manual Table 3-13 (pp. 43-44) lists no audio pin, and Figure 3-20 shows
none. Schematic sheet 14: the ADV7513 (U5) audio inputs go only to
**test-point pads that are not fitted (DNI)**:

| Test point | Net | ADV7513 (U5) pin |
|---|---|---|
| TP4 | HDMI_SPDIF | 3 (SPDIF) |
| TP5 | HDMI_MCLK | 4 (MCLK) |
| TP6 | HDMI_I2S0 | 5 (I2S0) |
| TP7 | HDMI_I2S1 | 6 (I2S1) |
| TP8 | HDMI_I2S2 | 7 (I2S2) |
| TP9 | HDMI_I2S3 | 8 (I2S3) |
| TP10 | HDMI_SCLK | 9 (SCLK) |
| TP11 | HDMI_LRCLK | 10 (LRCLK) |
| TP3 | GND | |

* Nothing else is on these nets (no pull resistors on sheet 14).
* Where the pads are on the board is not in the schematic or the manual.
* ADV7513 audio inputs: VIH 1.35 V min, 3.5 V max; VIL 0.7 V max (ADV7513
  datasheet, Table 1, "Data Inputs, Video and Audio"). 2.5 V and 3.3 V
  outputs qualify; **1.2 V outputs do not**.
* MCLK: **optional** for I2S (audio select 0x0A[6:4] = 000) and for SPDIF
  (001) (ADV7513 Programming Guide, Table 59, section 4.4.1). Without it the
  ADV7513 generates MCLK internally (0x0A[5] = 0).
* ADV7513 I2C address 0x72/0x73 (sheet 14).


## Pin tables

### Clocks

Manual Table 3-6 (p. 35). Si5338 control: Table 3-7 (p. 36). Schematic sheet 6/8.

| Signal | FPGA pin | I/O standard | Bank | Manual page |
|---|---|---|---|---|
| `CLOCK_125_p` | U12 |  | 4A | 35 |
| `CLOCK_50_B5B` | R20 | 3.3-V LVTTL | 5B | 35 |
| `CLOCK_50_B6A` | N20 | 3.3-V LVTTL | 6A | 35 |
| `CLOCK_50_B7A` | H12 | 2.5 V | 7A | 35 |
| `CLOCK_50_B8A` | M10 | 2.5 V | 8A | 35 |
| `REFCLK_p0` | V6 | 1.5-V PCML | B0L | 35 |
| `REFCLK_p1` | N7 | 1.5-V PCML | B1L | 35 |

### Push buttons (debounced, low when pressed)

Manual Table 3-2 (p. 30); schematic sheet 18. The manual's "KEN3" is a typo for KEY3 (Y16 in Terasic's project). `CPU_RESET_n` (KEY4) is also the Arduino header's reset pin (schematic sheet 17, R222).

| Signal | FPGA pin | I/O standard | Bank | Manual page |
|---|---|---|---|---|
| `CPU_RESET_n` | AB24 | 3.3-V LVTTL | 5A | 30 |
| `KEY[0]` | P11 | 1.2 V | 3B | 30 |
| `KEY[1]` | P12 | 1.2 V | 3B | 30 |
| `KEY[2]` | Y15 | 1.2 V | 4A | 30 |
| `KEY[3]` | Y16 | 1.2 V | 4A | 30 |

### Slide switches (not debounced; up = high)

Manual Table 3-3 (p. 31); schematic sheet 18.

| Signal | FPGA pin | I/O standard | Bank | Manual page |
|---|---|---|---|---|
| `SW[0]` | AC9 | 1.2 V | 3B | 31 |
| `SW[1]` | AE10 | 1.2 V | 4A | 31 |
| `SW[2]` | AD13 | 1.2 V | 4A | 31 |
| `SW[3]` | AC8 | 1.2 V | 3B | 31 |
| `SW[4]` | W11 | 1.2 V | 3B | 31 |
| `SW[5]` | AB10 | 1.2 V | 3B | 31 |
| `SW[6]` | V10 | 1.2 V | 3B | 31 |
| `SW[7]` | AC10 | 1.2 V | 3B | 31 |
| `SW[8]` | Y11 | 1.2 V | 3B | 31 |
| `SW[9]` | AE19 | 1.2 V | 4A | 31 |

### LEDs (high = on)

Manual Table 3-4 (p. 32); schematic sheet 19 (120 ohm arrays RN25/28/29/33/34).

| Signal | FPGA pin | I/O standard | Bank | Manual page |
|---|---|---|---|---|
| `LEDG[0]` | L7 | 2.5 V | 8A | 32 |
| `LEDG[1]` | K6 | 2.5 V | 8A | 32 |
| `LEDG[2]` | D8 | 2.5 V | 8A | 32 |
| `LEDG[3]` | E9 | 2.5 V | 8A | 32 |
| `LEDG[4]` | A5 | 2.5 V | 8A | 32 |
| `LEDG[5]` | B6 | 2.5 V | 8A | 32 |
| `LEDG[6]` | H8 | 2.5 V | 8A | 32 |
| `LEDG[7]` | H9 | 2.5 V | 8A | 32 |
| `LEDR[0]` | F7 | 2.5 V | 8A | 32 |
| `LEDR[1]` | F6 | 2.5 V | 8A | 32 |
| `LEDR[2]` | G6 | 2.5 V | 8A | 32 |
| `LEDR[3]` | G7 | 2.5 V | 8A | 32 |
| `LEDR[4]` | J8 | 2.5 V | 8A | 32 |
| `LEDR[5]` | J7 | 2.5 V | 8A | 32 |
| `LEDR[6]` | K10 | 2.5 V | 8A | 32 |
| `LEDR[7]` | K8 | 2.5 V | 8A | 32 |
| `LEDR[8]` | H7 | 2.5 V | 8A | 32 |
| `LEDR[9]` | J10 | 2.5 V | 8A | 32 |

### 7-segment displays (common anode, low = segment on)

Manual Table 3-5 (p. 34); schematic sheet 19. HEX0/HEX1 are on 1.2 V bank 4A. HEX2/HEX3 are the same FPGA pins as GPIO22-GPIO35 and reach the displays only through DIP switches S1/S2 on the back of the board (manual p. 32, schematic sheet 19).

| Signal | FPGA pin | I/O standard | Bank | Manual page |
|---|---|---|---|---|
| `HEX0[0]` | V19 | 1.2 V | 4A | 34 |
| `HEX0[1]` | V18 | 1.2 V | 4A | 34 |
| `HEX0[2]` | V17 | 1.2 V | 4A | 34 |
| `HEX0[3]` | W18 | 1.2 V | 4A | 34 |
| `HEX0[4]` | Y20 | 1.2 V | 4A | 34 |
| `HEX0[5]` | Y19 | 1.2 V | 4A | 34 |
| `HEX0[6]` | Y18 | 1.2 V | 4A | 34 |
| `HEX1[0]` | AA18 | 1.2 V | 4A | 34 |
| `HEX1[1]` | AD26 | 1.2 V | 4A | 34 |
| `HEX1[2]` | AB19 | 1.2 V | 4A | 34 |
| `HEX1[3]` | AE26 | 1.2 V | 4A | 34 |
| `HEX1[4]` | AE25 | 1.2 V | 4A | 34 |
| `HEX1[5]` | AC19 | 1.2 V | 4A | 34 |
| `HEX1[6]` | AF24 | 1.2 V | 4A | 34 |
| `HEX2[0]` | AD7 | 3.3-V LVTTL | 3A | 34 |
| `HEX2[1]` | AD6 | 3.3-V LVTTL | 3A | 34 |
| `HEX2[2]` | U20 | 3.3-V LVTTL | 5A | 34 |
| `HEX2[3]` | V22 | 3.3-V LVTTL | 5A | 34 |
| `HEX2[4]` | V20 | 3.3-V LVTTL | 5A | 34 |
| `HEX2[5]` | W21 | 3.3-V LVTTL | 5A | 34 |
| `HEX2[6]` | W20 | 3.3-V LVTTL | 5A | 34 |
| `HEX3[0]` | Y24 | 3.3-V LVTTL | 5A | 34 |
| `HEX3[1]` | Y23 | 3.3-V LVTTL | 5A | 34 |
| `HEX3[2]` | AA23 | 3.3-V LVTTL | 5A | 34 |
| `HEX3[3]` | AA22 | 3.3-V LVTTL | 5A | 34 |
| `HEX3[4]` | AC24 | 3.3-V LVTTL | 5A | 34 |
| `HEX3[5]` | AC23 | 3.3-V LVTTL | 5A | 34 |
| `HEX3[6]` | AC22 | 3.3-V LVTTL | 5A | 34 |

### I2C (Si5338, ADV7513, SSM2603, HSMC)

Manual Tables 3-7, 3-13, 3-14 (pp. 36, 44, 45).

| Signal | FPGA pin | I/O standard | Bank | Manual page |
|---|---|---|---|---|
| `I2C_SCL` | B7 | 2.5 V | 8A | 36 |
| `I2C_SDA` | G11 | 2.5 V | 7A | 36 |

### UART (FT232R)

Manual Table 3-8 (p. 36).

| Signal | FPGA pin | I/O standard | Bank | Manual page |
|---|---|---|---|---|
| `UART_RX` | M9 | 2.5 V | 8A | 36 |
| `UART_TX` | L9 | 2.5 V | 8A | 36 |

### SRAM (IS61WV25616, 256K x 16 = 512 KB)

Manual Table 3-10 (pp. 37-38); schematic sheet 12. The System CD datasheet covers 8 ns and 10 ns grades; check the marking on the chip.

| Signal | FPGA pin | I/O standard | Bank | Manual page |
|---|---|---|---|---|
| `SRAM_A[0]` | B25 | 3.3-V LVTTL | 6A | 37 |
| `SRAM_A[1]` | B26 | 3.3-V LVTTL | 6A | 37 |
| `SRAM_A[2]` | H19 | 3.3-V LVTTL | 6A | 37 |
| `SRAM_A[3]` | H20 | 3.3-V LVTTL | 6A | 37 |
| `SRAM_A[4]` | D25 | 3.3-V LVTTL | 6A | 37 |
| `SRAM_A[5]` | C25 | 3.3-V LVTTL | 6A | 37 |
| `SRAM_A[6]` | J20 | 3.3-V LVTTL | 6A | 37 |
| `SRAM_A[7]` | J21 | 3.3-V LVTTL | 6A | 37 |
| `SRAM_A[8]` | D22 | 3.3-V LVTTL | 6A | 37 |
| `SRAM_A[9]` | E23 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_A[10]` | G20 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_A[11]` | F21 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_A[12]` | E21 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_A[13]` | F22 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_A[14]` | J25 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_A[15]` | J26 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_A[16]` | N24 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_A[17]` | M24 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_CE_n` | N23 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_D[0]` | E24 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_D[1]` | E25 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_D[2]` | K24 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_D[3]` | K23 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_D[4]` | F24 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_D[5]` | G24 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_D[6]` | L23 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_D[7]` | L24 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_D[8]` | H23 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_D[9]` | H24 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_D[10]` | H22 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_D[11]` | J23 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_D[12]` | F23 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_D[13]` | G22 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_D[14]` | L22 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_D[15]` | K21 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_LB_n` | H25 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_OE_n` | M22 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_UB_n` | M25 | 3.3-V LVTTL | 6A | 38 |
| `SRAM_WE_n` | G25 | 3.3-V LVTTL | 6A | 38 |

### micro SD (4-bit)

Manual Table 3-12 (p. 42); schematic sheet 12.

| Signal | FPGA pin | I/O standard | Bank | Manual page |
|---|---|---|---|---|
| `SD_CLK` | AB6 | 3.3-V LVTTL | 3A | 42 |
| `SD_CMD` | W8 | 3.3-V LVTTL | 3A | 42 |
| `SD_DAT[0]` | U7 | 3.3-V LVTTL | 3A | 42 |
| `SD_DAT[1]` | T7 | 3.3-V LVTTL | 3A | 42 |
| `SD_DAT[2]` | V8 | 3.3-V LVTTL | 3A | 42 |
| `SD_DAT[3]` | T8 | 3.3-V LVTTL | 3A | 42 |

### HDMI transmitter (ADV7513, video only)

Manual Table 3-13 (pp. 43-44); schematic sheet 14. No audio pin of the ADV7513 reaches the FPGA; see "HDMI audio" below.

| Signal | FPGA pin | I/O standard | Bank | Manual page |
|---|---|---|---|---|
| `HDMI_TX_CLK` | Y25 | 3.3-V LVTTL | 5B | 44 |
| `HDMI_TX_D[0]` | V23 | 3.3-V LVTTL | 5B | 43 |
| `HDMI_TX_D[1]` | AA26 | 3.3-V LVTTL | 5B | 43 |
| `HDMI_TX_D[2]` | W25 | 3.3-V LVTTL | 5B | 43 |
| `HDMI_TX_D[3]` | W26 | 3.3-V LVTTL | 5B | 43 |
| `HDMI_TX_D[4]` | V24 | 3.3-V LVTTL | 5B | 43 |
| `HDMI_TX_D[5]` | V25 | 3.3-V LVTTL | 5B | 43 |
| `HDMI_TX_D[6]` | U24 | 3.3-V LVTTL | 5B | 43 |
| `HDMI_TX_D[7]` | T23 | 3.3-V LVTTL | 5B | 43 |
| `HDMI_TX_D[8]` | T24 | 3.3-V LVTTL | 5B | 43 |
| `HDMI_TX_D[9]` | T26 | 3.3-V LVTTL | 5B | 43 |
| `HDMI_TX_D[10]` | R23 | 3.3-V LVTTL | 5B | 43 |
| `HDMI_TX_D[11]` | R25 | 3.3-V LVTTL | 5B | 43 |
| `HDMI_TX_D[12]` | P22 | 3.3-V LVTTL | 5B | 43 |
| `HDMI_TX_D[13]` | P23 | 3.3-V LVTTL | 5B | 43 |
| `HDMI_TX_D[14]` | N25 | 3.3-V LVTTL | 5B | 43 |
| `HDMI_TX_D[15]` | P26 | 3.3-V LVTTL | 5B | 43 |
| `HDMI_TX_D[16]` | P21 | 3.3-V LVTTL | 5B | 43 |
| `HDMI_TX_D[17]` | R24 | 3.3-V LVTTL | 5B | 43 |
| `HDMI_TX_D[18]` | R26 | 3.3-V LVTTL | 5B | 44 |
| `HDMI_TX_D[19]` | AB26 | 3.3-V LVTTL | 5B | 44 |
| `HDMI_TX_D[20]` | AA24 | 3.3-V LVTTL | 5B | 44 |
| `HDMI_TX_D[21]` | AB25 | 3.3-V LVTTL | 5B | 44 |
| `HDMI_TX_D[22]` | AC25 | 3.3-V LVTTL | 5B | 44 |
| `HDMI_TX_D[23]` | AD25 | 3.3-V LVTTL | 5B | 44 |
| `HDMI_TX_DE` | Y26 | 3.3-V LVTTL | 5B | 44 |
| `HDMI_TX_HS` | U26 | 3.3-V LVTTL | 5B | 44 |
| `HDMI_TX_INT` | T12 | 1.2 V | 3B | 44 |
| `HDMI_TX_VS` | U25 | 3.3-V LVTTL | 5B | 44 |

### Audio codec (SSM2603)

Manual Table 3-14 (p. 45); schematic sheet 13.

| Signal | FPGA pin | I/O standard | Bank | Manual page |
|---|---|---|---|---|
| `AUD_ADCDAT` | D7 | 2.5 V | 8A | 45 |
| `AUD_ADCLRCK` | C7 | 2.5 V | 8A | 45 |
| `AUD_BCLK` | E6 | 2.5 V | 8A | 45 |
| `AUD_DACDAT` | H10 | 2.5 V | 8A | 45 |
| `AUD_DACLRCK` | G10 | 2.5 V | 8A | 45 |
| `AUD_XCK` | D6 | 2.5 V | 8A | 45 |

### ADC (LTC2308, 8 channels, 12 bit, 500 ksps; inputs on the Arduino analog header)

Manual Table 3-23 (p. 58); schematic sheet 16.

| Signal | FPGA pin | I/O standard | Bank | Manual page |
|---|---|---|---|---|
| `ADC_CONVST` | AB22 | 1.2 V | 4A | 58 |
| `ADC_SCK` | AA21 | 1.2 V | 4A | 58 |
| `ADC_SDI` | Y10 | 1.2 V | 3B | 58 |
| `ADC_SDO` | W10 | 1.2 V | 3B | 58 |

### HSMC (single-ended pins only; 2.5 V)

Manual Table 3-17 (pp. 47-50); schematic sheet 15. The transceiver pins (HSMC_GXB_*) and LPDDR2 (Table 3-11, pp. 39-41) are left out: the memory IP assigns the LPDDR2 pins.

| Signal | FPGA pin | I/O standard | Bank | Manual page |
|---|---|---|---|---|
| `HSMC_CLKIN0` | N9 | 2.5 V | 8A | 47 |
| `HSMC_CLKIN_n[1]` | G14 | 2.5 V | 7A | 47 |
| `HSMC_CLKIN_n[2]` | K9 | 2.5 V | 8A | 47 |
| `HSMC_CLKIN_p[1]` | G15 | 2.5 V | 7A | 47 |
| `HSMC_CLKIN_p[2]` | L8 | 2.5 V | 8A | 48 |
| `HSMC_CLKOUT0` | A7 | 2.5 V | 8A | 48 |
| `HSMC_CLKOUT_n[1]` | A18 | 2.5 V | 7A | 48 |
| `HSMC_CLKOUT_n[2]` | A16 | 2.5 V | 7A | 48 |
| `HSMC_CLKOUT_p[1]` | A19 | 2.5 V | 7A | 48 |
| `HSMC_CLKOUT_p[2]` | A17 | 2.5 V | 7A | 48 |
| `HSMC_D[0]` | D11 | 2.5 V | 7A | 48 |
| `HSMC_D[1]` | H14 | 2.5 V | 7A | 48 |
| `HSMC_D[2]` | D12 | 2.5 V | 7A | 48 |
| `HSMC_D[3]` | H13 | 2.5 V | 7A | 48 |
| `HSMC_RX_n[0]` | M12 | 2.5 V | 7A | 48 |
| `HSMC_RX_n[1]` | L11 | 2.5 V | 7A | 48 |
| `HSMC_RX_n[2]` | H17 | 2.5 V | 7A | 48 |
| `HSMC_RX_n[3]` | K11 | 2.5 V | 7A | 48 |
| `HSMC_RX_n[4]` | J16 | 2.5 V | 7A | 48 |
| `HSMC_RX_n[5]` | J11 | 2.5 V | 7A | 48 |
| `HSMC_RX_n[6]` | G17 | 2.5 V | 7A | 48 |
| `HSMC_RX_n[7]` | F12 | 2.5 V | 7A | 48 |
| `HSMC_RX_n[8]` | F18 | 2.5 V | 7A | 48 |
| `HSMC_RX_n[9]` | E15 | 2.5 V | 7A | 49 |
| `HSMC_RX_n[10]` | D13 | 2.5 V | 7A | 49 |
| `HSMC_RX_n[11]` | D15 | 2.5 V | 7A | 49 |
| `HSMC_RX_n[12]` | D16 | 2.5 V | 7A | 49 |
| `HSMC_RX_n[13]` | D17 | 2.5 V | 7A | 49 |
| `HSMC_RX_n[14]` | E19 | 2.5 V | 7A | 49 |
| `HSMC_RX_n[15]` | D20 | 2.5 V | 7A | 49 |
| `HSMC_RX_n[16]` | A24 | 2.5 V | 7A | 49 |
| `HSMC_RX_p[0]` | N12 | 2.5 V | 7A | 49 |
| `HSMC_RX_p[1]` | M11 | 2.5 V | 7A | 49 |
| `HSMC_RX_p[2]` | H18 | 2.5 V | 7A | 49 |
| `HSMC_RX_p[3]` | L12 | 2.5 V | 7A | 49 |
| `HSMC_RX_p[4]` | H15 | 2.5 V | 7A | 49 |
| `HSMC_RX_p[5]` | J12 | 2.5 V | 7A | 49 |
| `HSMC_RX_p[6]` | G16 | 2.5 V | 7A | 49 |
| `HSMC_RX_p[7]` | G12 | 2.5 V | 7A | 49 |
| `HSMC_RX_p[8]` | E18 | 2.5 V | 7A | 49 |
| `HSMC_RX_p[9]` | F16 | 2.5 V | 7A | 49 |
| `HSMC_RX_p[10]` | E13 | 2.5 V | 7A | 49 |
| `HSMC_RX_p[11]` | C14 | 2.5 V | 7A | 49 |
| `HSMC_RX_p[12]` | E16 | 2.5 V | 7A | 49 |
| `HSMC_RX_p[13]` | D18 | 2.5 V | 7A | 49 |
| `HSMC_RX_p[14]` | E20 | 2.5 V | 7A | 49 |
| `HSMC_RX_p[15]` | D21 | 2.5 V | 7A | 49 |
| `HSMC_RX_p[16]` | B24 | 2.5 V | 7A | 49 |
| `HSMC_TX_n[0]` | E11 | 2.5 V | 7A | 49 |
| `HSMC_TX_n[1]` | B9 | 2.5 V | 7A | 49 |
| `HSMC_TX_n[2]` | C10 | 2.5 V | 7A | 49 |
| `HSMC_TX_n[3]` | B11 | 2.5 V | 7A | 49 |
| `HSMC_TX_n[4]` | A11 | 2.5 V | 7A | 49 |
| `HSMC_TX_n[5]` | B19 | 2.5 V | 7A | 49 |
| `HSMC_TX_n[6]` | C15 | 2.5 V | 7A | 49 |
| `HSMC_TX_n[7]` | A21 | 2.5 V | 7A | 49 |
| `HSMC_TX_n[8]` | C12 | 2.5 V | 7A | 49 |
| `HSMC_TX_n[9]` | A9 | 2.5 V | 7A | 49 |
| `HSMC_TX_n[10]` | A13 | 2.5 V | 7A | 49 |
| `HSMC_TX_n[11]` | C22 | 2.5 V | 7A | 49 |
| `HSMC_TX_n[12]` | B14 | 2.5 V | 7A | 49 |
| `HSMC_TX_n[13]` | A22 | 2.5 V | 7A | 49 |
| `HSMC_TX_n[14]` | B17 | 2.5 V | 7A | 49 |
| `HSMC_TX_n[15]` | C18 | 2.5 V | 7A | 49 |
| `HSMC_TX_n[16]` | B20 | 2.5 V | 7A | 50 |
| `HSMC_TX_p[0]` | E10 | 2.5 V | 7A | 50 |
| `HSMC_TX_p[1]` | C9 | 2.5 V | 7A | 50 |
| `HSMC_TX_p[2]` | D10 | 2.5 V | 7A | 50 |
| `HSMC_TX_p[3]` | A12 | 2.5 V | 7A | 50 |
| `HSMC_TX_p[4]` | B10 | 2.5 V | 7A | 50 |
| `HSMC_TX_p[5]` | C20 | 2.5 V | 7A | 50 |
| `HSMC_TX_p[6]` | B15 | 2.5 V | 7A | 50 |
| `HSMC_TX_p[7]` | B22 | 2.5 V | 7A | 50 |
| `HSMC_TX_p[8]` | C13 | 2.5 V | 7A | 50 |
| `HSMC_TX_p[9]` | A8 | 2.5 V | 7A | 50 |
| `HSMC_TX_p[10]` | B12 | 2.5 V | 7A | 50 |
| `HSMC_TX_p[11]` | C23 | 2.5 V | 7A | 50 |
| `HSMC_TX_p[12]` | A14 | 2.5 V | 7A | 50 |
| `HSMC_TX_p[13]` | A23 | 2.5 V | 7A | 50 |
| `HSMC_TX_p[14]` | C17 | 2.5 V | 7A | 50 |
| `HSMC_TX_p[15]` | C19 | 2.5 V | 7A | 50 |
| `HSMC_TX_p[16]` | B21 | 2.5 V | 7A | 50 |
