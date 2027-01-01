# shellcheck shell=bash
# The check of a whole number, and a setting in whole seconds. Source it. Runs on macOS's bash 3.2.

# whole_number <value> [above-0] [no-leading-zeros] [max=<m>]: print the number that <value> names, in base 10, with no
# leading zeros, and 0 for zeros alone. Exit 1, printing nothing, when <value> isn't a run of the digits 0 to 9, or
# breaks an option: above-0 refuses 0, no-leading-zeros refuses a zero in front of another digit, and max=<m> refuses
# a number above <m>, which has at most 18 digits.
whole_number() {
  local value="$1" digits option max
  shift
  case "$value" in "" | *[!0123456789]*) return 1 ;; esac
  digits="${value#"${value%%[!0]*}"}"
  for option in "$@"; do
    case "$option" in
      above-0) [ -n "$digits" ] || return 1 ;;
      no-leading-zeros) [ "$value" = "${digits:-0}" ] || return 1 ;;
      max=*)
        max="${option#max=}"
        { [ "${#digits}" -le "${#max}" ] && [ "${digits:-0}" -le "$max" ]; } || return 1 ;;
    esac
  done
  printf '%s\n' "${digits:-0}"
}

# whole_seconds <value> [above-0]: print the number of seconds that <value> names, 999999999 at most. Exit 1, printing
# nothing, when whole_number <value> does, with the same option.
whole_seconds() {
  local d
  d="$(whole_number "$@")" || return 1
  [ "${#d}" -le 9 ] || d=999999999
  echo "$d"
}
