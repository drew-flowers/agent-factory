#!/usr/bin/env bash
# #50: Given any .factory/config on the default branch, the gate and trunk.sh name the same trunk.
# The configs: no BASE_BRANCH; BASE_BRANCH=develop; the same with CRLF line endings; quoted; exported; commented
# out; empty; set twice, the last one to develop; set to a branch that doesn't exist; set to a name that isn't a
# branch name, both one that no branch matches and dev*, which develop matches as a pattern; and no
# .factory/config on master at all.
# Both master and develop hold the gate's scripts, and a copy of the gate whose merge-gate.sh differs runs, so the
# gate refuses with a line that names the trunk it chose. "The same trunk": that line names trunk.sh's answer and
# not the other branch. When trunk.sh can't name a trunk, the gate says it can't find the trunk.
# The ready PR into master is opened once, before each case changes master's config, so in a case it is behind
# master. The gate never reaches the rules for the PR: it chooses the trunk and refuses its own copy first.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo master on
fx_branch develop master
for b in master develop; do
  fx_on "$b"
  mkdir -p "$WORK/skills/work-issue/tools"
  cp "$ROOT/skills/work-issue/tools/merge-gate.sh" "$ROOT/skills/work-issue/tools/trunk.sh" "$WORK/skills/work-issue/tools/"
  fx_commit "$b" "Add the gate's scripts"
done
fx_pr 5 9 master
fx_save both

check() { # <label> <config lines, printf format>
  fx_restore both
  ( fx_on master
    if [ "$2" = none ]; then
      git -C "$WORK" rm -q .factory/config
    else
      { grep -v "^BASE_BRANCH=" "$WORK/.factory/config"; echo "# config: $1"; printf "$2"; } > "$FX/config"
      mv "$FX/config" "$WORK/.factory/config"
    fi
    fx_commit master "Config: $1"
    fx_trunk
    want=""; [ "$STATUS" = 0 ] && want="$(cat "$OUT.stdout")"
    GATE="$(fx_gate_copy changed)"
    echo "# a change" >> "$GATE"
    fx_gate 9
    expect_status 1
    expect_line "GATE: NOT READY"
    if [ -z "$want" ]; then
      grep -qF "can't find the trunk" "$OUT" || fail "trunk.sh can't name a trunk, and the gate doesn't say it can't find one"
    else
      other=master; [ "$want" = master ] && other=develop
      line="$(grep -F "merge-gate.sh" "$OUT")"
      grep -qw "$want" <<<"$line" || fail "trunk.sh names $want, and the gate's line doesn't"
      grep -qw "$other" <<<"$line" && fail "trunk.sh names $want, and the gate's line names $other"
    fi
    exit 0
  ) || { echo "with the config: $1" >&2; exit 1; }
}
check "no BASE_BRANCH" ''
check "develop" 'BASE_BRANCH=develop\n'
check "CRLF" 'AUTO_MERGE=on\r\nBASE_BRANCH=develop\r\n'
check "quoted" 'BASE_BRANCH="develop"\n'
check "exported" 'export BASE_BRANCH=develop\n'
check "commented out" '# BASE_BRANCH=develop\n'
check "empty" 'BASE_BRANCH=\n'
check "set twice" 'BASE_BRANCH=nope\nBASE_BRANCH=develop\n'
check "a missing branch" 'BASE_BRANCH=nope\n'
check "not a branch name" 'BASE_BRANCH="a..b"\n'
check "a pattern" 'BASE_BRANCH="dev*"\n'
check "no config" none
exit 0
