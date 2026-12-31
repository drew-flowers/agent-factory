# shellcheck shell=bash
# A setting in whole seconds. Source it. Runs on macOS's bash 3.2.

# whole_seconds <value> [above-0]: print the number of seconds that <value> names, in base 10, with no leading zeros,
# 999999999 at most. Exit 1, printing nothing, when <value> isn't a run of digits, or, with above-0, when it names 0.
whole_seconds() {
  local d
  [[ "$1" =~ ^[0-9]+$ ]] || return 1
  d="${1#"${1%%[!0]*}"}"
  [ "${2:-}" != above-0 ] || [ -n "$d" ] || return 1
  [ "${#d}" -le 9 ] || d=999999999
  echo $((10#${d:-0}))
}
