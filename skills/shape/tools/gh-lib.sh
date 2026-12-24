# shellcheck shell=bash
# The helpers of queue.sh, issue.sh, milestone.sh and ../../run-milestone/tools/file-counts.sh, which source this
# file. queue.sh, issue.sh and milestone.sh call start_checks next. A script that calls refuse defines usage, a function that prints its usage on standard error and exits 1,
# before it sources this file. queue.sh, issue.sh and milestone.sh check every argument and the body before their
# first call to GitHub, so a refused command changes nothing. Each refuses a text that GitHub can't
# hold, bytes that aren't valid UTF-8 or a NUL byte, because the call would otherwise send it changed. The scripts
# leave no file in the working directory: temporary files go to $TMPDIR.
#   exit 1  bad arguments, or a text that GitHub can't hold
#   exit 2  a call to GitHub failed; the message names it
# Runs on macOS's bash 3.2.
R="repos/{owner}/{repo}"
QUEUE_LABEL=factory:needs-refinement
source "$(dirname "${BASH_SOURCE[0]}")/../../run-milestone/tools/github-read.sh"
source "$(dirname "${BASH_SOURCE[0]}")/labels.sh"

# start_checks: set the C locale, and make the temporary folder $TMP, which goes when the script exits. The checks of
# arguments and bodies need both. Sourcing this file does neither, so that a script that only calls GitHub can source
# it.
start_checks() {
  export LC_ALL=C
  TMP="$(mktemp -d "${TMPDIR:-/tmp}/shape.XXXXXX")" || { echo "$SELF: can't make a temporary folder" >&2; exit 2; }
  trap 'rm -rf "$TMP"' EXIT
}

# refuse <what's wrong>: say so, then print the usage, and exit 1.
refuse() { echo "$SELF: $1" >&2; usage; }

# whole <text>: whether <text> is a whole number from 1 to 999999999, with no sign, no zero in front and no space.
whole() { [[ "$1" =~ ^[1-9][0-9]{0,8}$ ]]; }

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

# call <METHOD> <path> [gh api arguments]: make one call, with the body in standard input if an argument reads it. On
# failure, it names the call, and returns 2.
call() {
  local method="$1" path="$2"
  shift 2
  gh api -X "$method" "$path" "$@" || { echo "$SELF: GitHub call failed: $method $path" >&2; return 2; }
}

# ensure_label <name>: create the label unless the repo has it, with the colour and the description of labels.sh.
ensure_label() {
  local names color description
  names="$(get "$R/labels?per_page=100" '.[].name')" || exit 2
  if printf '%s\n' "$names" | grep -qxF -- "$1"; then return 0; fi
  read -r color description <<<"$(label_style "$1")"
  call POST "$R/labels" -f name="$1" -f color="$color" -f description="$description" > /dev/null || exit 2
}

# post_queue_issue <title>: create a queue issue, with the body on standard input, and print its number. On
# failure, it names the call, and returns 2.
post_queue_issue() {
  call POST "$R/issues" -f title="$1" -F body=@- -f "labels[]=$QUEUE_LABEL" --jq .number
}
