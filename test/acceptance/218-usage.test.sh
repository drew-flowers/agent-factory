#!/usr/bin/env bash
# #218: Given queue.sh, issue.sh or milestone.sh with no command, an unknown command, or a missing argument, then it
# prints its usage, on standard error, and exits 1, and it makes no call to GitHub. The usage names the script.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/218-lib.sh"
repo_218
body="$(body_of 'x')"
try() {
  local script="$1"; shift
  in_clone "$body" bash "$TOOLS/$script" "$@"
  expect_status 1
  no_calls
  grep -q "usage" "$FX/stderr" || fail "$script $*: no usage in: $(cat "$FX/stderr")"
  grep -q "$script" "$FX/stderr" || fail "$script $*: the usage doesn't name the script: $(cat "$FX/stderr")"
  [ ! -s "$FX/stdout" ] || fail "$script $*: printed on standard output: $(cat "$FX/stdout")"
}
for script in queue.sh issue.sh milestone.sh; do
  try "$script"
  try "$script" ""
  try "$script" frobnicate
  try "$script" --help
  try "$script" -x
  try "$script" NEW
  try "$script" "new "
done
try queue.sh new
try queue.sh new --source run
try queue.sh update
try queue.sh close
try queue.sh update 1 2
try queue.sh close 1 2
try queue.sh list extra
try queue.sh list --all
try issue.sh new
try issue.sh new --risk low
try issue.sh edit
try issue.sh edit 1
try issue.sh unready
try issue.sh unready 1 2
try issue.sh replace
try issue.sh replace 1
try issue.sh replace 1 2 3
try milestone.sh new
try milestone.sh new "Title"
try milestone.sh close
try milestone.sh close 1 2
# A command of another script.
try queue.sh unready 1
try issue.sh list
try milestone.sh update 1
exit 0
