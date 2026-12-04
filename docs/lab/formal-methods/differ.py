#!/usr/bin/env python3
"""Compare the Lean model of the gate with the real merge-gate.sh, scenario by scenario.

  python3 docs/lab/formal-methods/differ.py [sample size] [seed]     from the product checkout's root

A scenario picks one value for each of eight facts. With no sample size, every combination runs."""
import itertools, os, random, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

here = os.path.dirname(os.path.abspath(__file__))
dims = [["none", "pass", "fail", "human"], ["trunk", "milestone"], ["on", "off"], ["low", "high", "none"],
        ["0", "1"], ["none", "ok", "failed", "going"], ["ok", "missing"],
        ["pass", "fail", "noresults", "testfail", "testmissing"]]
combos = [" ".join(c) for c in itertools.product(*dims)]
if len(sys.argv) > 1:
    random.Random(int(sys.argv[2]) if len(sys.argv) > 2 else 1).shuffle(combos)
    combos = combos[: int(sys.argv[1])]

src = open(f"{here}/Gate.lean").read() + open(f"{here}/Main.lean").read()
# MUTATE="old ==> new" changes the model first: a control that must show disagreements.
if os.environ.get("MUTATE"):
    old, new = os.environ["MUTATE"].split(" ==> ")
    assert old in src, "MUTATE's text isn't in the model"
    src = src.replace(old, new)
main = os.path.join(tempfile.mkdtemp(), "GateMain.lean")
open(main, "w").write(src)
model = dict(l.split("\t") for l in subprocess.run(["lean", "--run", main], input="\n".join(combos) + "\n",
             capture_output=True, text=True, check=True).stdout.splitlines())

def real(c):
    out = subprocess.run(["bash", f"{here}/scenario.bash", c], capture_output=True, text=True).stdout.strip()
    return out.split("\t")[1] if "\t" in out else f"no answer: {out[-200:]}"
with ThreadPoolExecutor(max_workers=os.cpu_count()) as pool:
    script = dict(zip(combos, pool.map(real, combos)))

def norm(s):
    o, _, names = s.partition(" ")
    return o, tuple(sorted(n for n in names.split(",") if n))
bad = [(c, model[c], script[c]) for c in combos if norm(model[c]) != norm(script[c])]
print(f"{len(combos)} of {len(list(itertools.product(*dims)))} scenarios; the model and the script disagree on {len(bad)}")
by = {}
for c in combos:
    by[norm(script[c])[0]] = by.get(norm(script[c])[0], 0) + 1
print("the script's outcomes:", ", ".join(f"{k} {v}" for k, v in sorted(by.items())))
for c, m, s in bad[:40]:
    print(f"- `{c}`\n  - model:  {m}\n  - script: {s}")
