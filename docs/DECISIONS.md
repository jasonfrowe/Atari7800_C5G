# Decisions

One entry per decision: date, what, why. Open questions are in
[PLAN.md](PLAN.md), section 9; they move here when decided.

## 2026-12-11

**D1. Repository on peel, tracked on GitHub.** `~/Software/FPGA/Atari7800_C5G`
on peel, branch `main`, pushed to github.com/jasonfrowe/Atari7800_C5G (at
first through the Mac; peel pushes itself since 2026-12-11).

**D2. Board documents are not committed.** The C5G manual and schematic are
Terasic's copyright (the schematic forbids reproduction), and the datasheets
belong to their makers. They live in `docs/vendor/` (git-ignored) on peel.
`docs/C5G_BOARD.md` records where each came from, with SHA-256 hashes, and
holds the pin facts with page citations.

**D3. Pin facts come from Terasic's project file, checked against the
manual.** Every pin in `C5G_BOARD.md` is taken from
`C5G_Default.qsf` (System CD v1.3.0) with its bank from the matching `.pin`
report; the manual's tables agree on all 310 pins compared. Header pin
numbers, the HEX2/HEX3 sharing, bank voltages and the HDMI audio test points
come from schematic Rev B (sheets 9, 14, 17, 19).

**D4. The user's CSVs are kept as given.** `docs/pins.csv` and
`docs/boards.csv` are the working signal list and comparison as received;
where they disagree with the board, PLAN.md section 2 says so rather than
editing them.

**D5. No HDL before the plan is approved.**

**D6. Pins: option A (PLAN.md section 4).** The cart bus (29) on the 2x20
header; two 74HC165s (3 pins) for the joystick directions, console switches
and pin-6 reads; 2 pins for the pin-6 drive; the pot lines into the LTC2308.
To be revisited when the real connections are built (M4, M5).

**D7. HDMI audio: I2S on LEDG5-7.** LEDG5 (B6) to TP10 (SCLK), LEDG6 (H8)
to TP11 (LRCLK), LEDG7 (H9) to TP6 (I2S0), ground to TP3; no MCLK (the
ADV7513 makes its own). Uses no header pins.

**D8. Video: 1280x720p60 from a frame buffer.** 320x240 scales exactly 4x
across and 3x down (160-wide modes 8x).

**D9. The core: our AstroCart fork of the MiSTer core.**
github.com/jasonfrowe/Atari7800_MiSTer_AstroCart, branch `astromath`
(8936e14 at the time of writing): the official core plus the POKEY write fix
(writes during DMA halts), the linear POKEY mix and the math unit.

**D10. Licence: GPL-3.0-or-later, public repository.** As the user's other
projects. The MiSTer core is MIT with GPL parts (JT51 and others), which
GPL-3.0 can include.

**D11. SD loading the AstroCart way, not with a soft CPU.** The AstroCart
V4 multicart (github.com/jasonfrowe/Atari_AstroCart_v4, GPL-3.0) already
loads from SD through the cartridge slot: its menu is a 7800 program in the
cart's ROM, the 6502 does FAT32 (`menu/fat.asm`: MBR/GPT, long names, any
depth) and the `.a78` header, and the cart offers SD-block registers at
`$0460-$046F` (`rtl/sd/sd_spi.v`) and a loader. On the C5G the virtual
cartridge boots into that menu, and the chosen game then runs on the MiSTer
core's own cart logic. This keeps rule 1 exactly (the loader is a cartridge
on the slot bus), needs no soft CPU and no OSD, and reuses AstroCart's
Verilator benches, SD-card model and FAT32 image builder
(`tools/mkfat32.py`). Replaces the picorv32 proposal (PLAN.md open
question 7).

**D12. No 2600 ARM mappers (DPC+, CDF) from SD.** With the ARM7TDMI the
design does not fit the C5 (PLAN.md section 5). Real ARM cartridges are
unaffected (cartridge mode).

**D13. Milestone 1 details.** Video PLL from CLOCK_50_B5B and audio PLL from
CLOCK_50_B6A (Quartus cannot reach both PLLs from one clock pin). The pixel
clock goes to the ADV7513 inverted through a DDR output, so data changes
half a pixel before the sampling edge; the timing constraints model it
(generated clock on HDMI_TX_CLK, ADV7513 setup 1.8 ns / hold 1.3 ns). One
I2S stream (MCLK 12.288 MHz, SCLK 64 fs, 16-bit words) feeds both the codec
(slave) and the ADV7513 (internal MCLK). The ADV7513's HPD is forced high
(0xD6 = 0xC0) and its power state is checked every 100 ms; the register
list is in `rtl/i2c/av_init.v` with the programming-guide reference for
each value.

