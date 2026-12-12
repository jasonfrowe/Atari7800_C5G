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
| 4 | R24, R25, R30, R31 | 47k, 1/4 W | Yageo CFR-25JB-52-47K | 603-CFR-25JB-52-47K | 0.14 | pins 5 and 9 to GND |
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
| 1 | C7 | 10 uF 25 V electrolytic | Panasonic ECA-1EM100 | 667-ECA-1EM100 | 0.43 | cart audio coupling |
| 1 | C6 | 47 uF 25 V electrolytic | Panasonic ECA-1EM470 | 667-ECA-1EM470 | 0.36 | slot supply |
| 5 | C1-C5 | 100 nF ceramic | KEMET C320C104K5R5TA | 80-C320C104K5R | 1.38 | one per IC |
| 1 | J3 | 3.5 mm stereo jack | CUI SJ1-3533NG | 490-SJ1-3533NG | 2.43 | cart audio to LINE IN |
| 1 | J1 | 2x20 box header | Würth 61204021621 | 710-61204021621 | 1.74 | to the ribbon |
| 3 + 1 + 1 | | DIP sockets 20 / 20 / 14 | any | | | optional |

### How the cartridge lines are buffered

| Buffer | In (3.3 V, FPGA) | Out |
|---|---|---|
| U1 74AHCT541 (5 V) | A0-A7 | cart A0-A7, 5 V |
| U2 74AHCT541 (5 V) | A8-A15 | cart A8-A15, 5 V |
| U3 74AHCT541 (5 V) | R/W, HALT, PHI2, DATA_OE_n | cart R/W (pin 1), HALT (pin 2), CLK2 (pin 32); the 74LVC245A's DIR (the 5 V R/W: high = read, cart to FPGA) and /OE; 4 channels spare |
| U4 74LVC245A (3.3 V) | D0-D7 both ways | A side to the cart, B side to the FPGA |
| U5 74LV125A (3.3 V) | IRQ from the cart (4.7k to 5 V) | to the FPGA |

The three AHCT541s' /OE come straight from SLOT_OE_n (JP9 pin 21, 10k
pull-up to 3.3 V so they stay off while the FPGA configures). While U3 is
off, a 10k pull-up to 5 V on its data-OE output keeps the 74LVC245A off too.
The slot is
always powered (through the polyfuse): change cartridges with the console
off, as on a real 7800. PHI2 leaves the FPGA on a PLL clock-output pin.
HALT is driven by the console, like R/W; a cart that pulls HALT itself
(AstroCart's USB loader) would fight it -- a spare 74LV125A gate can read
HALT back if that is ever needed (with an open-drain drive).

Header power: the cart's 5 V comes from JP9 pin 11 (1 A for everything on
5 V, Table 3-18 of the C5G manual).
