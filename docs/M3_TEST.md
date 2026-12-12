# Milestone 3: the SD card menu

## The card

* FAT32 (with or without a partition table; GPT works too). On a Mac,
  Disk Utility's "MS-DOS (FAT)" is FAT32 for cards up to 32 GB.
* `.a78` files anywhere, in any folders. Names are shown as titles (up to
  32 characters); up to 255 entries per folder.
* ROMs up to 384 KB (512 KB from D23).

## Use

* Power up / KEY4: the menu ("ASTROCART V4", "SD CARD", the file list).
* Joystick up/down (SW3/SW2 on the board) moves, left/right pages, fire
  (KEY3) opens a folder or starts a game. The two lines at the bottom show
  the title from the file's header, its size and TV system.
* KEY4 returns to the menu (restarts everything).
* LEDR0 lit: a game is running.

## Done when

1. The menu lists the card's files and folders.
2. Games of several kinds start and play: mathtest (green), Cosmic Arc II
   (v4 header, mapper 1, math unit, POKEY), Bomberman (POKEY).
3. KEY4 gets back to the menu and another game can be started.

## Checked before the hardware test

`sim/core`, `make flow ROM=...`: the console boots the menu, which reads a
FAT32 image (tools/mkfat32.py) through an SD card model; the bench presses
fire; the menu loads the game into a pin-level SRAM model and launches it.
Checked: the SRAM holds the file's ROM byte for byte, and the cart settings
match the header as the MiSTer wrapper reads it. mathtest (reaches green),
Cosmic Arc II (147,456 bytes) and Bomberman (131,072 bytes) pass; their
title screens appear. (The game starts with the RIOT/TIA state the menu
left, as after a console Reset, so its frames are not compared with a
power-on run one for one.)

Quartus: 7,107 ALMs (24%), 243 M10K (54%), 8 DSP, timing clean.

## Results

**2026-12-11, build of commit after 224fbe3 (two-button fix)**, loaded over
JTAG from peel; the user's own FAT32 card (12 folders: commercial, homebrew,
demos, prototypes...).

* The menu lists the card; games load and run ("all the games appear to
  work well").
* Two-button games (7800basic's default, e.g. Cosmic Arc II): button 1 and
  button 2 separate once the fire latch follows two-button mode (first
  build: button 2 also acted as fire; fixed in core_wrap.sv, shown in
  simulation with Cosmic Arc II's Hardware Check, then on the board).
* **No music slowdowns.** On MiSTer the same core (with its ROM in SDRAM)
  slowed down during screen changes in Cosmic Arc II; here, with the ROM in
  SRAM behind the virtual cartridge, none were heard.
* CPU RESET (the board's fifth button) returns to the menu.

Not yet: High Score Cart, SaveKey, 2600 images (.a26), ROMs over 384 KB (all since added: D20, D22, D23).

## 2600 games, launch and aspect (2026-12-11, build ccbb871, written to flash)

* 2600 images (.a26, .bin) are listed and run in 2600 mode; the core's
  bank-switch detection sees the bytes as they load. Flickering games (Juno
  First's title, Gorf's invaders drawn every other frame) look right on an
  HDMI monitor; the USB capture card mangles them (it is the capture, not
  the console: the 720p output alternates frames correctly in simulation,
  sim/core tb_hdmi).
* Starting a game waits for the fire button to be released (it used to
  start with the button still down).
* SW6: 4:3 picture (960x720, 3x3) with side bars, or 16:9 full width.
* Flash checksum 0xC44D0BEC.

## Saves, 512 KB ROMs, title: milestone 3 complete (2026-12-12, build c07acf3, tag saves-1, written to flash)

On a new card made for the console (ATARI7800: the AstroCart card's library
without macOS's ._ files, /ASTROCART/HSC.SAV and a blank SAVEKEY.SAV):

* The menu title reads ATARI 7800 C5G (a final name may follow).
* High Score Cart (Food Fight): the score is kept across CPU RESET.
* SaveKey (Dungeon Stalker / Star Raiders): saves kept.
* 512 KB ROMs (Captain Comic, E.X.O., Bernie and the Tower of Doom) play
  well; E.X.O. and Bernie have their 16K of cart RAM in the menu's block RAM.
* LEDR5 (a save write failed) stayed off.
* Written to flash for the power-cycle test.

Still out of reach: ROMs over 512 KB (528K images, the 1M demos such as Bad
Apple) -- they need the LPDDR2 (roadmap).

## Dual-POKEY stereo blend (2026-12-12, build 96b5559, tag stereo-1, written to flash)

Cosmic Arc II (two POKEYs) over HDMI with STEREO_MIX = 2 (75/25): "perfect"
-- the setting stays. Before, the core panned the POKEYs hard left and right.
