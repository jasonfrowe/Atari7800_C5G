# Schematics: controls board and cartridge slot board

All three schematics are **generated** by the Python scripts in `gen/`. The circuits live in
`gen/circuits.py` (one controls circuit, one cartridge circuit), built from a
through-hole or an SMD parts kit. The board scripts `controls.py`, `cart.py` and `console.py`
place them with their headers. To change a board, edit those and regenerate. Edits made in
the KiCad editor are lost on the next run (moving parts around to tidy the
sheet is fine if you stop regenerating).

| Board | KiCad project | PDF | Circuit described in |
|---|---|---|---|
| Controls (M4): 2 x DB9, console switches, 3 x 74HC165 | `controls/controls.kicad_pro` | `controls/controls.pdf` | `docs/HW_CONTROLS.md` |
| Cartridge slot (M5): 74AHCT541 x3, 74LVC245A, 74LV125A | `cart/cart.kicad_pro` | `cart/cart.pdf` | `docs/BOM.md` |
| **Console (SMD, for the 2600+ case):** controls + slot on one board | `console/console.kicad_pro` | `console/console.pdf` | DECISIONS.md D21 |

The ribbon header (J1) on both boards is JP9 pin for pin (DECISIONS.md D19).
There is one ribbon cable with three IDC sockets on it: C5G JP9, the controls board and the cartridge board.
The controls board uses JP9 pins 2-6, and the cartridge board uses the rest.

## Cartridge slot J2: TE/AMP 2-5530843-7 (2x18, 0.100")

Atari numbers the 32 contacts like a DIP chip (pin n faces pin 33-n). Connector
pins 5/6 and 31/32 sit in the slot's gaps and are not connected.

```
odd : 1:R/W(1)  3:HALT(2)  5:--  7:D3(3)  9:D4(4) 11:D5(5) 13:D6(6) 15:D7(7) 17:A12(8)
      19:A10(9) 21:A11(10) 23:A9(11) 25:A8(12) 27:+5V(13) 29:GND(14) 31:--  33:A13(15) 35:A14(16)
even: 2:CLK2(32) 4:IRQ(31) 6:--  8:GND(30) 10:D2(29) 12:D1(28) 14:D0(27) 16:A0(26) 18:A1(25)
      20:A2(24) 22:A3(23) 24:A4(22) 26:A5(21) 28:A6(20) 30:A7(19) 32:--  34:AUDIO(18) 36:A15(17)
```
(connector pin:signal(Atari pin))

The connector is symmetric, so a cartridge also fits turned around. That puts
+5V on the wrong contacts. Before the first power-up, check the orientation with
a cartridge and a meter: +5V (Atari 13) and GND (Atari 14) are neighbours on the
odd-row side, and the GND contacts connect to the ROM's ground pin. Then mark on
the board which way the label faces.

Each pin end carries a net label, a power symbol or a no-connect flag, so the
netlist is exact even though nothing is wired on the sheet. Every symbol
carries its footprint (through-hole) and MPN.

## Regenerate and check

```sh
cd pcb/gen
K=/Applications/KiCad/KiCad.app/Contents/MacOS/kicad-cli
for b in controls cart; do      # console: see below
  python3 $b.py ../$b/$b.kicad_sch                         # write the schematic
  $K sch erc --severity-all -o ../$b/erc.rpt ../$b/$b.kicad_sch
  $K sch export netlist -o /tmp/$b.net ../$b/$b.kicad_sch
  python3 netcheck.py $b /tmp/${b}_check.kicad_sch /tmp/$b.net   # KiCad's nets == intended nets
  $K sch export pdf -o ../$b/$b.pdf ../$b/$b.kicad_sch
done
```

**The console schematic is edited by hand** (since 2026-12-12): its labels are laid
out in KiCad and changes to it are made as edits to that file, never by
regenerating it. `python3 console.py <path>` still writes a reference copy
elsewhere (it refuses to write over pcb/console/console.kicad_sch), useful for
`netcheck.py` against the hand-edited one.

Project symbols (the cartridge slot with Atari pin numbers) are in `pcb/lib/C5G.kicad_sym`,
project footprints (the 2600+ slide switch, slot, DE-9) are in `pcb/lib/C5G.pretty`; pcb/console's
`fp-lib-table` points at it. Uses the symbol libraries installed with KiCad 9/10 (`KICAD_SYMBOL_DIR`
overrides the path).

The generator finishes each schematic with `kicad-cli sch upgrade`, so the files
in the repo are exactly what KiCad 10 saves. The `.kicad_pro` files are KiCad's
own and the generator leaves them alone. Close the project in KiCad before
regenerating or pulling.

## Check results (2026-12-12)

- KiCad ERC: cartridge board 0 errors and 0 warnings. Controls board 0 errors and 2 warnings:
  `lib_symbol_mismatch` on the 2N3906, because the generator copies the symbol
  with its `extends` resolved. This is cosmetic.
- `netcheck.py`: controls board 63/63 nets and cartridge board 69/69 nets match the intended connections (2026-12-13, after the JP9 order of D28).
- kicad-happy `analyze_schematic.py`: no real problems found.
  - VM-001 (5 V to 3.3 V on RW5 and DOE5_N): 74AHCT541 outputs drive the 74LVC245A's
    DIR and OE. The LVC245A inputs tolerate 5.5 V, so this is intended.
  - No ESD parts on the DB9 ports: the 1k series resistors in front of the 74HC165s stand in for them, and a real 7800 has none either.
  - Only 2 ground pins on the 40-pin ribbon (fixed by the C5G JP9 pinout):
    keep the cartridge ribbon short.
- Substitute symbols, same pinout: 74HC245 for the 74LVC245A, 74LVC125 for
  the 74LV125A. The real part is in each symbol's MPN field.
- To check against the datasheet before ordering: the RXEF050 polyfuse lead spacing. The DE-9s are solder-bucket parts wired
  from a panel, so their footprint is a stand-in.
- Order list: `python3 bom.py` writes docs/bom_mouser.csv for all three boards (the console from its hand-edited schematic)
  (Mouser numbers are in `parts.py`).
