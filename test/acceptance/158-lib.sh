# shellcheck shell=bash
# For the #158 tests. Source it after test/lib/factory.sh and 116-lib.sh.
# "More than 9 digits" covers values that wrap in bash's 64-bit numbers, to 1 (18446744073709551617) or to a
# negative number (9223372036854775808), and values far beyond them.

# shellcheck disable=SC2034 # The tests that source this read HUGE.
HUGE=(18446744073709551617 9223372036854775808 99999999999999999999999 1000000000)

# fake_sleep: make $FX/158-sleep/sleep, a sleep that logs its arguments, one call a line, to $FX/158-sleeps, and
# returns at once. Put $FX/158-sleep in front of PATH for one run of a script. Empties the log.
fake_sleep() {
  mkdir -p "$FX/158-sleep"
  printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >> "%s"\nexit 0\n' "$FX/158-sleeps" > "$FX/158-sleep/sleep"
  chmod +x "$FX/158-sleep/sleep"
  : > "$FX/158-sleeps"
}

# sleeps: the arguments of each call to the fake sleep, one call a line.
sleeps() { cat "$FX/158-sleeps"; }

# lock_repo: a fresh repo on branch issue-5-change with a new acceptance test, ready for lock-tests.sh, and no
# lock workflow, so no tag comes unless the test makes one.
lock_repo() {
  rm -rf "$ORIGIN" "$WORK"
  fx_repo main on
  export FAKE_GH_ACTIONS=""
  fx_issue_branch 5
  fx_write_test 5 'exit 0'
}

# tag_after_polls <k>: make $FX/158-git/git, a git that counts lock-tests.sh's looks on origin for the tag
# acceptance/5 ("polls") in $FX/158-tag-polls. Before it answers poll <k>, origin gets the tag, at the head of
# origin's issue-5-change branch, which is the lock commit. Put $FX/158-git in front of PATH for one run of
# lock-tests.sh.
tag_after_polls() {
  local real
  real="$(command -v git)"
  mkdir -p "$FX/158-git"
  : > "$FX/158-tag-polls"
  cat > "$FX/158-git/git" <<GIT
#!/usr/bin/env bash
case " \$* " in
  *" ls-remote "*refs/tags/acceptance/5*)
    echo poll >> "$FX/158-tag-polls"
    if [ "\$(wc -l < "$FX/158-tag-polls" | tr -d ' ')" = "$1" ]; then
      "$real" -C "$ORIGIN" tag acceptance/5 refs/heads/issue-5-change
    fi
    ;;
esac
exec "$real" "\$@"
GIT
  chmod +x "$FX/158-git/git"
}

# tag_polls: how many times lock-tests.sh looked for the tag.
tag_polls() { wc -l < "$FX/158-tag-polls" | tr -d ' '; }

# NOT_DIGITS: values that aren't a run of digits: letters, a decimal, signs, white space around a number, hex,
# an exponent, a unit, a digit that isn't ASCII, a byte that isn't valid UTF-8, a control character or a newline
# after a number, and huge numbers with a sign, a letter, white space or a newline.
# shellcheck disable=SC2034
NOT_DIGITS=(abc 2.5 -3 +3 " 3" "3 " 0x10 1e3 3s "٣" $'\xff' $'3\t' $'3\x01' $'3\n'
  18446744073709551617x -18446744073709551617 +9223372036854775808 " 18446744073709551617"
  $'99999999999999999999\n')
