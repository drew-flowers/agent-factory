# shellcheck shell=bash
# The checks of the arguments and bodies of queue.sh, issue.sh and milestone.sh, which source this file and
# github-write.sh, and call start_checks next. A script that calls refuse defines usage, a function that prints its
# usage on standard error and exits 1. The scripts check every argument and the body before their first call to
# GitHub, so a refused command changes nothing. Each refuses a text that GitHub can't hold, bytes that aren't valid
# UTF-8 or a NUL byte, because the call would otherwise send it changed. The scripts leave no file in the working
# directory: temporary files go to $TMPDIR. The messages name SELF, which github-write.sh sets.
#   exit 1  bad arguments, or a text that GitHub can't hold
# Runs on macOS's bash 3.2.
source "$(dirname "${BASH_SOURCE[0]}")/../../work-issue/tools/whole-number.sh" || exit 2

# start_checks: set the C locale, and make the temporary folder $TMP, which goes when the script exits. The checks of
# arguments and bodies need both.
start_checks() {
  export LC_ALL=C
  TMP="$(mktemp -d "${TMPDIR:-/tmp}/shape.XXXXXX")" || { echo "$SELF: can't make a temporary folder" >&2; exit 2; }
  trap 'rm -rf "$TMP"' EXIT
}

# refuse <what's wrong>: say so, then print the usage, and exit 1.
refuse() { echo "$SELF: $1" >&2; usage; }

# whole <text>: whether <text> is a whole number from 1 to 999999999, with no sign, no zero in front and no space.
whole() { whole_number "$1" above-0 no-leading-zeros max=999999999 >/dev/null; }

# check_number <text> <what>: refuse unless <text> is a whole number above 0.
check_number() { whole "$1" || refuse "$2 must be a whole number above 0"; }

# valid_file <file>: whether the file holds only UTF-8, and no NUL byte.
valid_file() {
  iconv -f UTF-8 -t UTF-8 < "$1" > /dev/null 2>&1 || return 1
  [ "$(tr -d '\000' < "$1" | wc -c)" = "$(wc -c < "$1")" ]
}

# valid_text <text>: whether <text> is valid UTF-8.
valid_text() {
  printf '%s' "$1" > "$TMP/text" || return 1
  valid_file "$TMP/text"
}

# check_title <text>: refuse unless <text> is a title: valid UTF-8, with something other than white space in it.
check_title() {
  [[ "$1" =~ [^[:space:]] ]] || refuse "the title is empty"
  valid_text "$1" || refuse "the title isn't valid UTF-8"
}

# read_body: copy standard input to $TMP/body, and refuse unless it's a text that GitHub can hold.
read_body() {
  cat > "$TMP/body" || { echo "$SELF: can't read standard input" >&2; exit 2; }
  valid_file "$TMP/body" || refuse "the body isn't valid UTF-8, or holds a NUL byte"
}