## 2026-12-11 (milestone 2)

**D14. The core as a submodule, with one change.** `rtl/core` is our fork
(github.com/jasonfrowe/Atari7800_MiSTer_AstroCart) at branch `c5g`:
`astromath` plus a palette-index output (`pix_index`, beside RED/GREEN/BLUE)
so the frame buffer can store 8 bits a pixel. Built with the core's own
switches `NO_ARM_MAPPER` (no ARM7TDMI; this also removes the BupChip, which
runs on it) and `EXTERNAL_CARTRAM` (cart RAM in the SRAM).

**D15. The virtual cartridge's memory.** One SRAM access per core clock
(70 ns), timed on clk_vid: address out, data sampled 35 ns later, so the core
sees block-RAM timing. Cart RAM accesses take the slot; otherwise the ROM is
read. Layout: ROM up to 384 KB at 0, the core's 128 KB of cart RAM at
0x60000. Shown equal to ideal memory frame for frame in `sim/core`
(`make compare`). ROMs over 384 KB do not fit this layout yet.

**D16. Video.** The core without its border (320-pixel lines) and without
overscan (224 lines), into a 320x240 buffer of palette indices (75 M10K),
read at 720p with each pixel 4x3 and the NWARM palette. No frame lock to
the core: a moving object may tear once in a while.

**D17. Audio.** The core's unsigned audio, low-passed at the core clock
(first order, about 18 kHz), handed to the 48 kHz side through a
request/acknowledge handshake, DC-blocked there.

## 2026-12-11 (milestone 3)

**D18. The menu cartridge.** The console boots into the AstroCart menu
(`menu/`, copied from AstroCart V4 with a `C5G` switch) as a 32K cartridge
with 16K of RAM at $4000, both in block RAM, so the SRAM is free for the
loader while the menu runs. Its registers at $0460-$046F are AstroCart's
(the part its menu uses), answered through a register window added to the
core (fork branch `c5g`, `ext_*`). The FPGA keeps the .a78 header from the
first block (command 4); launch (5) clears the cart RAM area, sets the
core's cart inputs from the header as the MiSTer wrapper would, clears the
console's RAM (the core's `loading`) and resets the core into the game.
The C5G menu loads every image at SRAM 0, skips AstroCart's mapper
settings and mirroring, refuses only ROMs over 384K, and loads no High
Score Cart yet. Back to the menu: KEY4 (CPU_RESET_n).

## 2026-12-11 (milestone 4 planning)

**D19. The 2x20 header (JP9) for both external boards.** One 40-wire
ribbon with three IDC sockets (C5G, controls board, cartridge board). S1
and S2 on the back of the C5G must be OFF.

