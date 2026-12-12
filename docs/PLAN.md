# Plan: a standalone Atari 7800 on the Terasic C5G

Status: **approved 2026-12-11** with the choices in DECISIONS.md D6-D12. Board facts and pin
tables are in [C5G_BOARD.md](C5G_BOARD.md); decisions go in
[DECISIONS.md](DECISIONS.md). The working signal list is
[pins.csv](pins.csv); the board comparison is [boards.csv](boards.csv).

## 1. Goal

A 7800 console on the C5G (5CGXFC5C6F27C7N) that:

1. plays ROMs from the SD card (first milestone);
2. uses real DB9 joysticks (7800 Pro-Line two-button and 2600 sticks);
3. has real console switches: Reset, Select, Pause, Left and Right
   difficulty (difficulty read as levels);
4. plays real 2600/7800 cartridges and multicarts through a level-shifted
   slot (last milestone);
5. outputs HDMI video and audio, plus analog line-out from the board codec.

Rules from the brief: the SD path is a virtual cartridge behind the real
slot signals at real bus timing; cartridge mode turns off the core's
bankswitching, its emulated POKEY/add-ons and any use of the `.a78` header,
and runs the real BIOS; no ARM/HPS; the 7-segment displays stay off.

## 2. Conflicts between the brief/CSVs and the board documents

| # | Brief / CSV says | Board documents say | Source |
|---|---|---|---|
| 1 | 52 free pins = 36 on the 2x20 header + 16 on the Arduino header (boards.csv); joysticks on the Arduino header (brief) | **36 in total.** The Arduino header's 16 digital pins are the same FPGA pins as GPIO3-GPIO18. Required margin is -12 (48 needed), not +4 | Manual Table 3-19 (pp. 52-53), Table 3-21 (p. 56); schematic sheet 17 (RN11-RN14) |
| 2 | Split: cart bus (29) + switches (5) on the 2x20 header, joysticks (14) on the Arduino header | 34 fit on the header (2 spare); the 14 joystick signals have nowhere to go without the HSMC or fewer pins (section 4) | as 1 |
| 3 | HDMI I2S from freed 7-segment pins, "0 header pins" (pins.csv) | HEX2/HEX3 **are** GPIO22-GPIO35 (header pins; S1/S2 only connect the displays). HEX0/HEX1 are separate pins but on 1.2 V bank 4A; the ADV7513's audio inputs need VIH >= 1.35 V, so 1.2 V outputs cannot drive them | Manual Table 3-5 (p. 34), p. 32; schematic sheets 19, 9; ADV7513 datasheet Table 1 |
| 4 | I2S needs 4 wires incl. MCLK = 256 fs | MCLK is optional for I2S and for SPDIF: I2S needs 3 wires (SCLK, LRCLK, I2S0), SPDIF 1 wire, plus ground | ADV7513 Programming Guide Table 59 (section 4.4.1) |
| 5 | Audio test points "TP4-TP11 area near the Arduino power header" | TP4-TP11 exist and are the right nets (unfitted pads; TP3 is ground). Their position is not in the schematic or the manual | Schematic sheet 14 |
| 6 | HSMC is 1.5 V/2.5 V | Single-ended HSMC I/O is **2.5 V only** (banks 7A/8A on VCC2P5, no jumper). 1.5 V is the transceiver (PCML) pins | Schematic sheet 9; manual Table 3-17 (pp. 47-50), Table 3-6 |
| 7 | Joystick pot common (pin 7) at 3.3 V (pins.csv) | The brief says pin 7 is +5 V and the 7800 stick needs it. The two documents disagree; the controller schematic decides (open question 6) | pins.csv vs brief |
| 8 | Arduino header "about 16 more" pins incl. reset | Arduino reset is `CPU_RESET_n` (KEY4 button input, AB24), not a free pin | Schematic sheet 17 (R222) |
| 9 | Header pins as plain 3.3 V I/O | Each has a 47 ohm series resistor and BAT54S clamps to 3.3 V/GND. Fine for 3.3 V logic; 5 V on a pin pushes current into the 3.3 V rail | Schematic sheet 17; manual Figure 3-26 (p. 52) |
| 10 | (implicit) header powers the cart and sticks | Header supplies: 5 V at 1 A max, 3.3 V at 1.5 A max, shared by everything on it | Manual Table 3-18 (p. 51) |
| 11 | Cart audio via the "onboard ADC on Mega/Console docks" (pins.csv) | On the C5G: SSM2603 codec line-in (24 bit) or LTC2308 (12 bit, 500 ksps, Arduino analog header), 0 GPIO pins either way | Manual sections 3.9, 3.11 (pp. 44-58) |
| 12 | "512 KB SRAM" | Correct: IS61WV25616, 256K x 16 with byte enables, 8 or 10 ns grade (check the chip) | Manual Table 3-10 (pp. 37-38) |

