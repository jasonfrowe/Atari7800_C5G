# Imports for the console board layout

From the 2600+ board measurements (docs/CASE_2600PLUS.md), top view, mm,
origin at the board's top-left corner. Import with File > Import > Graphics,
units mm, placed at the board origin.

* `console_outline_first_cut.dxf`: 202 x 57 mm with the two side notches and
  the two front notches, straight lines from the photo. Import to Edge.Cuts
  and correct against the photo overlay and calipers (the notches are what
  the case holds the board by).
* `console_holes_guide.dxf`: the 2600+ board's holes as circles (8 large
  ~4 mm, 2 ringed, 2 M2 screw holes, 2 small). Import to a user layer as a
  guide; place real mounting holes on top of the ones the case needs.
