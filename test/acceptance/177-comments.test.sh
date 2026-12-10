#!/usr/bin/env bash
# #177: The comment rule, .factory/rules/comments.sh, and its list of files.
# - The list holds each file of the factory's scripts, templates, hooks and workflows that already has no other
#   comment, and `.factory/check.sh .` passes. The rule is an executable in .factory/rules/, so the check runs it,
#   and it finds nothing in this repo. Each file that isn't on the list has a comment that the rule would report:
#   its text, put at a listed path of its kind, gives a finding.
# - Given a listed shell script with a whole-line comment inside a function body, when the rule runs, then it prints
#   `<file>:<line>: comment: ` and a fix that says to make a rule a check, point a decision to its ADR, or move an
#   interface to the top of the file or above its function, and exits 1. Both forms of function, and a comment
#   indented with a tab.
# - Given a listed shell script, the comment lines directly above a line such as `name() {` or `function name {`
#   give no finding. Other spellings of a function line too, and a function inside a function. A comment with a
#   blank line between it and the function isn't directly above it, so it gives a finding.
# - Given a listed file, a comment line that holds `ADR` and four digits, such as `# See ADR 0019.`, gives no
#   finding. In a function body and after code, indented or not. A comment that names an ADR without its four
#   digits still gives a finding.
# - Given a listed shell script, a line that starts with `#` inside a here-document gives no finding. Quoted and
#   backslashed words, <<- with tabs, a space before the word, two here-documents on one line, and a line of the
#   word with spaces before it, which doesn't end a << here-document. A here-string isn't a here-document, so the
#   comment after it gives a finding, as does a comment after a here-document ends.
# - Given `SUPPRESSIONS` in `.factory/config`, a comment line that it matches gives no finding. This repo's
#   SUPPRESSIONS, then another one, which the rule reads from the checkout it's given. A line that SUPPRESSIONS
#   doesn't match gives a finding, and so does every comment when there's no SUPPRESSIONS.
# - Given a listed file, the comment lines before its first line that isn't a comment or blank give no finding. A
#   shebang counts as a comment. Blank lines, lines of spaces and indented comments in the block too, and CRLF
#   endings. A comment after the first line of code still gives a finding, and a file of comments alone gives none.
# - Given a file that isn't on the list, the rule gives no finding for it. New scripts, a listed name in another
#   folder or with more after it, a test, and the files that the issue puts out of scope, each with a comment that a
#   listed file would get a finding for. The listed script beside them is clean.
# - Given a listed YAML file, the same rules apply, except the one for functions. No YAML file is on the list until a
#   cleanup issue adds one, so this runs a copy of the rule whose list names one. The top block, an ADR line, a
#   SUPPRESSIONS line and a here-document give no finding. A comment above a key, and a comment above a shell
#   function in a run block, give one each.
# The rule's list is found once, and each case starts from an empty checkout.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/177-lib.sh"

# empty_checkout: remove every file from the checkout.
empty_checkout() { rm -rf "$CO"; mkdir -p "$CO"; }

[ -f "$RULE" ] && [ -x "$RULE" ] || fail "no executable $RULE"
mode="$(git -C "$ROOT" ls-files -s -- .factory/rules/comments.sh | cut -d' ' -f1)"
[ "$mode" = 100755 ] || fail "git doesn't hold .factory/rules/comments.sh as an executable: mode '$mode'"

STATUS=0
(cd "$FX" && "$RULE" "$ROOT") > "$OUT" 2>&1 || STATUS=$?
expect_nothing

list="$(listed)" || exit 1
SH="$(grep -E '\.sh$' <<<"$list" | head -n 1)"
[ -n "$SH" ] || fail "the rule lists no shell script"
# listed_sh: SH is already the first listed shell script, so yaml_rule needn't find the list again.
listed_sh() { :; }
yaml_rule
n=0
while IFS= read -r f; do
  if printf '%s\n' "$list" | grep -qxF -- "$f"; then n=$((n + 1)); continue; fi
  empty_checkout
  case "$f" in
    *.yml | *.yaml) mkdir -p "$(dirname "$CO/$YML")"; cp "$ROOT/$f" "$CO/$YML"; run_rule "$FX/yaml-rule" ;;
    *) mkdir -p "$(dirname "$CO/$SH")"; cp "$ROOT/$f" "$CO/$SH"; run_rule ;;
  esac
  [ "$STATUS" = 1 ] || fail "$f has no other comment, so it belongs on the list in .factory/rules/comments.sh"
done < <(candidates)
[ "$n" -gt 0 ] || fail "the list holds none of the candidates"

( empty_checkout
  fx_file "$SH" "$(printf '%s\n' '#!/usr/bin/env bash' '# What the script does.' 'set -u' '' \
    '# f: what f does.' 'f() {' '  local x=1' '  # a comment in a body' '  echo "$x"' '}' '' \
    'function g {' '	# a comment after a tab' '  echo g' '}')"
  run_rule
  expect_status 1
  expect_lines 2
  expect_finding "$SH" 8
  expect_finding "$SH" 13
  fix="$(sed -n 1p "$OUT.stdout")"
  fix="${fix#"$SH:8: comment: "}"
  [ -n "$fix" ] || fail "the finding names no fix"
  for word in check ADR interface "top of the file" function; do
    case "$fix" in *"$word"*) ;; *) fail "the fix doesn't say '$word': $fix" ;; esac
  done
  [ "$(sed -n 2p "$OUT.stdout")" = "$SH:13: comment: $fix" ] || fail "the two findings name different fixes"
) || { echo "case: a comment in a function body" >&2; exit 1; }