| JP9 pin | GPIO | FPGA pin | Signal | Board | Dir |
|---|---|---|---|---|---|
| 1 | 0 | T21 | IRQ | cart | in (clock-input pin; via the 74LV125A) |
| 2 | 1 | D26 | SR_CLK | controls | out |
| 3 | 2 | K25 | SR_DATA | controls | in (clock-input pin) |
| 4 | 3 | E26 | SR_LOAD_n | controls | out |
| 5 | 4 | K26 | TWOBTN_A_n | controls | out |
| 6 | 5 | M26 | TWOBTN_B_n | controls | out |
| 7 | 6 | M21 | A15 | cart | out |
| 8 | 7 | P20 | A7 | cart | out |
| 9 | 8 | T22 | A6 | cart | out |
| 10 | 9 | T19 | A5 | cart | out |
| 11 |  |  | +5 V | cart |  |
| 12 |  |  | GND | both |  |
| 13 | 10 | U19 | A14 | cart | out |
| 14 | 11 | U22 | A13 | cart | out |
| 15 | 12 | P8 | A4 | cart | out |
| 16 | 13 | R8 | A8 | cart | out |
| 17 | 14 | R9 | R/W | cart | out (also the transceiver's DIR, at 5 V) |
| 18 | 15 | R10 | HALT | cart | out |
| 19 | 16 | F26 | PHI2 (CLK2) | cart | out (PLL clock-output pin) |
| 20 | 17 | Y9 | DATA_OE_n | cart | out (through an AHCT541 channel) |
| 21 | 18 | G26 | SLOT_OE_n | cart | out (the AHCT541s' /OE; 10k pull-up: off while the FPGA configures) |
| 22 | 19 | Y8 | A9 | cart | out |
| 23 | 20 | AA7 | A11 | cart | out |
| 24 | 21 | AA6 | A3 | cart | out |
| 25 | 22 | AD7 | A10 | cart | out |
| 26 | 23 | AD6 | A2 | cart | out |
| 27 | 24 | U20 | A12 | cart | out |
| 28 | 25 | V22 | A1 | cart | out |
| 29 |  |  | +3.3 V | controls |  |
| 30 |  |  | GND | both |  |
| 31 | 26 | V20 | D5 | cart | both |
| 32 | 27 | W21 | A0 | cart | out |
| 33 | 28 | W20 | D7 | cart | both |
| 34 | 29 | Y24 | D6 | cart | both |
| 35 | 30 | Y23 | D0 | cart | both |
| 36 | 31 | AA23 | D4 | cart | both |
| 37 | 32 | AA22 | D1 | cart | both |
| 38 | 33 | AC24 | D3 | cart | both |
| 39 | 34 | AC23 | D2 | cart | both |
| 40 | 35 | AC22 | spare |  |  |

The controls use 5 pins, the cartridge 30; 1 spare.
The address and data order is the hand-routed console board's (D28); the
through-hole cartridge board's generator uses the same map
(pcb/gen/circuits.py JP9_CART), so one ribbon and one FPGA build serve every
board. FPGA pins from docs/C5G_BOARD.md (Terasic's C5G_Default.qsf). The cartridge
transceiver's DIR is the buffered 5 V R/W, so it costs no pin.
Through-hole parts (2026-12-11): the data transceiver is a 74LVC245A at
3.3 V (5 V-tolerant inputs) instead of the 74LVC8T245, which has no DIP;
IRQ comes in through a 74LV125A; the slot is always powered (change carts
with the console off), so there is no load switch. Controls board: docs/HW_CONTROLS.md; parts for both: docs/BOM.md.

**D20. 2600 games, display.** 2600 images load whole (menu kind 3, flag
register $8 = $26) and the core starts in 2600 mode with detect2600's
result; the frame buffer doubles the TIA's 160-pixel lines. No frame lock
or triple buffering (a capture card struggled with flicker; an HDMI monitor
shows it as a TV would). SW6 chooses 4:3 (3x3 with bars) or 16:9 (4x3).
Launch holds the core in reset until the fire buttons are up.

## 2026-12-12 (boards)

**D21. Paddles, and one SMD board for the 2600+ case.** The pin 5/9
pull-downs are 470k, not 47k, so the same parts serve two-button joysticks
and paddles; each node also feeds the C5G's LTC2308 (Analog_In0-3) through
10k and 100 nF (docs/HW_CONTROLS.md "Paddles"). The finished console goes in
the user's Atari 2600+ case (its slot guide, door openers and ports), on a
custom PCB: controls and cartridge slot on one board (pcb/console), SMD at the
AstroCart's hand-soldering scale (SOIC 1.27 mm, 0805, SOT-23), the same
circuits as the through-hole boards (pcb/gen/circuits.py). One ribbon to JP9
(all of D19), a 5-wire lead to the analog header, and the case's console
switches on their own flat cables (D27). The connector positions and the board outline come
from measuring the 2600+. The through-hole boards stay for perfboard bench
work. In the 2600+ the console switches
come in on two ribbon cables, one for power + colour and one for game select + reset. The
difficulty switches sit on the 2600+'s own PCB, so the console board has to
carry its own difficulty switches in the same places (user measuring them). Slot: TE/AMP 2-5530843-7 (36 positions; 5/6 and 31/32 are the gaps).


## 2026-12-12 (saves, large ROMs, title)

**D22. High Score Cart and SaveKey saves on the SD card.** The core's own
HSC (its ROM is built into the core, mem4.mif) and SaveKey
(EEPROM_24LC0X) are switched on from the game's header: byte 58 bit 0 or an
XM (byte 63 bit 0) gives the HSC; bit 1 alone gives a SaveKey in the right
port (it replaces that joystick's down). Both keep their RAM in one 32K
block-RAM "save RAM" in menu_cart (the HSC's 2K at $1000 of it). The files
are global, as the real devices are: /ASTROCART/HSC.SAV (2048 bytes, the
same file the AstroCart uses) and /ASTROCART/SAVEKEY.SAV (32768 bytes). The
menu reads the file into the save RAM before the launch (register $9 bit 0
sends command 3 there) and arms the write-back (command 7). The cart notes
the LBA of each block as it is read, so the file may be in pieces, and
writes back the blocks the game changed 0.5 s after its last write. The
reset button no longer resets the core PLL, the SD interface or the
write-back; after a reset the menu's core is held until the changed blocks
are on the card. No file: the game still has its HSC/SaveKey, nothing is
kept. The files have to exist (the menu does not create files). LEDR3 armed,
LEDR4 a save waiting/being written, LEDR5 a write failed.

**D23. ROMs up to 512 KB.** The cart RAM moves to the top of the SRAM:
128K at $60000 for ROMs up to 384K (as before), else the largest power of
two from 64K down to 16K that fits above the ROM. With less than 16K left (a
512K ROM; some of them want 16K of RAM at $4000) the cart RAM is the menu's
16K of block RAM, which nothing uses while a game runs. ROMs over 512K (528K
"extra bank" images, the 1M Covox/Bad Apple demos) do not fit the SRAM;
they would need the LPDDR2 (not planned yet).

**D24. Menu title "ATARI 7800 C5G".**

**D25. Dual-POKEY stereo blended 75/25.** The core pans two-POKEY carts
hard (POKEY 1 right, POKEY 2 left). core_wrap blends its outputs:
L = 3/4 L + 1/4 R and the other way round (parameter STEREO_MIX, eighths:
0 = the core's hard panning, 4 = mono). Sound the same on both sides is
unchanged. Cosmic Arc II in simulation: L/R correlation 0.12 -> 0.69, mean
|L-R| halved (sim/core `make blend`). The user prefers some separation, not
mono; 2 was heard on the board (Cosmic Arc II, HDMI) and kept. LEDG4 needs nothing: with RN33 gone its pin drives no load.

## 2026-12-12 (2600+ measurements)

**D26. The console board reuses the 2600+'s own cartridge slot.** The
2600+ slot connector has 1/2" (~13 mm) tails and stands on a separate
~10 mm spacer; its top is ~23 mm above the board, which is what the case's
slot door and guide expect. It already has the full 7800 contact set. Our
TE 2-5530843-7 has 5 mm tails and would sit far too low, so on the console
board (pcb/console) the slot is the connector taken from the 2600+ with its
spacer (or a printed copy of the spacer); the footprint follows that
connector once measured (pitch, row spacing, pin size, pegs, position on the
2600+ board). The TE part stays on the through-hole bench boards.

**D27. The case's own switches, its power switch, and the way back to the menu.**
The console board takes the 2600+ case's top-panel switches on the case's
own 1.0 mm flat cables (two FFC connectors, pinouts in
docs/CASE_2600PLUS.md), and carries the two difficulty switches and the
aspect switch at the back edge (the 2600+'s own slide switches, moved over).
* COLOUR/B&W is PAUSE, as on the 2600+: it is a toggle, so the RTL turns
  every flip into one pause press.
* ASPECT goes to the controls chain (U3 D6, the old SPARE3) and does what
  SW6 does on the C5G today.
* The case's POWER switch switches the 12 V: case barrel jack -> 2-pin JST
  XH -> P-MOSFET (DMP3099L, gate at -6 V through a 100k/100k divider when
  the switch closes to GND) -> 2-pin JST XH -> the C5G's power jack. The
  switch and the flat cable carry only the 60 uA of the divider.
* No menu button on the case: holding RESET for about 2 s returns to the
  menu; a short press is the game's RESET. The MENU input of the chain stays
  pulled up on this board (the through-hole controls board keeps its button).

## 2026-12-13 (console board layout)

**D28. The JP9 address/data order follows the routed console board.** The
user swapped address and data lines between JP9 pins and buffer channels to
route the console board (U4, U5, U7 and J1). D19's table is now that order;
the through-hole cartridge generator takes the same map, so the ribbon and
the FPGA build are the same for every board. Checked against the console
schematic's netlist: each JP9 pin reaches the slot pin of its signal
through the matching buffer channel (74AHCT541 A(n) to Y(n), 74LVC245A A(n)
to B(n)); pins 1 and 3 (input only) still carry IRQ and SR_DATA; PHI2 is
still on the PLL clock output (pin 19); power and ground unchanged. The
FPGA's pin assignments for the cartridge bus (M5) and the controls (M4) are
taken from D19's FPGA pin column.
