# Bills of materials

Part numbers are examples of the right kind of part, not a checked order:
confirm package, stock and footprint before ordering. Quantities are for
one board, plus a few spares where parts are cheap.

## Milestone 4: controls board (docs/HW_CONTROLS.md)

| Qty | Part | Example | Notes |
|---|---|---|---|
| 2 | DE-9 **male**, right-angle, PCB mount | Amphenol L717SDE09P, or any DE-9P PCB connector | the console side is male; joysticks plug in with their female plug |
| 3 | 74HC165 shift register | SN74HC165N (DIP-16) or SN74HC165D (SOIC-16) | runs at 3.3 V |
| 2 | 2N3906 PNP | 2N3906 (TO-92) or MMBT3906 (SOT-23) | the two-button drive on pin 6, as the 7800's Q6 |
| 2 | 47 ohm, 1/2 W | | pin 6 drive series resistor (66 mA if a 2600 stick is pressed in two-button mode) |
| 2 | 100 ohm, 1/4 W | | pin 7 supply (3.3 V) |
| 2 | 1k | | PNP base |
| 2 | 10k | | PNP base to emitter (off while the FPGA configures) |
| 4 | 47k | | pins 5 and 9 to GND |
| ~20 | 10k | (or 10k SIP resistor networks: 3 x 8-pin 9-resistor bussed) | pull-ups: 8 directions, 2 pin 6, 6 switches, 4 spare inputs |
| ~20 | 1k | | series resistors into the 74HC165 inputs |
| 4 | momentary push button | 6x6 mm tactile, or panel-mount | RESET, SELECT, PAUSE, MENU |
| 2 | on/off switch (SPST or SPDT) | slide or toggle | LEFT and RIGHT DIFFICULTY |
| 3 | 100 nF ceramic | | one per 74HC165 |
| 1 | 10 uF | | board supply |
| 1 | 2x20 shrouded box header, 2.54 mm | | to the ribbon |
| 1 | 40-wire IDC ribbon, 2.54 mm, with 3 female IDC sockets | crimp three 2x20 IDC sockets onto one cable | C5G, controls board, later the cartridge board |
| | Optional, paddles: 4 x 10k, 4 x 1M, 4 x 100 nF, wires to the Arduino analog header | | see HW_CONTROLS.md "Options" |

Plus: perfboard or a small PCB, a 7800 Pro-Line or a 2600 CX40 to test with.

## Milestone 5: cartridge slot board (forward look, not designed yet)

What the board needs, from the brief and the pin plan (DECISIONS.md D19):
the 32-contact 7800 slot (2600 carts use its middle 24), address and control
lines driven at 5 V, data both ways at 5 V, IRQ read back, cart audio (pin
18) to the codec's line in, and slot power that can be switched off.

| Qty | Part | Example | Notes |
|---|---|---|---|
| 1 | card-edge connector, 2x16 contacts (32), 0.100" (2.54 mm), dual readout, for 1.57 mm (0.062") boards | Sullins EBC16D series (through-hole) | the 7800 slot; check the contact style and the card thickness of your carts. A replacement 7800 slot with its guides is an alternative |
| 3 | 74AHCT541 octal buffer, 5 V supply, TTL inputs | SN74AHCT541PW (TSSOP-20) or ...DW (SOIC-20) | A0-A15, R/W, HALT, PHI2 out (19), plus the data transceiver's OE (one spare channel): 3.3 V in, 5 V out |
| 1 | 74LVC8T245 dual-supply transceiver | SN74LVC8T245PW (TSSOP-24) | D0-D7. Side A on 5 V (the cart), side B on 3.3 V (the FPGA); DIR from the 5 V R/W, OE from an AHCT541 channel (both are A-side inputs). No auto-direction (TXS/TXB) parts |
| 1 | 74LVC1G17 Schmitt buffer, 5 V tolerant input | SN74LVC1G17DBV (SOT-23-5) | IRQ in, at 3.3 V |
| 1 | 74LVC1G04 inverter | SN74LVC1G04DBV | SLOT_EN to the AHCT541s' OE (if the load switch is active high) |
| 1 | 5 V load switch, ~1-2 A, active-high enable | TPS22918DBV, or a P-MOSFET + driver | slot power (cart pin 13), off between carts |
| 1 | polyfuse ~500 mA | | in the slot's 5 V |
| 1 | 4.7k | | IRQ pull-up to 5 V |
| 2 | 10k | | data transceiver OE pull-up (to 5 V), SLOT_EN pull-down |
| ~20 | 33 ohm (optional) | | series on the AHCT541 outputs, if the lines ring |
| 2 | 10 uF + 1 uF, 10k + 10k | | cart audio: AC coupling and a divider to line level |
| 1 | 3.5 mm stereo jack (or a short cable with a 3.5 mm plug) | | cart audio to the C5G's LINE IN |
| 6 | 100 nF | | one per IC |
| 1 | 47 uF | | slot supply |
| 1 | 2x20 box header | | on the same ribbon as the controls board |

How the lines are buffered:

| Buffer | In (3.3 V, FPGA) | Out (5 V) |
|---|---|---|
| U1 74AHCT541 | A0-A7 | cart A0-A7 |
| U2 74AHCT541 | A8-A15 | cart A8-A15 |
| U3 74AHCT541 | R/W, HALT, PHI2, DATA_OE_n | cart R/W (pin 1), HALT (pin 2), CLK2 (pin 32); the 74LVC8T245's DIR (= the 5 V R/W: high = read, cart to FPGA) and OE; 4 channels spare |

All three OE inputs come from SLOT_EN (through the 74LVC1G04): slot off,
every line to the cart high-impedance. PHI2 leaves the FPGA on a PLL
clock-output pin; a 33 ohm series resistor at U3's CLK2 output is worth
fitting. HALT is driven by the console like R/W; a cart that pulls HALT
itself (AstroCart's USB loader) would fight it -- if needed, a spare U3
channel plus a 74LVC1G17 can make HALT open-drain with a read-back.

Header power: the cart's 5 V comes from JP9 pin 11 (1 A for everything on
5 V, Table 3-18 of the C5G manual); a POKEY cart and the buffers are well
inside that.
