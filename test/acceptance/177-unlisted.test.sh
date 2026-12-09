#!/usr/bin/env bash
# #177: Given a file that isn't on the list, the rule gives no finding for it.
# New scripts, a listed name in another folder or with more after it, a test, and the files that the issue puts out
# of scope, each with a comment that a listed file would get a finding for. The listed script beside them is clean.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/177-lib.sh"
listed_sh
fx_file "$SH" "$(printf '%s\n' '#!/usr/bin/env bash' '# What the script does.' 'set -u' 'echo done')"
for f in new.sh skills/new/tools/new.sh "x/$SH" "$SH.bak" test/acceptance/x.test.sh .factory/config \
  skills/shape/templates/config skills/ste/tools/ste-lint.py; do
  fx_file "$f" "$PROBE"
done
run_rule
expect_nothing
exit 0
