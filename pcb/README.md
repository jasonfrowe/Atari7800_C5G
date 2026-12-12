# Schematics: controls board and cartridge slot board

Both schematics are **generated** by the Python scripts in `gen/`. To change a
board, edit `gen/controls.py` or `gen/cart.py` and regenerate. Edits made in
the KiCad editor are lost on the next run (moving parts around to tidy the
sheet is fine if you stop regenerating).

| Board | KiCad project | PDF | Circuit described in |
|---|---|---|---|
| Controls (M4): 2 x DB9, console switches, 3 x 74HC165 | `controls/controls.kicad_pro` | `controls/controls.pdf` | `docs/HW_CONTROLS.md` |
| Cartridge slot (M5): 74AHCT541 x3, 74LVC245A, 74LV125A | `cart/cart.kicad_pro` | `cart/cart.pdf` | `docs/BOM.md` |

The ribbon header on both boards is JP9 pin for pin (DECISIONS.md D19).

Each pin end carries a net label, a power symbol or a no-connect flag, so the
netlist is exact even though nothing is wired on the sheet. Every symbol
carries its footprint (through-hole) and MPN.

## Regenerate and check

```sh
cd pcb/gen
K=/Applications/KiCad/KiCad.app/Contents/MacOS/kicad-cli
for b in controls cart; do
  python3 $b.py ../$b/$b.kicad_sch                         # write the schematic
  $K sch erc --severity-all -o ../$b/erc.rpt ../$b/$b.kicad_sch
  $K sch export netlist -o /tmp/$b.net ../$b/$b.kicad_sch
  python3 netcheck.py $b /tmp/${b}_check.kicad_sch /tmp/$b.net   # KiCad's nets == intended nets
  $K sch export pdf -o ../$b/$b.pdf ../$b/$b.kicad_sch
done
```

Uses the symbol libraries installed with KiCad 9/10 (`KICAD_SYMBOL_DIR`
overrides the path).

## Check results (2026-12-12)

- KiCad ERC: cartridge board 0 errors and 0 warnings. Controls board 0 errors and 2 warnings:
  `lib_symbol_mismatch` on the 2N3906, because the generator copies the symbol
  with its `extends` resolved. This is cosmetic.
- `netcheck.py`: controls board 59/59 nets and cartridge board 69/69 nets match the intended connections.
- kicad-happy `analyze_schematic.py`: no real problems found.
  - VM-001 (5 V to 3.3 V on RW5 and DOE5_N): 74AHCT541 outputs drive the 74LVC245A's
    DIR and OE. The LVC245A inputs tolerate 5.5 V, so this is intended.
  - No ESD parts on the DB9 ports: the 1k series resistors in front of the 74HC165s stand in for them, and a real 7800 has none either.
  - Only 2 ground pins on the 40-pin ribbon (fixed by the C5G JP9 pinout):
    keep the cartridge ribbon short.
- Substitute symbols, same pinout: 74HC245 for the 74LVC245A, 74LVC125 for
  the 74LV125A. The real part is in each symbol's MPN field.
- To check against the datasheets before ordering: the EDAC 305-032-520-202 slot
  (tail row spacing for perfboard; contact numbering, as J2 uses Atari's 1-32)
  and the RXEF050 polyfuse lead spacing. The DE-9s are solder-bucket parts wired
  from a panel, so their footprint is a stand-in.
- Order list: `python3 bom.py` writes docs/bom_mouser.csv from both schematics
  (Mouser numbers are in `parts.py`).
