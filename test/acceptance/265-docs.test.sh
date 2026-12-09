#!/usr/bin/env bash
# #265: Given a file under skills/ with a line that names a file of this repo's docs/, then the rule gives the
# same finding as for an ADR, and exits 1. That covers a path, such as `docs/specs/evals.md`, and a relative link,
# such as `../../docs/specs/evals.md`.
# Also a README.md that isn't docs/README.md, a name that only starts with README.md or roadmap.md, a file of
# docs/ named in a script, and a line that names docs/README.md and another file of docs/.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/265-lib.sh"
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
exit 0
