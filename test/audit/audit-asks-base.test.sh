#!/usr/bin/env bash
# The call of audit.sh --base --case that asks whether the words of a finding on an unchanged line are a trap at the
# base, on inputs that the #513 tests don't cover: its system prompt, an answer that quotes other words, a heading
# line that comes more than once, and findings in two files.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/277-lib.sh"
source "$(dirname "$0")/../acceptance/458-lib.sh"

repo_init
fx_text case.md '## State' '' 'The check is slow.' '' '## Criterion' '' 'A reader runs the tests.'
fx_text a.md '## Steps' 'One.' 'Skip one when you like.' '## Steps' 'Two.' 'Skip two when you like.'
fx_text b.md '## Run' 'Run.' 'Stop when you like.'
commit base
cg branch base
# Changed lines: 2 and 5 of a.md, 2 of b.md.
fx_text a.md '## Steps' 'One now.' 'Skip one when you like.' '## Steps' 'Two now.' 'Skip two when you like.'
fx_text b.md '## Run' 'Run now.' 'Stop when you like.'
commit head

# arg_of <n> <flag>: print the argument after <flag> in call <n> of the fake claude.
arg_of() {
  python3 - "$B/args-$1" "$2" <<'PY'
import sys
args = open(sys.argv[1], "rb").read().split(b"\0")
sys.stdout.buffer.write(args[args.index(sys.argv[2].encode()) + 1])
PY
}

# The asking call's system prompt says how to judge the quoted words; the two readings' prompts don't.
answers '2 | 3 | "Skip one when you like" | A.' none none
audit_run --base base --case case.md a.md
expect_calls 3
expect_status 1
for n in 1 2 3; do arg_of "$n" --system-prompt > "$FX/system-$n"; done
grep -qF '# The words' "$FX/system-3" || fail "call 3's system prompt doesn't say how to judge the words"
! grep -qF '# The words' "$FX/system-1" || fail "call 1's system prompt names the words"
! grep -qF '# The words' "$FX/system-2" || fail "call 2's system prompt names the words"
call_got 3 '"Skip one when you like"'

# An answer that quotes other words of the base section isn't about the finding's words: the finding prints.
answers '2 | 3 | "Skip one when you like" | A.' none '2 | 2 | "One." | Other words.'
audit_run --base base --case case.md a.md
expect_calls 3
expect_status 1
expect_stdout 'audit: finding a.md:3: "Skip one when you like": A.'

# The second "## Steps" at HEAD asks about the second "## Steps" at the base, and not the first.
answers '2 | 6 | "Skip two when you like" | B.' none '2 | 6 | "Skip two when you like" | At the base.'
audit_run --base base --case case.md a.md
expect_calls 3
expect_status 0
call_got 3 "$(printf '## Steps\nTwo.\nSkip two when you like.\n')"
! grep -qF 'One.' "$B/stdin-3" || fail "call 3 holds the first section"

# Findings in two files: each asking call sends the base section of its own file.
answers "$(printf '%s\n%s' '2 | 3 | "Skip one when you like" | A.' '2 | 3 | "Stop when you like" | C.')" none none \
  '2 | 3 | "Stop when you like" | At the base.'
audit_run --base base --case case.md a.md b.md
expect_calls 4
expect_status 1
expect_stdout 'audit: finding a.md:3: "Skip one when you like": A.'
! grep -qF 'Stop when you like' "$B/stdin-3" || fail "call 3 holds b.md"
call_got 4 "$(printf '## Run\nRun.\nStop when you like.\n')"
! grep -qF 'Skip one' "$B/stdin-4" || fail "call 4 holds a.md"
exit 0
