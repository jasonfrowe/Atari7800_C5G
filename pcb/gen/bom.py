"""docs/bom_mouser.csv from both generated schematics (+ the ribbon cable)."""
import csv, sys, tempfile, os
import controls, cart
from parts import CABLE, MOUSER
rows = {}
tmp = tempfile.mkdtemp()
for board, mod in (("controls", controls), ("cart", cart)):
    s = mod.build(os.path.join(tmp, board + ".kicad_sch"))
    seen = set()
    for ref, unit, value, f in s.parts:
        if ref in seen or f.get("OnHand"): continue   # multi-unit parts once; skip parts already on hand
        seen.add(ref)
        key = (board, f.get("MPN", ""))
        r = rows.setdefault(key, {"refs": [], "f": f, "values": []})
        r["refs"].append(ref)
        if value not in r["values"]: r["values"].append(value)
out = csv.writer(open(sys.argv[1] if len(sys.argv) > 1 else "../../docs/bom_mouser.csv", "w", newline=""))
out.writerow(["Board", "Qty", "Refs", "Value", "Manufacturer", "Manufacturer Part Number", "Mouser Part Number"])
missing = []
for (board, pn), r in rows.items():
    value = " / ".join(r["values"])
    f = r["f"]
    if not f.get("Mouser"): missing.append((board, r["refs"], value))
    out.writerow([board, len(r["refs"]), " ".join(sorted(r["refs"], key=lambda x: (x.rstrip("0123456789"), int("0" + x.lstrip("ABCDEFGHIJKLMNOPQRSTUVWXYZ"))))),
                  value, f.get("Manufacturer", ""), pn, f.get("Mouser", "")])
for qty, man, pn, desc in CABLE:
    out.writerow(["cable", qty, "", desc, man, pn, MOUSER[pn]])
print("rows", len(rows) + len(CABLE), "| no Mouser number:", missing)
