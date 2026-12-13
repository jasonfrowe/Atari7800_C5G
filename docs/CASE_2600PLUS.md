# The Atari 2600+ case: measurements for the console board

The console board (pcb/console, D21) replaces the 2600+'s own board in its
case. These are the 2600+ board's features, from the user's caliper
measurements and two photos of the board (front and back, with the features
marked; the photos are not in the repository). The photos were straightened
to the board's outline (202 x 57 mm) and every mark converted to
millimetres; the two photos agree to about 1 mm (both re-straightened 2026-12-12 from
straight-line fits to the board edges). Positions from a photo are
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
* Notches: one in each short edge, y 20.2-29.0, 7.0 deep (the same both
  sides); two in the front edge, x 44.0-56.3 and 146.8-159.3, ~6.4 deep.
  pcb/console/import/console_outline_first_cut.dxf has this outline.

## Parts that meet the case

| Part | x (mm) | y (mm) | |
|---|---|---|---|
| Cartridge connector (2 x 18, 2.54 mm pitch, rows 5.08 mm: the same as the TE 2-5530843-7) | 101.0 | 46.4 | 36 pins |
| DE-9, left (player 1) | 40.4 | 19.0 | 9 pins |
| DE-9, right (player 2) | 161.8 | 19.0 | 9 pins |
| Difficulty switch, player 1 | 73.7 | 3.2 | slide switch |
| Difficulty switch, player 2 | 128.9 | 3.2 | slide switch |
| Aspect switch | 195.2 | 3.4 | slide switch |
| FPC connector, 8 contacts: power + colour (from the case's top switches) | 19.3 | 26.5 | |
| FPC connector, 6 contacts: select + reset | 182.2 | 26.9 | |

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
  test-fit a 1:1 print of it before ordering boards. The aspect switch is the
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

## Holes

| x (mm) | y (mm) | Diameter | |
|---|---|---|---|
| 35.5 | 25.0 | ~4 mm | large (8 in all, around the DE-9s; ~4 mm from the front photo) |
| 46.4 | 35.0 | ~4 mm | |
| 53.4 | 27.8 | ~4 mm | |
| 67.1 | 27.7 | ~4 mm | |
| 135.2 | 27.7 | ~4 mm | |
| 148.8 | 27.8 | ~4 mm | |
| 155.9 | 34.9 | ~4 mm | |
| 167.0 | 24.9 | ~4 mm | |
| 24.7 | 39.2 | ? | inside a silkscreen ring |
| 188.1 | 39.2 | ? | inside a silkscreen ring |
| 24.7 | 43.0 | ? | small |
| 52.9 | 44.3 | 2.2-2.4 mm | screw, ~2 mm thread (M2 clearance) |
| 149.6 | 44.4 | 2.2-2.4 mm | screw, ~2 mm thread (M2 clearance) |
| 188.3 | 43.0 | ? | small |

## Still to measure

* FPC connectors: the contact side (top or bottom contacts) of the 2600+
  board's own connectors, so ours take the cables the same way up.
* The hole diameters still marked "?".
* Test-fit the slide switch on a 1:1 print of its footprint.
* FFC connectors: bottom contact, as on the 2600+ board (the blue stiffener
  faces away from the PCB), so the Molex 200528 matches. Orientation: the
  2600+ main board's silkscreen has SEL under the left end of the 6-way
  connector and RST under the right (top view, the cable entering from the
  front, slot side), as on the switch board. So contact 1 is the left end on
  both boards: place ours with pin 1 on the left, opening toward the front.

Power: 12 V from a barrel jack on the case (the 2600+'s USB-C is not used),
switched on the console board by the case's power switch (D27).
