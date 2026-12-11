# Atari 7800 on the Terasic C5G

A standalone Atari 7800 console on the Terasic Cyclone V GX Starter Kit
(C5G, 5CGXFC5C6F27C7N): ROMs from the SD card through a virtual cartridge
slot, real DB9 joysticks and console switches, HDMI video and audio, and in
the end real 2600/7800 cartridges through a level-shifted slot.

Status: planning. No HDL yet.

* [docs/PLAN.md](docs/PLAN.md): conflicts found in the brief, pin budget,
  resource and timing estimates, test strategy, milestones 1-5, risks, open
  questions
* [docs/C5G_BOARD.md](docs/C5G_BOARD.md): board facts and pin tables, with
  manual pages and schematic sheets
* [docs/DECISIONS.md](docs/DECISIONS.md): decision log
* [docs/pins.csv](docs/pins.csv), [docs/boards.csv](docs/boards.csv): the
  working signal list and the board comparison

Build host: `peel`, Quartus Prime Lite 17.0.0.
