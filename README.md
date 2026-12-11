# Atari 7800 on the Terasic C5G

A standalone Atari 7800 console on the Terasic Cyclone V GX Starter Kit
(C5G, 5CGXFC5C6F27C7N): ROMs from the SD card through a virtual cartridge
slot, real DB9 joysticks and console switches, HDMI video and audio, and in
the end real 2600/7800 cartridges through a level-shifted slot.

Status: milestone 1 (video and sound bring-up) works on the board: 720p
picture and line-out sound ([docs/M1_TEST.md](docs/M1_TEST.md)). HDMI audio
waits for three wires to the ADV7513's test points.

```bash
(cd sim/m1 && make)        # benches (Verilator)
quartus/build.sh           # bitstream, on peel (Quartus Prime Lite 17.0)
```

* [docs/PLAN.md](docs/PLAN.md): conflicts found in the brief, pin budget,
  resource and timing estimates, test strategy, milestones 1-5, risks, open
  questions
* [docs/C5G_BOARD.md](docs/C5G_BOARD.md): board facts and pin tables, with
  manual pages and schematic sheets
* [docs/DECISIONS.md](docs/DECISIONS.md): decision log
* [docs/pins.csv](docs/pins.csv), [docs/boards.csv](docs/boards.csv): the
  working signal list and the board comparison

Build host: `peel`, Quartus Prime Lite 17.0.0.

## Licence

Free software under the GNU General Public License, version 3 or (at your
option) any later version; see [LICENSE](LICENSE). It comes with no
warranty. That covers what is written for this project. Pieces taken from
elsewhere keep their own terms and will be listed here as they arrive (the
MiSTer Atari 7800 core is MIT with GPL parts; AstroCart V4 is GPL-3.0).

The Terasic manual and schematic, chip datasheets, the 7800 BIOS and game
ROMs are not in this repository.
