# Bills of materials (through-hole, for perfboard)

All parts through-hole (DIP, TO-92, radial) so both boards can be built on
perfboard; a surface-mount PCB can come later. Ordering from Mouser Canada.
Mouser numbers, stock and unit prices were checked with Mouser's search API on
2026-12-12 (CAD, 1-piece price unless noted). Everything listed was in stock.

`bom_mouser.csv` is the order list, ready for Mouser's BOM import. It is
**generated** from the schematics (`cd pcb/gen && python3 bom.py`), so the
schematics, this file and the CSV agree. The part-number table is
`pcb/gen/parts.py`.

Both boards plus the cable came to **about CAD 83** (CAD 68 without the EDAC slot, now replaced by the TE connector you have) at 2026-12-12 prices, before shipping and tax.

## Milestone 4: controls board (docs/HW_CONTROLS.md, pcb/controls)

| Qty | Refs | Part | Manufacturer number | Mouser # | CAD each | Notes |
|---|---|---|---|---|---|---|
| 3 | U1-U3 | 74HC165 shift register, PDIP-16 | TI SN74HC165N | 595-SN74HC165N | 2.92 | at 3.3 V |
| 2 | Q1, Q2 | 2N3906 PNP, TO-92 | onsemi 2N3906BU | 512-2N3906BU | 0.39 | the two-button drive (the 7800's Q6) |
| 2 | R23, R29 | 47 ohm, 1/2 W | Yageo CFR-50JB-52-47R | 603-CFR-50JB-52-47R | 0.14 | pin 6 drive |
| 2 | R26, R32 | 100 ohm, 1/4 W | Yageo CFR-25JB-52-100R | 603-CFR-25JB-52-100R | 0.14 | pin 7 supply |
| 22 | R1-R21, R27 | 1k, 1/4 W | Yageo CFR-25JB-1K0 | 603-CFR-25JB-1K0 | 0.05 @ 10+ | 20 in series with the 74HC165 inputs, 2 on the PNP bases. CFR-25JB-52-1K is not sold, so use this number |
| 2 | R22, R28 | 10k, 1/4 W | Yageo CFR-25JB-52-10K | 603-CFR-25JB-52-10K | 0.14 | PNP base to emitter |
| 4 | R24, R25, R30, R31 | 470k, 1/4 W | Yageo CFR-25JB-52-470K | 603-CFR-25JB-52-470K | 0.14 | pins 5 and 9 to GND; light enough for paddles (HW_CONTROLS.md "Paddles") |
| 4 | R33-R36 | 10k, 1/4 W | Yageo CFR-25JB-52-10K | 603-CFR-25JB-52-10K | 0.14 | paddles: pin 9/5 to the ADC |
| 4 | C5-C8 | 100 nF ceramic, radial | KEMET C320C104K5R5TA | 80-C320C104K5R | 1.38 | paddles: at the ADC end |
| 1 | J4 | 1x5 pin header | Würth 61300511121 | 710-61300511121 | 0.37 | paddles to C5G Analog_In0-3 + GND |
| 3 | RN1-RN3 | 10k x 9 bussed SIP-10 | Bourns 4610X-101-103LF | 652-4610X-1LF-10K | 0.68 | pull-ups |
| 4 | SW1-SW4 | 6x6 mm tactile button | Omron B3F-1000 | 653-B3F-1000 | 0.48 | RESET, SELECT, PAUSE, MENU |
| 2 | SW5, SW6 | slide switch SPDT | E-Switch EG1218 | 612-EG1218 | 1.04 | LEFT / RIGHT DIFFICULTY |
| 2 | J2, J3 | DE-9 **male**, solder bucket | Amphenol FCI DE09P064TXLF | 649-DE09P064TXLF | 1.54 | panel-mount and wire to the board: D-sub pin pitch (2.77 mm) does not fit perfboard |
| 3 | C1-C3 | 100 nF ceramic, radial | KEMET C320C104K5R5TA | 80-C320C104K5R | 1.38 | one per IC |
| 1 | C4 | 10 uF 25 V electrolytic | Panasonic ECA-1EM100 | 667-ECA-1EM100 | 0.43 | board supply |
| 1 | J1 | 2x20 box header, 2.54 mm | Würth 61204021621 | 710-61204021621 | 1.74 | to the ribbon |
| 3 | | 16-pin DIP socket | any | | | optional |
| | | Optional, paddles: 4 x 10k, 4 x 1M, 4 x 100 nF | | | | HW_CONTROLS.md "Options" |

## The ribbon (both boards and the C5G on one cable)

One 40-wire cable with three IDC sockets pressed on along its length: C5G JP9,
the controls board's J1 and the cartridge board's J1. The boards use different JP9
pins (controls: 2-6; cartridge: the rest), so they share the cable. Put the C5G at
one end and keep the cable short.

| Qty | Part | Manufacturer number | Mouser # | CAD each | Notes |
|---|---|---|---|---|---|
| 3 | 2x20 IDC socket, 2.54 mm | Amphenol FCI 71600-040LF | 649-71600-040LF | 2.98 | C5G JP9, controls, cartridge |
| 2 ft | 40-wire rainbow ribbon, 1.27 mm | 3M 3302/40-CUT-LENGTH | 517-3302/40FT | 3.69 / ft | colour-coded wires help hand wiring. Keep the run to the cartridge board short: only pins 12 and 30 are ground |

## Milestone 5: cartridge slot board (pcb/cart; forward look, not built yet)

| Qty | Refs | Part | Manufacturer number | Mouser # | CAD each | Notes |
|---|---|---|---|---|---|---|
| 1 | J2 | card edge, 36 positions (2x18), 0.100" | TE/AMP 2-5530843-7 | on hand | | the 7800 slot: 32 contacts plus the two gaps (connector pins 5/6 and 31/32 not connected). Odd row = Atari pins 1-16, even row = 17-32; pin map in pcb/README.md. Not in the order list
| 3 | U1-U3 | 74AHCT541 octal buffer, PDIP-20 | TI SN74AHCT541N | 595-SN74AHCT541N | 1.86 | at 5 V: A0-A15, R/W, HALT, PHI2, data OE |
| 1 | U4 | 74LVC245A transceiver, PDIP-20 | TI SN74LVC245AN | 595-SN74LVC245AN | 3.46 | D0-D7 at 3.3 V, 5 V-tolerant inputs |
| 1 | U5 | 74LV125A quad buffer, PDIP-14 | TI SN74LV125AN | 595-SN74LV125AN | 1.37 | IRQ in; 3 spare gates |
| 1 | F1 | resettable fuse 0.5 A, radial | Littelfuse RXEF050 | 650-RXEF050 | 0.63 | slot +5 V |
| 1 | R6 | 4.7k | Yageo CFR-25JB-52-4K7 | 603-CFR-25JB-52-4K7 | 0.14 | IRQ pull-up to 5 V |
| 4 | R4, R5, R7, R8 | 10k | Yageo CFR-25JB-52-10K | 603-CFR-25JB-52-10K | 0.14 | R4 data OE to **5 V**, R5 SLOT_OE_n to 3.3 V, R7/R8 audio divider |
| 3 | R1-R3 | 33 ohm | Yageo CFR-25JB-52-33R | 603-CFR-25JB-52-33R | 0.14 | series on CLK2, R/W, HALT |
| 1 | C2 | 10 uF 25 V electrolytic | Panasonic ECA-1EM100 | 667-ECA-1EM100 | 0.43 | cart audio coupling |
| 1 | C1 | 47 uF 25 V electrolytic | Panasonic ECA-1EM470 | 667-ECA-1EM470 | 0.36 | slot supply |
| 5 | C3-C7 | 100 nF ceramic | KEMET C320C104K5R5TA | 80-C320C104K5R | 1.38 | one per IC |
| 1 | J3 | 3.5 mm stereo jack | CUI SJ1-3533NG | 490-SJ1-3533NG | 2.43 | cart audio to LINE IN |
| 1 | J1 | 2x20 box header | Würth 61204021621 | 710-61204021621 | 1.74 | to the ribbon |
| 3 + 1 + 1 | | DIP sockets 20 / 20 / 14 | any | | | optional |

## Console board: controls + cartridge slot, SMD (pcb/console, DECISIONS.md D21)

This board has the same circuits as the two through-hole boards, on one SMD board for the 2600+
case. The packages are what the AstroCart was hand-soldered with: SOIC (1.27 mm), 0805 with
hand-solder pads (1206/1210/2010 for a few), SOT-23. Checked against the hand-edited schematic
and the board layout on 2026-12-13 (the first order) and again on 2026-12-27 (the second revision:
J4/J5 turned, bigger holes, the logo LED): all in stock at Mouser, about **CAD 30** for the board's parts
with the ribbon, **CAD 48** with the other cables (the PCB itself not included). The full list
with references is in `bom_mouser.csv` (Board = console and cable (console)).

| Part | Manufacturer number | Mouser # | Note |
|---|---|---|---|
| 74HC165, SOIC-16 x3 | Nexperia 74HC165D,653 | 771-74HC165D-T | TI SN74HC165DR is out of stock (26 weeks) |
| 74AHCT541, SOIC-20W x3 | TI SN74AHCT541DWR | 595-SN74AHCT541DWR | |
| 74LVC245A, SOIC-20W | Nexperia 74LVC245AD,118 | 771-74LVC245AD-T | TI's is out of stock |
| 74LV125A, SOIC-14 | TI SN74LV125ADR | 595-SN74LV125ADR | |
| MMBT3906, SOT-23 x2 | onsemi MMBT3906LT1G | 863-MMBT3906LT1G | pin 1 B, 2 E, 3 C (the KiCad MMBT3906 symbol) |
| DMP3099L, SOT-23 | Diodes DMP3099L-7 | 621-DMP3099L-7 | switches the 12 V (D27) |
| 0805 resistors: 1k x22, 10k x30, 470k x4, 100k x2, 100 x2, 33 x3, 4.7k, 330 | Yageo RC0805JR-07... | 603-RC0805JR-07... | individual pull-ups instead of networks |
| 47 ohm 2010 (0.75 W) x2 | Yageo RC2010JK-0747RL | 603-RC2010JK-0747RL | pin 6 drive |
| 100 nF 0805 x12, 10 uF 1206 x2, 47 uF 1210 | Samsung CL21B104KBCNNNC, CL31A106KAHNNNE, CL32A476KOJNNNE | 187-... | all ceramic |
| PTC fuse 0.5 A, 1812 | Littelfuse 1812L050PR | 576-1812L050PR | slot +5 V |
| FFC connectors, 1.0 mm, 8- and 6-way | Molex 2005280080, 2005280060 | 538-200528-0080, 538-200528-0060 | the case's POWER/COLOUR and SELECT/RESET boards |
| JST XH 2-pin x2 | JST B2B-XH-A(LF)(SN) | 306-B2BXHALFSNP | 12 V in and out |
| JST PH 2-pin, side entry | JST S2B-PH-K-S(LF)(SN) | 306-S2BPHKSLFSNPP | J11, the case's logo LED (its own lead plugs in); 330 ohm from +5 V (R67), about 9 mA |
| 2x20 box header; 1x5 (paddles), 1x3 (audio) headers | Würth 61204021621, 61300511121, 61300311121 | 710-... | |
| DE-9 x2, slide switches x3 | -- | reused | moved over from the 2600+ board |
| slot | -- | on hand | from the 2600+ board, or the spare |

Cables (`cable (console)`):

| Part | Manufacturer number | Mouser # | Note |
|---|---|---|---|
| ribbon: 2 IDC sockets + 1 ft | Amphenol 71600-040LF, 3M 3302/40 | 649-71600-040LF, 517-3302/40FT | C5G JP9 to J1 |
| JST XH housing x2, crimp contacts x6 | JST XHP-2, SXH-001T-P0.6 | 306-XHP-2, 306-SXH-001T-P0.6 | J6/J7 leads, AWG 22-28; needs an XH crimp tool |
| panel DC jack, 5.5 x 2.1 mm | Switchcraft 721A | 502-721A | 12 V in on the case, wired to J6 |
| DC plug, 5.5 x 2.1 mm | Same Sky PP3-002A | 490-PP3-002A | the J7 lead to the C5G |
| female/male jumpers, 20 x 6 in | Adafruit 1954 | 485-1954 | J8 to the C5G's Arduino analog header; J10 to the audio plug |
| 3.5 mm stereo plug, screw terminals | Adafruit 2790 | 485-2790 | J10 to the C5G's LINE IN |

### How the cartridge lines are buffered (console board references)

| Buffer | In (3.3 V, FPGA), channels 1-8 | Out |
|---|---|---|
| U4 74AHCT541 (5 V) | A9, A11, A3, A10, A2, A12, A1, A0 | cart address lines, 5 V |
| U5 74AHCT541 (5 V) | A15, A7, A6, A5, A14, A13, A4, A8 | cart address lines, 5 V |
| U6 74AHCT541 (5 V) | R/W, HALT, PHI2, DATA_OE_n | cart R/W (pin 1), HALT (pin 2), CLK2 (pin 32), through 33 ohm; the 74LVC245A's DIR (the 5 V R/W: high = read, cart to FPGA) and /OE; 4 channels spare (inputs grounded) |
| U7 74LVC245A (3.3 V) | D2, D1, D3, D0, D4, D7, D6, D5 both ways | A side to the cart, B side to the FPGA |
| U8 74LV125A (3.3 V) | IRQ from the cart (4.7k to 5 V) | to the FPGA |

The JP9 pin of each signal is in DECISIONS.md D19 (D28).
The three AHCT541s' /OE come straight from SLOT_OE_n (JP9 pin 21, 10k
pull-up to 3.3 V so they stay off while the FPGA configures). While U6 is
off, a 10k pull-up to 5 V on its data-OE output keeps the 74LVC245A off too.
The slot is
always powered (through the polyfuse): change cartridges with the console
off, as on a real 7800. PHI2 leaves the FPGA on a PLL clock-output pin.
HALT is driven by the console, like R/W; a cart that pulls HALT itself
(AstroCart's USB loader) would fight it -- a spare 74LV125A gate can read
HALT back if that is ever needed (with an open-drain drive).

Header power: the cart's 5 V comes from JP9 pin 11 (1 A for everything on
5 V, Table 3-18 of the C5G manual).
