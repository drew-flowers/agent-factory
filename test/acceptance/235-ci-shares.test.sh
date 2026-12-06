#!/usr/bin/env bash
# #235: Given .github/workflows/check.yml, then the ubuntu-latest job runs as 2 jobs, with FACTORY_CHECK_SHARD set
# to 1/2 and 2/2. The macos-latest job runs as 4, with 1/4 to 4/4. Each job's name says its share.
# "Jobs": the jobs GitHub starts that have a step that runs the check, a line `.factory/check.sh .`, with each job
# of a strategy.matrix counted once for each of its combinations, as GitHub makes them from the lists, exclude and
# include. FACTORY_CHECK_SHARD is the value the check's step sees from the env: of the workflow, the job and the
# step, with ${{ matrix.<key> }} replaced by the combination's value. "Says its share": the job's name, or GitHub's
# name for it when it has none, "<job id> (<values of the combination>)", has the share, such as "2/4".
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/181-lib.sh"
wf_json "$CHECK_WORKFLOW" > "$FX/workflow.json"
python3 - "$FX/workflow.json" > "$FX/jobs" <<'PY' || fail "can't read the jobs of $CHECK_WORKFLOW"
import itertools, json, re, sys
wf = json.load(open(sys.argv[1]))
CHECK = re.compile(r"^\s*(bash\s+)?(\./)?\.factory/check\.sh\s+\.\s*$")
EXPR = re.compile(r"\$\{\{\s*matrix\.([A-Za-z0-9_-]+)\s*\}\}")

def runs_check(step):
    run = step.get("run") if isinstance(step, dict) else None
    return isinstance(run, str) and any(CHECK.match(l) for l in run.split("\n"))

def combos(matrix):
    if matrix is None:
        return [{}]
    if not isinstance(matrix, dict):
        raise SystemExit("a matrix that isn't a mapping: %r" % (matrix,))
    keys = [k for k in matrix if k not in ("include", "exclude")]
    for k in keys:
        if not isinstance(matrix[k], list):
            raise SystemExit("matrix.%s isn't a list" % k)
    out = [dict(zip(keys, vals)) for vals in itertools.product(*(matrix[k] for k in keys))] if keys else []
    for ex in matrix.get("exclude") or []:
        out = [c for c in out if not all(c.get(k) == v for k, v in ex.items())]
    for inc in matrix.get("include") or []:
        added = False
        for c in out:
            if all(c[k] == v for k, v in inc.items() if k in keys):
                c.update(inc); added = True
        if not added:
            out.append(dict(inc))
    return out

def sub(text, combo):
    if text is None:
        return None
    text = EXPR.sub(lambda m: str(combo[m.group(1)]) if m.group(1) in combo else m.group(0), str(text))
    if "${{" in text:
        raise SystemExit("can't read the expression in: " + text)
    return text

wenv = wf.get("env") if isinstance(wf.get("env"), dict) else {}
for jid, job in (wf.get("jobs") or {}).items():
    if not isinstance(job, dict):
        continue
    checks = [s for s in job.get("steps") or [] if runs_check(s)]
    if not checks:
        continue
    if len(checks) > 1:
        raise SystemExit("job %s runs the check in %d steps" % (jid, len(checks)))
    jenv = job.get("env") if isinstance(job.get("env"), dict) else {}
    senv = checks[0].get("env") if isinstance(checks[0].get("env"), dict) else {}
    for combo in combos((job.get("strategy") or {}).get("matrix")):
        env = dict(wenv); env.update(jenv); env.update(senv)
        name = sub(job.get("name"), combo)
        if name is None:
            name = jid + (" (" + ", ".join(str(v) for v in combo.values()) + ")" if combo else "")
        print(json.dumps({"runs_on": sub(job.get("runs-on"), combo), "share": sub(env.get("FACTORY_CHECK_SHARD"), combo),
                          "name": name}))
PY
# expect_shares <runs-on> <share...>: the jobs on <runs-on> have exactly these shares, one job each, and each one's
# name has its share.
expect_shares() {
  local os="$1" want got
  shift
  want="$(printf '%s\n' "$@")"
  got="$(jq -r --arg os "$os" 'select(.runs_on == $os) | .share // "(unset)"' "$FX/jobs" | LC_ALL=C sort)"
  [ "$got" = "$want" ] || fail "the $os jobs that run the check have FACTORY_CHECK_SHARD:
$got
not one job for each of:
$want"
  jq -e --arg os "$os" 'select(.runs_on == $os) | .share as $s
    | ($s | type == "string") and (.name | type == "string") and (.name | contains($s))' \
    "$FX/jobs" > "$FX/named" || fail "a $os job's name doesn't say its share: $(jq -c --arg os "$os" 'select(.runs_on == $os)' "$FX/jobs")"
  if grep -qvx true "$FX/named"; then
    fail "a $os job's name doesn't say its share: $(jq -c --arg os "$os" 'select(.runs_on == $os)' "$FX/jobs")"
  fi
}
expect_shares ubuntu-latest 1/2 2/2
expect_shares macos-latest 1/4 2/4 3/4 4/4
exit 0
