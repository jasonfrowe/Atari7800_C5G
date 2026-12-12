# Atari 7800 on the Terasic C5G

A standalone Atari 7800 console on the Terasic Cyclone V GX Starter Kit
(C5G, 5CGXFC5C6F27C7N): ROMs from the SD card through a virtual cartridge
slot, real DB9 joysticks and console switches, HDMI video and audio, and in
the end real 2600/7800 cartridges through a level-shifted slot.

Status: milestone 3 is complete on the board (2026-12-12, in flash): it
boots into a menu that browses the micro SD card (FAT32) and runs 7800
games up to 512 KB and 2600 images through the MiSTer 7800 core, with High
Score Cart and SaveKey saves kept on the card, HDMI 720p video and line-out
sound, and HDMI audio since a three-wire mod ([docs/M3_TEST.md](docs/M3_TEST.md),
[docs/HDMI_AUDIO_MOD.md](docs/HDMI_AUDIO_MOD.md)); real joysticks, console
switches and the cartridge slot (milestones 4 and 5) wait for the console
board. Roadmap: [docs/PLAN.md](docs/PLAN.md) section 7.

The SD card: .a78 games (ROMs up to 512 KB) and 2600 images (.a26/.bin)
anywhere on the card. For High Score Cart and SaveKey saves make a folder
`ASTROCART` in the root with two files the menu reads and the console writes
back (it does not create them; an AstroCart's card already has HSC.SAV):

```bash
mkdir -p /Volumes/CARD/ASTROCART
python3 -c "open('/Volumes/CARD/ASTROCART/HSC.SAV','wb').write(bytes(2048))"
python3 -c "open('/Volumes/CARD/ASTROCART/SAVEKEY.SAV','wb').write(b'\xff'*32768)"
```

Build options:

| Option | Where | Default | Values |
|---|---|---|---|
| `STEREO_MIX` | `rtl/console/core_wrap.sv` parameter | 2 (75/25) | eighths of each channel sent to the other side: 0 = the core's hard left/right for two-POKEY carts, 2 = 75/25, 3 = 62/38, 4 = mono (DECISIONS.md D25) |
| `SAVE_IDLE` | `rtl/console/console.sv` parameter | FREQ/2 (0.5 s) | quiet time after a game's last HSC/SaveKey write before it is written to the card (D22) |

```bash
(cd sim/m1 && make)        # benches (Verilator)
quartus/build.sh           # bitstream, on peel (Quartus Prime Lite 17.0)
menu/build.sh              # the menu ROM (7800basic), menu/menu.bin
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
