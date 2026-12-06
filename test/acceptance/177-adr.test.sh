#!/usr/bin/env bash
# #177: Given a listed file, a comment line that holds `ADR` and four digits, such as `# See ADR 0019.`, gives no
# finding.
# In a function body and after code, indented or not. A comment that names an ADR without its four digits still
# gives a finding.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/177-lib.sh"
listed_sh
fx_file "$SH" "$(printf '%s\n' '#!/usr/bin/env bash' 'set -u' '# See ADR 0019.' 'echo a' \
  'f() {' '  # Rules: ADR 0023.' '  echo f' '}' '# See the ADR.' 'echo b')"
run_rule
expect_status 1
expect_lines 1
expect_finding "$SH" 9
exit 0
