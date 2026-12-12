# Controls board (milestone 4): two DB9 joysticks and the console switches

Draft for review; through-hole parts (BOM.md). Option A of PLAN.md section 4 (DECISIONS.md D6): the
inputs come in through three 74HC165 shift registers (3 FPGA pins), two
more pins drive the 7800 two-button mode, everything at 3.3 V on the C5G's
2x20 GPIO header (JP9).

## What it has to copy: the 7800's own port circuit

From the 7800 console schematic as reproduced by Retronic Design
([source](https://www.retronicdesign.com/en/specifications/atari-7800-joystick/),
image `7800_circuit.png`):

* **Pin 6** goes through R34 (220 ohm) to TIA I4, with R40 (10k) to +5 V.
  In **two-button mode** (the game writes 0 to RIOT port B bit 2; bit 4 for
  the second port) the PNP Q6 (2N3906) pulls pin 6 hard to +5 V.
* **Pins 9 and 5** go through 1.8k (R36, R37) to TIA I1 and I0.
* **The 7800 (Pro-Line) stick**: button L connects pin 6 to pin 9, button R
  connects pin 6 to pin 5; pins 9 and 5 each have about 520 ohm to ground
  (pin 8) inside the stick. Pin 7 is not used by it.
  * One-button mode: a press pulls pin 6 down through the 520 ohm (fire).
  * Two-button mode: pin 6 is at +5 V, a press puts it on pin 9 or 5.
* **A 2600 stick** has one button from pin 6 to ground; pins 5 and 9 are
  not connected.
* Directions: pins 1-4 (up, down, left, right), switches to ground.
* Paddles: a 1M pot from pin 7 (+5 V) to pin 5 / pin 9 (the TIA times the
  charge of a capacitor).

## The circuit, one port (the second is the same)

```
                         +3V3
                          |
                   R1 10k |  (pull-ups: directions, pin 6)
   DB9 pin 1 (up) --------+------ R2 1k ------> U1 input  (74HC165)
   DB9 pin 2 (down)    same: 10k to +3V3, 1k to the next input
   DB9 pin 3 (left)    same
   DB9 pin 4 (right)   same
   DB9 pin 6 (fire) ------+------ 1k --------> U input   "pin 6"
                          |
                          +--- R5 47R 1/2 W ---+ C
                                               Q1 2N3906 (MMBT3906)
                      TWOBTN_n (FPGA) -- R6 1k -- B       E -- +3V3
                                      R7 10k  B to E (keeps Q1 off while the FPGA configures)
   DB9 pin 9 (button L) --+------ 1k --------> U input   "pin 9"
                          R8 470k to GND (defined level with nothing plugged in; light enough for paddles)
                          +--- 10k ---> PADDLE (C5G analog input), 100n to GND at that end
   DB9 pin 5 (button R) --+------ 1k --------> U input   "pin 5"
                          R9 470k to GND
                          +--- 10k ---> PADDLE (C5G analog input), 100n to GND at that end
   DB9 pin 7 ------------ R10 100R ----- +3V3   (paddles' pot supply; 3.3 V, never 5 V)
   DB9 pin 8 ------------ GND
```

Levels, worst case (620 ohm in the stick, 0.2 V across Q1): one button
pressed in two-button mode gives (3.3 - 0.2) x 620 / (620 + 47) = 2.9 V on
pin 9/5; both pressed 2.6 V. The 74HC165 at 3.3 V needs 2.31 V
(0.7 x VCC). One-button mode: a press pulls pin 6 to 3.3 x 620 / (10k +
620) = 0.19 V. A 2600 stick pressed while a game is in two-button mode
shorts Q1's collector to ground through R5: 66 mA, 0.2 W in R5 (hence
1/2 W; the real console has no resistor at all).

Why 3.3 V on pin 7 and on the pull-ups: nothing on the board ever sees 5 V,
so the C5G's header pins (3.3 V, clamped to the 3.3 V rail) are safe. The
7800 and 2600 sticks are passive switches and do not care. Controllers
that need 5 V power (auto-fire sticks, some adapters) may not work.

## Console switches

```
                 +3V3
                  |  10k
   RESET  -------+------ 1k ---> U input     (momentary, to GND)
   SELECT  same
   PAUSE   same     (also Color/B&W in 2600 mode)
   MENU    same     (back to the menu without the CPU RESET button)
   LEFT DIFF  -----+------ 1k ---> U input   (on/off switch to GND: closed = A)
   RIGHT DIFF same
```