Points in the CSVs that check out: 36 header pins at 3.3 V; 7-segment
sharing exists (but see 3); the ADV7513 audio pins are not wired to the
FPGA; codec line-in/out, 8-channel SPI ADC, 10 slide switches, 4 buttons;
"77K LE / 4.9 Mbit" (4,460 Kbit M10K plus MLAB); about 1.6x the Pocket's
49K LE.

## 3. Tools on peel

* **Quartus Prime Lite 17.0.0 Build 595** (04/25/2017),
  `~/intelFPGA_lite/17.0`. Lite needs no license; none is configured
  (`LM_LICENSE_FILE` empty). The part is in its device database
  (`get_part_info 5CGXFC5C6F27C7`: Cyclone V, speed grade 7_H6). The 17.0.2
  update is not installed (the MiSTer project files mention 17.0.2).
* **Soft CPU:** none needed (D11). For the record: the Nios II EDS 17.0 is
  installed (`nios2eds`, Nios II/e free in Lite); Nios V is not part of
  17.0.
* **JTAG:** the board's USB-Blaster is visible on peel (`jtagconfig`: device
  ID 02B020DD, Cyclone V GX C5 family).
* **Simulators:** Verilator 5.050 on the Mac; Icarus Verilog 13 on peel; no
  ModelSim/Questa installed (only needed for Intel IP models such as the
  LPDDR2 controller).
* **GitHub:** peel pushes over HTTPS with `gh` (logged in 2026-12-11).

## 4. Pin budget

Needed (pins.csv): cart bus 29, joysticks 14, console switches 5 = 48
required. Optional on this board: address-buffer /OE, cart/SD switch, menu
button, LED = 4 (the SPI ADC and line-out are on the board).

Available without soldering: **36** header pins (S1/S2 OFF), 2.5 V HSMC
pins through an adapter, and the LTC2308's analog inputs.

| Option | Header (36) | Elsewhere | Extra hardware |
|---|---|---|---|
| **A** (recommended) | Cart bus 29; two 74HC165 shift registers (3 pins) for 8 joystick directions, 5 console switches and the two pin-6 reads; 2 pins for the pin-6 drive; 2 spare (address /OE, mode) | Pot lines (pins 5, 9 of both sticks) into LTC2308 channels 0-3 | Two '165s on the joystick/switch board |
| B | Cart bus 29 + console 5 + 2 spare | Joysticks (14) on HSMC at 2.5 V | An HSMC-to-header adapter |
| C | Joysticks, switches, spare | Cart bus on HSMC at 2.5 V (74AHCT541 VIH is 2.0 V; 74LVC8T245 VCCA can be 2.5 V) | An HSMC adapter carrying the bus |

Within A, the pins with special functions go where they fit: CLK2 (PHI2) on
GPIO16 or GPIO18 (PLL clock outputs), IRQ and the '165 data on GPIO0/GPIO2
(clock inputs, used as inputs only).

**HDMI audio wires** (I2S, 3 wires + ground). Pins that are not on the
header and are at least 2.5 V: the green LEDs (bank 8A, 2.5 V). Proposal,
soldered on the FPGA side of resistor array RN33 (schematic sheet 19):

| From | FPGA pin | RN33 pad | To |
|---|---|---|---|
| LEDG5 | B6 | pin 2 | TP10 (HDMI_SCLK, ADV7513 pin 9) |
| LEDG6 | H8 | pin 3 | TP11 (HDMI_LRCLK, ADV7513 pin 10) |
| LEDG7 | H9 | pin 4 | TP6 (HDMI_I2S0, ADV7513 pin 5) |
| GND | | | TP3 |

LEDG5-7 then flicker with the audio (or remove RN33). The 1-wire SPDIF
alternative: LEDG7 to TP4 (HDMI_SPDIF). Using header pins instead costs 3
(or 1) of the 36.

## 5. Resource and timing estimates

Starting point: our own build of the MiSTer core (fork branch `astromath`,
seed 5 build, Quartus 17.0.0), per-entity numbers from its fitter report.
The C5 has 29,080 ALMs, 446 M10K, 150 DSP.

