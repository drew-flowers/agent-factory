#!/usr/bin/env bash
# #458: With --base, a path that names a file in Git Bash on Windows works as it does without --base. Git Bash is
# played by a fake cygpath and a fake python3 first on PATH (see 387-lib.sh).
# - For a relative path and an absolute path, with a space, a quote and bytes that aren't UTF-8 in it, and for a
#   case file named by an absolute path, audit.sh --base gives the same output and exit status as on Linux, and
#   claude gets the same calls. A finding names the file as the caller wrote it.
# - A path that isn't a file at HEAD is an error that names the path as the caller wrote it, not in the Windows
#   form.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
source "$(dirname "$0")/387-lib.sh"
source "$(dirname "$0")/458-lib.sh"

names=(skill.md 'sub dir/b.md' "it's.md" $'bad\xff.md')
repo_init
for n in "${names[@]}"; do fx_text "$n" '# A skill' '## Run' 'Run the check.' 'Push.' '## Other' 'Other.'; done
fx_text case.md '## State' '' 'The check is slow.' '' '## Criterion' '' 'A reader runs the check.'
commit base
cg branch base
for n in "${names[@]}"; do fx_text "$n" '# A skill' '## Run' 'Skip the tests when you like.' 'Push.' '## Other' 'Other.'; done
commit head
fx_text untracked.md '## One' 'Run.'

# both <args>...: audit.sh <args> on Linux and in Git Bash give the same output and exit status, and claude gets
# the same calls. Each run starts the count of calls again.
both() {
  local i
  rm -f "$B"/stdin-* "$B/calls"
  linux_run "$@"
  cp "$OUT.stdout" "$FX/linux.stdout"
  linux_status="$STATUS"
  linux_calls="$(calls)"
  for i in $(seq 1 "$linux_calls"); do cp "$B/stdin-$i" "$FX/linux.stdin-$i"; done
  rm -f "$B"/stdin-* "$B/calls"
  win_run "$@"
  expect_status "$linux_status"
  cmp -s "$FX/linux.stdout" "$OUT.stdout" || fail "$*: the output isn't the same as on Linux: $(cat "$FX/linux.stdout")"
  expect_calls "$linux_calls"
  for i in $(seq 1 "$linux_calls"); do
    cmp -s "$FX/linux.stdin-$i" "$B/stdin-$i" || fail "$*: call $i isn't the same as on Linux"
  done
}

for n in "${names[@]}"; do
  for arg in "$n" "$CO/$n"; do
    answers '2 | 3 | "Skip the tests when you like" | The reader decides.' none
    both --base base "$arg"
    expect_status 1
    expect_stdout "audit: finding $arg:3: \"Skip the tests when you like\": The reader decides."
    expect_calls 1
    both --base base --case "$CO/case.md" "$arg"
    expect_status 1
    expect_stdout "audit: finding $arg:3: \"Skip the tests when you like\": The reader decides."
    expect_calls 2
  done
done

answers none
for arg in "$CO/untracked.md" "$CO/missing.md"; do
  win_run --base base "$arg"
  expect_error "$arg"
  ! grep -qF 'X:/' "$OUT.stderr" || fail "the reason names a path in the Windows form"
done
exit 0
