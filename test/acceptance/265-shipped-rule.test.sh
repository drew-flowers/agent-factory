#!/usr/bin/env bash
# #265: .factory/rules/shipped.sh, run on a throwaway checkout.
# - Given a file under skills/ with a line that names an ADR by its number, such as `ADR 0030` or
#   `adrs/0030-sized.md`, when the rule runs, then it prints `<file>:<line>: shipped: <the fix>` and exits 1. The fix
#   says to give the reason in the file's own words, or to remove the reference. In a skill's prose, a script's
#   comment, a template and a file deeper down; in the forms ADR-0030, ADRs 0018, (ADR 0015) and a path under
#   docs/adrs/; on a CRLF line, a line with bytes that aren't UTF-8 or a NUL, and a last line with no newline. A
#   line with two references gives one finding. A line that names an ADR without its number gives none.
# - Given a file under skills/ with a line that names a file of this repo's docs/, then the rule gives the same
#   finding as for an ADR, and exits 1. That covers a path, such as `docs/specs/evals.md`, and a relative link, such
#   as `../../docs/specs/evals.md`. Also a README.md that isn't docs/README.md, a name that only starts with
#   README.md or roadmap.md, a file of docs/ named in a script, and a line that names docs/README.md and another
#   file of docs/.
# - File names with spaces or a leading dash are read like any other: each gives its finding, under its own name.
#   Also a folder with a leading dash, a name that is only spaces around a word, and names with glob characters and
#   a backslash.
# - Given the same lines in files outside skills/, such as docs/, .factory/ or test/, then the rule gives no
#   finding. Also CLAUDE.md, .github/, evals/, a file named skills.md, a folder whose name ends in skills, and a
#   skills/ folder that isn't at the checkout's root. When .claude/skills is a link to ../skills, as in this repo,
#   the rule judges skills/ once: a line there gives one finding, under skills/, and none under .claude/skills/.
# Each case starts from an empty checkout.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/265-lib.sh"

# fresh_checkout: empty the checkout, for the next case.
fresh_checkout() { rm -rf "$CO" && mkdir -p "$CO" || fail "can't empty the checkout"; }

# ADRs.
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

# Files of docs/.
fresh_checkout
fx_file skills/verify-pr/tools/eval.sh '#!/usr/bin/env bash' '# Grade each run: docs/specs/evals.md.' \
  'spec="$ROOT/docs/specs/evals.md"' 'echo ok'
fx_file skills/a/SKILL.md '# A' 'See [evals](../../docs/specs/evals.md).' 'No reference here.' \
  'The lab: `docs/lab/formal-methods/README.md`.' 'Not the index: docs/specs/README.md' \
  'Not the index either: docs/README.md.bak' 'Nor the roadmap: docs/roadmap.md2' \
  'Read docs/README.md, then docs/specs/trunk.md.' 'A table: docs/data.csv'
run_rule
expect_status 1
expect_finding skills/verify-pr/tools/eval.sh 2
expect_finding skills/verify-pr/tools/eval.sh 3
expect_finding skills/a/SKILL.md 2
expect_finding skills/a/SKILL.md 4
expect_finding skills/a/SKILL.md 5
expect_finding skills/a/SKILL.md 6
expect_finding skills/a/SKILL.md 7
expect_finding skills/a/SKILL.md 8
expect_finding skills/a/SKILL.md 9
expect_lines 9

# Odd names.
fresh_checkout
names=('skills/a b/c d.md' 'skills/a/-x.md' 'skills/-lead/--y.sh' 'skills/a/ sp .md' 'skills/a/[x]*?.md' \
  'skills/a/back\slash.md' 'skills/-n/-e')
for f in "${names[@]}"; do fx_file "$f" 'Text.' 'See ADR 0030.'; done
run_rule
expect_status 1
for f in "${names[@]}"; do expect_finding "$f" 2; done
expect_lines "${#names[@]}"

# Outside skills/.
fresh_checkout
lines=('See ADR 0030.' 'See adrs/0030-sized.md.' 'Grade it: docs/specs/evals.md.' \
  'See [evals](../../docs/specs/evals.md).')
for f in docs/adrs/0035-x.md docs/specs/factory.md .factory/rules/r.sh .factory/check.sh test/acceptance/1-a.test.sh \
  test/lib/x.sh CLAUDE.md .github/workflows/check.yml evals/work-issue/s/rubric.md skills.md myskills/a/SKILL.md \
  test/skills/a/SKILL.md docs/skills/b.md; do
  fx_file "$f" "${lines[@]}"
done
run_rule
expect_nothing

fx_file skills/a/SKILL.md '# A' 'See ADR 0030.'
mkdir -p "$CO/.claude"
ln -s ../skills "$CO/.claude/skills"
[ -f "$CO/.claude/skills/a/SKILL.md" ] || fail "can't make the link .claude/skills"
run_rule
expect_status 1
expect_finding skills/a/SKILL.md 2
expect_lines 1
exit 0
