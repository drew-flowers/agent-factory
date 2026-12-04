#!/usr/bin/env python3
"""Run TLC with -continue and group every invariant violation into classes.

  tlc_classes.py <module.tla> <invariants> <key vars> [NAME=value ...]

<invariants> and <key vars> are comma lists. A class is one invariant with one value of the key variables in
the violating state. TLC searches breadth first with one worker, so the first trace of a class is a shortest one.
Prints a Markdown table, then one trace per class as its actions."""
import collections, os, re, subprocess, sys, tempfile

module, invs, keys = sys.argv[1], sys.argv[2].split(","), sys.argv[3].split(",")
consts = sys.argv[4:]
here = os.path.dirname(os.path.abspath(module))
with tempfile.NamedTemporaryFile("w", suffix=".cfg", dir=here, delete=False) as cfg:
    if consts:
        cfg.write("CONSTANTS\n" + "".join(f"  {c.replace('=', ' = ')}\n" for c in consts))
    cfg.write("INIT Init\nNEXT Next\nCHECK_DEADLOCK FALSE\nINVARIANTS " + " ".join(invs) + "\n")
meta = tempfile.mkdtemp()
# FIRST=1: stop at the first violation. Use it when a model has too many violating states to print.
cont = [] if os.environ.get("FIRST") else ["-continue"]
out = subprocess.run(["tlc", "-workers", "1", *cont, "-config", cfg.name, "-metadir", meta, module],
                     capture_output=True, text=True, cwd=here).stdout
os.unlink(cfg.name)
if "Model checking completed" not in out and not (cont == [] and "is violated" in out):
    sys.exit("TLC didn't finish the search:\n" + out[-1500:])

classes = collections.OrderedDict()   # key -> [count, trace, set of cfgs]
blocks = re.split(r"^Error: Invariant (\w+) is violated\.$", out, flags=re.M)
for inv, body in zip(blocks[1::2], blocks[2::2]):
    body = re.split(r"^(?:Model checking completed|Progress\(|\d+ states generated)", body, flags=re.M)[0]
    states = re.split(r"^State \d+: ", body, flags=re.M)[1:]
    if not states:
        continue
    actions = [re.match(r"<(\w+)", s).group(1) for s in states]
    last = states[-1]
    val = {m.group(1): " ".join(m.group(2).split())
           for m in re.finditer(r"^/\\ (\w+) = (.*?)(?=^/\\ |\Z|^\d+ states|^State|^Error)", last, flags=re.M | re.S)}
    key = (inv,) + tuple(val.get(k, "?") for k in keys)
    c = classes.setdefault(key, [0, actions[1:], set()])
    c[0] += 1
    c[2].add(val.get("cfg", ""))
summary = re.findall(r"^(\d+ states generated.*)$", out, flags=re.M)
print(f"`{' '.join(consts) or 'no constants'}`: {summary[-1] if summary else out[-400:]}\n")
if not classes:
    print("No violation.\n"); sys.exit(0)
print("| # | invariant | " + " | ".join(keys) + " | states | settings that reach it |\n|---|---|" + "---|" * (len(keys) + 2))
def short(cfgs):
    names = set()
    for c in cfgs:
        m = "milestone |-> TRUE" in c
        d = "trunkIsDefault |-> TRUE" in c
        names.add("milestone" if m else ("trunk is default" if d else "trunk isn't default"))
    return ", ".join(sorted(names)) or "-"
for i, (key, (n, trace, cfgs)) in enumerate(classes.items(), 1):
    print(f"| {i} | " + " | ".join(str(k).replace("|", "\\|") for k in key) + f" | {n} | {short(cfgs)} |")
print()
for i, (key, (n, trace, cfgs)) in enumerate(classes.items(), 1):
    print(f"{i}. " + " → ".join(trace))