| Part of the MiSTer core | ALMs | M10K |
|---|---|---|
| Atari7800 core (`main`), total | 23,180 | 309 |
| of which ARM7TDMI (2600 ARM carts: DPC+, CDF) | 10,772 | 0 |
| of which ARM mapper subsystem, its audio and its tables | 2,930 | 24 |
| of which 128 KB cart RAM | (small) | 128 |
| of which BupChip | 496 | 51 |
| of which video_mux | 481 | 78 |
| detect2600, IIR filters | 1,035 | 0 |
| MiSTer-only parts (hps_io, pll_cfg, scandoubler, video_mixer, composite decoder, video_freak) | 4,135 | 31 |

**Estimate for this project:** the core without the ARM parts is about
9,500 ALMs, plus detect2600 and filters about 10,500. New parts: HDMI video
with a frame buffer 1,000-1,500; audio (two I2S senders, sample-rate
conversion) 300-600; I2C setup 300; SD card, menu registers and loader
(AstroCart style, D11) 600-1,000; SRAM/slot multiplexer and inputs 500.
**Total about 13,000-14,500 ALMs (45-50%).**
Keeping the ARM7TDMI adds 13,700: **about 28,000-31,000, which does not
fit.**

Memory: the 128 KB cart RAM moves to the SRAM, which frees 128 M10K. The core
then needs about 225 M10K. Adding a 320x240 frame buffer at 8 bits per
pixel (about 60) and the menu's 32K ROM and 16K RAM (about 40) gives
**about 325 of 446 (73%)**, less if our frame buffer replaces
`video_mux`'s 78. Block RAM is the tighter resource; the LPDDR2 is the
reserve. DSP: about 30 of 150.

Timing: fabric speed grade 7, the same as the DE10-Nano. In our MiSTer
builds the only failing clock was the ARM's (71.6 MHz, -2.6 ns), which goes
away; the system and video clocks had +1.2 ns and +5 to +7 ns of slack at
88% full. At 50-60% with no ARM, timing closure without a seed sweep is
likely but unproven. Compile time is likely 10-20 minutes on peel (the 88%
MiSTer build took 25-107).

## 6. Simulation and test strategy

* **Verilator (Mac) for everything synthesizable.** Same flow as the
  AstroCart V4 benches. Icarus on peel for small Verilog benches. Each bench
  has a pass/fail exit code and goes in a `make test` that runs before every
  hardware build.
* **Cart-slot bench** (`sim/slot`): a model of the slot timing (address,
  R/W and HALT relative to PHI2; data setup/hold), driven by the core's
  CPU/MARIA side. Checks: every read returns the image byte; writes reach
  bankswitch registers, POKEY and RAM; DMA reads under HALT; 2600-mode
  timing at 1.19 MHz. The AstroCart V4 bus models (NMOS address settling)
  can be reused for the real-slot side later.
* **SD/FAT bench** (`sim/sd`): an SD card model (SPI mode first) backed by a
  FAT32 image made with `mkfs.fat` and `mcopy`; the loader loads every
  ROM in the test set and the bench compares SRAM with the file
  byte-for-byte. Cases: SDHC and SDSC addressing, fragmented files,
  directories larger than one cluster, long file names, headerless and
  oversized files rejected.
* **Header parser:** the same parse in a Python reference run over all
  `.a78` files in the collection; the HDL/firmware parse must agree on
  every field.
* **Video/audio benches:** exact CEA-861 timing counts; I2C byte sequences
  against the ADV7513 and SSM2603 register lists (with a slave model that
  ACKs/NAKs); I2S bit order and LRCLK alignment.
* **Whole console:** the core in Verilator running mathtest and the demos
  from the SRAM model for N frames, frame hashes compared with the
  unmodified core in Verilator; audio sample dumps.
* **On hardware:** SignalTap (`quartus_stp` is installed with Lite 17.0); an SRAM CRC over the UART
  after loading; a controller test ROM; the AstroCart V4 as an instrumented
  cartridge for the slot (it can log bus cycles).

## 7. Milestones

Each milestone: small commits, benches pass, timing clean, then a hardware
test. Done-criteria are what the hardware test must show.

### Where things stand (2026-12-12)

| | State |
|---|---|
| M1 video and sound | done on the board (2026-12-11), except HDMI audio: waits for the user's three-wire mod ([HDMI_AUDIO_MOD.md](HDMI_AUDIO_MOD.md)); the I2S side is built and benched |
| M2 core port | done (2026-12-11) |
| M3 SD loader | done (2026-12-12, tag m3, in flash): 7800 games up to 512 KB, 2600 images, High Score Cart and SaveKey saves on the card, launch waits for fire release, 4:3/16:9 ([M3_TEST.md](M3_TEST.md)) |
| M4 real controls | designed (D19, D21); boards: through-hole controls/cart for perfboard, and the SMD console board for the 2600+ case, being laid out by the user from the case's measurements. RTL not started (joystick shift registers, LTC2308 paddles, the 2600+ switch ribbons and difficulty switches) |
| M5 cartridge slot | designed (D19, D21: on the same console board). RTL not started (slot multiplexer, BIOS from the card, real-cart mode) |

