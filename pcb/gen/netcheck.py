"""Compare KiCad's netlist (kicad-cli sch export netlist, KiCad format) with
the connections a generator meant to make: every (ref, pin) must be on a
net with exactly the same members."""
import sys, importlib
from kicadlib import parse, sval

def kicad_nets(path):
    t = parse(open(path).read())
    nets = next(e for e in t if isinstance(e, list) and e[0] == "nets")
    out = {}
    for n in nets[1:]:
        name = sval(next(e for e in n if isinstance(e, list) and e[0] == "name")[1])
        mem = set()
        for e in n:
            if isinstance(e, list) and e[0] == "node":
                ref = sval(next(x for x in e if isinstance(x, list) and x[0] == "ref")[1])
                pin = sval(next(x for x in e if isinstance(x, list) and x[0] == "pin")[1])
                mem.add((ref, pin))
        out[name] = mem
    return out

def compare(sheet, netfile):
    got = kicad_nets(netfile)
    by_member = {}
    for name, mem in got.items():
        for m in mem: by_member[m] = mem
    bad = 0
    for net, mem in sheet.nets.items():
        want = set(mem)
        have = by_member.get(next(iter(want)), set())
        have = {m for m in have if not m[0].startswith("#")}
        if have != want:
            bad += 1
            print(f"MISMATCH {net}: wanted {sorted(want)}, KiCad has {sorted(have)}")
    print(f"{len(sheet.nets)} nets checked, {bad} mismatches")
    return bad

if __name__ == "__main__":
    mod = importlib.import_module(sys.argv[1])
    s = mod.build(sys.argv[2])
    sys.exit(1 if compare(s, sys.argv[3]) else 0)
