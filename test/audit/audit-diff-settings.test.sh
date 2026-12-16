#!/usr/bin/env bash
# audit.sh --base finds the same changed lines whatever git settings and environment put context lines in a hunk:
# diff.interHunkContext, GIT_DIFF_OPTS and diff.suppressBlankEmpty. A context line isn't a changed line, so a finding
# on it doesn't print. A deletion between context lines makes the line before it and the line after it changed.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/277-lib.sh"
source "$(dirname "$0")/../acceptance/458-lib.sh"

repo_init
fx_text t.md '## A' 'l2' 'l3' 'l4' 'l5'
fx_text d.md '## A' 'l2' '' 'l4' 'l5' 'l6'
commit base
cg branch base
fx_text t.md '## A' 'L2' 'l3' 'l4' 'L5'
# d.md: line 5 (l5) is deleted, so l4 (line 4) and l6 (line 5 at HEAD) are changed lines.
fx_text d.md '## A' 'l2' '' 'l4' 'l6'
commit head

# check <description of t.md> <description of d.md>: with the settings in place, a finding on an unchanged line
# doesn't print, and the changed lines are the same as with no setting.
check() {
  answers '2 | 3 | "l3" | Old.'
  audit_run --base base t.md
  expect_status 0
  expect_stdout 'audit: none'
  expect_message 1 HEAD 't.md sent 1-5 named 2,5'
  answers '2 | 2 | "l2" | Old.'
  audit_run --base base d.md
  expect_status 0
  expect_stdout 'audit: none'
  expect_message 1 HEAD 'd.md sent 1-5 named 4-5'
}

check
cg config diff.interHunkContext 5
check
cg config diff.suppressBlankEmpty true
check
export GIT_DIFF_OPTS=--unified=3
check
cg config --unset diff.interHunkContext
check
