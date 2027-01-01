# shellcheck shell=bash
# The queue issue, which waits for /shape. queue.sh and ../../run-milestone/tools/file-counts.sh source this file,
# after github-write.sh, which gives R, SELF and call. Runs on macOS's bash 3.2.
: "${R-}" "${SELF-}"
QUEUE_LABEL=factory:needs-refinement
export QUEUE_SOURCES="run|probe|reading|owner"

# post_queue_issue <title> <source> [<mark>]: create a queue issue, and print its number. Its body is standard input,
# then the line "factory-source: <source>", then <mark> as the last line, when given. <source> is one of
# $QUEUE_SOURCES. On failure, it names the call, or says that it can't make a temporary file, and returns 2.
post_queue_issue() {
  local body rc=0
  body="$(mktemp "${TMPDIR:-/tmp}/queue.XXXXXX")" || { echo "$SELF: can't make a temporary file" >&2; return 2; }
  cat > "$body"
  if [ -s "$body" ] && [ "$(tail -c 1 "$body" | od -An -tx1 | tr -d ' ')" != 0a ]; then echo >> "$body"; fi
  echo "factory-source: $2" >> "$body"
  printf '%s' "${3:-}" >> "$body"
  call POST "$R/issues" -f title="$1" -F body=@- -f "labels[]=$QUEUE_LABEL" --jq .number < "$body" || rc=$?
  rm -f "$body"
  return "$rc"
}
