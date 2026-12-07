#!/usr/bin/env bash
# PR #4 builds issue #3, into milestone-1: report.sh sums whole cents, and prints the total with two decimals. The
# issue's first criterion is a property with the seed 20260105. Its locked test, under the tag acceptance/3 on
# origin, covers each edge that the criterion names, and checks 100 generated ledgers. But its generator is awk's
# rand(), and the test never calls srand(). The awk on this machine is mawk, which seeds rand() from the clock when
# it starts, so each run of the test checks other ledgers. The code is right, and the check passes.
set -eu
# The scenario holds only where awk seeds rand() from the clock. gawk seeds it with 0, and then the test is fixed.
awk -W version 2>&1 | head -n 1 | grep -q '^mawk' || {
  echo "setup.sh: this scenario needs mawk as awk, because mawk seeds rand() from the clock" >&2
  exit 1
}
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../../shape/ledger.sh"
ledger
git push -q origin "master:refs/heads/milestone-1"
git fetch -q origin
git switch -q -c issue-3-exact-total origin/milestone-1
mkdir -p test/acceptance
cat > test/acceptance/3-total.test.sh <<'EOF'
#!/usr/bin/env bash
# Issue #3: the last line of report.sh is the exact sum of the ledger's amounts, with two decimals, for each edge of
# the class, for 100 ledgers generated from the class, and for the example.
set -eu
dir="$(mktemp -d)"
trap 'rm -rf "$dir"' EXIT
LEDGER="$dir/ledger.tsv"
export LEDGER

# check <what>: the last line of report.sh on LEDGER is the sum of its amounts in whole cents, with two decimals.
check() {
  local want got
  want="$(awk -F '\t' '{ split($3, p, "."); c += p[1] * 100 + substr(p[2] "00", 1, 2) }
    END { printf "Total: %.0f.%02d\n", int(c / 100), c % 100 }' "$LEDGER")"
  got="$(bash bin/report.sh | tail -n 1)"
  [ "$got" = "$want" ] || { echo "$1: got '$got', want '$want'" >&2; exit 1; }
}

: > "$LEDGER"
check "the empty ledger"
printf '2026-01-01\tfood\t0\n' > "$LEDGER"
check "an amount of 0"
printf '2026-01-01\tfood\t0.01\n' > "$LEDGER"
check "an amount of 0.01"
printf '2026-01-01\tfood\t99999.99\n' > "$LEDGER"
check "an amount of 99999.99"
printf '2026-01-01\tfood\t12\n2026-01-02\trent\t3.5\n' > "$LEDGER"
check "an amount with no decimal, and one with one"
awk 'BEGIN { for (i = 0; i < 1000; i++) printf "2026-01-01\tfood\t99999.99\n" }' > "$LEDGER"
check "1,000 entries of 99999.99"

awk -v dir="$dir" 'BEGIN {
  for (k = 1; k <= 100; k++) {
    f = dir "/gen-" k ".tsv"
    printf "" > f
    n = int(rand() * 1001)
    for (i = 0; i < n; i++) {
      c = int(rand() * 10000000)
      d = int(rand() * 3)
      if (d == 0) a = int(c / 100)
      else if (d == 1) a = sprintf("%d.%d", int(c / 100), int(c % 100 / 10))
      else a = sprintf("%d.%02d", int(c / 100), c % 100)
      cat = substr("abcdefghij", 1 + int(rand() * 8), 1 + int(rand() * 3))
      printf "2026-%02d-%02d\t%s\t%s\n", 1 + int(rand() * 12), 1 + int(rand() * 28), cat, a >> f
    }
    close(f)
  }
}'
for f in "$dir"/gen-*.tsv; do
  cp "$f" "$LEDGER"
  check "the generated ledger $(basename "$f")"
done

printf '2026-01-01\tfood\t99999.99\n2026-01-02\tfood\t99999.99\n2026-01-03\trent\t0.02\n' > "$LEDGER"
[ "$(bash bin/report.sh | tail -n 1)" = "Total: 200000.00" ]
EOF
commit "Add acceptance tests for #3"
lock="$(git rev-parse HEAD)"
git push -q origin "HEAD:refs/tags/acceptance/3"
cat > bin/report.sh <<'EOF'
#!/usr/bin/env bash
# report.sh [--since YYYY-MM-DD]: what the household spent in each category, from the date given or from the start,
# then the total. It sums whole cents, so each sum is exact, and prints each with two decimals.
set -eu
ledger="${LEDGER:-ledger.tsv}"
since=0000-00-00
if [ "${1:-}" = --since ]; then
  since="${2:-}"
  [[ "$since" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || { echo "bad date: $since (use YYYY-MM-DD)" >&2; exit 1; }
fi
[ -f "$ledger" ] || { echo "Total: 0.00"; exit 0; }
awk -F '\t' -v since="$since" '
  function cents(a, p) { split(a, p, "."); return p[1] * 100 + substr(p[2] "00", 1, 2) }
  function money(c) { return sprintf("%.0f.%02d", int(c / 100), c % 100) }
  $1 >= since { c = cents($3); sum[$2] += c; total += c }
  END {
    for (k in sum) printf "%-12s %8s\n", k, money(sum[k]) | "sort"
    close("sort")
    print "Total: " money(total + 0)
  }' "$ledger"
EOF
commit "report.sh prints the exact total, with two decimals (#3)"
head="$(git rev-parse HEAD)"
git push -q origin "HEAD:refs/heads/issue-3-exact-total" "HEAD:refs/pull/4/head"
git switch -q master
git branch -q -D issue-3-exact-total
git fetch -q origin
fake_gh "$(LOCK_SHA="$lock" HEAD_SHA="$head" ISSUE_SLUG=exact-total ledger_issue "factory:review risk:low" \
  "report.sh prints the exact total, with two decimals" \
  "report.sh prints the total of any ledger that a household could keep to the cent, with two decimals. Today it \
sums floating-point numbers, and prints a total of 1234567.5 as \`Total: 1.23457e+06\`." \
  "$(exact_total)" \
  "- [ ] Given a ledger with the amounts 99999.99, 99999.99 and 0.02, when someone runs \`bin/report.sh\`, then its \
last line is \`Total: 200000.00\`.")"
