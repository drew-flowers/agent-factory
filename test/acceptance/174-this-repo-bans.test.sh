#!/usr/bin/env bash
# #174: .factory/rules/bans.sh is the same file as skills/shape/templates/rules/bans.sh, and the check can run it.
# Given this repo's .factory/bans in a throwaway git repo, when this repo's bans.sh runs on it, then:
# - for a tracked shell script that holds the first line that criterion 2 names ($L_MF), it prints a line whose fix
#   names a while read loop. The same anywhere on a line, in a comment too, and for the other builtin ($RA) that
#   bash 3.2 lacks.
# - for the second line ($L_TAC), a line whose fix names awk and sort -r. The same anywhere on a line, in a comment
#   too.
# - for the third line ($L_SRC), a line whose fix names eval "$(...)". The same for a dot in place of $SRC, and
#   anywhere on a line, in a comment too.
# - for the fourth line ($L_SEDR), a line whose fix names $'s/\r$//' or tr -d '\r'. The same with options, double
#   quotes, a second script, in a pipe, and anywhere on a line, in a comment too.
# - for the fifth line ($L_SEDN), a line whose fix names awk. The same with a flag, options, double quotes, a second
#   script, other delimiters, and anywhere on a line, in a comment too.
# - for tracked shell scripts that each hold only one of tr -d '\r', sed $'s/\r$//' f, contact, stack,
#   readarray_like or source ./lib.sh, it prints nothing for them and exits 0.
# - the bans cover the shell scripts under test/ too: for tracked scripts under test/ that each hold one banned
#   line, it prints a line for each.
# Each case starts from the same repo, with this repo's .factory/bans committed.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/174-lib.sh"

rule="$ROOT/.factory/rules/bans.sh"
[ -f "$rule" ] || fail "no .factory/rules/bans.sh"
cmp -s "$rule" "$ROOT/skills/shape/templates/rules/bans.sh" \
  || fail ".factory/rules/bans.sh isn't the same file as skills/shape/templates/rules/bans.sh"
[ -x "$rule" ] || fail ".factory/rules/bans.sh isn't executable, so the check doesn't run it"

fx_repo_bans
fx_save bans

# fx_file <path> <line>...: as 172-lib.sh's, with no mkdir for a file at the root.
fx_file() {
  local path="$1"
  shift
  case "$path" in */*) mkdir -p "$WORK/${path%/*}" ;; esac
  printf '%s\n' "$@" > "$WORK/$path"
}

# track <path>...: add the files and commit them.
track() {
  git -C "$WORK" add -- "$@" >/dev/null 2>&1 || fail "git add $*"
  g commit -q -m "Add files"
}

# found <name> <fix>... -- <line>...: as 174-lib.sh's expect_found, from the saved repo, with the scripts committed
# at once. A script for each <line> gives one finding each, and each names every <fix>. bans.sh exits 1.
found() {
  local name="$1" fixes=() i=0 l paths=()
  shift
  while [ "$1" != -- ]; do fixes+=("$1"); shift; done
  shift
  fx_restore bans
  for l in "$@"; do
    fx_file "$name-$i.sh" '#!/usr/bin/env bash' "$l" 'echo done'
    paths+=("$name-$i.sh"); i=$((i + 1))
  done
  track "${paths[@]}"
  fx_rule_run
  [ "$STATUS" = 1 ] || fail "$name: expected exit status 1, got $STATUS"
  expect_lines "$#"
  i=0
  for l in "$@"; do
    ( expect_fix "$name-$i.sh" "${fixes[@]}" ) || fail "case: $l"
    i=$((i + 1))
  done
}

found mf "while" "read" -- "$L_MF" "  $MF -t a < f" "true && $MF -t a < f" "while true; do $MF -t a; done" \
  "x | { $MF -t a; }" "$RA -t a < f" "while $MF -t a; do :; done" "if $MF -t a < f; then :; fi" \
  "x=\`$MF -t a\`" "# bash 3.2 has no $MF" "echo \"$MF\""
found tc "awk" "sort -r" -- "$L_TAC" "cat f | $TC" "x=\$($TC f)" "  $TC f > g" "if true; then $TC f; fi" \
  "if $TC f >/dev/null; then :; fi" "elif $TC f; then :" "until $TC f; do :; done" "x=\`$TC f\`" "time $TC f" \
  "env $TC f" "nohup $TC f" "sudo $TC f" "# macOS has no $TC" "echo \"pseudo $TC\""
found src 'eval "$(' -- "$L_SRC" ". ${PS}cmd)" "  $SRC ${PS}printf x)" "true && $SRC  ${PS}cmd)" \
  "if $SRC ${PS}cmd); then :; fi" "x=\`. ${PS}cmd)\`" "# not $SRC ${PS}cmd)"
found sedr "\$${Q}s/\\r\$//${Q} OR tr -d ${Q}\\r${Q}" -- "$L_SEDR" "cat f | $SED -e ${Q}s/\\r\$//${Q}" \
  "x=\$($SED \"s/\\r//g\" f)" "$SED -n -e ${Q}p${Q} -e ${Q}s/\$/\\r/${Q} f" "if $SED ${Q}s/\\r//${Q} f; then :; fi" \
  "x=\`$SED ${Q}s/\\r//${Q} f\`" "$SED --expression=${Q}s/\\r//${Q} f" "$SED \"s/\\\\r//\" f" \
  "# not $SED ${Q}s/\\r//${Q}"
found sedn "awk" -- "$L_SEDN" "$SED ${Q}s/a/\\n/g${Q} f" "x | $SED -E \"s/(a)/\\1\\n/\"" \
  "$SED -e ${Q}s/x/y/${Q} -e ${Q}s|a|\\n|${Q} f" "$SED ${Q}s/\\./.\\n/${Q} f" "$SED -e ${Q}s@a@\\n@${Q} f" \
  "$SED ${Q}s:a:\\n:${Q} f" "$SED \"s/a/\\\\n/\" f" "if $SED ${Q}s/a/\\n/${Q} f; then :; fi" \
  "x=\`$SED ${Q}s!a!\\n!${Q} f\`" "$SED --expression=${Q}s/a/\\n/${Q} f" "# not $SED ${Q}s/a/\\n/${Q}"

# Look-alikes that are allowed.
fx_restore bans
fx_file ok-0.sh "$SED \$${Q}s/\\r\$//${Q} f"
fx_file ok-1.sh "tr -d ${Q}\\r${Q}"
fx_file ok-2.sh "contact"
fx_file ok-3.sh "stack"
fx_file ok-4.sh "readarray_like"
fx_file ok-5.sh "$SRC ./lib.sh"
fx_file ok-6.sh "$SED -e \$${Q}s/\\r\$//${Q} f"
track ok-0.sh ok-1.sh ok-2.sh ok-3.sh ok-4.sh ok-5.sh ok-6.sh
fx_rule_run
expect_status 0
expect_lines 0

# Scripts under test/.
fx_restore bans
i=0
for l in "$L_MF" "$L_TAC" "$L_SRC" "$L_SEDR" "$L_SEDN"; do
  fx_file "test/acceptance/1-a$i.test.sh" '#!/usr/bin/env bash' "$l" 'echo done'
  fx_file "test/lib/b$i.sh" '#!/usr/bin/env bash' "$l" 'echo done'
  i=$((i + 1))
done
track test
fx_rule_run
expect_status 1
expect_lines 10
i=0
while [ "$i" -lt 5 ]; do
  expect_finding "test/acceptance/1-a$i.test.sh:2: " ""
  expect_finding "test/lib/b$i.sh:2: " ""
  i=$((i + 1))
done
exit 0
