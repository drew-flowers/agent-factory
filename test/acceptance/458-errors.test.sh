#!/usr/bin/env bash
# #458: With --base, audit.sh exits 2 for each cause for which it exits 2 without --base. It also exits 2, with
# nothing on standard output and the reason on standard error, in each of these cases:
# - an argument with a range :<from>-<to>. The reason names the argument.
# - a <ref> that git can't resolve to a commit: a name that isn't there, an empty ref, a ref with white space around
#   it, a leading dash, a newline, bytes that aren't UTF-8, a very long ref, a blob and a tree. The error names the
#   ref.
# - a path that isn't a file at HEAD: a file that isn't committed, a file that doesn't exist, a folder, a file
#   outside the repo, and a file that the base has and HEAD doesn't. The error names the path.
# - a current folder that isn't in a git repo.
# The causes without --base: no value after --base, a second --base, no file, a case file that doesn't exist or
# has no sections, no claude on PATH (also when no file has a changed line), a claude that fails, and two answers
# in turn that audit.sh can't read.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
source "$(dirname "$0")/458-lib.sh"

repo_init
fx_text skill.md '## One' 'Run the check.' 'Push.'
fx_text same.md '## One' 'Run the check.'
fx_text gone.md '## One' 'Run the check.'
fx_text 'sub/in.md' '## One' 'Run the check.'
fx_text case.md '## State' '' 'The check is slow.' '' '## Criterion' '' 'A reader runs the check.'
fx_text nostate.md '## Criterion' '' 'A reader runs the check.'
commit base
cg branch base
fx_text skill.md '## One' 'Run the check twice.' 'Push.'
rm "$CO/gone.md"
commit head
fx_text untracked.md '## One' 'Run the check.'
printf '## One\nRun.\n' > "$FX/outside.md"

# refused <text> <args>...: audit.sh <args> exits 2, says why, names <text>, and doesn't run claude.
refused() {
  local text="$1"
  shift
  answers none
  audit_run "$@"
  expect_error "$text"
  expect_calls 0
}

refused skill.md:1-2 --base base skill.md:1-2
refused skill.md:2-3 --base base same.md skill.md:2-3

long="$(head -c 5000 /dev/zero | tr '\0' r)"
for ref in nope ' base' 'base ' -x $'base\nx' "$long" 'HEAD:skill.md' 'base^{tree}'; do
  refused "$ref" --base "$ref" skill.md
done
refused '' --base '' skill.md
refused base --base $'base\xff' skill.md

for p in untracked.md missing.md sub sub/ ../outside.md "$FX/outside.md" gone.md; do
  refused "$p" --base base "$p"
done

mkdir -p "$FX/plain"
printf '## One\nRun.\n' > "$FX/plain/skill.md"
answers none
audit_in "$FX/plain" --base base skill.md
expect_error
expect_calls 0

refused usage skill.md --base
refused usage --base base --base base skill.md
refused usage --base base
refused missing.md --base base --case missing.md skill.md
refused nostate.md --base base --case nostate.md skill.md

nopath="$(no_claude_path)"
PATH="$nopath" command -v claude >/dev/null && fail "the test's PATH still has claude"
for f in skill.md same.md; do
  PATH="$nopath" audit_run --base base "$f"
  expect_error claude
done

answers none
echo 3 > "$B/exit"
audit_run --base base skill.md
expect_error 'claude exited 3'
rm "$B/exit"

answers 'I found nothing.' 'Nothing again.'
audit_run --base base skill.md
expect_error
expect_calls 2
answers none 'I found nothing.' 'Nothing again.'
audit_run --base base --case case.md skill.md
expect_error
expect_calls 3
exit 0
