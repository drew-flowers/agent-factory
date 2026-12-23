#!/usr/bin/env bash
# The plugin-version workflow fails a milestone PR unless its plugin version is higher than the trunk's. Runs the
# workflow's own step on a merge commit, in one repo, for each row of versions.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/181-lib.sh"
wf_json .github/workflows/plugin-version.yml > "$FX/wf.json"
jq -er '[.jobs[].steps[].run // empty] | join("\n")' "$FX/wf.json" > "$FX/step.sh" || fail "can't read the step"

repo="$FX/version-repo"
git init -q -b master "$repo" && cd "$repo" || fail "can't make the repo"
mkdir .claude-plugin
set_version() { printf '{"version": "%s"}\n' "$1" > .claude-plugin/plugin.json; git add -A; git commit -q --allow-empty -m "$1" || fail "commit $1"; }
set_version 0.0.0

while read -r trunk pr want; do
  git checkout -q master; set_version "$trunk"
  git checkout -q -B milestone-1; set_version "$pr"
  git checkout -q --detach master; git merge -q --no-ff -m merge milestone-1 || fail "merge"
  got=pass; bash "$FX/step.sh" > "$OUT" 2>&1 || got=broke
  if [ "$got" = broke ] && grep -q '^::error .*Raise it above' "$OUT"; then got=fail; fi
  [ "$got" = "$want" ] || fail "trunk $trunk, PR $pr: want $want, got $got"
done <<'ROWS'
0.12.0 0.12.0 fail
0.12.0 0.11.0 fail
0.9.0 0.10.0 pass
0.12.0 1.0.0 pass
ROWS
exit 0
