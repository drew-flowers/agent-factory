#!/usr/bin/env bash
# bench/report.sh: print a Markdown table of bench/results.jsonl, which bench/run.sh writes, with one row for each
# variant, in the order of their first line. A row holds the number of runs, the number whose gate is GATE: MERGED,
# as the gate prints it ("GATE: MERGED into <branch>"), and the median of each number field other than issue and run.
# The median of an even number of values is the mean of the middle two. A null value, such as from a run whose
# counts failed, doesn't count towards its field's median, and nor does a value that isn't a finite number, such as
# infinity or NaN; a field with no values shows "-".
#   exit 0  it printed the table
#   exit 1  there is no bench/results.jsonl, or a line of it isn't a JSON object with a variant
# Run it in this repo's clone. Needs bash, git and python3.
set -u
top="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "bench/report.sh: run it in this repo's clone" >&2; exit 1; }
results="$top/bench/results.jsonl"
[ -f "$results" ] || { echo "bench/report.sh: there is no bench/results.jsonl: run bench/run.sh first" >&2; exit 1; }
exec python3 -c '
import json, math, sys
from fractions import Fraction
# A JSON string can hold what UTF-8 can'"'"'t encode, such as a lone surrogate from "\ud800": print it escaped.
sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
def isnum(x):
    # Whether x is a finite number that a float can hold: not a bool, infinity, NaN or an int too big for a float.
    if not isinstance(x, (int, float)) or isinstance(x, bool):
        return False
    try:
        return math.isfinite(x)
    except OverflowError:
        return False
rows, fields = {}, []
with open(sys.argv[1], encoding="utf-8", errors="replace") as f:
    for k, line in enumerate(f, 1):
        if not line.strip():
            continue
        # A line that fails to parse for any reason, such as nesting too deep for the parser, isn'"'"'t JSON.
        try:
            r = json.loads(line)
        except Exception:
            r = None
        if not isinstance(r, dict) or not isinstance(r.get("variant"), str):
            sys.exit(f"bench/report.sh: line {k} of bench/results.jsonl isn'"'"'t a JSON object with a variant")
        rows.setdefault(r["variant"], []).append(r)
        for key, v in r.items():
            if key not in ("issue", "run") and key not in fields and isnum(v):
                fields.append(key)
def median(xs):
    # Exact arithmetic, so the mean of the middle two never overflows; shown with at most 2 decimals.
    xs = sorted(Fraction(x) for x in xs)
    if not xs:
        return "-"
    m = xs[len(xs) // 2] if len(xs) % 2 else (xs[len(xs) // 2 - 1] + xs[len(xs) // 2]) / 2
    c = round(m * 100)
    s = "-" if c < 0 else ""
    whole, part = divmod(abs(c), 100)
    return s + str(whole) + ("." + ("%02d" % part).rstrip("0") if part else "")
def merged(g):
    return isinstance(g, str) and (g == "GATE: MERGED" or g.startswith("GATE: MERGED "))
def cell(s):
    return s.replace("|", "\\|").replace("\n", " ")
names = [f.replace("_", " ").capitalize() for f in fields]
print("| Variant | Runs | Merged | " + " | ".join(names) + " |" if names else "| Variant | Runs | Merged |")
print("|---|---|---|" + "---|" * len(fields))
for variant, rs in rows.items():
    nums = [median([r[f] for r in rs if isnum(r.get(f))]) for f in fields]
    print("| " + " | ".join([cell(variant), str(len(rs)), str(sum(merged(r.get("gate")) for r in rs))] + nums) + " |")
' "$results"