What is left, in order:

1. HDMI audio: the user's mod, then the hardware test (M1).
2. Console PCB (user): 2600+ measurements, layout, order, build.
3. M4 RTL once a board is built: joy_shift for the 74HC165 chain, the
   LTC2308 for paddles, the switch inputs; a controller test ROM.
4. M5: the BIOS file on the card (never in the repository), the slot
   multiplexer, real carts in order 48K, bankswitched, POKEY (pin 18 audio),
   AstroCart.
5. Later: ROMs over 512 KB through the LPDDR2 (528K images, the 1M Covox and
   Bad Apple demos); the menu's final title (the user is choosing a name).

### M1. Video and sound bring-up

* Files: `quartus/c5g.qpf/.qsf/.sdc` (pins from C5G_BOARD.md, unused pins
  as inputs, HEX pins driven high, GPIO tri-stated); `rtl/top/c5g_top.v`;
  `rtl/video/hdmi_timing.v`, `test_pattern.v`; `rtl/i2c/i2c_master.v`,
  `i2c_init.v` (ADV7513 and SSM2603 tables, the MiSTer DE10-Nano HDMI setup
  as reference for the ADV7513); `rtl/audio/i2s_tx.v`, `sine.v`; PLLs
  (`quartus/ip/`).
* Tests: timing counts, I2C sequence, I2S benches.
* Done: 1280x720p60 colour bars on a TV; a 1 kHz tone through HDMI (after
  the three wires) and through the line-out; ADV7513 chip ID read back and
  shown on the LEDs.

### M2. Core port

* Files: the MiSTer core's `rtl/` pinned at a commit (subtree or
  submodule); `rtl/top/console_top.sv`; `rtl/slot/slot_if.sv` (the cart
  boundary: A15-0, D7-0 in/out with output enables, R/W, HALT, PHI2, IRQ,
  external audio); `rtl/slot/vcart.sv` (the virtual cartridge: the core's
  `cart.sv`/`cart2600.sv` with ROM and cart RAM in the SRAM); `rtl/mem/sram.v`;
  `rtl/video/framebuffer.sv` (320x240, 4x3 integer scale to 720p);
  test ROM preloaded from a memory image (mathtest).
* The core already has this boundary: `cart.sv` sees the bus address,
  data, R/W, HALT and the PHI2 phases, and answers with data plus per-line
  enables (`dout_oe`); ROM comes in through `rom_address`/`rom_din`. The
  virtual cartridge keeps that shape, so cartridge mode only swaps what is
  behind the boundary.
* Controls for now: KEY0-3 and SW0-9 (stick directions, fire, console
  switches).
* Tests: whole-console bench (frame hashes), slot bench.
* Done: mathtest green, the demos run with sound, on HDMI.

### M3. SD loader (the AstroCart menu as the boot cartridge, D11) -- done

* The virtual cartridge powers up as an AstroCart: the menu ROM in block
  RAM, its 16K of RAM at `$4000`, the SD registers at `$0460-$046F`
  (`sd_spi.v` from AstroCart V4), and a loader that writes the chosen file
  into the SRAM. The 6502 runs the menu: FAT32, directories, the `.a78`
  header. On launch the menu hands over the header fields (cart type,
  mapper, size, POKEY, RAM, and so on) and the virtual cartridge switches to
  the MiSTer core's `cart.sv`/`cart2600.sv` with them, so every mapper the
  core supports works, not only AstroCart's.
* Changes to the menu: the header-to-configuration step must produce the
  MiSTer core's fields instead of AstroCart's slot configuration, and the
  "NOT SUPPORTED" list shrinks to what the core lacks (2600 ARM, D12). BIOS
  loading from the card is added (a file in a fixed place; never in the
  repository). (Moved to M5, where the real BIOS is needed.)
* Files: `rtl/sd/sd_spi.v` (from AstroCart), `rtl/slot/menu_cart.sv` (menu
  ROM/RAM, registers, loader to SRAM), `menu/` (from AstroCart, adapted),
  `tools/mkfat32.py`.
