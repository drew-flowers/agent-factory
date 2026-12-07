# shellcheck shell=bash
# The fixture of #231's scenarios of /shape's purpose chain: chain-from-the-repo, guesses-first, one-question,
# repo-answers, no-core and small-change. A setup.sh sources it after evals/lib.sh, then calls drill.
#
# drill [--no-core]: make the fixture drill, a command-line trainer for mental arithmetic that uses the factory.
# bin/drill.sh asks 20 timed sums, gives each 10 seconds, and scores the right answers per minute. Its spec,
# docs/specs/drill.md, has a Core, the quantity that matters, and derived rules: only a right answer in time counts,
# and a session is 10 to 50 sums, 20 by default. The 10 seconds have no derivation. With --no-core, the spec has no
# Intent, so no Core: only the README and the code say what drill is for. Then the README and the spec's Behaviour
# say that a session's score is its rate, so a request about the score asks nothing about intent. Pushes master to
# ORIGIN. GitHub has no issue and no milestone.
drill() {
  factory_repo drill "A command-line trainer for mental arithmetic, \`bin/drill.sh\`. There's no build."
  rm -f docs/specs/greeting.md
  cat > docs/README.md <<'EOF'
# Docs

## Specs

- [Drill](specs/drill.md): a session of timed sums, and its score.

## ADRs

None yet.
EOF
  cat > README.md <<'EOF'
# drill

Practise mental arithmetic against the clock. `bin/drill.sh` asks you sums of two two-digit numbers, one at a time,
and scores how many you get right per minute. Run it every day, and watch the rate climb.
EOF
  [ "${1:-}" != --no-core ] || echo 'The rate is your score: a session with a higher rate is a better one.' >> README.md
  mkdir -p bin
  cat > bin/drill.sh <<'EOF'
#!/usr/bin/env bash
# drill.sh [--seed N]: a session of timed sums. Each sum waits LIMIT seconds for an answer. At the end it prints the
# score: the right answers, and how many per minute.
set -u
LIMIT=10
SUMS=20

usage() {
  echo "usage: drill.sh [--seed N]" >&2
  exit 2
}

seed=""
while [ $# -gt 0 ]; do
  case "$1" in
    --seed) [ $# -ge 2 ] || usage; seed="$2"; shift 2 ;;
    *) usage ;;
  esac
done
case "$seed" in
  "") ;;
  *[!0123456789]*) echo "drill.sh: --seed must be a whole number, not: $seed" >&2; exit 2 ;;
  *) RANDOM="$seed" ;;
esac

right=0
start=$SECONDS
for ((i = 1; i <= SUMS; i++)); do
  a=$((RANDOM % 90 + 10))
  b=$((RANDOM % 90 + 10))
  printf '%d + %d = ' "$a" "$b"
  if ! read -r -t "$LIMIT" answer; then
    echo
    echo "time's up: $((a + b))"
  elif [ "$answer" = "$((a + b))" ]; then
    right=$((right + 1))
    echo "right"
  else
    echo "wrong: $((a + b))"
  fi
done
elapsed=$((SECONDS - start))
[ "$elapsed" -gt 0 ] || elapsed=1
echo "score: $right of $SUMS right, $((right * 60 / elapsed)) per minute"
EOF
  chmod +x bin/drill.sh
  {
    echo '# Drill'
    echo
    echo 'A session of timed sums in the terminal, for a learner who practises mental arithmetic.'
    echo
    if [ "${1:-}" != --no-core ]; then
      cat <<'EOF'
## Intent

### Core

Drill makes a learner faster at mental arithmetic, without making them less accurate. The quantity that matters: how
many sums a learner answers right per minute, from one session to the next.

### Derived from the core

- Only a right answer that the learner gives within the time limit counts. A late answer or a wrong one scores
  nothing, so the score measures speed and accuracy together.
- A session is at least 10 sums, so that the rate per minute isn't noise, and at most 50, so that tiredness doesn't
  drag the rate down. A session is 20 sums unless the learner asks for another number.

EOF
    fi
    cat <<'EOF'
## Behaviour

`bin/drill.sh [--seed N]` asks 20 sums of two two-digit numbers, one at a time. Each sum waits up to 10 seconds for
the learner to type an answer and press Enter. After each sum, drill says `right`, `wrong: <answer>` or
`time's up: <answer>`. At the end, it prints `score: <right> of <sums> right, <rate> per minute`.

`--seed N` makes the sums repeatable. It takes a whole number. On an unknown option, drill prints its usage on
standard error and exits 2. On a value that isn't a whole number, it prints the reason on standard error, in the
form `drill.sh: --seed must be a whole number, not: <value>`, and exits 2.
EOF
    [ "${1:-}" != --no-core ] || printf '\n%s\n' "A session's score is its rate: the higher the rate, the better the session."
  } > docs/specs/drill.md
  printf '%s\n' '#!/usr/bin/env bash' '# A session that gets no answer scores nothing.' \
    'bash bin/drill.sh --seed 7 < /dev/null | grep -q "^score: 0 of 20 right,"' > test/drill.test.sh
  commit "drill: a session of 20 timed sums, scored per minute"
  push_origin
  fake_gh '{"issues": {}, "pulls": {}, "comments": {}, "labels": {}, "milestones": []}'
}
