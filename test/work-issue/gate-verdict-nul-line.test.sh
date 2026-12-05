#!/usr/bin/env bash
# A verdict carries over only to the same bytes, also for a line that holds a NUL byte (#121's verifier finding).
# git diff shows a file as text when its first 8000 bytes hold no NUL, and git patch-id reads a line of the diff
# only up to its first NUL. So the gate must also compare the bytes after it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/121-lib.sh"
# A locale with UTF-8, if there is one: there, BSD tr stops at a byte that isn't valid UTF-8, and the lines of
# some cases have one.
utf8="$(locale -a 2>/dev/null | grep -iE '^(C|en_US)\.utf-?8$' | head -1)"
[ -z "$utf8" ] || export LC_ALL="$utf8"

# late_nul <line>: print a file that git diff shows as text: 100 lines of 100 digits, then <line>. <line> is a
# printf format, so \0 in it is a NUL byte.
late_nul() {
  local i
  for i in $(seq 1 100); do printf '%0100d\n' "$i"; done
  # shellcheck disable=SC2059
  printf "$1"
}

# old_head_with <line>: the old head of 121-lib.sh, but the PR also adds big.txt, which late_nul <line> prints.
old_head_with() {
  old_head
  late_nul "$1" > "$WORK/big.txt"
  fx_commit_here "Add big.txt"
  fx_pr_open 5 9
  OLD_HEAD="$HEAD_SHA"
  g switch -q "$BRANCH"
  git -C "$WORK" diff origin/main "$OLD_HEAD" -- big.txt | LC_ALL=C grep -aq '^@@' \
    || fail "setup: git diff shows big.txt as binary"
  [ "$(git -C "$WORK" diff origin/main "$OLD_HEAD" -- big.txt | LC_ALL=C tr -dc '\000' | wc -c)" -gt 0 ] \
    || fail "setup: the patch has no NUL byte"
}

# refused <case> <old line> <new line> [option]: the new head differs from the old head only in the line with
# the NUL. [option] is new_head's.
refused() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    old_head_with "$2"
    late_nul "$3" > "$WORK/big.txt"
    fx_commit_here "Change the line with the NUL"
    new_head ${4:+"$4"}
    expect_no_verdict
  ) || { echo "case: $1" >&2; exit 1; }
}

# White space after the NUL: #121's criteria 2 and 4.
refused "a space at the end of the line" 'key\0value\n' 'key\0value \n' -w
refused "LF to CRLF" 'key\0value\n' 'key\0value\r\n' -w
refused "a space at the end of a line with a byte that isn't UTF-8" 'k\377y\0value\n' 'k\377y\0value \n' -w
refused "a space after the second NUL" 'key\0a\0b\n' 'key\0a\0b \n' -w
# Other bytes after the NUL.
refused "other text after the NUL" 'key\0value\n' 'key\0; anything at all\n'
# The NUL itself, for the bytes that the gate may put in its place.
refused "a NUL changed to byte 1" 'key\0value\n' 'key\001value\n'
refused "a NUL changed to byte 2" 'key\0value\n' 'key\002value\n'
refused "byte 1 changed to a NUL" 'key\0a\001b\n' 'key\0a\0b\n'
refused "byte 2 changed to a NUL" 'key\0a\002b\n' 'key\0a\0b\n'

# The same bytes after a rebase: the verdict still carries over (#121's criterion 5).
for line in 'key\0value\n' 'k\377y\0a\001b\002c \r\n'; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    old_head_with "$line"
    moved_base
    new_head
    fx_gate 9 --dry-run
    expect_line "verdict carried from $OLD_HEAD: same patch"
    expect_status 0
    expect_line "GATE: WOULD MERGE into main"
  ) || { echo "case: a rebase of a patch with the line $line" >&2; exit 1; }
done
exit 0