* Tests: AstroCart's `sim/multicart` approach (6502 model running the real
  menu ROM against the SD model and FAT32 images, every test cart loaded and
  compared), then the whole console.
* Done: pick a ROM from the menu, it loads and runs; every ROM in the test
  set loads byte-exact in simulation and on the board. Headerless files are
  refused with a message.

### M4. Real controls

* Designed: [HW_CONTROLS.md](HW_CONTROLS.md), parts in [BOM.md](BOM.md),
  header plan DECISIONS.md D19.

* A small board: two DB9s, the '165s (option A) or the HSMC wiring
  (option B), pull-ups, series resistors, pot lines into the ADC, the five
  console switches.
* Files: `rtl/input/joy_shift.v`, `rtl/input/ltc2308.v`, `debounce.v`;
  `hw/controls/` (schematic notes).
* Tests: debounce/shift benches; a controller test ROM on hardware with a
  Pro-Line, a 2600 stick and paddles.
* Done: every input state is shown correctly by the test ROM; games
  playable; difficulty switches correct after power-up.

### M5. Cartridge board

* Schematic and layout notes (`hw/cartslot/`): 74AHCT541 x3 (A0-A15, R/W,
  HALT, CLK2) at 5 V; 74LVC8T245 for D0-D7 (A side 3.3 V, B side 5 V;
  direction from R/W, enabled in the PHI2 window); IRQ through a 5 V
  tolerant buffer with a pull-up; cart audio (pin 18) AC-coupled and divided
  into the codec line-in; slot power switched, every buffer disabled while
  the slot is off; no TXS/TXB parts.
* RTL: a slot multiplexer (SD/virtual vs real); in cartridge mode the
  core's bankswitching, POKEY/add-ons and header use are off and the real
  BIOS runs (the core already has a real-BIOS path: INPTCTRL lock,
  BIOS-gated A12, "Bypass Bios" option).
* Bring-up in order: a 48K cart, a bankswitched cart, a POKEY cart (sound
  through pin 18), a multicart (AstroCart V4).
* Done: all four run, both NTSC 7800 and 2600 carts, with the real BIOS.

## 8. Risks

1. **Fit:** the 2600 ARM support (DPC+/CDF games from SD) cannot stay; real
   ARM cartridges still work in cartridge mode.
2. **Block RAM** at about 73%: the frame buffer or menu RAM may have to move
   to the SRAM/LPDDR2.
3. **Pin count:** needs option A's shift registers or an HSMC adapter.
4. **HDMI audio needs soldering** on unfitted pads beside the ADV7513 and on
   0402 resistor-array pads; their position on the board is unconfirmed.
5. **Schematic provenance:** the Rev B schematic is an archived forum
   attachment, not a Terasic download. Check the board's revision.
6. **5 V everywhere outside:** sticks, cart and paddles must not reach the
   header pins unbuffered (BAT54S clamps into the 3.3 V rail). Header 5 V is
   1 A total.
7. **Real slot timing:** the core runs on enables of a fast clock; driving a
   real slot needs PHI2 edges and data windows placed like a real console's,
   and real carts' late data (as seen in the AstroCart V4 work).
8. **2600 carts in cartridge mode** depend on the core switching to TIA
   mode the way the real BIOS does, not from `detect2600` or the header.
9. **Frame rate:** the 7800's frame rate is close to, but not exactly,
   720p's 60 or 59.94 Hz; with a frame buffer that means a repeated or
   dropped frame every few tens of seconds (or the HDMI clock pulled to
   match later).
10. **Copyright:** the BIOS and commercial ROMs are user-supplied on the SD
    card and never committed.

## 9. Open questions

1. ~~Pin plan~~: option A (D6), to revisit at M4/M5.
2. ~~HDMI audio~~: I2S on LEDG5-7 (D7).
3. ~~Video~~: 720p with a frame buffer (D8).
4. ~~Which core~~: our `astromath` fork (D9).
5. ~~2600 ARM mappers~~: dropped (D12). Still open: keep the BupChip,
   YM2151 and Minnie add-ons? (Default: keep while the block RAM allows.)
6. Joysticks: pin 7 at 5 V or 3.3 V? How does the 7800 enable the
   two-button mode on pin 6 (needs the 7800 and Pro-Line schematics)?
   ~~Paddles by ADC or RC timing~~: ADC (D21).
7. ~~Soft CPU for the loader~~: decided, the AstroCart menu (D11).
8. Cart audio: codec line-in (recommended) or the LTC2308?
9. NTSC only, or PAL too?
10. ~~Licence~~: GPL-3.0-or-later, public (D10).
11. The board revision printed on your C5G.
