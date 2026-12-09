# shellcheck shell=bash
# For the #277 tests: skills/audit/tools/audit.sh, run with a fake claude first on PATH. Source
# test/lib/factory.sh first.
#
# The fake claude records its arguments, one to a file in $FX/claude-args/, and its standard input in
# $FX/claude-stdin. It prints the set answer in $FX/claude-answer, and exits with the status in $FX/claude-exit, 0
# when that file isn't there. Each run of audit_run starts with no record, so a test sees only the last run's call.
# A set answer has one line for each finding, `<standard> | "<the exact words>" | <why>`, or the line `none`.
AUDIT="$ROOT/skills/audit/tools/audit.sh"
# A space in the path, so audit.sh gets the paths whole.
CO="$FX/the checkout"
mkdir -p "$CO" "$FX/bin"
cat > "$FX/bin/claude" <<'FAKE'
#!/usr/bin/env bash
fx="$(cd "$(dirname "$0")/.." && pwd)"
rm -rf "$fx/claude-args"
mkdir -p "$fx/claude-args"
i=0
for a in "$@"; do
  i=$((i + 1))
  printf '%s' "$a" > "$fx/claude-args/$(printf '%04d' "$i")"
done
cat > "$fx/claude-stdin"
[ ! -f "$fx/claude-answer" ] || cat "$fx/claude-answer"
st=0
[ ! -f "$fx/claude-exit" ] || st="$(cat "$fx/claude-exit")"
exit "$st"
FAKE
chmod +x "$FX/bin/claude"
export PATH="$FX/bin:$PATH"
unset FACTORY_AUDIT_MODEL

# fx_text <path> <line>...: write each <line> and a newline to <path> in the checkout.
fx_text() {
  local p="$1"
  shift
  mkdir -p "$(dirname "$CO/$p")"
  printf '%s\n' "$@" > "$CO/$p"
}

# fx_answer <line>...: the fake claude's set answer, each <line> with a newline.
fx_answer() { printf '%s\n' "$@" > "$FX/claude-answer"; }

# audit_run <args>...: run audit.sh from the checkout. Sets STATUS; stdout is in $OUT.stdout, stderr in
# $OUT.stderr, and both in $OUT.
audit_run() {
  rm -rf "$FX/claude-args" "$FX/claude-stdin"
  STATUS=0
  (cd "$CO" && bash "$AUDIT" "$@") > "$OUT.stdout" 2> "$OUT.stderr" || STATUS=$?
  cat "$OUT.stdout" "$OUT.stderr" > "$OUT"
}

# expect_stdout <line>...: stdout is exactly these lines.
expect_stdout() {
  printf '%s\n' "$@" > "$FX/want.stdout"
  cmp -s "$FX/want.stdout" "$OUT.stdout" || fail "expected stdout: $(cat "$FX/want.stdout")"
}

# expect_error [<text>]: audit.sh exited 2, printed nothing on stdout and a reason on stderr. With <text>, the
# reason holds it.
expect_error() {
  [ "$STATUS" = 2 ] || fail "expected exit status 2, got $STATUS"
  [ ! -s "$OUT.stdout" ] || fail "expected nothing on stdout"
  [ -s "$OUT.stderr" ] || fail "expected a reason on stderr"
  [ "$#" = 0 ] || grep -qF -- "$1" "$OUT.stderr" || fail "the reason doesn't hold: $1"
}

# claude_ran: the fake claude ran in the last audit_run.
claude_ran() { [ -f "$FX/claude-stdin" ] || fail "claude didn't run"; }

# received <file>: exit 0 when the fake claude received the bytes of <file>, whole, in its standard input or in
# one argument, and 1 when it didn't.
received() {
  python3 - "$1" "$FX/claude-stdin" "$FX/claude-args" <<'PY'
import os, sys
need = open(sys.argv[1], "rb").read()
hay = [open(sys.argv[2], "rb").read()]
for n in sorted(os.listdir(sys.argv[3])):
    hay.append(open(os.path.join(sys.argv[3], n), "rb").read())
sys.exit(0 if need and any(need in h for h in hay) else 1)
PY
}

# claude_got <file>: the fake claude received the bytes of <file>.
claude_got() {
  claude_ran
  received "$1" || fail "claude didn't receive the text of $1"
}

# claude_got_text <text>: the fake claude received the bytes of <text>.
claude_got_text() {
  printf '%s' "$1" > "$FX/need"
  claude_got "$FX/need"
}

# claude_not_got_text <text>: the fake claude ran, and didn't receive <text> anywhere.
claude_not_got_text() {
  claude_ran
  printf '%s' "$1" > "$FX/need"
  if received "$FX/need"; then fail "claude received: $1"; fi
  return 0
}

# claude_arg_after <flag>: print the argument that follows the first <flag> in the fake claude's arguments, and
# exit 1 when no argument is <flag> or none follows it.
claude_arg_after() {
  local f next=""
  for f in "$FX/claude-args"/*; do
    if [ -n "$next" ]; then cat "$f"; return 0; fi
    [ "$(cat "$f")" != "$1" ] || next=1
  done
  return 1
}

# claude_has_arg <arg>: one of the fake claude's arguments is <arg>.
claude_has_arg() {
  local f
  for f in "$FX/claude-args"/*; do [ "$(cat "$f")" != "$1" ] || return 0; done
  fail "claude had no argument $1"
}
