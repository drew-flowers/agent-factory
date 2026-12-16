#!/usr/bin/env bash
# audit.sh --base on symlinks, which the #458 tests don't cover. A file is a regular file in the tree of a commit,
# so a symlink at HEAD isn't a file at HEAD: audit.sh exits 2, names the path and sends nothing, in place of
# sending the link's target path as the text. A path that is a symlink at the base and a file at HEAD isn't at the
# base, so each of its lines is a changed line.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/277-lib.sh"
source "$(dirname "$0")/../acceptance/458-lib.sh"

repo_init
fx_text real.md '## Run' 'Run the tests.'
ln -s real.md "$CO/was-link.md"
commit base
cg branch base
mkdir -p "$CO/skills/x"
ln -s ../../real.md "$CO/skills/x/SKILL.md"
rm "$CO/was-link.md"
fx_text was-link.md '## Push' 'Push the branch.'
commit head

for f in skills/x/SKILL.md "$CO/skills/x/SKILL.md"; do
  answers none
  audit_run --base base "$f"
  expect_error "$f"
  expect_calls 0
done

answers none
audit_run --base base was-link.md
expect_status 0
expect_stdout 'audit: none'
expect_calls 1
expect_message 1 HEAD 'was-link.md sent 1-2 named 1-2'
