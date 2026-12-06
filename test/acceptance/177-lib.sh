# shellcheck shell=bash
# shellcheck disable=SC2034 # STATUS is read by expect_status, from test/lib/factory.sh.
# For the #177 tests: this repo's comment rule, .factory/rules/comments.sh, run on a throwaway checkout, and ways
# to find the files on its list. Source test/lib/factory.sh first.
RULE="$ROOT/.factory/rules/comments.sh"
# A space in the path, so the rule gets the checkout's path whole.
CO="$FX/the checkout"
mkdir -p "$CO"
# A comment that no kind allows, in any kind of file: after the first line that isn't a comment, and above a line
# that isn't a function.
PROBE="$(printf 'a: 1\n# a probe comment\nb: 2')"

# candidates: the files of the factory's scripts, templates, hooks and workflows in this repo, one a line, without
# what the issue puts out of scope, the tests, and Markdown, whose # lines are headings.
candidates() {
  git -C "$ROOT" ls-files \
    | grep -E '^(skills/[^/]+/(tools|templates)/|\.claude/hooks/|\.github/workflows/|\.factory/(check\.sh|rules/))' \
    | grep -vxE '\.factory/config|skills/shape/templates/config|skills/ste/tools/ste-lint\.py' \
    | grep -vE '\.md$'
}

# fx_file <path> <text>: write <text> and a newline to <path> in the checkout.
fx_file() {
  mkdir -p "$(dirname "$CO/$1")"
  printf '%s\n' "$2" > "$CO/$1"
}

# run_rule [rule]: run the rule, or <rule>, on the checkout from $FX. Sets STATUS; stdout is in $OUT.stdout, and
# both stdout and stderr in $OUT.
run_rule() {
  STATUS=0
  (cd "$FX" && "${1:-$RULE}" "$CO") > "$OUT.stdout" 2> "$OUT.stderr" || STATUS=$?
  cat "$OUT.stdout" "$OUT.stderr" > "$OUT"
}

# listed [rule]: print the candidates on the rule's list, one a line: the ones that it reports when each holds
# $PROBE. Leaves the checkout empty.
listed() {
  local f
  rm -rf "$CO"; mkdir -p "$CO"
  while IFS= read -r f; do fx_file "$f" "$PROBE"; done < <(candidates)
  run_rule "${1:-$RULE}"
  [ "$STATUS" = 0 ] || [ "$STATUS" = 1 ] || fail "the rule broke on the probe: exit $STATUS"
  while IFS= read -r f; do
    if cut -d: -f1 "$OUT.stdout" | grep -qxF -- "$f"; then echo "$f"; fi
  done < <(candidates)
  rm -rf "$CO"; mkdir -p "$CO"
}

# listed_sh: set SH to a listed shell script, or fail.
listed_sh() {
  SH="$(listed | grep -E '\.sh$' | head -n 1)"
  [ -n "$SH" ] || fail "the rule lists no shell script"
}

# yaml_rule: no YAML file is on the list until the cleanup issues add one. So write $FX/yaml-rule, a copy of the
# rule whose list names $YML where it named a listed shell script, and set YML. Sets SH too.
yaml_rule() {
  listed_sh
  YML=.github/workflows/listed.yml
  python3 - "$RULE" "$FX/yaml-rule" "$SH" "$YML" <<'PY' || fail "can't copy the rule"
import sys
src, dst, old, new = sys.argv[1:]
text = open(src).read()
if old not in text:
    sys.exit("the rule doesn't name " + old)
open(dst, "w").write(text.replace(old, new))
PY
  chmod +x "$FX/yaml-rule"
  rm -rf "$CO"; mkdir -p "$CO"
  fx_file "$YML" "$PROBE"
  run_rule "$FX/yaml-rule"
  grep -q "^$YML:2: " "$OUT.stdout" || fail "the rule's copy doesn't list $YML"
  rm -rf "$CO"; mkdir -p "$CO"
}

# expect_lines <n>: the rule printed exactly <n> lines on stdout.
expect_lines() {
  local n
  n="$(wc -l < "$OUT.stdout" | tr -d ' ')"
  [ "$n" = "$1" ] || fail "expected $1 lines on stdout, got $n"
}

# expect_finding <file> <line>: stdout has a line that starts with "<file>:<line>: comment: ".
expect_finding() {
  local l
  while IFS= read -r l; do
    case "$l" in "$1:$2: comment: "*) return 0 ;; esac
  done < "$OUT.stdout"
  fail "no line that starts with '$1:$2: comment: '"
}

# expect_nothing: the rule exited 0 and printed nothing.
expect_nothing() {
  expect_status 0
  [ ! -s "$OUT" ] || fail "expected no output"
}
