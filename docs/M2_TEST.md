# Milestone 2: the core on the board

## What the bitstream does

At power-up the boot loader copies `roms/mathtest.a78` (built into the
bitstream) into the SRAM, then the core starts with the BIOS bypassed.
Another ROM: `ROM=path/to/game.a78 quartus/build.sh` (up to 384 KB).

* HDMI: the 7800 picture, 320x224 in a 320x240 frame, each pixel 4x3 at
  1280x720p60.
* Sound: the core's audio on the line out (and HDMI, after the wires).
* SW7 up: milestone 1's test pattern and tone instead.

## Controls

| Board | 7800 |
|---|---|
| KEY0 / KEY1 / KEY2 | Reset / Select / Pause |
| KEY3 | fire (button 1) |
| SW0 / SW1 / SW2 / SW3 | right / left / down / up (joystick 1) |
| SW4 | button 2 |
| SW8 / SW9 | right / left difficulty (up = A) |
| KEY4 (CPU_RESET_n) | restart everything, ROM copy included |

## LEDs

LEDR0 ROM loaded and core running, LEDR1 core PLL locked, LEDR2 2600 mode,
LEDR8 HPD, LEDR9 I2C error. LEDG as in milestone 1.

## Done when

1. mathtest's screen turns green within about a second (in simulation it
   is green from frame 40).
2. A game with motion and sound (for example galton, or a POKEY game built
   in with `ROM=`) runs with the right picture and sound.
3. The board controls move and fire.

## Checked before the hardware test

* `sim/core`: the core in Verilator runs mathtest to its green screen
  (`make test`); the console with the SRAM controller and a pin-level SRAM
  model matches ideal memory frame for frame, video and audio
  (`make compare`: mathtest, galton, Lunar Patrol 144K, Bomberman with
  POKEY, 40-300 frames each).
* `sim/m2`: the frame buffer, every pixel of two 720p frames; the audio
  bridge (DC, level, frequency, no torn samples across the clock crossing).
