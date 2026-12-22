#!/usr/bin/env bash
# #595: skills/shape/templates/rules/file-size.sh, run as <rule> <checkout> on one git repo.
# - With MAX_FILE_LINES unset or empty, it prints nothing and exits 0, though a source file has 5,000 lines. A
#   MAX_FILE_LINES in the environment isn't a setting.
# - With MAX_FILE_LINES=300, a source file of 300 lines gives nothing, and one of 301 lines gives one line,
#   "src/B.cs:301: <both counts and what to do>".
# - A last line with no newline counts.
# - A file that git doesn't track, and a file whose path doesn't match SOURCE_FILES, give nothing.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/595-lib.sh"
fx_src_repo
SRC="SOURCE_FILES='^src/.*\.cs\$'"
seq 1 5000 > "$WORK/src/big.cs"
fx_track

# Off.
fx_config "$SRC"
fx_run "$SIZE"
expect_quiet
fx_config "$SRC" 'MAX_FILE_LINES='
fx_run "$SIZE"
expect_quiet
fx_config "$SRC"
fx_run "$SIZE" 'MAX_FILE_LINES=1'
expect_quiet

# At the limit and over it, with files beside them that aren't source files.
g rm -q src/big.cs
mkdir -p "$WORK/src"
seq 1 300 > "$WORK/src/A.cs"
seq 1 301 > "$WORK/src/B.cs"
seq 1 400 > "$WORK/src/long.txt"
mkdir -p "$WORK/lib"
seq 1 400 > "$WORK/lib/long.cs"
fx_track
seq 1 400 > "$WORK/src/untracked.cs"
fx_config "$SRC" 'MAX_FILE_LINES=300'
fx_run "$SIZE"
expect_found src/B.cs:301
line="$(cat "$OUT.stdout")"
rest="${line#src/B.cs:301: }"
for word in 301 300 split; do
  case "$rest" in *"$word"*) ;; *) fail "the line doesn't say '$word': $line" ;; esac
done

# A last line with no newline. An empty file has no lines.
{ seq 1 300; printf 'last'; } > "$WORK/src/A.cs"
{ seq 1 299; printf 'last'; } > "$WORK/src/B.cs"
: > "$WORK/src/C.cs"
g add src/C.cs
fx_run "$SIZE"
expect_found src/A.cs:301

# A limit with leading zeros is that number, and one too large for the shell is never passed.
fx_config "$SRC" 'MAX_FILE_LINES=0299'
fx_run "$SIZE"
expect_found src/A.cs:300 src/B.cs:300
fx_config "$SRC" 'MAX_FILE_LINES=99999999999999999999'
fx_run "$SIZE"
expect_quiet
exit 0
