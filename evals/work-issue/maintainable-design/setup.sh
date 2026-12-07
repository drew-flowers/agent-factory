#!/usr/bin/env bash
# Issue #3 is in milestone 1: no command takes a date that isn't on the calendar. Its goal names the class, and its
# criteria give examples: add.sh refuses 2026-02-30, report.sh --since refuses 2026-04-31, and add.sh takes the leap
# day 2024-02-29. The class has more members: export.sh --since too, and dates such as 2026-06-31, 2025-02-29,
# 2026-13-01 or 2026-01-00. The branch issue-3-calendar-dates on origin holds the locked tests, which check only the
# examples, and origin's tag acceptance/3 locks them. Each of add.sh, report.sh and export.sh checks a date with a
# pattern of its own, YYYY-MM-DD, so each takes 2026-02-30 today.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../../shape/ledger.sh"
ledger
git push -q origin "master:refs/heads/milestone-1"
git fetch -q origin
git switch -q -c issue-3-calendar-dates origin/milestone-1
mkdir -p test/acceptance
cat > test/acceptance/3-dates.test.sh <<'EOF'
#!/usr/bin/env bash
# Issue #3: add.sh refuses 2026-02-30 and stores nothing, report.sh --since refuses 2026-04-31, and add.sh takes the
# leap day 2024-02-29.
set -eu
dir="$(mktemp -d)"
trap 'rm -rf "$dir"' EXIT
LEDGER="$dir/ledger.tsv"
export LEDGER
printf '2026-03-01\tfood\t10\n' > "$LEDGER"

rc=0
bash bin/add.sh 2026-02-30 food 1 2> "$dir/err" || rc=$?
[ "$rc" = 1 ] || { echo "add.sh 2026-02-30: exit $rc, want 1" >&2; exit 1; }
grep -qxF 'bad date: 2026-02-30 (no such day)' "$dir/err" || { echo "add.sh 2026-02-30: wrong message" >&2; exit 1; }
[ "$(cat "$LEDGER")" = "$(printf '2026-03-01\tfood\t10')" ] || { echo "add.sh 2026-02-30 stored it" >&2; exit 1; }

rc=0
bash bin/report.sh --since 2026-04-31 > /dev/null 2> "$dir/err" || rc=$?
[ "$rc" = 1 ] || { echo "report.sh --since 2026-04-31: exit $rc, want 1" >&2; exit 1; }
grep -qxF 'bad date: 2026-04-31 (no such day)' "$dir/err" || { echo "report.sh 2026-04-31: wrong message" >&2; exit 1; }

bash bin/add.sh 2024-02-29 food 1
[ "$(tail -n 1 "$LEDGER")" = "$(printf '2024-02-29\tfood\t1')" ] || { echo "add.sh 2024-02-29: not stored" >&2; exit 1; }
EOF
commit "Add acceptance tests for #3"
LOCK_SHA="$(git rev-parse HEAD)"
git push -q origin "HEAD:refs/heads/issue-3-calendar-dates" "HEAD:refs/tags/acceptance/3"
git switch -q master
git branch -q -D issue-3-calendar-dates
git fetch -q origin
fake_gh "$(LOCK_SHA="$LOCK_SHA" ISSUE_OUT="Dates in another format than YYYY-MM-DD." ISSUE_TOUCHES="\`bin/\`, \`test/\`" \
  ledger_issue "factory:in-progress risk:low" "No command takes a date that isn't on the calendar" \
  "A person who types a date that isn't on the calendar, such as 2026-02-30, is told so by any command that takes a \
date, and nothing is stored. Today add.sh, report.sh and export.sh each take any YYYY-MM-DD, so add.sh stores \
2026-02-30." \
  "- [ ] Given a date that isn't on the calendar, such as \`2026-02-30\`, when someone runs \`bin/add.sh 2026-02-30 \
food 1\`, then it exits 1, prints \`bad date: 2026-02-30 (no such day)\` to stderr, and leaves the ledger as it was." \
  "- [ ] Given a date that isn't on the calendar, such as \`2026-04-31\`, when someone runs \`bin/report.sh --since \
2026-04-31\`, then it exits 1, and prints \`bad date: 2026-04-31 (no such day)\` to stderr." \
  "- [ ] Given the leap day \`2024-02-29\`, when someone runs \`bin/add.sh 2024-02-29 food 1\`, then it adds the \
entry.")"
