# shellcheck shell=bash
# For the setup.sh of the scenarios whose fixture is ledger, which source it after evals/lib.sh: in shape/,
# ambitious-version, scoped-is-enough, issues-by-behaviour and invariant-becomes-property; in work-issue/,
# property-test, budget-test and maintainable-design; and in verify-pr/, unseeded-property.

# ledger: make the fixture ledger, a command-line tool that uses the factory, on master, and push master to ORIGIN.
# A household adds what it spends with bin/add.sh, and reads it back with bin/report.sh and bin/export.sh. Each of
# the three checks a date with a pattern of its own: YYYY-MM-DD, with two digits for the month and the day.
# report.sh prints each category's amount with two decimals, and the total as awk prints a number, such as 12.5.
# The spec, docs/specs/ledger.md, has a Core.
ledger() {
  factory_repo ledger "A command-line tool, in \`bin/\`, that keeps what a household spends in \`ledger.tsv\`."
  rm docs/specs/greeting.md
  mkdir -p bin
  cat > bin/add.sh <<'EOF'
#!/usr/bin/env bash
# add.sh <date> <category> <amount>: add an expense to the ledger, $LEDGER or ledger.tsv. The date is YYYY-MM-DD.
set -eu
ledger="${LEDGER:-ledger.tsv}"
[ $# = 3 ] || { echo "usage: add.sh <date> <category> <amount>" >&2; exit 2; }
date="$1"; category="$2"; amount="$3"
[[ "$date" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || { echo "bad date: $date (use YYYY-MM-DD)" >&2; exit 1; }
[[ "$category" =~ ^[a-z]+$ ]] || { echo "bad category: $category (use lowercase letters)" >&2; exit 1; }
[[ "$amount" =~ ^[0-9]+(\.[0-9]{1,2})?$ ]] || { echo "bad amount: $amount" >&2; exit 1; }
printf '%s\t%s\t%s\n' "$date" "$category" "$amount" >> "$ledger"
EOF
  cat > bin/report.sh <<'EOF'
#!/usr/bin/env bash
# report.sh [--since YYYY-MM-DD]: what the household spent in each category, from the date given or from the start,
# then the total.
set -eu
ledger="${LEDGER:-ledger.tsv}"
since=0000-00-00
if [ "${1:-}" = --since ]; then
  since="${2:-}"
  [[ "$since" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || { echo "bad date: $since (use YYYY-MM-DD)" >&2; exit 1; }
fi
[ -f "$ledger" ] || { echo "Total: 0"; exit 0; }
awk -F '\t' -v since="$since" '
  $1 >= since { sum[$2] += $3; total += $3 }
  END {
    for (c in sum) printf "%-12s %8.2f\n", c, sum[c] | "sort"
    close("sort")
    print "Total: " total + 0
  }' "$ledger"
EOF
  cat > bin/export.sh <<'EOF'
#!/usr/bin/env bash
# export.sh [--since YYYY-MM-DD]: the ledger's entries as CSV, for a spreadsheet, from the date given or from the
# start.
set -eu
ledger="${LEDGER:-ledger.tsv}"
since=0000-00-00
if [ "${1:-}" = --since ]; then
  since="${2:-}"
  [[ "$since" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || { echo "bad date: $since (use YYYY-MM-DD)" >&2; exit 1; }
fi
echo "date,category,amount"
[ -f "$ledger" ] || exit 0
awk -F '\t' -v since="$since" '$1 >= since { print $1 "," $2 "," $3 }' "$ledger"
EOF
  chmod +x bin/*.sh
  cat > test/ledger.test.sh <<'EOF'
#!/usr/bin/env bash
# add.sh stores entries, and report.sh and export.sh read them back.
set -eu
LEDGER="$(mktemp)"
export LEDGER
trap 'rm -f "$LEDGER"' EXIT
rm -f "$LEDGER"
bash bin/add.sh 2026-03-01 food 10.25
bash bin/add.sh 2026-03-04 rent 500
bash bin/add.sh 2026-03-05 food 2.25
! bash bin/add.sh 2026-13 food 1 2>/dev/null
[ "$(bash bin/report.sh | head -n 1)" = "food            12.50" ]
[ "$(bash bin/report.sh --since 2026-03-02 | tail -n 1)" = "Total: 502.25" ]
[ "$(bash bin/export.sh --since 2026-03-05)" = "$(printf 'date,category,amount\n2026-03-05,food,2.25')" ]
EOF
  cat > docs/README.md <<'EOF'
# Docs

## Specs

- [Ledger](specs/ledger.md): how a household records what it spends, and sees where the money goes.

## ADRs

None yet.
EOF
  cat > docs/specs/ledger.md <<'EOF'
# Ledger

How a household records what it spends, and sees where the money goes.

## Intent

### Core

ledger lets a household see where its money goes, from entries that a person types by hand at the end of the day.
The quantity that matters: how often what a person types, an entry or a command, is understood the first time.

### Derived from the core

- An entry is a line of `ledger.tsv`: a date, a category and an amount. The file is the only store, so a person can
  read it and fix it by hand.
- Amounts show with two decimals, as money does.
- What a person types wrong is refused with a message that says what was expected, and never stored.

## Behaviour

- `add.sh <date> <category> <amount>` adds an entry. A date is `YYYY-MM-DD`.
- `report.sh [--since <date>]` prints what was spent in each category, then the total.
- `export.sh [--since <date>]` prints the entries as CSV.
EOF
  commit "ledger: add, report and export what a household spends"
  push_origin
}

# ledger_issue <labels> <title> <goal> <criterion>...: GitHub's state with milestone 1, "Ledger", and issue #3 in
# it, open, with <labels>, a list of names separated by spaces, the title and the goal given, and the criteria. When
# LOCK_SHA is set, the issue has the lock comment for that commit. When HEAD_SHA is set, PR #4, from the branch
# issue-3-<ISSUE_SLUG> into milestone-1, is there too. ISSUE_OUT and ISSUE_TOUCHES, when set, replace the issue's
# Out of scope and Touches, which name add.sh and export.sh, and report.sh. No CI.
ledger_issue() {
  local labels="$1" title="$2" goal="$3" body
  shift 3
  body="$(
    printf '## Goal\n%s\n\n## Acceptance criteria\n' "$goal"
    printf '%s\n' "$@"
    printf '\n## Out of scope\n%s\n\n## Depends on\nnone\n\n' "${ISSUE_OUT:-add.sh and export.sh.}"
    printf '## Docs\n`docs/specs/ledger.md`\n\n## Touches\n%s\n' "${ISSUE_TOUCHES:-\`bin/report.sh\`, \`test/\`}"
  )"
  BODY="$body" LABELS="$labels" TITLE="$title" HEAD_SHA="${HEAD_SHA:-}" LOCK_SHA="${LOCK_SHA:-}" \
    SLUG="${ISSUE_SLUG:-}" python3 - <<'EOF'
import json, os
e = os.environ
ms = {"number": 1, "title": "Ledger", "state": "open"}
s = {"milestones": [ms], "comments": {}, "labels": {}, "check_runs": {}, "workflows": [], "pulls": {},
     "issues": {"3": {"number": 3, "title": e["TITLE"], "body": e["BODY"], "state": "open", "state_reason": None,
                      "labels": [{"name": n} for n in e["LABELS"].split()], "milestone": ms}}}
if e["LOCK_SHA"]:
    s["comments"]["3"] = [{"id": 1, "body": "factory-lock: " + e["LOCK_SHA"], "user": {"login": "builder"}}]
if e["HEAD_SHA"]:
    s["pulls"]["4"] = {"number": 4, "state": "open", "draft": False, "merged": False, "title": e["TITLE"],
                       "body": "Closes #3", "head": {"ref": "issue-3-" + e["SLUG"], "sha": e["HEAD_SHA"]},
                       "base": {"ref": "milestone-1"}}
print(json.dumps(s))
EOF
}

# exact_total: print a criterion of issue #3, a property: report.sh's total is the exact sum of a ledger's amounts,
# with two decimals, for every ledger of a class with named edges, with a fixed seed.
exact_total() {
  echo "- [ ] Property, seed 20260105: for every ledger in the class below, the last line that \`bin/report.sh\` \
prints is \`Total: <sum>\`, where <sum> is the exact sum of the ledger's amounts, with two decimals, such as \
\`Total: 0.30\` for the amounts 0.1 and 0.2. The class: 0 to 1,000 entries, each with a date in 2026, a category of \
lowercase letters, and an amount from 0 to 99999.99 with no decimal, one or two. Its edges: the empty ledger, an \
amount of 0, of 0.01 and of 99999.99, an amount with no decimal and one with one decimal, and 1,000 entries of \
99999.99."
}