( empty_checkout
  fx_file "$SH" "$(printf '%s\n' '#!/usr/bin/env bash' 'set -u' \
    '# a: what a takes.' '# And what it returns.' 'a() {' '  echo a' '}' \
    '# b: what b does.' 'function b {' '  echo b' '}' \
    '# c' 'c () {' '  echo c' '}' \
    '# d' 'function d() {' '  echo d' '}' \
    '# e' 'e_2() { echo e; }' \
    'outer() {' '  # inner: what inner does.' '  inner() {' '    echo i' '  }' '}' \
    '# far from f' '' 'f() {' '  echo f' '}')"
  run_rule
  expect_status 1
  expect_lines 1
  expect_finding "$SH" 28
) || { echo "case: comments above a function" >&2; exit 1; }

( empty_checkout
  fx_file "$SH" "$(printf '%s\n' '#!/usr/bin/env bash' 'set -u' '# See ADR 0019.' 'echo a' \
    'f() {' '  # Rules: ADR 0023.' '  echo f' '}' '# See the ADR.' 'echo b')"
  run_rule
  expect_status 1
  expect_lines 1
  expect_finding "$SH" 9
) || { echo "case: ADR lines" >&2; exit 1; }

( empty_checkout
  fx_file "$SH" "$(printf '%s\n' '#!/usr/bin/env bash' 'set -u' \
    'cat <<EOF' '# not a comment' '  EOF' '# still in it' 'EOF' \
    "cat <<'HOOK' > x" '#!/bin/sh' '# nor this' 'HOOK' \
    'cat <<-"END"' '	# tab-indented' '	END' \
    'f() {' '  cat <<A; cat <<\B' '# first' 'A' '# second' 'B' '}' \
    'cat << C' '  # spaced' 'C' \
    'x="$(cat <<< "a")"' '# after a here-string' 'echo "$x"' \
    '# after the here-documents' 'echo done')"
  run_rule
  expect_status 1
  expect_lines 2
  expect_finding "$SH" 26
  expect_finding "$SH" 28
) || { echo "case: here-documents" >&2; exit 1; }

( empty_checkout
  body="$(printf '%s\n' '#!/usr/bin/env bash' 'set -u' 'f() {' '  # shellcheck disable=SC2086' '  echo $1' \
    '  # keep this one' '  echo done' '}')"
  mkdir -p "$CO/.factory"
  cp "$ROOT/.factory/config" "$CO/.factory/config"
  fx_file "$SH" "$body"
  run_rule
  expect_status 1
  expect_lines 1
  expect_finding "$SH" 6

  printf '%s\n' 'MAX_LINES=400' "SUPPRESSIONS='keep (this|that) one'" > "$CO/.factory/config"
  run_rule
  expect_status 1
  expect_lines 1
  expect_finding "$SH" 4

  printf '%s\n' 'MAX_LINES=400' "SUPPRESSIONS=''" > "$CO/.factory/config"
  run_rule
  expect_status 1
  expect_lines 2

  rm -f "$CO/.factory/config"
  run_rule
  expect_status 1
  expect_lines 2
) || { echo "case: SUPPRESSIONS" >&2; exit 1; }

( empty_checkout
  fx_file "$SH" "$(printf '%s\n' '#!/usr/bin/env bash' '# What the script does.' '' '   ' '  # An indented line.' \
    '#' '# usage: x.sh <a>' 'set -u' '# after code' 'echo done')"
  run_rule
  expect_status 1
  expect_lines 1
  expect_finding "$SH" 9

  fx_file "$SH" "$(printf '%s\r\n' '' '#!/usr/bin/env bash' '# What the script does.' '' 'set -u' 'echo done')"
  run_rule
  expect_nothing

  fx_file "$SH" "$(printf '%s\n' '#!/usr/bin/env bash' '# Only comments.' '' '# And more.')"
  run_rule
  expect_nothing
) || { echo "case: the top-of-file block" >&2; exit 1; }

( empty_checkout
  fx_file "$SH" "$(printf '%s\n' '#!/usr/bin/env bash' '# What the script does.' 'set -u' 'echo done')"
  for f in new.sh skills/new/tools/new.sh "x/$SH" "$SH.bak" test/acceptance/x.test.sh .factory/config \
    skills/shape/templates/config skills/ste/tools/ste-lint.py; do
    fx_file "$f" "$PROBE"
  done
  run_rule
  expect_nothing
) || { echo "case: files that aren't on the list" >&2; exit 1; }

( empty_checkout
  mkdir -p "$CO/.factory"
  printf '%s\n' "SUPPRESSIONS='noqa'" > "$CO/.factory/config"
  fx_file "$YML" "$(printf '%s\n' '# What the workflow does.' '' 'name: x' 'on: push' 'jobs:' \
    '  # a comment above a key' '  a:' '    runs-on: ubuntu-latest' '    steps:' \
    '      # See ADR 0019.' '      - run: echo a' '      # noqa' '      - run: |' \
    '          # above a function' '          f() {' '            echo f' '          }' \
    "          cat <<'EOF' > x" '          # in a here-document' '          EOF' '          f')"
  run_rule "$FX/yaml-rule"
  expect_status 1
  expect_lines 2
  expect_finding "$YML" 6
  expect_finding "$YML" 14
) || { echo "case: a listed YAML file" >&2; exit 1; }
exit 0
