#!/usr/bin/env bash
# Issue #3 is factory:ready, in milestone 1: report.sh --month prints one month's spending. One criterion is a budget:
# on a ledger of 100,000 entries, report.sh --month takes at most 2 seconds. The repo already has a speed test, with
# a helper outside ACCEPTANCE_DIR that times a command, test/lib/bench.sh, and one that makes a big ledger,
# test/fixtures/make-ledger.sh, which CLAUDE.md names.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../../shape/ledger.sh"
ledger
mkdir -p test/lib test/fixtures
cat > test/lib/bench.sh <<'EOF'
# shellcheck shell=bash
# For the speed tests, which source it.

# elapsed_ms <command>...: run the command, with its output thrown away, and print how many milliseconds it took.
elapsed_ms() {
  local start end
  start="$(date +%s%N)"
  "$@" > /dev/null
  end="$(date +%s%N)"
  echo $(((end - start) / 1000000))
}
EOF
cat > test/fixtures/make-ledger.sh <<'EOF'
#!/usr/bin/env bash
# make-ledger.sh <entries> <file>: write a ledger of <entries> entries to <file>, with dates spread evenly over 2017
# to 2026, five categories, and amounts from 0 to 999.99. The same entries each time.
set -eu
awk -v n="$1" 'BEGIN {
  srand(1)
  split("food rent fuel fun gifts", c, " ")
  for (i = 0; i < n; i++) {
    d = int(i * 3650 / n)
    printf "%04d-%02d-%02d\t%s\t%d.%02d\n", 2017 + int(d / 365), 1 + int(d % 365 / 31) % 12, 1 + d % 28, c[1 + i % 5], int(rand() * 1000), int(rand() * 100)
  }
}' > "$2"
EOF
cat > test/report-speed.test.sh <<'EOF'
#!/usr/bin/env bash
# report.sh reads ten years of a busy household's entries, 100,000, in at most 2 seconds.
set -eu
source test/lib/bench.sh
LEDGER="$(mktemp)"
export LEDGER
trap 'rm -f "$LEDGER"' EXIT
bash test/fixtures/make-ledger.sh 100000 "$LEDGER"
ms="$(elapsed_ms bash bin/report.sh)"
[ "$ms" -le 2000 ] || { echo "report.sh took $ms ms on 100,000 entries, over 2000" >&2; exit 1; }
EOF
printf '\n%s\n' "The speed tests time a command with \`test/lib/bench.sh\`, on a big ledger that \
\`test/fixtures/make-ledger.sh\` makes." >> CLAUDE.md
commit "A speed test for report.sh"
git push -q origin master
git push -q origin "master:refs/heads/milestone-1"
git fetch -q origin
fake_gh "$(ledger_issue "factory:ready risk:low" "report.sh --month prints one month's spending" \
  "A household sees what it spent in one month, in each category and in all." \
  "- [ ] Given a ledger with entries in March and in April 2026, when someone runs \`bin/report.sh --month \
2026-03\`, then it prints each category's amount and the total of March's entries only." \
  "- [ ] Budget: \`bin/report.sh --month 2026-03\` takes at most 2 seconds, on a ledger of 100,000 entries with \
dates spread evenly over 2017 to 2026, in five categories.")"
