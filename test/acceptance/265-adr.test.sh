#!/usr/bin/env bash
# #265: Given a file under skills/ with a line that names an ADR by its number, such as `ADR 0030` or
# `adrs/0030-sized.md`, when .factory/rules/shipped.sh runs, then it prints `<file>:<line>: shipped: <the fix>` and
# exits 1. The fix says to give the reason in the file's own words, or to remove the reference.
# In a skill's prose, a script's comment, a template and a file deeper down; in the forms ADR-0030, ADRs 0018,
# (ADR 0015) and a path under docs/adrs/; on a CRLF line, a line with bytes that aren't UTF-8 or a NUL, and a last
# line with no newline. A line with two references gives one finding. A line that names an ADR without its number
# gives none.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/265-lib.sh"
fx_file skills/a/SKILL.md '# A' 'Only tags on origin count (ADR 0015), so fetch them.' 'Read the ADR.' \
  'Sized by behaviour: ADR 0030.' 'See adrs/0030-sized.md.'
fx_file skills/a/tools/x.sh '#!/usr/bin/env bash' 'set -u' '# The first lock: ADR-0018, ADR 0021.' 'echo x'
fx_file skills/b/templates/flow.yml 'name: flow' '# ADRs 0018 and 0021 say why.' 'on: push'
fx_file skills/b/tools/deep/er/y.md 'Text.' 'Read [it](docs/adrs/0030-sized.md).'
mkdir -p "$CO/skills/c"
printf 'a\r\nSee ADR 0030.\r\n' > "$CO/skills/c/crlf.md"
printf 'a\n\377\376 ADR 0030\n\000 ADR 0031 \000\nb\nlast: ADR 0032' > "$CO/skills/c/bytes.md"
run_rule
expect_status 1
expect_finding skills/a/SKILL.md 2
expect_finding skills/a/SKILL.md 4
expect_finding skills/a/SKILL.md 5
expect_finding skills/a/tools/x.sh 3
expect_finding skills/b/templates/flow.yml 2
expect_finding skills/b/tools/deep/er/y.md 2
expect_finding skills/c/crlf.md 2
expect_finding skills/c/bytes.md 2
expect_finding skills/c/bytes.md 3
expect_finding skills/c/bytes.md 5
expect_lines 10
exit 0
