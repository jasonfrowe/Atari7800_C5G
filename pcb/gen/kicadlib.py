"""Read KiCad symbol libraries (.kicad_sym): a small S-expression parser,
symbol lookup with `extends` resolved, and pin geometry."""
import os, re

LIBDIR = os.environ.get("KICAD_SYMBOL_DIR",
    "/Applications/KiCad/KiCad.app/Contents/SharedSupport/symbols")

def tokenize(s):
    i, n = 0, len(s)
    while i < n:
        c = s[i]
        if c in " \t\r\n": i += 1
        elif c in "()": yield c; i += 1
        elif c == '"':
            j = i + 1; out = []
            while s[j] != '"':
                if s[j] == "\\": out.append(s[j + 1]); j += 2
                else: out.append(s[j]); j += 1
            yield ("str", "".join(out)); i = j + 1
        else:
            j = i
            while j < n and s[j] not in ' \t\r\n()"': j += 1
            yield s[i:j]; i = j

def parse(s):
    stack = [[]]
    for t in tokenize(s):
        if t == "(": stack.append([])
        elif t == ")":
            x = stack.pop(); stack[-1].append(x)
        else: stack[-1].append(t)
    return stack[0][0]

def dump(x, ind=0):
    """S-expression back to text (KiCad accepts any whitespace)."""
    if isinstance(x, tuple): return '"' + x[1].replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'
    if isinstance(x, str): return x
    if all(not isinstance(e, list) for e in x):
        return "(" + " ".join(dump(e) for e in x) + ")"
    pad = "\t" * (ind + 1)
    head = [dump(e) for e in x if not isinstance(e, list)]
    parts = [dump(e, ind + 1) for e in x if isinstance(e, list)]
    return "(" + " ".join(head) + "\n" + "".join(pad + p + "\n" for p in parts) + "\t" * ind + ")"

def sval(x): return x[1] if isinstance(x, tuple) else x

_cache = {}
def library(name):
    if name not in _cache:
        here = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib", name + ".kicad_sym")
        path = here if os.path.exists(here) else os.path.join(LIBDIR, name + ".kicad_sym")   # project libraries first (C5G)
        tree = parse(open(path).read())
        _cache[name] = {sval(e[1]): e for e in tree if isinstance(e, list) and e[0] == "symbol"}
    return _cache[name]

def resolve(lib, name):
    """The symbol, flattened if it extends another: the base's graphics and
    pins under this symbol's name and properties."""
    syms = library(lib)
    s = syms[name]
    ext = [e for e in s if isinstance(e, list) and e[0] == "extends"]
    if not ext: return s
    base = resolve(lib, sval(ext[0][1]))
    bname = sval(base[1])
    props = {sval(e[1]): e for e in s if isinstance(e, list) and e[0] == "property"}
    out = ["symbol", ("str", name)]
    for e in base[2:]:
        if isinstance(e, list) and e[0] == "property" and sval(e[1]) in props:
            out.append(props[sval(e[1])])
        elif isinstance(e, list) and e[0] == "symbol":
            sub = list(e); sub[1] = ("str", sval(e[1]).replace(bname, name, 1)); out.append(sub)
        else:
            out.append(e)
    return out

def pins(sym):
    """[(unit, number, name, x, y, angle, type)] from a resolved symbol."""
    name = sval(sym[1]); res = []
    for e in sym:
        if isinstance(e, list) and e[0] == "symbol":
            m = re.match(re.escape(name) + r"_(\d+)_(\d+)$", sval(e[1]))
            unit = int(m.group(1)) if m else 0
            for p in e:
                if isinstance(p, list) and p[0] == "pin":
                    at = next(q for q in p if isinstance(q, list) and q[0] == "at")
                    nm = next(q for q in p if isinstance(q, list) and q[0] == "name")
                    nu = next(q for q in p if isinstance(q, list) and q[0] == "number")
                    res.append((unit, sval(nu[1]), sval(nm[1]), float(at[1]), float(at[2]),
                                float(at[3]) if len(at) > 3 else 0.0, p[1]))
    return res

if __name__ == "__main__":
    import sys
    for spec in sys.argv[1:]:
        lib, nm = spec.split(":")
        s = resolve(lib, nm)
        print(f"== {spec}")
        for u, num, pname, x, y, a, t in sorted(pins(s), key=lambda r: (r[0], int(r[1]) if r[1].isdigit() else 999, r[1])):
            print(f"  u{u} {num:>3} {pname:<10} {t:<14} ({x:g},{y:g}) {a:g}")
