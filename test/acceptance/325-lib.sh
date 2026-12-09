# shellcheck shell=bash
# For the #325 tests: skills/audit/tools/audit.sh, run with fake models that answer each call in turn. Source
# test/lib/factory.sh and 277-lib.sh first.
#
# fake_model <dir>: make a fake claude in <dir>/bin. Call n of it saves its standard input in <dir>/stdin-<n>,
# counts itself in <dir>/calls, sleeps <dir>/sleep seconds when that file is there, and prints <dir>/answer-<n>.
# It prints nothing when there is no <dir>/answer-<n>.
fake_model() {
  mkdir -p "$1/bin"
  cat > "$1/bin/claude" <<'FAKE'
#!/usr/bin/env bash
d="$(cd "$(dirname "$0")/.." && pwd)"
n=$(( $(cat "$d/calls" 2>/dev/null || echo 0) + 1 ))
echo "$n" > "$d/calls"
cat > "$d/stdin-$n"
[ ! -f "$d/sleep" ] || sleep "$(cat "$d/sleep")"
[ ! -f "$d/answer-$n" ] || cat "$d/answer-$n"
exit 0
FAKE
  chmod +x "$1/bin/claude"
}

# The fake model for one run at a time, first on PATH.
M="$FX/model"
fake_model "$M"
export PATH="$M/bin:$PATH"

# answers <answer>...: the fake model's answers, the first for call 1, and so on. Each answer is printed as it is,
# with a newline. Start the count of calls again.
answers() {
  rm -f "$M"/answer-* "$M"/stdin-* "$M/calls"
  local i=0 a
  for a in "$@"; do
    i=$((i + 1))
    printf '%s\n' "$a" > "$M/answer-$i"
  done
}

# calls: the number of calls to the fake model since the last answers.
calls() { cat "$M/calls" 2>/dev/null || echo 0; }

# expect_calls <n>: the fake model had <n> calls.
expect_calls() { [ "$(calls)" = "$1" ] || fail "expected $1 calls to the model, got $(calls)"; }
