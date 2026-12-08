#!/usr/bin/env bash
# audit.sh matches a quote with its Markdown marks dropped in cases the #287 tests don't cover: words across a line
# break, a quote that keeps only some of the marks, marks next to punctuation, and a quote that matches only in a
# later part of the text. A long run of marks in the text, with a quote that isn't there, still ends at once
# with exit 2.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/277-lib.sh"

fx_text skill.md 'Run the check.' 'If the **runner** refuses' 'to `start`, go on.'
fx_answer '2 | "If the runner refuses to start, go on" | Why.'
audit_run skill.md
expect_status 1
expect_stdout 'audit: finding skill.md:2: "If the runner refuses to start, go on": Why.'

fx_answer '2 | "If the **runner** refuses to start, go on" | Why.'
audit_run skill.md
expect_status 1
expect_stdout 'audit: finding skill.md:2: "If the **runner** refuses to start, go on": Why.'

fx_text other.md 'Nothing here.' 'Say (`why`): **now**!'
fx_answer '2 | "Say (why): now!" | Why.'
audit_run skill.md other.md
expect_status 1
expect_stdout 'audit: finding other.md:2: "Say (why): now!": Why.'

# A long run of marks, and a quote that isn't in the text: exit 2, well inside the time limit.
fx_text long.md "Name: $(printf '_%.0s' $(seq 1 2000)) here and $(printf '*%.0s' $(seq 1 400)) there"
fx_answer '2 | "Name: ____ hare" | Why.' '2 | "**********x there" | Why.'
start="$(date +%s)"
audit_run long.md
expect_error 'Name: ____ hare'
[ $(( $(date +%s) - start )) -le 10 ] || fail "audit.sh took more than 10 seconds on long runs of marks"
fx_answer '2 | "**********x there" | Why.'
start="$(date +%s)"
audit_run long.md
expect_error 'x there'
[ $(( $(date +%s) - start )) -le 10 ] || fail "audit.sh took more than 10 seconds on long runs of marks"
exit 0
