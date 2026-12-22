# shellcheck shell=bash
# shellcheck disable=SC2034 # STATUS is read by expect_status, from test/lib/factory.sh.
# For the #595 tests: a throwaway git repo, its .factory/config, and a way to run a shipped rule on it.
# Source test/lib/factory.sh first.
COMMENTS="$ROOT/skills/shape/templates/rules/comments.sh"
SIZE="$ROOT/skills/shape/templates/rules/file-size.sh"

# fx_src_repo: a new git repo in $WORK with a .factory folder.
fx_src_repo() {
  git init -q "$WORK" || fail "git init"
  mkdir -p "$WORK/.factory" "$WORK/src"
}

# fx_config <line>...: write .factory/config with one line for each argument.
fx_config() { printf '%s\n' "$@" > "$WORK/.factory/config"; }

# fx_file <path> <line>...: write a file in $WORK with one line for each argument.
fx_file() {
  local path="$WORK/$1"
  shift
  mkdir -p "${path%/*}"
  printf '%s\n' "$@" > "$path"
}

# fx_track: add every file of the repo and commit them.
fx_track() { g add -A; g commit -q -m "Add files"; }

# fx_run <rule> [NAME=value...]: run <rule> on $WORK from another folder, with each NAME=value in its
# environment. Sets STATUS; stdout is in $OUT.stdout, and both stdout and stderr in $OUT.
fx_run() {
  local rule="$1"
  shift
  STATUS=0
  (cd "$FX" && env "$@" "$rule" "$WORK") > "$OUT.stdout" 2> "$OUT.stderr" || STATUS=$?
  cat "$OUT.stdout" "$OUT.stderr" > "$OUT"
}

# expect_quiet: the rule exited 0 and printed nothing.
expect_quiet() {
  expect_status 0
  [ ! -s "$OUT" ] || fail "the rule printed something"
}

# expect_found <path:line>...: the rule exited 1, and printed exactly one line for each argument, which starts with
# the argument and ": " and goes on.
expect_found() {
  local want line n
  expect_status 1
  n="$(wc -l < "$OUT.stdout" | tr -d ' ')"
  [ "$n" = "$#" ] || fail "expected $# lines on stdout, got $n"
  for want in "$@"; do
    n=0
    while IFS= read -r line; do
      case "$line" in "$want: "?*) n=$((n + 1)) ;; esac
    done < "$OUT.stdout"
    [ "$n" = 1 ] || fail "expected one line that starts with '$want: ', got $n"
  done
}
