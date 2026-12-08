#!/usr/bin/env bash
# bench/report.sh: print a Markdown table of bench/results.jsonl, which bench/run.sh writes, with one row for each
# variant, in the order of their first line. A row holds the number of runs, the number whose gate is GATE: MERGED,
# as the gate prints it ("GATE: MERGED into <branch>"), and the median of each number field other than issue and run.
# The median of an even number of values is the mean of the middle two. A null value, such as from a run whose
# counts failed, doesn't count towards its field's median; a field with no values shows "-".
#   exit 0  it printed the table
#   exit 1  there is no bench/results.jsonl, or a line of it isn't a JSON object with a variant
# Run it in this repo's clone. Needs bash, git and python3.
set -u
top="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "bench/report.sh: run it in this repo's clone" >&2; exit 1; }
results="$top/bench/results.jsonl"
[ -f "$results" ] || { echo "bench/report.sh: there is no bench/results.jsonl: run bench/run.sh first" >&2; exit 1; }
exec python3 -c '
import json, sys
rows, fields = {}, []
with open(sys.argv[1], encoding="utf-8", errors="replace") as f:
    for k, line in enumerate(f, 1):
        if not line.strip():
            continue
        try:
            r = json.loads(line)
        except ValueError:
            r = None
        if not isinstance(r, dict) or not isinstance(r.get("variant"), str):
            sys.exit(f"bench/report.sh: line {k} of bench/results.jsonl isn'"'"'t a JSON object with a variant")
        rows.setdefault(r["variant"], []).append(r)
        for key, v in r.items():
            if key not in ("issue", "run") and key not in fields and isinstance(v, (int, float)) \
                    and not isinstance(v, bool):
                fields.append(key)
def median(xs):
    xs = sorted(xs)
    if not xs:
        return "-"
    m = xs[len(xs) // 2] if len(xs) % 2 else (xs[len(xs) // 2 - 1] + xs[len(xs) // 2]) / 2
    return str(int(m)) if m == int(m) else ("%.2f" % m).rstrip("0").rstrip(".")
def merged(g):
    return isinstance(g, str) and (g == "GATE: MERGED" or g.startswith("GATE: MERGED "))
def cell(s):
    return s.replace("|", "\\|").replace("\n", " ")
names = [f.replace("_", " ").capitalize() for f in fields]
print("| Variant | Runs | Merged | " + " | ".join(names) + " |" if names else "| Variant | Runs | Merged |")
print("|---|---|---|" + "---|" * len(fields))
for variant, rs in rows.items():
    nums = [median([r[f] for r in rs if isinstance(r.get(f), (int, float)) and not isinstance(r.get(f), bool)])
            for f in fields]
    print("| " + " | ".join([cell(variant), str(len(rs)), str(sum(merged(r.get("gate")) for r in rs))] + nums) + " |")
' "$results"
