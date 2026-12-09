#!/usr/bin/env bash
# #265: Given a file under skills/ that names `docs/README.md` or `docs/roadmap.md`, which setup.sh installs, then
# the rule gives no finding.
# As a path, in backticks, as a relative link, with ./ before it, and at the end of a sentence. The folders that
# setup.sh's settings name, such as docs/specs, aren't files of docs/, and a pattern such as
# docs/specs/<area>.md names no file.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/265-lib.sh"
fx_file skills/a/SKILL.md '# A' 'Read the index, `docs/README.md`, then the roadmap, `docs/roadmap.md`.' \
  'See [the index](../../docs/README.md) and [the roadmap](../../docs/roadmap.md).' \
  'Or ./docs/README.md and ./docs/roadmap.md.' 'The roadmap is docs/roadmap.md.' \
  'A spec is `docs/specs/<area>.md`, and an ADR `docs/adrs/NNNN-<slug>.md`.'
fx_file skills/a/templates/config '# SPECS_DIR=docs/specs' '# ADRS_DIR=docs/adrs/'
fx_file skills/a/tools/setup.sh '#!/usr/bin/env bash' 'SPECS_DIR="${SPECS_DIR:-docs/specs}"' \
  'cp index "docs/README.md"'
run_rule
expect_nothing
exit 0
