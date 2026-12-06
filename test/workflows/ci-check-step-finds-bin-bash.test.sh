#!/usr/bin/env bash
# In check.yml's macos-latest job, the check's step finds /bin/bash first on PATH, given what each step from the
# bash 3.2 step to the check's step adds to PATH. Extends 181-ci-bash32, which runs the bash 3.2 step alone.
# As on GitHub, the lines a step writes to GITHUB_PATH go first on PATH for every later step, the last line first.
# The bash 3.2 step and the check's step run here, with /bin/bash a fake 3.2 and a newer bash first on PATH when
# the job starts. The first folder on PATH for the check's step holds /bin/bash, and in that step, the line that
# runs .factory/check.sh, which records the bash that PATH finds there, finds /bin/bash.
# A step between those two can't be run here, so it must not change PATH for later steps: no uses:, which can, and
# no GITHUB_PATH in its run. No env: of the workflow, the job or the check's step sets PATH, and the check's step
# doesn't name PATH.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/181-lib.sh"
wf_json "$CHECK_WORKFLOW" > "$FX/workflow.json"
jq -e "$CI_JQ"'
  [.jobs[]? | select(type == "object" and .["runs-on"] == "macos-latest")] | length == 1' "$FX/workflow.json" \
  >/dev/null || fail "expected one macos-latest job"
jq "$CI_JQ"'
  . as $w | .jobs[] | select(type == "object" and .["runs-on"] == "macos-latest") | . as $j | (.steps // []) as $s
  | ([range(0; $s | length) | select($s[.] | type == "object" and runs_check)] | first) as $c
  | ([range(0; $c // 0) | select($s[.] | type == "object" and ((.run // "") | type == "string"
       and test("bash --version") and test("3[.]2")))] | first) as $b
  | {b: $b, c: $c, check: $s[$c // 0].run, bash32: $s[$b // 0].run,
     between: [$s[($b // 0) + 1:($c // 0)][] | select(type != "object" or has("uses")
                 or ((.run // "") | tostring | test("GITHUB_PATH")))],
     envpath: [$w, $j, $s[$c // 0]] | map(.env | type == "object" and has("PATH")) | any}' \
  "$FX/workflow.json" > "$FX/job.json" || fail "can't read the macos-latest job"
jq -e '.b != null and .c != null' "$FX/job.json" >/dev/null \
  || fail "the macos-latest job needs the check's step and, before it, the bash 3.2 step"
jq -e '.between == []' "$FX/job.json" >/dev/null \
  || fail "a step between the bash 3.2 step and the check's step may change PATH: $(jq -c .between "$FX/job.json")"
jq -e '.envpath | not' "$FX/job.json" >/dev/null || fail "an env: of the workflow, the job or the check's step sets PATH"
jq -r .check "$FX/job.json" > "$FX/check-raw.sh"
if grep -q PATH "$FX/check-raw.sh"; then fail "the check's step changes PATH: $(cat "$FX/check-raw.sh")"; fi

real="$(command -v bash)"
mkdir -p "$FX/sys/bin" "$FX/newer" "$FX/rt"
printf '#!%s\nif [ "${1:-}" = --version ]; then echo "GNU bash, version 3.2.57(1)-release (fake)"; exit 0; fi\nexec %s "$@"\n' \
  "$real" "$real" > "$FX/sys/bin/bash"
printf '#!%s\nif [ "${1:-}" = --version ]; then echo "GNU bash, version 5.2.15(1)-release (newer)"; exit 0; fi\nexec %s "$@"\n' \
  "$real" "$real" > "$FX/newer/bash"
chmod +x "$FX/sys/bin/bash" "$FX/newer/bash"
# step <name> <file>: the step's run from job.json, with /bin/bash the fake.
step() { local s; s="$(jq -r ".$1" "$FX/job.json")"; printf '%s\n' "${s//\/bin\/bash/$FX/sys/bin/bash}" > "$2"; }
step bash32 "$FX/bash32.sh"
step check "$FX/check.sh"
python3 - "$FX/check.sh" "$FX/found" <<'PY' || fail "can't find the line that runs the check"
import re, sys
lines = open(sys.argv[1]).read().split("\n")
pat = re.compile(r"^\s*(bash\s+)?(\./)?\.factory/check\.sh\s+\.\s*$")
hits = [i for i, l in enumerate(lines) if pat.match(l)]
if len(hits) != 1:
    raise SystemExit("lines that run the check: %d" % len(hits))
lines[hits[0]] = 'command -v bash > "%s"' % sys.argv[2]
open(sys.argv[1], "w").write("\n".join(lines))
PY

path="$FX/newer:$PATH"
: > "$FX/github-path"
(cd "$FX" && RUNNER_TEMP="$FX/rt" GITHUB_PATH="$FX/github-path" PATH="$path" \
  "$real" --noprofile --norc -eo pipefail "$FX/bash32.sh") > "$OUT" 2>&1 || fail "the bash 3.2 step failed"
while IFS= read -r d || [ -n "$d" ]; do [ -z "$d" ] || path="$d:$path"; done < "$FX/github-path"
# A folder the runner has and this machine may not, such as /opt/homebrew/bin, is found first on the runner.
[ "${path%%:*}/bash" -ef "$FX/sys/bin/bash" ] || fail "the first folder on PATH for the check's step is ${path%%:*}"
(cd "$FX" && RUNNER_TEMP="$FX/rt" GITHUB_PATH="$FX/github-path-2" PATH="$path" \
  "$real" --noprofile --norc -eo pipefail "$FX/check.sh") > "$OUT" 2>&1 || fail "the check's step failed"
[ -s "$FX/found" ] || fail "the check's step didn't reach the line that runs the check"
found="$(cat "$FX/found")"
[ "$found" -ef "$FX/sys/bin/bash" ] || fail "the check's step finds $found first on PATH, not /bin/bash"
exit 0
