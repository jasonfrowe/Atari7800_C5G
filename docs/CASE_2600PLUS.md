# The Atari 2600+ case: measurements for the console board

The console board (pcb/console, D21) replaces the 2600+'s own board in its
case. These are the 2600+ board's features, from the user's caliper
measurements and two photos of the board (front and back, with the features
marked; the photos are not in the repository). The photos were straightened
to the board's outline (202 x 57 mm) and every mark converted to
millimetres; the two photos agree to about 1 mm (both re-straightened 2026-12-12 from
straight-line fits to the board edges). Positions from a photo are
good to about +-0.5-1 mm. The positions below are now the console board's
layout as checked on a 1:1 paper print laid on the 2600+ board
(2026-12-13): the slot, one slide switch and the notches were moved to fit
the print; the photo estimates they replaced are noted where they differ.
The second revision (2026-12-27, after more measuring) turned the two FFC
connectors round, enlarged the holes and added the logo LED's connector.

## Coordinates

Top view (the component side, the cartridge slot's side), origin at the
board's top-left corner, x along the 202 mm length, y down from the edge
the DE-9s and switches stick out of (the back of the console). Positions are
part centres (the centre of the pin field).

## Board

* 201-202 mm x 57 mm (calipers). The cartridge pins (exactly 2.54 mm, checked
  against the TE connector) put it at 202.6 mm; 202 is used.
* Notches (from the paper fit; the two ends are not mirror images):
  * left edge: y 19.3-29.0, 7.0 deep;
  * right edge: y 20.2-29.4, 7.0 deep;
  * front edge: x 43.25-56.3 and 146.2-159.5, 6.4 deep (y 50.6-57.0).

  pcb/console/import/console_outline_first_cut.dxf has the first, photo-only
  outline (side notches y 20.2-29.0, front notches x 44.0-56.3 and
  146.8-159.3); the board file has the fitted one.

## Parts that meet the case

Footprint origins on the console board (x, y in mm):

| Part | Ref | x | y | |
|---|---|---|---|---|
| Cartridge connector (2 x 18, 2.54 mm pitch, rows 5.08 mm: the same as the TE 2-5530843-7) | J9 | 100.91 | 46.36 | centre of the pin field; 36 pins |
| DE-9, left (player 1) | J2 | 40.34 | 19.08 | centre of the pin field |
| DE-9, right (player 2) | J3 | 161.84 | 18.92 | centre of the pin field |
| Difficulty switch, player 1 | SW1 | 74.0 | 2.5 | centre pin of the row nearest the edge |
| Difficulty switch, player 2 | SW2 | 128.8 | 2.4 | as SW1 |
| Aspect switch | SW3 | 195.0 | 2.5 | as SW1 |
| FPC connector, 8 contacts: power + colour (from the case's top switches) | J4 | 19.0 | 27.59 | Molex 200528 footprint origin, rotated 180 |
| FPC connector, 6 contacts: select + reset | J5 | 182.5 | 28.39 | as J4 |
| Logo LED connector (JST PH, side entry) | J11 | 192.1 | 50.1 | pin 1; the opening faces the front edge |

The switches are not symmetric about the board's centre (SW1 is 27.0 mm
left of x = 101, SW2 27.8 mm right of it); the paper fit confirmed SW2's
photo position (128.9).

* Cartridge pin order, seen from the top of the board with the back edge
  up: pin 1 at the top right; the back row runs 1-16 right to left, the
  front row 32-17 (pin n faces 33-n). Footprint C5G:Atari_Cart_Slot_7800,
  placed at rotation 0.
* Cartridge: the connector stands on a separate ~10 mm spacer with 1/2"
  (~13 mm) tails; the top of the slot is ~23 mm above the board (D26).
* DE-9s: right-angle, the shell ~2.85 mm past the board edge. The footprint
  comes from the datasheet; only the position from here.
* Slide switches (silkscreen 1PA/1PB, 2PA/2PB, 4:3/16:9): DPDT, right
  angle, no markings. Body 10.88 x 5.7 mm, travel 2.8 mm, knob 4.5-5 mm out
  from the board. From the photo: 2 rows of 3 pins, 2.0 mm pitch, rows
  2.0 mm apart, the near row ~2 mm from the edge, a mounting tab at each end
  11.0 mm apart. Footprint pcb/lib/C5G.pretty/SW_Slide_DPDT_2600plus (1.0 mm
  holes, 0.9 x 1.9 mm tab slots, so +-0.2 mm of photo error still fits);
  checked on the 1:1 paper print. All six pins are on the board's nets,
  the two poles in parallel: 2 and 5 (the commons) carry the signal (LDIFF,
  RDIFF, ASPECT), 3 and 6 are GND, 1 and 4 are unused. The first board had
  GND on 1 instead of 3, so the two revisions read the switch the opposite
  way round: which slide position is A (and 16:9) on the board gets settled
  on the hardware and set in the RTL (M4). The aspect switch is the
  2600+'s own 4:3/16:9 switch; on our console it can drive the same thing
  (SW6 on the C5G today) -- one more input for the controls chain (M4).
* FPC connectors: 1.0 mm pitch flat flex cables with a locking lever, to
  two small switch boards under the case's top panel (2600+ PCB03 and
  PCB04). Contacts counted left to right as the switch boards lie with their
  cable going up (user's photo):

  **8-way, PCB03 (power + colour):**

  | Contacts | |
  |---|---|
  | 1, 2 | power, common |
  | 3, 4 | joined to 1, 2 while the power switch is on (up) |
  | 5 | not connected |
  | 6 | joined to 7, 8 in "colour" (up), open in "B/W" |
  | 7, 8 | colour switch, common |

  **6-way, PCB04 (select + reset):**

  | Contacts | |
  |---|---|
  | 1, 2 | select, common |
  | 3 | joined to 1, 2 while select is pressed |
  | 4 | joined to 5, 6 while reset is pressed |
  | 5, 6 | reset, common |

  Our use: the colour switch is PAUSE, as the 2600+ does it (the 7800 has a
  pause button, not a B/W switch); select and reset as they are. Commons to
  GND, the other contact to a pulled-up input of the controls chain.

  The connectors on our board, as routed in the second revision (turned
  180 from the first, so the cables come in from the back; checked on the
  cables 2026-12-27):

  | Pin | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
  |---|---|---|---|---|---|---|---|---|
  | J4 (8-way) | GND | GND | PAUSE | GND | PWR_SW | PWR_SW | GND | GND |
  | J5 (6-way) | RESET | RESET | SELECT | SELECT | GND | GND | | |

  J4 is the first board's order end for end. J5 was checked on the cable and
  does not follow the PCB04 table above, which came from a photo: trust J5's
  row over it.

## Holes

Non-plated, footprints from the stock MountingHole library with "Not in
schematic" set. The second revision enlarged the large holes after
measuring the case's posts: 5.55 mm, except 4.75 mm at (67.1, 27.7) and
(135.2, 27.7); the footprints keep their MountingHole_4mm names, so the DRC
warns that they differ from the library. The 2.5 mm holes are unchanged.

| x (mm) | y (mm) | Footprint | |
|---|---|---|---|
| 35.5 | 25.0 | MountingHole_4mm | large (8 in all, around the DE-9s) |
| 46.4 | 35.0 | MountingHole_4mm | |
| 53.4 | 27.8 | MountingHole_4mm | |
| 67.1 | 27.7 | MountingHole_4mm | |
| 135.2 | 27.7 | MountingHole_4mm | |
| 148.8 | 27.8 | MountingHole_4mm | |
| 155.9 | 34.9 | MountingHole_4mm | |
| 167.0 | 24.9 | MountingHole_4mm | |
| 24.7 | 39.2 | MountingHole_2.5mm | inside a silkscreen ring on the 2600+ board |
| 188.1 | 39.2 | MountingHole_2.5mm | inside a silkscreen ring on the 2600+ board |
| 52.9 | 44.3 | MountingHole_2.5mm | screw, ~2 mm thread (M2) |
| 149.6 | 44.4 | MountingHole_2.5mm | screw, ~2 mm thread (M2) |

The 4 mm holes at (35.5, 25.0) and (167.0, 24.9) overlap the DE-9
footprints' courtyards, as they do on the 2600+ board; the DRC reports are
excluded with a comment. Two small holes the 2600+ board has at (24.7, 43.0)
and (188.3, 43.0) are not needed and are left out.

## Still to measure

* The DE-9 locating pegs (if any) and row spacing, for the final DE-9
  footprint.
* FFC connectors: bottom contact, as on the 2600+ board (the blue stiffener
  faces away from the PCB), so the Molex 200528 matches. The first board had
  them opening toward the front; the second revision turns them 180 and
  re-maps the pins (table above).

Logo LED: the case's LED comes on its own lead with a 2-pin JST PH
(2.0 mm) plug; the 2600+ board feeds LED+ through 330 ohm ("331"). Ours is
the same: J11 pin 1 = LED+ through R67 (330, from +5 V), pin 2 = GND, so it
is on whenever the console is. On the first board (no J11) a pigtail does
it: a B2B-PH-K-S header on two wires, 330 ohm in the LED+ wire, to +5 V and
GND.

Power: 12 V from a barrel jack on the case (the 2600+'s USB-C is not used),
switched on the console board by the case's power switch (D27).
