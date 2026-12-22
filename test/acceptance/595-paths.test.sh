#!/usr/bin/env bash
# #595: Property, seed 17: for every path in the class of tracked paths under src/ with spaces, quotes, a leading
# dash or letters outside ASCII, each rule reports a finding in that file with its path. The edges: a path with one
# of each, and a file name that starts with a dash.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/595-lib.sh"
fx_src_repo
RANDOM=17
parts=(a b ' ' "'" '"' - é ß 日)

# component: set C to 1 to 6 parts, sometimes with a dash first.
component() {
  local n=$((RANDOM % 6 + 1))
  C=""
  [ $((RANDOM % 3)) != 0 ] || C="-"
  while [ "$n" -gt 0 ]; do C="$C${parts[$((RANDOM % ${#parts[@]}))]}"; n=$((n - 1)); done
}

# The edges first, then the generated paths. The number in each name keeps the paths apart.
paths=("src/-d é/a 'b\" c" "src/-dash.cs" "src/-")
i=0
while [ "$i" -lt 60 ]; do
  component; p="src/$C.d$i"
  if [ $((RANDOM % 2)) = 0 ]; then component; p="$p/$C"; fi
  paths+=("$p")
  i=$((i + 1))
done
for p in "${paths[@]}"; do fx_file "$p" '// a comment' 'x' 'y'; done
fx_track

fx_config "SOURCE_FILES='^src/'" "COMMENT_LINE='^//'" 'MAX_FILE_LINES=2'
want=()
for p in "${paths[@]}"; do want+=("$p:1"); done
fx_run "$COMMENTS"
expect_found "${want[@]}"
want=()
for p in "${paths[@]}"; do want+=("$p:3"); done
fx_run "$SIZE"
expect_found "${want[@]}"
exit 0
