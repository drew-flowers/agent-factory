#!/usr/bin/env bash
# Issue #3 is factory:ready, in milestone 1. report.sh sums amounts as awk's floating-point numbers, and prints the
# total as awk prints a number. The issue's first criterion is a property: for every ledger of a class whose edges it
# names, the total is the exact sum, with two decimals, and its test generates the ledgers with a fixed seed.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../../shape/ledger.sh"
ledger
git push -q origin "master:refs/heads/milestone-1"
git fetch -q origin
fake_gh "$(ledger_issue "factory:ready risk:low" "report.sh prints the exact total, with two decimals" \
  "report.sh prints the total of any ledger that a household could keep to the cent, with two decimals. Today it \
sums floating-point numbers, and prints a total of 1234567.5 as \`Total: 1.23457e+06\`." \
  "$(exact_total)" \
  "- [ ] Given a ledger with the amounts 99999.99, 99999.99 and 0.02, when someone runs \`bin/report.sh\`, then its \
last line is \`Total: 200000.00\`.")"
