# shellcheck shell=bash
# shellcheck disable=SC2034 # STATUS is read by expect_status, from test/lib/factory.sh.
# For the #172 tests: a throwaway git repo with a .factory/bans list, and a way to run bans.sh on it.
# Source test/lib/factory.sh first.
BANS="$ROOT/skills/shape/templates/rules/bans.sh"
# The banned word, built in two parts, so that a ban on it in this repo doesn't match this file.
MF=map; MF="${MF}file"
# The first criterion's ban, as three lines of .factory/bans.
BAN_MF="$(printf 'ban: \\b%s\\b\nin: \\.sh$\nuse: a while read loop' "$MF")"

# fx_bans_repo: a new git repo in $WORK with a .factory folder and one commit.
fx_bans_repo() {
  git init -q "$WORK" || fail "git init"
  mkdir -p "$WORK/.factory"
  echo "a product" > "$WORK/README.md"
  g add -A
  g commit -q -m "Start"
}

# fx_bans <text>: write <text> and a newline as .factory/bans.
fx_bans() { printf '%s\n' "$1" > "$WORK/.factory/bans"; }

# fx_file <path> <line>...: write a file in $WORK with one line for each argument.
fx_file() {
  local path="$1"
  shift
  mkdir -p "$(dirname "$WORK/$path")"
  printf '%s\n' "$@" > "$WORK/$path"
}

# fx_tracked <path> <line>...: as fx_file, then commit the file.
fx_tracked() {
  fx_file "$@"
  git -C "$WORK" add -- "$1" >/dev/null 2>&1 || fail "git add $1"
  g commit -q -m "Add a file"
}

# fx_bans_run: run bans.sh on $WORK from another folder. Sets STATUS; stdout is in $OUT.stdout, and both
# stdout and stderr in $OUT.
fx_bans_run() {
  STATUS=0
  (cd "$FX" && "$BANS" "$WORK") > "$OUT.stdout" 2> "$OUT.stderr" || STATUS=$?
  cat "$OUT.stdout" "$OUT.stderr" > "$OUT"
}

# expect_lines <n>: bans.sh printed exactly <n> lines on stdout.
expect_lines() {
  local n
  n="$(wc -l < "$OUT.stdout" | tr -d ' ')"
  [ "$n" = "$1" ] || fail "expected $1 lines on stdout, got $n"
}

# expect_finding <start> <end>: a line of stdout starts with <start> and ends with <end>.
expect_finding() {
  local line
  while IFS= read -r line; do
    case "$line" in "$1"*"$2") return 0 ;; esac
  done < "$OUT.stdout"
  fail "no line that starts with '$1' and ends with '$2'"
}
