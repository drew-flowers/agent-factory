#!/usr/bin/env bash
# #595: A rule that is on exits 2 and names the setting when one of its own settings is wrong. It ignores the
# settings of the other rule. A wrong setting: SOURCE_FILES unset or empty, SOURCE_FILES or COMMENT_LINE that
# grep -E can't read, or MAX_FILE_LINES that isn't a whole number of 1 or more. A config that the shell can't
# read, or that isn't a file, breaks each rule too, so that a typo doesn't turn a rule off.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/595-lib.sh"
fx_src_repo
fx_file src/A.cs '// a comment' 'x'
fx_track
SRC="SOURCE_FILES='^src/'"
CL="COMMENT_LINE='^//'"
MAX="MAX_FILE_LINES=1"

# expect_broken <rule> <name in the output> <config line>...
expect_broken() {
  local rule="$1" name="$2"
  shift 2
  fx_config "$@"
  fx_run "$rule"
  ( expect_status 2
    grep -qF -- "$name" "$OUT" || fail "the output doesn't name $name"
  ) || { echo "with ${rule##*/} and the config: $*" >&2; exit 1; }
}

expect_broken "$COMMENTS" SOURCE_FILES "$CL"
expect_broken "$COMMENTS" SOURCE_FILES "$CL" 'SOURCE_FILES='
expect_broken "$COMMENTS" SOURCE_FILES "$CL" "SOURCE_FILES='('"
expect_broken "$COMMENTS" COMMENT_LINE "$SRC" "COMMENT_LINE='[a-'"
expect_broken "$SIZE" SOURCE_FILES "$MAX"
expect_broken "$SIZE" SOURCE_FILES "$MAX" 'SOURCE_FILES='
expect_broken "$SIZE" SOURCE_FILES "$MAX" "SOURCE_FILES='src('"
for bad in 0 00 -1 +5 1.5 abc 5x "' 5'" "'5 '" "\$'5\\t'" "\$'\\xff'" "\$'1\\n2'"; do
  expect_broken "$SIZE" MAX_FILE_LINES "$SRC" "MAX_FILE_LINES=$bad"
done
for rule in "$COMMENTS" "$SIZE"; do
  expect_broken "$rule" .factory/config "$SRC" "$CL" "$MAX" "COMMENT_LINE='unterminated"
done

# The other rule's settings.
fx_config "$SRC" "$CL" 'MAX_FILE_LINES=abc'
fx_run "$COMMENTS"
expect_found src/A.cs:1
fx_config "$SRC" "$MAX" "COMMENT_LINE='('"
fx_run "$SIZE"
expect_found src/A.cs:2

rm "$WORK/.factory/config"
mkdir "$WORK/.factory/config"
for rule in "$COMMENTS" "$SIZE"; do
  fx_run "$rule"
  expect_status 2
  grep -qF .factory/config "$OUT" || fail "${rule##*/} doesn't name .factory/config"
done
exit 0
