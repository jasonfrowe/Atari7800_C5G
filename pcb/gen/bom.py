"""docs/bom_mouser.csv: the two generated bench schematics, and the console board
from its hand-edited schematic (pcb/console/console.kicad_sch, read through KiCad's
netlist export, so the list follows the file as edited), plus the ribbon cables.
Console parts without an MPN on a C5G: footprint are moved over from the 2600+ board."""
import csv, sys, tempfile, os, subprocess
import xml.etree.ElementTree as ET
import controls, cart
from parts import CABLE, MOUSER
rows = {}
tmp = tempfile.mkdtemp()
CLI = os.environ.get("KICAD_CLI", "/Applications/KiCad/KiCad.app/Contents/MacOS/kicad-cli")

def console_parts():
    here = os.path.dirname(os.path.abspath(__file__))
    net = os.path.join(tmp, "console.xml")
    subprocess.run([CLI, "sch", "export", "netlist", "--format", "kicadxml", "-o", net,
                    os.path.join(here, "../console/console.kicad_sch")], check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for c in ET.parse(net).getroot().iter("comp"):
        f = {e.get("name"): (e.text or "") for e in c.iter("field")}
        fp = c.findtext("footprint") or ""
        if not f.get("MPN") and fp.startswith("C5G:"):
            f |= {"Manufacturer": "(from the 2600+ board)", "Mouser": "reused"}
        yield c.get("ref"), 1, c.findtext("value"), f

for board, parts in (("controls", None), ("cart", None), ("console", console_parts())):
    if parts is None:
        parts = {"controls": controls, "cart": cart}[board].build(os.path.join(tmp, board + ".kicad_sch")).parts
    seen = set()
    for ref, unit, value, f in parts:
        if ref.startswith("#"): continue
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
    out.writerow(["cable (TH boards)", qty, "", desc, man, pn, MOUSER[pn]])
out.writerow(["cable (console)", 2, "", "2x20 IDC socket: C5G JP9 and the console board", "Amphenol FCI", "71600-040LF", MOUSER["71600-040LF"]])
out.writerow(["cable (console)", 1, "", "40-wire rainbow ribbon, 1.27 mm, per foot", "3M", "3302/40-CUT-LENGTH", MOUSER["3302/40-CUT-LENGTH"]])
print("rows", len(rows) + len(CABLE), "| no Mouser number:", missing)
