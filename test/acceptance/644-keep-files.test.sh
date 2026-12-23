#!/usr/bin/env bash
# #644: KEEP_FILES in .factory/config lists files that setup.sh --check doesn't list and that setup.sh doesn't
# add. Its value never comes from the environment.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/104-lib.sh"
source "$(dirname "$0")/644-lib.sh"
fresh_project

# The template names the setting in a comment, under comment lines, and keeps no file.
T="$ROOT/skills/shape/templates/config"
grep -B1 -E '^[[:space:]]*#[[:space:]]*KEEP_FILES=' "$T" > "$FX/named" || fail "no comment line names KEEP_FILES"
[ "$(grep -c '^#' "$FX/named")" = 2 ] || fail "no comment line above the line that names KEEP_FILES"
env -u KEEP_FILES bash -c 'source "$1" && [ -z "${KEEP_FILES-}" ]' _ "$T" || fail "the template keeps a file"

# Each file with the next one in the list, both missing, then each factory file of the two changed. Two other
# factory files still get their lines.
all=("${FACTORY[@]}" "${PROJECT[@]}")
n=${#all[@]}
for ((i = 0; i < n; i++)); do
  a="${all[$i]}"; b="${all[$(((i + 1) % n))]}"
  others=()
  for f in "${FACTORY[@]}"; do [ "$f" = "$a" ] || [ "$f" = "$b" ] || others+=("$f"); done
  c="${others[0]}"; d="${others[1]}"
  ( fx_restore fresh
    sep=" "; [ "$i" != 0 ] || sep=$' \t\n  '
    config_add "KEEP_FILES='$a$sep$b'"
    echo "# one more" >> "$WORK/$c"
    rm "$WORK/$d" "$WORK/$a" "$WORK/$b"
    check_says "differs $c" "missing $d"
    for f in "$a" "$b"; do
      case " ${FACTORY[*]} " in *" $f "*) echo "# my own" > "$WORK/$f" ;; esac
    done
    check_says "differs $c" "missing $d"
  ) || { echo "KEEP_FILES: $a and $b" >&2; exit 1; }
done

# setup.sh adds no file that KEEP_FILES lists. One run takes every factory file, so setup.sh runs once (ADR 0042).
( fx_restore fresh
  config_add "KEEP_FILES='${FACTORY[*]}'"
  for f in "${FACTORY[@]}"; do rm "$WORK/$f"; done
  setup_run
  expect_status 0
  for f in "${FACTORY[@]}"; do [ ! -e "$WORK/$f" ] || fail "setup.sh added $f"; done
) || { echo "KEEP_FILES with no option" >&2; exit 1; }

# KEEP_FILES in the environment changes nothing.
f=.factory/rules/bans.sh
( fx_restore fresh
  export KEEP_FILES="$f"
  echo "# one more" >> "$WORK/$f"
  check_says "differs $f"
  setup_cli --replace "$WORK" "$f"
  expect_status 0
  check_says
  rm "$WORK/$f"
  setup_run
  expect_status 0
  [ -f "$WORK/$f" ] || fail "setup.sh didn't add $f"
) || { echo "KEEP_FILES in the environment" >&2; exit 1; }
exit 0
