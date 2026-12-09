#!/usr/bin/env bash
# #323: Given .github/workflows/check.yml, then it has no job that runs on macOS. Its Linux job puts a bash 3.2 on
# PATH as bash3.2 before it runs the check, and splits the tests across 2 jobs.
# "Runs on macOS": a runs-on that names macos, in any case, as a label or in a list, after the matrix is applied.
# "Its Linux job": the jobs that run the check, a line `.factory/check.sh .`, each combination of a matrix counted
# once; each runs on ubuntu-latest, and there are 2, with FACTORY_CHECK_SHARD 1/2 and 2/2 from the env of the
# workflow, the job or the step. "Puts bash 3.2 on PATH as bash3.2": a step before the check's step names bash3.2
# and appends to $GITHUB_PATH, and a step before the check's step checks that bash3.2 --version says version 3.2.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/181-lib.sh"
wf_json "$CHECK_WORKFLOW" > "$FX/workflow.json"
python3 - "$FX/workflow.json" > "$OUT" 2>&1 <<'PY' || fail "check.yml doesn't keep the bash 3.2 promise on Linux"
import itertools, json, re, sys
wf = json.load(open(sys.argv[1]))
CHECK = re.compile(r"^\s*(bash\s+)?(\./)?\.factory/check\.sh\s+\.\s*$")
EXPR = re.compile(r"\$\{\{\s*matrix\.([A-Za-z0-9_-]+)\s*\}\}")
bad = []

def run_of(step):
    r = step.get("run") if isinstance(step, dict) else None
    return r if isinstance(r, str) else ""

def combos(matrix):
    if not isinstance(matrix, dict):
        return [{}]
    keys = [k for k in matrix if k not in ("include", "exclude")]
    out = [dict(zip(keys, v)) for v in itertools.product(*(matrix[k] for k in keys))] if keys else []
    for ex in matrix.get("exclude") or []:
        out = [c for c in out if not all(c.get(k) == v for k, v in ex.items())]
    for inc in matrix.get("include") or []:
        hit = False
        for c in out:
            if all(c[k] == v for k, v in inc.items() if k in keys):
                c.update(inc); hit = True
        if not hit:
            out.append(dict(inc))
    return out or [{}]

def sub(v, combo):
    if isinstance(v, list):
        return [sub(x, combo) for x in v]
    if v is None:
        return None
    return EXPR.sub(lambda m: str(combo.get(m.group(1), m.group(0))), str(v))

wenv = wf.get("env") if isinstance(wf.get("env"), dict) else {}
shares = []
for jid, job in (wf.get("jobs") or {}).items():
    if not isinstance(job, dict):
        continue
    steps = [s for s in job.get("steps") or [] if isinstance(s, dict)]
    checks = [i for i, s in enumerate(steps) if any(CHECK.match(l) for l in run_of(s).split("\n"))]
    for combo in combos((job.get("strategy") or {}).get("matrix")):
        ro = sub(job.get("runs-on"), combo)
        labels = ro if isinstance(ro, list) else [ro]
        if any("macos" in str(l).lower() for l in labels):
            bad.append("job %s runs on macOS: %r" % (jid, ro))
        if not checks:
            continue
        if ro != "ubuntu-latest":
            bad.append("job %s runs the check on %r, not ubuntu-latest" % (jid, ro))
        c = checks[0]
        before = "\n".join(run_of(s) for s in steps[:c])
        if not (re.search(r"bash3\.2", before) and re.search(r">>\s*\"?\$\{?GITHUB_PATH", before)):
            bad.append("job %s puts no bash3.2 on PATH before the check" % jid)
        if not re.search(r"bash3\.2\s+--version", before) or "version 3.2" not in before:
            bad.append("job %s doesn't check that bash3.2 is bash 3.2 before the check" % jid)
        env = dict(wenv)
        for e in (job.get("env"), steps[c].get("env")):
            if isinstance(e, dict):
                env.update(e)
        shares.append(sub(env.get("FACTORY_CHECK_SHARD"), combo))
if sorted(str(s) for s in shares) != ["1/2", "2/2"]:
    bad.append("the jobs that run the check have shares %r, not 1/2 and 2/2" % (shares,))
print("\n".join(bad))
sys.exit(1 if bad else 0)
PY
exit 0
