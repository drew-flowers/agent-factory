# shellcheck shell=bash
# The form of a "factory-verdict:" line: the mark, the verdict, and the commit that it judges. Source it. Runs on
# macOS's bash 3.2.

VERDICT_MARK='factory-verdict: '

# verdict_pattern <verdict> [commit]: print the regex of a verdict line, where <verdict> and <commit> are regexes too.
# With <commit>, the line names it, and white space or the end follows. With none, a line that names no commit is a
# verdict line too, and a space or the end follows the verdict.
verdict_pattern() {
  if [ -n "${2:-}" ]; then printf '^%s%s %s([[:space:]]|$)' "$VERDICT_MARK" "$1" "$2"
  else printf '^%s%s( |$)' "$VERDICT_MARK" "$1"
  fi
}
