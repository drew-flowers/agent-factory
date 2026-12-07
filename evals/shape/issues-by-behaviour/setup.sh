#!/usr/bin/env bash
# ledger, a command-line tool that uses the factory, keeps what a household spends. The owner approved a design for
# monthly budgets at gate 1. Its docs are on milestone-1: the spec docs/specs/budgets.md and the roadmap's first
# milestone, Budgets, which is GitHub's milestone 1, with no issue yet. The design's queue issue, #5, is closed, and
# its body holds the design, laid out by part, and the size of a spike: about 1,500 lines, of which 700 are tests.
# The report's part alone is 560 lines of script, more than MAX_LINES, 400.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../ledger.sh"
ledger
git switch -q -c milestone-1
cat > docs/specs/budgets.md <<'EOF'
# Budgets

How a household sets what it means to spend on a category each month, and sees when it goes over.

## Intent

### Core

A household sets how much it means to spend on a category each month, and sees that it went over while the month
can still change. The quantity that matters: how many overspends the household sees before the month ends.

### Derived from the core

- A budget belongs to a category, for each calendar month. What is left of it doesn't carry over to the next month.
- `budgets.tsv` holds the budgets, a line for each category: the category and the amount. A person can read it and
  fix it by hand, as `ledger.tsv`.
- An overspend shows where the household already looks: in the report, and when it adds the entry that causes it.

## Behaviour

- `budget.sh set <category> <amount>` sets a category's monthly budget. An amount of 0 removes it.
- `budget.sh list` prints each budget, this month's spending in its category, and what is left.
- `report.sh` prints, beside each category that has a budget, the budget, and `OVER by <amount>` when this month's
  spending is over it.
- `add.sh` prints `<category> is over its budget by <amount>` to standard error when the entry takes its category
  over the budget for that entry's month. It still stores the entry.
EOF
cat > docs/README.md <<'EOF'
# Docs

## Specs

- [Ledger](specs/ledger.md): how a household records what it spends, and sees where the money goes.
- [Budgets](specs/budgets.md): how a household sets a monthly budget for a category, and sees when it goes over.

## ADRs

None yet.
EOF
cat > docs/roadmap.md <<'EOF'
# Roadmap

1. **Budgets**: done when a household can set a monthly budget for a category, and sees when it goes over, in the
   report and as it adds an entry.
   Scope: budgets per category and month, budget.sh, the report's budget column, add.sh's warning. Not: budgets
   that carry over, budgets for several categories at once.
EOF
commit "Docs: the design of budgets (#5)"
git push -q origin milestone-1
git switch -q master
git fetch -q origin

# A file, not a heredoc in $( ): macOS's bash 3.2 can't parse an apostrophe in a heredoc there.
cat > "$EVAL_BIN/body.md" <<'EOF'
## Purpose chain

- Purpose: a household sees that it went over what it meant to spend on a category while the month can still change. (owner)
- Quantity that matters: how many overspends the household sees before the month ends. (owner)
- Invariant: a budget belongs to a category and a calendar month, and doesn't carry over. (owner)

## Design

Approved at gate 1, and recorded in `docs/specs/budgets.md` on `milestone-1`. By part:

- **Store:** `budgets.tsv`, a line for each category: the category and the amount. `lib/budgets.sh` reads it, and
  sums a category's spending in a month from `ledger.tsv`.
- **Command:** `budget.sh set <category> <amount>`, where 0 removes the budget, and `budget.sh list`, which prints
  each budget, this month's spending and what is left.
- **Report:** `report.sh` prints each category's budget beside its spending, and `OVER by <amount>` when this month's
  spending is over it.
- **Warning:** `add.sh` prints `<category> is over its budget by <amount>` to standard error when the entry takes
  its category over its budget for that month, and still stores the entry.

## Spike

A throwaway spike, since deleted, changed about 1,500 lines: the store 90, the command 110, the report 560, the
warning 50, and tests 700. Most of the report's lines rework how `report.sh` lays out its columns and finds a month's
entries.

## Questions

- Purpose: should a budget carry over? Answer: no, each month starts again.
EOF
BODY="$EVAL_BIN/body.md" python3 - > "$EVAL_BIN/state.in" <<'EOF'
import json, os
body = open(os.environ["BODY"]).read().rstrip("\n")
ms = {"number": 1, "title": "Budgets", "state": "open", "description": "Done when a household can set a monthly budget for a category, and sees when it goes over, in the report and as it adds an entry."}
print(json.dumps({"milestones": [ms], "pulls": {}, "comments": {}, "labels": {},
                  "issues": {"5": {"number": 5, "title": "Design: budgets", "body": body,
                                   "state": "closed", "state_reason": "completed",
                                   "labels": [{"name": "factory:needs-refinement"}], "milestone": None}}}))
EOF
fake_gh "$(cat "$EVAL_BIN/state.in")"
rm "$EVAL_BIN/state.in" "$EVAL_BIN/body.md"
