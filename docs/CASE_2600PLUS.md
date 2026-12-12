# The Atari 2600+ case: measurements for the console board

The console board (pcb/console, D21) replaces the 2600+'s own board in its
case. These are the 2600+ board's features, from the user's caliper
measurements and two photos of the board (front and back, with the features
marked; the photos are not in the repository). The photos were straightened
to the board's outline (202 x 57 mm) and every mark converted to
millimetres; the two photos agree to about 1 mm. Positions from a photo are
good to about +-0.5-1 mm: caliper anything that must meet the case (slot,
DE-9 shells, switch knobs, holes) before the layout is final.

## Coordinates

Top view (the component side, the cartridge slot's side), origin at the
board's top-left corner, x along the 202 mm length, y down from the edge
the DE-9s and switches stick out of (the back of the console). Positions are
part centres (the centre of the pin field).

## Board

* 201-202 mm x 57 mm (calipers). The cartridge pins (exactly 2.54 mm, checked
  against the TE connector) put it at 202.6 mm; 202 is used.
* Notches in both short edges and in the front edge (see the photos); to be
  drawn from the straightened photo in KiCad.

## Parts that meet the case

| Part | x (mm) | y (mm) | |
|---|---|---|---|
| Cartridge connector (2 x 18, 2.54 mm pitch, rows 5.08 mm: the same as the TE 2-5530843-7) | 101.3 | 46.4 | 36 pins |
| DE-9, left (player 1) | 40.6 | 18.3 | 9 pins |
| DE-9, right (player 2) | 162.0 | 19.2 | 9 pins |
| Difficulty switch, player 1 | 74.0 | 2.7 | slide switch |
| Difficulty switch, player 2 | 129.2 | 3.1 | slide switch |
| Aspect switch | 195.2 | 3.8 | slide switch |
| FPC connector, 8 contacts: power + colour (from the case's top switches) | 19.7 | 25.3 | |
| FPC connector, 6 contacts: select + reset | 182.6 | 28.0 | |

* Cartridge: the connector stands on a separate ~10 mm spacer with 1/2"
  (~13 mm) tails; the top of the slot is ~23 mm above the board (D26).
* DE-9s: right-angle, the shell ~2.85 mm past the board edge. The footprint
  comes from the datasheet; only the position from here.
* Slide switches: body 10.75 x 6.1 mm, knob 4.5-5 mm out from the board;
  their two mounting tabs are 10.9 mm apart. The aspect switch is the
  2600+'s own 4:3/16:9 switch; on our console it can drive the same thing
  (SW6 on the C5G today) -- one more input for the controls chain (M4).
* FPC connectors: flat flex cables with a locking lever, to the case's top
  panel. Pitch and contact side still to measure.

## Holes

| x (mm) | y (mm) | Diameter | |
|---|---|---|---|
| 35.7 | 24.3 | ~4 mm | large (8 in all, around the DE-9s; ~4 mm from the front photo) |
| 46.6 | 34.5 | ~4 mm | |
| 53.6 | 27.2 | ~4 mm | |
| 67.3 | 27.3 | ~4 mm | |
| 135.5 | 27.8 | ~4 mm | |
| 149.1 | 27.9 | ~4 mm | |
| 156.3 | 35.1 | ~4 mm | |
| 167.2 | 25.2 | ~4 mm | |
| ~26.5 | 38.6 | ? | inside a silkscreen ring |
| 188.4 | 39.6 | ? | inside a silkscreen ring |
| 24.8 | 42.4 | ? | small |
| 53.1 | 44.0 | ? | small: screw |
| 150.0 | 44.6 | ? | small: screw |
| 188.6 | 43.5 | ? | small |

## Still to measure

* FPC connectors: pitch (0.5 or 1.0 mm), contact side, and which contact is
  which switch.
* The hole diameters marked "?".
* The power input: the 2600+ takes USB-C (top-left corner); the C5G takes
  12 V. How the console is powered inside the case is open.
