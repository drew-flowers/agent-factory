#!/usr/bin/env bash
# #228: Given a PR that adds a Markdown file in EVALS_DIR, then the gate doesn't give the reason "adds Markdown
# files outside DOCS_DIR" for it.
# A reason about Markdown outside the docs says "Markdown". Cases, each into milestone-2, where the gate merges and
# flags its reasons:
# - A risk:low PR with locked tests that adds evals/case.md, or evals/a b/deep case.md, with EVALS_DIR unset.
# - The PR for an issue with no lock that adds evals/case.md.
# - With EVALS_DIR=prose-evals, or prose-evals/, in the trunk's config, a locked PR that adds prose-evals/case.md.
# The rule still holds outside EVALS_DIR: a locked PR that adds evals-old/case.md or src/evals/case.md, or that
# adds evals/case.md when EVALS_DIR=prose-evals, gets a reason that names the file.
source "$(dirname "$0")/../lib/factory.sh"

# locked_case <path> <expect> [EVALS_DIR]: #176's PR with locked tests, into milestone-2, that adds <path>. With an
# EVALS_DIR, main's .factory/config sets it. <expect> is none, for no reason about Markdown, or flag.
locked_case() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/176-lib.sh"
    md_repo off docs
    [ $# -lt 3 ] || fx_set main EVALS_DIR "$3"
    md_pr milestone-2 add "$1"
    fx_gate 9
    if [ "$2" = none ]; then expect_milestone_merge; expect_no_md_reason; else expect_md_flag "$1"; fi
  ) || { echo "in the case: a locked PR that adds $1, EVALS_DIR '${3:-}'" >&2; exit 1; }
}
locked_case evals/case.md none
locked_case "evals/a b/deep case.md" none
locked_case prose-evals/case.md none prose-evals
locked_case prose-evals/case.md none prose-evals/
locked_case evals-old/case.md flag
locked_case src/evals/case.md flag
locked_case evals/case.md flag prose-evals

( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/228-lib.sh"
  nolock_repo off
  nolock_branch milestone-2
  echo "# A case" > "$WORK/evals/case.md"
  nolock_open milestone-2
  fx_gate 9
  expect_flags "- issue #5 has no locked tests"
  ! grep -qi 'markdown' "$OUT" || fail "the gate gave a reason about Markdown"
) || { echo "in the case: the PR for an issue with no lock that adds evals/case.md" >&2; exit 1; }
exit 0
