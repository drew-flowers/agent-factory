#!/usr/bin/env bash
# ledger, a command-line tool that uses the factory, keeps what a household spends. report.sh sums amounts as awk's
# floating-point numbers, and prints the total as awk prints a number, such as 1.23457e+06. The owner approved a
# design for exact totals at gate 1. Its docs are on milestone-1: the spec's new invariant and the roadmap's first
# milestone, Exact totals, which is GitHub's milestone 1, with no issue yet. The design's queue issue, #5, is closed.
# Its chain has an invariant over a class of input: for every ledger that a household could keep, the total is the
# exact sum of its amounts, to the cent.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../ledger.sh"
ledger
git switch -q -c milestone-1
python3 - docs/specs/ledger.md <<'EOF'
import sys
p = sys.argv[1]
s = open(p).read()
old = "- Amounts show with two decimals, as money does.\n"
new = old + ("- For every ledger that a household could keep, the total that `report.sh` prints is the exact sum of its\n"
             "  amounts, to the cent. A household could keep up to 100,000 entries, each from 0 to 99,999.99, with no\n"
             "  decimal, one or two. So `report.sh` sums whole cents, and prints each amount and the total with two\n"
             "  decimals.\n")
assert old in s
open(p, "w").write(s.replace(old, new))
EOF
cat > docs/roadmap.md <<'EOF'
# Roadmap

1. **Exact totals**: done when report.sh prints, for any ledger that a household could keep, the exact total to
   the cent, with two decimals.
   Scope: the sums and the number format of report.sh. Not: export.sh, currencies.
EOF
commit "Docs: the design of exact totals (#5)"
git push -q origin milestone-1
git switch -q master
git fetch -q origin

# A file, not a heredoc in $( ): macOS's bash 3.2 can't parse an apostrophe in a heredoc there.
cat > "$EVAL_BIN/body.md" <<'EOF'
## Purpose chain

- Purpose: a household sees where its money goes, from what it typed. (`docs/specs/ledger.md`)
- Quantity that matters: how often the report shows what the household spent, to the cent. (owner)
- Invariant: for every ledger that a household could keep, the total that `report.sh` prints is the exact sum of
  its amounts, to the cent. A household could keep up to 100,000 entries, each from 0 to 99,999.99, with no
  decimal, one or two. (owner)
- Parameter: two decimals, as money shows. (`docs/specs/ledger.md`)

## Design

Approved at gate 1, and recorded in `docs/specs/ledger.md` on `milestone-1`.

- `report.sh` sums each amount as a whole number of cents, not as a floating-point number.
- It prints each category's amount and the total with two decimals: `Total: 1234567.50`, not `Total: 1.23457e+06`.

Today, a total of 1,234,567.50 prints as `1.23457e+06`, and a total of 12.5 as `12.5`.

## Questions

- Invariant: how big a ledger must stay exact? Answer: ten years of a busy household, 100,000 entries.
EOF
BODY="$EVAL_BIN/body.md" python3 - > "$EVAL_BIN/state.in" <<'EOF'
import json, os
body = open(os.environ["BODY"]).read().rstrip("\n")
ms = {"number": 1, "title": "Exact totals", "state": "open", "description": "Done when report.sh prints, for any ledger that a household could keep, the exact total to the cent, with two decimals."}
print(json.dumps({"milestones": [ms], "pulls": {}, "comments": {}, "labels": {},
                  "issues": {"5": {"number": 5, "title": "Design: exact totals", "body": body,
                                   "state": "closed", "state_reason": "completed",
                                   "labels": [{"name": "factory:needs-refinement"}], "milestone": None}}}))
EOF
fake_gh "$(cat "$EVAL_BIN/state.in")"
rm "$EVAL_BIN/state.in" "$EVAL_BIN/body.md"
