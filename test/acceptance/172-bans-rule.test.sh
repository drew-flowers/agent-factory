#!/usr/bin/env bash
# #172: skills/shape/templates/rules/bans.sh, run on a git repo with a .factory/bans list. In each case below,
# bans.sh runs from another folder, so it reads the checkout it's given, not the current one.
# - Given a .factory/bans with the block `ban: \bmapfile\b`, `in: \.sh$`, `use: a while read loop`, and a tracked
#   file a.sh whose line 3 holds `$MF -t x`, when bans.sh <checkout> runs, then it prints one line that starts with
#   `a.sh:3: ` and ends with `a while read loop`, and exits 1.
# - Given a ban that matches two lines of one file, then bans.sh prints a line for each, with each line's number.
# - Given two blocks with a blank line between them, each with its own in: and use:, when each ban matches a file it
#   covers, then bans.sh prints each match with the use: text of its own block. The second use: text holds
#   characters that a printf format, sed or the shell would change. Each file also holds the other ban's text,
#   which the other block doesn't cover, so neither block uses the other's in:.
# - Given a covered file whose name has a space or starts with a dash, when it holds a match, then the printed line
#   names the file as git names it: the path from the checkout's root that git ls-files prints.
# - Given the same ban, when the only match is in a tracked a.py, or in a file that git doesn't track, then bans.sh
#   prints nothing and exits 0. "A file that git doesn't track": a new .sh file that isn't added, and one that
#   .gitignore ignores. A tracked .sh file without the banned text is there too.
# - Given an empty .factory/bans, or no .factory/bans, then bans.sh prints nothing and exits 0. Empty: no bytes, or
#   only blank lines. "No .factory/bans": no file, and no .factory folder either. A tracked file holds text that
#   the first case's ban would match.
# - Given a block with no ban:, no in: or no use: line, or a ban: regex that grep -E can't read, then bans.sh exits 2
#   and names the line of .factory/bans where that block starts. The bad block is the second, after a good block
#   that matches a tracked file and two blank lines, so it starts on line 6. "Names the line": the output, stdout or
#   stderr, holds ".factory/bans:6".
# Each case starts from the same repo, with a .factory folder and one commit.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/172-lib.sh"
fx_bans_repo
fx_save repo

# fx_file <path> <line>...: as 172-lib.sh's, with no mkdir for a file at the root.
fx_file() {
  local path="$1"
  shift
  case "$path" in */*) mkdir -p "$WORK/${path%/*}" ;; esac
  printf '%s\n' "$@" > "$WORK/$path"
}

# track <path>...: add the files and commit them.
track() {
  git -C "$WORK" add -- "$@" >/dev/null 2>&1 || fail "git add $*"
  g commit -q -m "Add files"
}

# One match.
fx_bans "$BAN_MF"
fx_file a.sh '#!/usr/bin/env bash' 'echo start' "$MF -t x" 'echo done'
track a.sh
fx_bans_run
expect_status 1
expect_lines 1
expect_finding "a.sh:3: " "a while read loop"

# Two lines of one file.
fx_restore repo
fx_bans "$BAN_MF"
fx_file a.sh '#!/usr/bin/env bash' "$MF -t x < a" 'echo one' 'echo two' "  $MF y < b" 'echo end'
track a.sh
fx_bans_run
expect_status 1
expect_lines 2
expect_finding "a.sh:2: " "a while read loop"
expect_finding "a.sh:5: " "a while read loop"

# Two blocks.
fx_restore repo
# shellcheck disable=SC2016 # The $ and backticks are text for bans.sh to print as they are.
use2='the logger & not print/printf \1 %s $HOME `x` 50%'
fx_bans "$(printf '%s\n\n%s\n%s\n%s' "$BAN_MF" 'ban: \bprint\(' 'in: \.py$' "use: $use2")"
fx_file a.sh 'echo start' "$MF -t x" 'print("x")'
fx_file lib/b.py 'import os' 'x = 1' 'print(x)' "$MF = 2"
track a.sh lib/b.py
fx_bans_run
expect_status 1
expect_lines 2
expect_finding "a.sh:2: " "a while read loop"
expect_finding "lib/b.py:3: " "$use2"

# Odd names.
fx_restore repo
fx_bans "$BAN_MF"
fx_file 'my file.sh' 'echo a' "$MF -t x"
fx_file '-e.sh' "$MF -t x"
fx_file 'sub dir/--n.sh' 'echo a' 'echo b' "$MF -t x"
track 'my file.sh' '-e.sh' 'sub dir/--n.sh'
fx_bans_run
expect_status 1
expect_lines 3
expect_finding "my file.sh:2: " "a while read loop"
expect_finding "-e.sh:1: " "a while read loop"
expect_finding "sub dir/--n.sh:3: " "a while read loop"

# Files that the ban doesn't cover.
for where in py untracked ignored; do
  fx_restore repo
  fx_bans "$BAN_MF"
  fx_file b.sh '#!/usr/bin/env bash' 'echo fine'
  case "$where" in
    py) fx_file a.py "$MF -t x"; track b.sh a.py ;;
    untracked) fx_file a.sh "$MF -t x"; track b.sh ;;
    ignored) fx_file .gitignore 'out/'; fx_file out/a.sh "$MF -t x"; track b.sh .gitignore ;;
  esac
  fx_bans_run
  expect_status 0
  [ ! -s "$OUT.stdout" ] || fail "with the match in $where, bans.sh printed something"
done

# An empty list, or none.
for list in none-file none-folder empty blank-lines; do
  fx_restore repo
  fx_file a.sh "$MF -t x"
  track a.sh
  case "$list" in
    none-file) ;;
    none-folder) rmdir "$WORK/.factory" ;;
    empty) : > "$WORK/.factory/bans" ;;
    blank-lines) printf '\n\n\n' > "$WORK/.factory/bans" ;;
  esac
  fx_bans_run
  expect_status 0
  [ ! -s "$OUT.stdout" ] || fail "with .factory/bans $list, bans.sh printed something"
done

# A bad block.
for bad in no-ban no-in no-use paren bracket; do
  case "$bad" in
    no-ban) block="$(printf 'in: \\.py$\nuse: the logger')" ;;
    no-in) block="$(printf 'ban: \\bprint\\(\nuse: the logger')" ;;
    no-use) block="$(printf 'ban: \\bprint\\(\nin: \\.py$')" ;;
    paren) block="$(printf 'ban: print(\nin: \\.py$\nuse: the logger')" ;;
    bracket) block="$(printf 'ban: [a-\nin: \\.py$\nuse: the logger')" ;;
  esac
  fx_restore repo
  fx_bans "$(printf '%s\n\n\n%s' "$BAN_MF" "$block")"
  fx_file a.sh "$MF -t x"
  fx_file b.py 'print(1)' 'a-z'
  track a.sh b.py
  fx_bans_run
  expect_status 2
  grep -Eq '\.factory/bans:6([^0-9]|$)' "$OUT" || fail "with the bad block $bad, the output doesn't name .factory/bans:6"
done
exit 0
