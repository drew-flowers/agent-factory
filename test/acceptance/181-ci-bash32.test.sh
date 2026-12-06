#!/usr/bin/env bash
# #181: In check.yml's macos-latest job, the step that checks for bash 3.2 puts a bash that is /bin/bash first on
# PATH for the later steps, ahead of any newer bash the runner has, and fails unless that bash is 3.2.
# "The step": the one, before the check's step, whose run says "bash --version" and "3.2". It runs as GitHub runs it,
# with bash -eo pipefail, RUNNER_TEMP and GITHUB_PATH, in which each line is a folder that later steps find first on
# PATH. /bin/bash here is a fake that says the version the case gives, so the step's text names /bin/bash, and the
# test runs it with the fake's path in its place. A newer bash, 5.2, is first on PATH when the step starts.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/181-lib.sh"
wf_json "$CHECK_WORKFLOW" > "$FX/workflow.json"
jq -r "$CI_JQ"'
  [.jobs[]? | select(type == "object" and .["runs-on"] == "macos-latest") | (.steps // []) as $s
   | ([range(0; $s | length) | select($s[.] | type == "object" and runs_check)] | first // 0) as $c
   | $s[0:$c][] | select(type == "object" and ((.run // "") | type == "string"
       and test("bash --version") and test("3[.]2")))]
  | if length == 1 then .[0].run else error("steps: \(length)") end' "$FX/workflow.json" > "$FX/step.sh" 2>/dev/null \
  || fail "the macos-latest job needs one step before the check that says bash --version and 3.2"
grep -qF /bin/bash "$FX/step.sh" || fail "the step doesn't name /bin/bash"
real="$(command -v bash)"
mkdir -p "$FX/sys/bin" "$FX/newer"
printf '#!%s\nif [ "${1:-}" = --version ]; then printf "GNU bash, version %%s-release (fake)\\n" "$FAKE_BASH_VERSION"; exit 0; fi\nexec %s "$@"\n' \
  "$real" "$real" > "$FX/sys/bin/bash"
printf '#!%s\nif [ "${1:-}" = --version ]; then echo "GNU bash, version 5.2.15(1)-release (newer)"; exit 0; fi\nexec %s "$@"\n' \
  "$real" "$real" > "$FX/newer/bash"
chmod +x "$FX/sys/bin/bash" "$FX/newer/bash"
step="$(cat "$FX/step.sh")"
printf '%s\n' "${step//\/bin\/bash/$FX/sys/bin/bash}" > "$FX/step.sh"

# run_step <version>: run the step with /bin/bash at <version>. Sets STATUS; the output is in $OUT.
run_step() {
  rm -rf "$FX/rt"; mkdir -p "$FX/rt"; : > "$FX/github-path"
  STATUS=0
  (cd "$FX" && FAKE_BASH_VERSION="$1" RUNNER_TEMP="$FX/rt" GITHUB_PATH="$FX/github-path" PATH="$FX/newer:$PATH" \
    "$real" --noprofile --norc -eo pipefail "$FX/step.sh") > "$OUT" 2>&1 || STATUS=$?
}

run_step 3.2.57
expect_status 0
n="$(grep -c . "$FX/github-path")"
[ "$n" = 1 ] || fail "expected the step to add one folder to GITHUB_PATH, got $n: $(cat "$FX/github-path")"
dir="$(cat "$FX/github-path")"
[ "$dir/bash" -ef "$FX/sys/bin/bash" ] || fail "the folder the step adds to PATH, $dir, has no bash that is /bin/bash"
v="$(PATH="$dir:$FX/newer:$PATH" FAKE_BASH_VERSION=3.2.57 bash --version | head -n 1)"
case "$v" in *"version 3.2.57"*) ;; *) fail "with that folder first on PATH, bash says: $v" ;; esac

for other in 5.2.15 4.4.23 3.1.0 13.2.0; do
  run_step "$other"
  [ "$STATUS" != 0 ] || fail "the step passed with /bin/bash at version $other"
done
exit 0
