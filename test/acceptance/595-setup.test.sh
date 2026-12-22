#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #595: In a new repo, setup.sh installs comments.sh and file-size.sh in .factory/rules/, executable and the same as
# the templates, and .factory/config names SOURCE_FILES, COMMENT_LINE and MAX_FILE_LINES in a comment and sets
# none. In a repo that has one of the two files, setup.sh leaves that file as it is.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/104-lib.sh"
T="$ROOT/skills/shape/templates"
setup_new

( setup_run
  expect_status 0
  for f in comments.sh file-size.sh; do
    [ -x "$WORK/.factory/rules/$f" ] || fail "no executable .factory/rules/$f"
    cmp -s "$T/rules/$f" "$WORK/.factory/rules/$f" || fail ".factory/rules/$f isn't the same as its template"
  done
  for s in SOURCE_FILES COMMENT_LINE MAX_FILE_LINES; do
    grep -qE "^[[:space:]]*#.*$s" "$WORK/.factory/config" || fail "no comment in .factory/config names $s"
  done
  env -u SOURCE_FILES -u COMMENT_LINE -u MAX_FILE_LINES bash -c \
    'source "$1" || exit 1; [ -z "${SOURCE_FILES+set}${COMMENT_LINE+set}${MAX_FILE_LINES+set}" ]' _ "$WORK/.factory/config" \
    || fail ".factory/config sets one of the three settings"
) || exit 1

for mine in comments.sh file-size.sh; do
  for content in "echo my own $mine" ""; do
    ( fx_restore new
      mkdir -p "$WORK/.factory/rules"
      printf '%s' "$content" > "$WORK/.factory/rules/$mine"
      chmod 644 "$WORK/.factory/rules/$mine"
      setup_run
      expect_status 0
      [ "$(cat "$WORK/.factory/rules/$mine")" = "$content" ] || fail "setup.sh changed .factory/rules/$mine"
      [ ! -x "$WORK/.factory/rules/$mine" ] || fail "setup.sh made .factory/rules/$mine executable"
      other=comments.sh; [ "$mine" = comments.sh ] && other=file-size.sh
      cmp -s "$T/rules/$other" "$WORK/.factory/rules/$other" || fail "setup.sh didn't add .factory/rules/$other"
    ) || { echo "with my own $mine, content: '$content'" >&2; exit 1; }
  done
done
exit 0
