# shellcheck shell=bash
# For the #265 tests: this repo's rule for shipped files, .factory/rules/shipped.sh, run on a throwaway checkout.
# Source test/lib/factory.sh first.
RULE="$ROOT/.factory/rules/shipped.sh"
# A space in the path, so the rule gets the checkout's path whole.
CO="$FX/the checkout"
mkdir -p "$CO"

# fx_file <path> <line>...: write each <line> and a newline to <path> in the checkout.
fx_file() {
  local p="$1"
  shift
  mkdir -p "$(dirname "$CO/$p")"
  printf '%s\n' "$@" > "$CO/$p"
}

# run_rule: run the rule on the checkout from $FX. Sets STATUS; stdout is in $OUT.stdout, and both stdout and
# stderr in $OUT.
run_rule() {
  STATUS=0
  (cd "$FX" && "$RULE" "$CO") > "$OUT.stdout" 2> "$OUT.stderr" || STATUS=$?
  cat "$OUT.stdout" "$OUT.stderr" > "$OUT"
}

# expect_lines <n>: the rule printed exactly <n> lines on stdout.
expect_lines() {
  local n
  n="$(wc -l < "$OUT.stdout" | tr -d ' ')"
  [ "$n" = "$1" ] || fail "expected $1 lines on stdout, got $n"
}

# expect_finding <file> <line>: stdout has exactly one line that starts with "<file>:<line>: shipped: ", and the
# fix after it says to give the reason in the file's own words, or to remove the reference.
expect_finding() {
  local l got="" n=0
  while IFS= read -r l; do
    case "$l" in "$1:$2: shipped: "*) got="${l#"$1:$2: shipped: "}"; n=$((n + 1)) ;; esac
  done < "$OUT.stdout"
  [ "$n" = 1 ] || fail "expected one line that starts with '$1:$2: shipped: ', got $n"
  case "$got" in *"own words"*) ;; *) fail "the fix for $1:$2 doesn't say to give the reason in the file's own words: $got" ;; esac
  case "$got" in *remove*) ;; *) fail "the fix for $1:$2 doesn't say to remove the reference: $got" ;; esac
}

# expect_nothing: the rule exited 0 and printed nothing.
expect_nothing() {
  [ "$STATUS" = 0 ] || fail "expected exit status 0, got $STATUS"
  [ ! -s "$OUT" ] || fail "expected no output"
}
