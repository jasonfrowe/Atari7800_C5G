"""Write a KiCad 9/10 schematic (.kicad_sch) from a list of parts and their
pin-to-net connections. Every pin end gets a net label, a power symbol
(supply nets) or a no-connect flag, so the netlist is exactly the one
described and no wires need routing; the layout is a plain grid that can be
tidied in the editor."""
import uuid as _uuid
from kicadlib import resolve, pins, dump, sval

POWER = {"+3V3": "power:+3V3", "+5V": "power:+5V", "GND": "power:GND"}

_seq = {"name": "", "n": 0}
def KU(*key):
    """A symbol's UUID from its reference (and unit, pin), so a PCB made from
    the schematic stays linked when parts are added or removed."""
    return str(_uuid.uuid5(_uuid.NAMESPACE_URL, "c5g7800/" + "/".join(map(str, key))))

def U():
    """Repeatable UUIDs: the same generator run gives the same file."""
    _seq["n"] += 1
    return str(_uuid.uuid5(_uuid.NAMESPACE_URL, f"c5g7800/{_seq['name']}/{_seq['n']}"))

def q(s): return '"' + str(s).replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'

def fnum(v):
    s = f"{v:.4f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s

class Sheet:
    def __init__(self, project, title, paper="A3"):
        self.project, self.title, self.paper = project, title, paper
        _seq["name"], _seq["n"] = project, 0
        self.root = U()
        self.libs = {}          # lib_id -> resolved symbol
        self.items = []         # text of placed things
        self.npwr = 0
        self.nets = {}          # net -> [(ref, pin)]
        self.parts = []

    def _lib(self, lib_id):
        if lib_id not in self.libs:
            lib, name = lib_id.split(":")
            self.libs[lib_id] = resolve(lib, name)
        return self.libs[lib_id]

    def _instance(self, lib_id, ref, value, x, y, unit, fields, in_bom=True, pin_nums=()):
        props = [("Reference", ref, in_bom), ("Value", value, True)]   # power symbols: value only
        for k, v in fields.items():
            props.append((k, v, False))
        out = [f'\t(symbol\n\t\t(lib_id {q(lib_id)})\n\t\t(at {fnum(x)} {fnum(y)} 0)\n\t\t(unit {unit})\n'
               f'\t\t(exclude_from_sim no)\n\t\t(in_bom {"yes" if in_bom else "no"})\n\t\t(on_board yes)\n'
               f'\t\t(dnp no)\n\t\t(uuid {q(KU(self.project, ref, unit))})\n']
        for i, (k, v, shown) in enumerate(props):
            dy = -2.54 * (2 - i) if shown else 0
            hide = "" if shown else "\n\t\t\t\t(hide yes)"
            out.append(f'\t\t(property {q(k)} {q(v)}\n\t\t\t(at {fnum(x + 2.54)} {fnum(y + dy - 2.54 if shown else y)} 0)\n'
                       f'\t\t\t(effects\n\t\t\t\t(font\n\t\t\t\t\t(size 1.27 1.27)\n\t\t\t\t)\n\t\t\t\t(justify left){hide}\n\t\t\t)\n\t\t)\n')
        for n in pin_nums:
            out.append(f'\t\t(pin {q(n)}\n\t\t\t(uuid {q(KU(self.project, ref, unit, n))})\n\t\t)\n')
        out.append(f'\t\t(instances\n\t\t\t(project {q(self.project)}\n\t\t\t\t(path {q("/" + self.root)}\n'
                   f'\t\t\t\t\t(reference {q(ref)})\n\t\t\t\t\t(unit {unit})\n\t\t\t\t)\n\t\t\t)\n\t\t)\n\t)\n')
        return "".join(out)

    def part(self, ref, lib_id, value, x, y, nets, unit=1, footprint="", fields=None, label_len=0):
        """nets: {pin number: net name or None (no connect)}. Pins of this
        unit (and the shared unit 0) not in nets are an error."""
        sym = self._lib(lib_id)
        pl = [p for p in pins(sym) if p[0] in (0, unit)]
        nums = [p[1] for p in pl]
        missing = [n for n in nums if n not in nets]
        extra = [n for n in nets if n not in nums]
        if missing or extra:
            raise ValueError(f"{ref} unit {unit}: pins not given {missing}, unknown {extra}")
        f = dict(fields or {})
        f.setdefault("Footprint", footprint)
        f.setdefault("Datasheet", "")
        self.items.append(self._instance(lib_id, ref, value, x, y, unit, f, pin_nums=sorted({p[1] for p in pins(sym)}, key=lambda n: (len(n), n))))
        self.parts.append((ref, unit, value, f))
        for (_, num, _, px, py, ang, _) in pl:
            ex, ey = x + px, y - py            # library y is up, sheet y is down
            net = nets[num]
            if net is None:
                self.items.append(f'\t(no_connect\n\t\t(at {fnum(ex)} {fnum(ey)})\n\t\t(uuid {q(U())})\n\t)\n')
                continue
            self.nets.setdefault(net, []).append((ref, num))
            if net in POWER:
                self._power(net, ex, ey, ang)
            else:
                # the label points away from the part (pin angle is toward it)
                la = int((ang + 180) % 360)
                just = "left" if la in (0, 90) else "right"
                self.items.append(f'\t(label {q(net)}\n\t\t(at {fnum(ex)} {fnum(ey)} {la})\n'
                                  f'\t\t(effects\n\t\t\t(font\n\t\t\t\t(size 1.27 1.27)\n\t\t\t)\n'
                                  f'\t\t\t(justify {just} bottom)\n\t\t)\n'
                                  f'\t\t(uuid {q(U())})\n\t)\n')

    def _power(self, net, x, y, ang):
        self.npwr += 1
        lib_id = POWER[net]
        self._lib(lib_id)
        # point the symbol away from the part: GND down, supplies up
        rot = 0
        self.items.append(self._instance(lib_id, f"#PWR{self.npwr:03d}", net, x, y, 1,
                                         {"Footprint": "", "Datasheet": ""}, in_bom=False, pin_nums=["1"])
                          .replace(f"(at {fnum(x)} {fnum(y)} 0)", f"(at {fnum(x)} {fnum(y)} {rot})", 1))

    def flag(self, net, x, y):
        """PWR_FLAG on a supply net (it comes in on a connector)."""
        self.npwr += 1
        self._lib("power:PWR_FLAG")
        self.items.append(self._instance("power:PWR_FLAG", f"#FLG{self.npwr:03d}", "PWR_FLAG", x, y, 1,
                                         {"Footprint": "", "Datasheet": ""}, in_bom=False, pin_nums=["1"]))
        if net in POWER:
            self._power(net, x, y, 90)
        else:
            self.items.append(f'\t(label {q(net)}\n\t\t(at {fnum(x)} {fnum(y)} 0)\n\t\t(effects\n\t\t\t(font\n'
                              f'\t\t\t\t(size 1.27 1.27)\n\t\t\t)\n\t\t\t(justify left bottom)\n\t\t)\n\t\t(uuid {q(U())})\n\t)\n')

    def text(self, s, x, y, size=1.27):
        self.items.append(f'\t(text {q(s)}\n\t\t(exclude_from_sim no)\n\t\t(at {fnum(x)} {fnum(y)} 0)\n'
                          f'\t\t(effects\n\t\t\t(font\n\t\t\t\t(size {size} {size})\n\t\t\t)\n\t\t\t(justify left bottom)\n\t\t)\n'
                          f'\t\t(uuid {q(U())})\n\t)\n')

    def check(self):
        """Nets with one connection only (a typo, or a pin left hanging)."""
        return [n for n, c in self.nets.items() if len(c) < 2 and n not in POWER]

    def write(self, path, date="2026-12-12", rev="A", comments=()):
        libtxt = []
        for lib_id, sym in self.libs.items():
            s = list(sym); s[1] = ("str", lib_id)
            libtxt.append("\t\t" + dump(s, 2) + "\n")
        cm = "".join(f'\t\t(comment {i + 1} {q(c)})\n' for i, c in enumerate(comments))
        txt = (f'(kicad_sch\n\t(version 20250114)\n\t(generator "c5g_schgen")\n\t(generator_version "9.0")\n'
               f'\t(uuid {q(self.root)})\n\t(paper {q(self.paper)})\n'
               f'\t(title_block\n\t\t(title {q(self.title)})\n\t\t(date {q(date)})\n\t\t(rev {q(rev)})\n{cm}\t)\n'
               f'\t(lib_symbols\n' + "".join(libtxt) + '\t)\n' + "".join(self.items) +
               f'\t(sheet_instances\n\t\t(path "/"\n\t\t\t(page "1")\n\t\t)\n\t)\n\t(embedded_fonts no)\n)\n')
        open(path, "w").write(txt)
        # Let KiCad itself rewrite the file in its current format, so the
        # editor opens it as its own and never needs to convert it.
        import os, subprocess, json
        cli = os.environ.get("KICAD_CLI", "/Applications/KiCad/KiCad.app/Contents/MacOS/kicad-cli")
        if os.path.exists(cli):
            subprocess.run([cli, "sch", "upgrade", "--force", path], check=True,
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        # The project file is KiCad's (committed as KiCad 10 wrote it); write a
        # stub only when there is none, and KiCad completes it on first open.
        pro = os.path.splitext(path)[0] + ".kicad_pro"
        if not os.path.exists(pro):
            json.dump({"meta": {"filename": os.path.basename(pro), "version": 3},
                       "sheets": [[self.root, "Root"]], "text_variables": {}}, open(pro, "w"), indent=2)
