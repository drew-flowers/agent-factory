# shellcheck shell=bash
# For the #174 tests: this repo's .factory/bans in a throwaway git repo, and this repo's bans.sh run on it.
# Source test/lib/factory.sh first.
source "$(dirname "${BASH_SOURCE[0]}")/172-lib.sh"
RULE="$ROOT/.factory/rules/bans.sh"
# The banned words, built in parts, so that this repo's bans don't match this file or the tests.
TC=t; TC="${TC}ac"
SRC=sour; SRC="${SRC}ce"
SED=s; SED="${SED}ed"
RA='read'; RA="${RA}array"
PS="<""("
Q="'"
# The lines that the criteria name.
L_MF="$MF -t a"
L_TAC="$TC f"
L_SRC="$SRC ${PS}cmd)"
L_SEDR="$SED ${Q}s/\\r\$//${Q} f"
L_SEDN="$SED ${Q}s/a/\\n/${Q} f"

# fx_repo_bans: a new git repo in $WORK with this repo's .factory/bans, committed.
fx_repo_bans() {
  rm -rf "$WORK"
  fx_bans_repo
  cp "$ROOT/.factory/bans" "$WORK/.factory/bans" || fail "no .factory/bans in this repo"
  g add -A
  g commit -q -m "Add the bans"
}

# fx_script <path> <line>: a tracked shell script whose line 2 is <line>.
fx_script() { fx_tracked "$1" '#!/usr/bin/env bash' "$2" 'echo done'; }

# fx_each_banned <prefix> <suffix>: a script <prefix><i><suffix> for each line that the criteria name, i from 0.
fx_each_banned() {
  local i=0 l
  for l in "$L_MF" "$L_TAC" "$L_SRC" "$L_SEDR" "$L_SEDN"; do fx_script "$1$i$2" "$l"; i=$((i + 1)); done
}

# fx_rule_run: run this repo's bans.sh on $WORK from another folder. Sets STATUS; stdout is in $OUT.stdout, and
# both stdout and stderr in $OUT.
fx_rule_run() {
  STATUS=0
  (cd "$FX" && "$RULE" "$WORK") > "$OUT.stdout" 2> "$OUT.stderr" || STATUS=$?
  cat "$OUT.stdout" "$OUT.stderr" > "$OUT"
}

# finding <path>: the line of stdout for line 2 of <path>, or fail if there isn't exactly one.
finding() {
  local line got="" n=0
  while IFS= read -r line; do
    case "$line" in "$1:2: "*) got="$line"; n=$((n + 1)) ;; esac
  done < "$OUT.stdout"
  [ "$n" = 1 ] || fail "expected one line for $1:2, got $n"
  printf '%s\n' "$got"
}

# expect_fix <path> <text>...: the line for <path> names each <text>. A <text> of the form "<a> OR <b>" needs only
# one of <a> and <b>.
expect_fix() {
  local path="$1" line t
  line="$(finding "$path")" || exit 1
  shift
  for t in "$@"; do
    case "$line" in
      *"${t%% OR *}"* | *"${t#* OR }"*) ;;
      *) fail "the line for $path doesn't name '$t': $line" ;;
    esac
  done
}

# expect_found <name> <fix>... -- <line>...: in a repo with this repo's bans, a script for each <line> gives one
# finding each, and each names every <fix>. bans.sh exits 1.
expect_found() {
  local name="$1" fixes=() i=0 l
  shift
  while [ "$1" != -- ]; do fixes+=("$1"); shift; done
  shift
  fx_repo_bans
  for l in "$@"; do fx_script "$name-$i.sh" "$l"; i=$((i + 1)); done
  fx_rule_run
  [ "$STATUS" = 1 ] || fail "expected exit status 1, got $STATUS"
  expect_lines "$#"
  i=0
  for l in "$@"; do
    ( expect_fix "$name-$i.sh" "${fixes[@]}" ) || fail "case: $l"
    i=$((i + 1))
  done
}
