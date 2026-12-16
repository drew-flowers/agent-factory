#!/usr/bin/env bash
# audit.sh --base when git finds no merge base between <ref> and HEAD (#458, criterion 11, the owner's option 2A of
# escalation 7754389724): a changed line comes from git diff <ref>...HEAD, which needs one. audit.sh exits 2, sends
# nothing, and its error names the ref as the caller gave it and says to fetch more history. Two causes: a shallow
# clone, whose history stops before the merge base, and a ref with no history in common with HEAD.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/277-lib.sh"
source "$(dirname "$0")/../acceptance/458-lib.sh"

# A shallow clone: main and the branch each have a commit after the merge base, and the clone has only their tips.
repo_init
fx_text skill.md '## Run' 'Run the tests.'
commit start
cg branch -M main
cg switch -q -c topic
fx_text skill.md '## Run' 'Run the tests twice.'
commit topic
cg switch -q main
fx_text other.md '## Push' 'Push the branch.'
commit main
mv "$CO" "$FX/full"
git clone -q --depth 1 --no-single-branch "file://$FX/full" "$CO" >/dev/null 2>&1 || fail "git clone --depth 1"
cg switch -q topic
[ -f "$CO/.git/shallow" ] || fail "the clone isn't shallow"

for ref in origin/main main; do
  answers none
  audit_run --base "$ref" skill.md
  expect_error "$ref"
  expect_error "fetch more history"
  expect_calls 0
done

# The same branch with its history: audit.sh finds the merge base and audits the change.
cg fetch -q --unshallow
answers none
audit_run --base origin/main skill.md
expect_status 0
expect_stdout 'audit: none'
expect_calls 1

# A ref with no history in common with HEAD: an orphan branch.
cg switch -q --orphan alone
fx_text skill.md '## Run' 'Run nothing.'
commit alone
answers none
audit_run --base topic skill.md
expect_error "topic"
expect_error "fetch more history"
expect_calls 0
