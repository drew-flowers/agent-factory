# shellcheck shell=bash
# For the #517 tests: factory-usage comments on a milestone's issues, a prices file of the test's own, and counts.sh run
# on them. Source test/lib/factory.sh, 183-lib.sh and 220-lib.sh first.

# p_prices <file text>: a copy of the plugin's skills in $FX/plugin whose run-milestone/prices holds the text, and
# COUNTS set to its counts.sh. counts.sh reads the prices that sit beside it.
p_prices() {
  rm -rf "$FX/plugin"
  mkdir -p "$FX/plugin"
  cp -R "$ROOT/skills" "$FX/plugin/skills"
  printf '%s\n' "$1" > "$FX/plugin/skills/run-milestone/prices"
  export COUNTS="$FX/plugin/skills/run-milestone/tools/counts.sh"
}

# p_usage <issue> <comment id> <line>...: a comment on the issue that starts with factory-usage: and holds the lines.
p_usage() {
  local n="$1" id="$2" body="factory-usage:" l
  shift 2
  for l in "$@"; do body="$body
$l"; done
  m_comment "$n" "$id" "$body"
}

# p_part: the output's "### Usage" part, from its heading to the end of the output.
p_part() { awk '/^### Usage[ \t]*$/ {on = 1} on' "$OUT"; }

# p_line <label>: the line of the part that gives <label>, such as "#12", "coordination" or "total".
p_line() { p_part | grep -E "^(- )?\*{0,2}$1\*{0,2}:" | head -n 1; }

# p_expect <label> <extended regex>...: the label's line exists and matches each regex.
p_expect() {
  local label="$1" line r
  shift
  line="$(p_line "$label")"
  [ -n "$line" ] || fail "no line for $label in the Usage part"
  for r in "$@"; do grep -qE -- "$r" <<<"$line" || fail "the line for $label doesn't match /$r/: $line"; done
}

# p_refute <label> <extended regex>: the label's line exists and doesn't match the regex.
p_refute() {
  local line
  line="$(p_line "$1")"
  [ -n "$line" ] || fail "no line for $1 in the Usage part"
  ! grep -qE -- "$2" <<<"$line" || fail "the line for $1 matches /$2/: $line"
}