Difficulty switches are read as levels (no toggling), so the console's
state always matches the switch. On the console board (2600+ case, D27)
PAUSE is the case's COLOUR/B&W toggle (each flip = one press), there is no
MENU button (hold RESET ~2 s instead), and ASPECT is a slide switch. Closed to ground = A (pro); the RTL can
swap that in one line.

## The shift registers

Three 74HC165 (U1-U3) at 3.3 V, chained (U1 QH -> U2 SER, ...). 24 inputs:

| Bits | Port A | Port B |
|---|---|---|
| up, down, left, right | 4 | 4 |
| pin 6, pin 9, pin 5 | 3 | 3 |
| console | RESET, SELECT, PAUSE, MENU, LEFT DIFF, RIGHT DIFF | |
| spare | 4 (pulled up to +3V3 through 10k); the console board puts ASPECT on U3 D6 | |

The FPGA loads (SH/LD low), then clocks 24 bits at about 1 MHz: a full scan
every ~30 us, far faster than any game reads its inputs. Unused 74HC165
inputs must not float: pull them up.

## FPGA pins (JP9, 3.3 V)

| JP9 pin | GPIO | Signal | Direction | Note |
|---|---|---|---|---|
| 3 | GPIO2 | SR_DATA | in | a dedicated clock input (input only); U3's QH |
| 2 | GPIO1 | SR_CLK | out | |
| 4 | GPIO3 | SR_LOAD_n | out | |
| 5 | GPIO4 | TWOBTN_A_n | out | low = port A in two-button mode (Q1 on) |
| 6 | GPIO5 | TWOBTN_B_n | out | the same for port B |
| 29 | | +3V3 | | board supply (1.5 A on the header) |
| 12, 30 | | GND | | |

The rest of JP9 is the cartridge slot's (see BOM.md and DECISIONS.md D19).
**S1 and S2 on the back of the C5G must be OFF** (they connect the HEX2/HEX3
displays to GPIO22-35, which the cartridge bus uses).

A 40-wire IDC ribbon with three connectors (C5G, controls board, later the
cartridge board) carries the header to both boards.

## RTL (milestone 4, to write)

* `rtl/input/joy_shift.v`: load/shift the 24 bits, sync, debounce the
  console buttons (the 74HC165 path is otherwise clean).
* The 7800's two-button drive: TWOBTN_A_n = RIOT PB2 (when it is an output
  and low) and not 2600 mode; TWOBTN_B_n from PB4. The core already models
  the latch side (core_wrap).
* Mapping into the core: directions to RIOT port A; pin 6 to the fire latch
  (one-button mode); pins 9 and 5 to the paddle-line inputs (idump) as
  buttons; the console switches to RIOT port B.
* Paddles through the LTC2308 (see "Paddles").

## Paddles

A paddle is a 1M pot from pin 7 (3.3 V here) to pin 9 or pin 5. Each pin 9/5
node already has its 470k pull-down. It also feeds the C5G's ADC (LTC2308,
Arduino analog header) through 10k, with 100 nF to GND at the ADC end:

| Connector pin (J4 TH board, J5 console board) | Signal | C5G | Atari |
|---|---|---|---|
| 1 | port A pin 9 | Analog_In0 | INPT0 (paddle 0) |
| 2 | port A pin 5 | Analog_In1 | INPT1 (paddle 1) |
| 3 | port B pin 9 | Analog_In2 | INPT2 (paddle 2) |
| 4 | port B pin 5 | Analog_In3 | INPT3 (paddle 3) |
| 5 | GND | a GND pin on the Arduino power header (the analog header has none) | |

C5G manual Figure 3-27 (p. 54) for the header, and Table 3-23 (p. 58) for the ADC's SPI pins.
Analog_Vref is left open, which gives a 0-4.096 V range (manual section 6).

The pot and the 470k pull-down make a divider: V = 3.3 x 470k / (R + 470k).
That is 3.3 V with the pot at 0 and 1.05 V at 1M, about 3 mV per paddle step
(the ADC resolves 1 mV). The FPGA turns the reading back into R and gives
the game the charge time a real paddle would. The paddle's fire button is
the left/right direction pin, so it needs nothing extra.

The 470k pull-down serves joysticks as well: a two-button press still gives
2.9 V or more (needs 2.31 V), and an open pin reads below 0.5 V even at the
74HC165's worst-case input leakage (needs below 0.99 V). So nothing is
swapped between joysticks and paddles. With paddles plugged in, those
74HC165 inputs sit at in-between voltages, which only draws a little extra
current, and the FPGA ignores them in paddle mode.

## Options (pads, fit later)
* A power LED, a second MENU button on the front.
