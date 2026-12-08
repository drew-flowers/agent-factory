#!/usr/bin/env bash
# audit.sh matches a quote with its Markdown marks dropped in cases the #287 tests don't cover: words across a line
# break, a quote that keeps only some of the marks, marks next to punctuation, and a quote that matches only in a
# later part of the text.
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
exit 0
