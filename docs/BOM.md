# Bills of materials (through-hole, for perfboard)

All parts through-hole (DIP, TO-92, radial) so both boards can be built on
perfboard; a surface-mount PCB can come later. Ordering from Mouser
(Canada): Mouser's BOM tool and search take the manufacturer part numbers
below directly. "Mouser #" is given where a Mouser listing was found
(2026-12-11, stock and price not checked); everything else: search the
manufacturer number and check the package before ordering.

`bom_mouser.csv` has the same list as a file for Mouser's BOM import.

## Milestone 4: controls board (docs/HW_CONTROLS.md)

| Qty | Part | Manufacturer number | Mouser # | Notes |
|---|---|---|---|---|
| 3 | 74HC165 shift register, PDIP-16 | TI SN74HC165N | 595-SN74HC165N (found) | at 3.3 V |
| 2 | 2N3906 PNP, TO-92 | onsemi 2N3906BU | search | the two-button drive (the 7800's Q6) |
| 2 | 47 ohm, 1/2 W | Yageo CFR-50JB-52-47R | search | pin 6 drive |
| 2 | 100 ohm, 1/4 W | Yageo CFR-25JB-52-100R | search | pin 7 supply |
| 4 | 1k, 1/4 W | Yageo CFR-25JB-52-1K | search | PNP bases (2), spare |
| 22 | 1k, 1/4 W | Yageo CFR-25JB-52-1K | search | series into the 74HC165 inputs (or see networks below) |
| 2 | 10k, 1/4 W | Yageo CFR-25JB-52-10K | search | PNP base to emitter |
| 4 | 47k, 1/4 W | Yageo CFR-25JB-52-47K | search | pins 5 and 9 to GND |
| 3 | 10k x 9 bussed SIP-10 network | Bourns 4610X-101-103LF | search | the pull-ups (directions, pin 6, switches, spares) |
| 4 | push button, 6x6 mm tactile, through-hole | Omron B3F-1000 | search | RESET, SELECT, PAUSE, MENU (or panel-mount buttons of your choice) |
| 2 | slide switch SPDT, through-hole | E-Switch EG1218 | search | LEFT / RIGHT DIFFICULTY |
| 2 | DE-9 **male**, right-angle PCB or solder-cup panel mount | choose (Mouser: "D-Sub 9 male") | | the console side is male; check the footprint fits 0.1" perfboard, or use solder-cup connectors on wires |
| 3 | 100 nF ceramic, radial | KEMET C320C104K5R5TA | search | one per IC |
| 1 | 10 uF 25 V electrolytic, radial | Panasonic ECA-1EM100 | search | board supply |
| 3 | 16-pin DIP socket | any | | optional |
| 1 | 2x20 shrouded box header, 2.54 mm | choose | | to the ribbon |
| 3 | 2x20 IDC socket, 2.54 mm | choose | | crimped onto one cable: C5G, controls, cartridge |
| 1 | 40-wire ribbon cable, 1.27 mm pitch | choose | | |
| | Optional, paddles: 4 x 10k, 4 x 1M, 4 x 100 nF | Yageo CFR-25JB-52-10K / -1M, KEMET C320C104K5R5TA | | HW_CONTROLS.md "Options" |

## Milestone 5: cartridge slot board (forward look, not designed yet)

| Qty | Part | Manufacturer number | Mouser # | Notes |
|---|---|---|---|---|
| 1 | card-edge connector, 2x16 contacts (32), 0.100" pitch, dual readout, solder tails | Sullins EBC16 series, e.g. EBC16DRXH (name by the series' pattern; check the datasheet) | search | the 7800 slot. Check row spacing for perfboard, contact style and the card thickness (1.57 mm). A replacement 7800 slot with guides is an alternative |
| 3 | 74AHCT541 octal buffer, PDIP-20 | TI SN74AHCT541N | search (595- prefix for TI) | at 5 V: A0-A15, R/W, HALT, PHI2, data OE |
| 1 | 74LVC245A octal transceiver, PDIP-20 | TI SN74LVC245AN | 595-SN74LVC245AN (found) | D0-D7 at 3.3 V: 5 V-tolerant inputs, 3.3 V outputs (TTL-level carts accept 2.0 V) |
| 1 | 74LV125A quad buffer, PDIP-14 | TI SN74LV125AN | search | IRQ in at 3.3 V (5.5 V-tolerant inputs); 3 spare gates |
| 1 | resettable fuse, 0.5 A hold, radial | Littelfuse RXEF050 | search | in the slot's +5 V |
| 1 | 4.7k, 1/4 W | Yageo CFR-25JB-52-4K7 | search | IRQ pull-up to 5 V |
| 2 | 10k, 1/4 W | Yageo CFR-25JB-52-10K | search | pull-ups: buffer OE (to 3.3 V), transceiver OE |
| 4 | 33 ohm, 1/4 W | Yageo CFR-25JB-52-33R | search | series on CLK2, R/W, HALT (more if lines ring) |
| 1 | 10 uF 25 V electrolytic | Panasonic ECA-1EM100 | search | cart audio coupling |
| 2 | 10k, 1/4 W | Yageo CFR-25JB-52-10K | search | cart audio divider |
| 1 | 3.5 mm stereo jack, through-hole | CUI SJ1-3533NG | search | cart audio to the C5G's LINE IN (or a cable with a plug) |
| 5 | 100 nF ceramic, radial | KEMET C320C104K5R5TA | search | one per IC |
| 1 | 47 uF 25 V electrolytic | Panasonic ECA-1EM470 | search | slot supply |
| 3 + 1 + 1 | DIP sockets 20 / 20 / 14 pin | any | | optional |
| 1 | 2x20 shrouded box header | choose | | on the ribbon |

### How the cartridge lines are buffered

| Buffer | In (3.3 V, FPGA) | Out |
|---|---|---|
| U1 74AHCT541 (5 V) | A0-A7 | cart A0-A7, 5 V |
| U2 74AHCT541 (5 V) | A8-A15 | cart A8-A15, 5 V |
| U3 74AHCT541 (5 V) | R/W, HALT, PHI2, DATA_OE_n | cart R/W (pin 1), HALT (pin 2), CLK2 (pin 32); the 74LVC245A's DIR (the 5 V R/W: high = read, cart to FPGA) and /OE; 4 channels spare |
| U4 74LVC245A (3.3 V) | D0-D7 both ways | A side to the cart, B side to the FPGA |
| U5 74LV125A (3.3 V) | IRQ from the cart (4.7k to 5 V) | to the FPGA |

The three AHCT541s' /OE come straight from SLOT_OE_n (JP9 pin 21, 10k
pull-up to 3.3 V so they stay off while the FPGA configures). The slot is
always powered (through the polyfuse): change cartridges with the console
off, as on a real 7800. PHI2 leaves the FPGA on a PLL clock-output pin.
HALT is driven by the console, like R/W; a cart that pulls HALT itself
(AstroCart's USB loader) would fight it -- a spare 74LV125A gate can read
HALT back if that is ever needed (with an open-drain drive).

Header power: the cart's 5 V comes from JP9 pin 11 (1 A for everything on
5 V, Table 3-18 of the C5G manual).
