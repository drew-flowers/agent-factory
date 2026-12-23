#!/usr/bin/env bash
# #644: setup.sh --replace <repo> <path> gives one factory file the bytes and the mode that setup.sh gives it in a
# new project. It refuses each other path, and a factory file that KEEP_FILES lists.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/104-lib.sh"
source "$(dirname "$0")/644-lib.sh"
fresh_project

# mode <file>: its mode.
# shellcheck disable=SC2012 # ls gives the mode on Linux and macOS alike.
mode() { ls -ld "$1" | cut -c1-10; }

# replaces <path>: --replace restores <path>, says so, changes no other file and doesn't call gh.
replaces() {
  local before new="$FX/.snap-fresh/work/$1"
  before="$(snapshot | grep -vF "./$1 ")"
  setup_cli --replace "$WORK" "$1"
  expect_status 0
  [ "$(cat "$OUT.stdout")" = "replaced $1" ] || fail "expected the one line 'replaced $1'"
  cmp -s "$new" "$WORK/$1" || fail "$1 hasn't the bytes that setup.sh gives it"
  [ "$(mode "$WORK/$1")" = "$(mode "$new")" ] || fail "$1 has the mode $(mode "$WORK/$1"), not $(mode "$new")"
  [ "$(snapshot | grep -vF "./$1 ")" = "$before" ] || fail "--replace changed another file"
  no_gh
}

for f in "${FACTORY[@]}"; do
  ( fx_restore fresh
    echo "# one more" >> "$WORK/$f"
    # The other mode: an executable file loses the x bit, and any other file gets it.
    if [ -x "$WORK/$f" ]; then chmod -x "$WORK/$f"; else chmod +x "$WORK/$f"; fi
    replaces "$f"
    rm "$WORK/$f"
    replaces "$f"
  ) || { echo "--replace $f" >&2; exit 1; }
done

( fx_restore fresh
  rm -r "$WORK/.factory/rules"
  setup_cli --replace "$WORK" .factory/rules/bans.sh
  expect_status 0
  cmp -s "$FX/.snap-fresh/work/.factory/rules/bans.sh" "$WORK/.factory/rules/bans.sh" || fail "no bans.sh"
) || { echo "--replace with no rules folder" >&2; exit 1; }

# refuses <path>: --replace exits 2, names the path on stderr, and changes no file.
refuses() {
  local before
  before="$(snapshot)"
  setup_cli --replace "$WORK" "$1"
  expect_status 2
  [ -s "$OUT.stderr" ] || fail "nothing on stderr"
  LC_ALL=C grep -qF -- "$1" "$OUT.stderr" || fail "stderr doesn't name the path"
  [ "$(snapshot)" = "$before" ] || fail "--replace changed the project"
  no_gh
}

( fx_restore fresh
  for f in "${PROJECT[@]}" .factory/config CLAUDE.md .gitattributes; do
    [ -f "$WORK/$f" ] || fail "setup: no $f"
    [ "$f" = .factory/config ] || echo "# my own" >> "$WORK/$f"
  done
  echo "outside" > "$FX/x"
  for p in "${PROJECT[@]}" .factory/config CLAUDE.md .gitattributes ../x "$WORK/.factory/rules/bans.sh" "" \
    ./.factory/rules/bans.sh '.factory/rules/bans.sh ' '.factory/rules/*.sh' $'.factory/rules/bans.sh\n' $'\xff'; do
    ( refuses "$p" ) || { echo "--replace '$p'" >&2; exit 1; }
  done
  [ "$(cat "$FX/x")" = outside ] || fail "--replace changed ../x"
) || exit 1

for f in "${FACTORY[@]}"; do
  ( fx_restore fresh
    config_add "KEEP_FILES='REVIEW.md $f'"
    echo "# one more" >> "$WORK/$f"
    refuses "$f"
    grep -qF KEEP_FILES "$OUT.stderr" || fail "stderr doesn't name KEEP_FILES"
  ) || { echo "--replace $f that KEEP_FILES lists" >&2; exit 1; }
done
exit 0
