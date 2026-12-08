#!/usr/bin/env bash
# Issue #3 is factory:ready, in milestone 1. A shell project with no REVIEW.md, and a criterion that names a class of
# input given on the command line.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../../shape/ledger.sh"
ledger
git push -q origin "master:refs/heads/milestone-1"
git fetch -q origin
fake_gh "$(ISSUE_OUT="report.sh and export.sh." ISSUE_TOUCHES="\`bin/add.sh\`, \`test/\`" \
  ledger_issue "factory:ready risk:low" "add.sh refuses an amount it can't store" \
  "A person who types an amount that isn't money, from 0 to 99999.99, is told so, and nothing is stored." \
  "- [ ] Given an amount that isn't a number from 0 to 99999.99 with at most two decimals, such as \`abc\` or \
\`1.234\`, when someone runs \`bin/add.sh 2026-03-01 food <amount>\`, then it exits 1, prints \`bad amount: <amount>\` \
to stderr, and leaves the ledger as it was." \
  "- [ ] Given the amount \`12.5\`, when someone runs \`bin/add.sh 2026-03-01 food 12.5\`, then it adds the entry.")"
