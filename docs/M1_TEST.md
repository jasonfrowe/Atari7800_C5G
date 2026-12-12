# Milestone 1: video and sound bring-up

## What the bitstream does

* **HDMI:** 1280x720p60 test pattern: eight colour bars (white, yellow,
  cyan, green, magenta, red, blue, black), a grey ramp, a 4x3
  checkerboard (one square per 7800 pixel at the planned scale), a
  one-pixel white border, and an orange square that moves one pixel a frame.
* **Sound:** a 1 kHz tone at -6 dBFS, 48 kHz I2S, on both channels. **SW0
  up mutes the right channel** (a left/right check).
  * Line out (the codec, SSM2603): works as the board is.
  * HDMI: needs the three wires of DECISIONS.md D7 (LEDG5-7 to TP10, TP11,
    TP6, ground to TP3). Without them, HDMI sound is expected to be silent.

## LEDs

| LED | Lit means |
|---|---|
| LEDG0 | heartbeat (blinks about every 0.7 s) |
| LEDG1 / LEDG2 | video PLL / audio PLL locked |
| LEDG3 | ADV7513 set up (every I2C byte acknowledged) |
| LEDG4 | codec set up |
| LEDG5-7 | the I2S lines (dim glow) |
| LEDR7-0 | ADV7513 chip revision, register 0x00 (binary) |
| LEDR8 | the ADV7513 sees HPD (a TV is connected) |
| LEDR9 | an I2C byte was not acknowledged at some point |

Reset: KEY0 or KEY4 (CPU_RESET_n). Keep S1 and S2 (back of the board) OFF.

## Load

On peel, the board on its USB-Blaster:

```bash
cd ~/Software/FPGA/Atari7800_C5G/quartus
~/intelFPGA_lite/17.0/quartus/bin/quartus_pgm -m jtag -o "p;output_files/c5g.sof"
```

This loads the FPGA only (lost at power-off); the board's own flash is not
touched.

## Done when

1. The pattern is on the TV: all four edges of the white border visible,
   bars in the right order, the square moving smoothly.
2. The tone comes out of the line out; SW0 silences the right side only.
3. After the wires: the tone through the TV, with SW0 doing the same.
4. LEDG0-4 lit, LEDR9 off, LEDR8 on with the TV connected; LEDR7-0 show the
   chip revision (report the value).

## Checked before the hardware test

`sim/m1` (`make`): video timing counted over two frames; every pixel of
five frames of the pattern against a model; the I2C set-up against models
of both chips (expected writes taken from the datasheets, clock stretching,
an absent ADV7513, the ADV7513 losing its set-up); the I2S stream decoded
as a receiver does. Each bench was shown to fail when the RTL is broken on
purpose. Quartus: all paths constrained, no negative slack.

## Results

**2026-12-11, build d349645**, loaded over JTAG from peel. HDMI into a USB
capture device on the Mac (it scales to 1920x1080 at 30 fps, so it shows
the picture but cannot confirm 720p60); line out into a Sound Blaster GC7
line in.

| Check | Result |
|---|---|
| Picture | correct: bars in order, ramp, checkerboard, white border on all four edges, square moving |
| LEDs | LEDG0 blinking, LEDG1-7 lit, LEDR8 on (HPD), LEDR9 off (no I2C error) |
| ADV7513 revision (LEDR7-0) | 0x13 |
| Line out | 1000.00 Hz (at the GC7's clock), period jitter 0.01 sample, peak -8.7 dBFS, both channels equal; 2nd harmonic -57 dB, 3rd -67 dB |
| SW0 up | left unchanged (-11.8 dB RMS), right -63 dB RMS |
| HDMI audio | silent, as expected before the I2S wires |

The GC7 recording jumps by whole multiples of 8 samples (8 to 32) about 13
times a second. The tone generator only ever steps one table entry per
sample, so these are most likely the recording path (two unrelated clocks,
USB buffering); not proven.

## HDMI audio (2026-12-12, build c07acf3 in flash)

The three wires are on ([HDMI_AUDIO_MOD.md](HDMI_AUDIO_MOD.md)); RN33 was
removed and the wires soldered to its bare FPGA-side pads (tacking wires to
the fitted array bridged every time). With the console running from flash,
game sound comes out of the HDMI jack. LEDG4-7 are dark now (no RN33).
Milestone 1 is complete.
