#!/usr/bin/env bash
# audit.sh on fenced code blocks that the #458 tests don't cover. A fence closes only at a line that has a run of
# the opening character, at least as long, and nothing after it but spaces or tabs. A line with an info string, such
# as "```bash", doesn't close an open fence, so a "## " line after it is still in the fence. This holds for the
# sections that --base sends and for the sections of a case file.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/277-lib.sh"
source "$(dirname "$0")/../acceptance/458-lib.sh"

# The fences of each file. In info.md, lines 3-8 are one fence: "```bash" doesn't close it.
info=('## One' 'Text.' '```md' 'in fence' '```bash' '## Inside' 'still fence' '```' '## Two' 'Two body.')
# In long.md, "```" doesn't close a fence that "````" opened, and "~~~" doesn't close a "```" fence.
long=('## One' '````' '```' '## Inside' '~~~' '```' '````' '## Two' 'Two body.')
# In spaces.md, a closing line with spaces and a tab after it closes the fence.
spaces=('## One' '```' 'code' $'```  \t' '## Two' 'Two body.')
repo_init
fx_text info.md "${info[@]}"
fx_text long.md "${long[@]}"
fx_text spaces.md "${spaces[@]}"
commit base
cg branch base
python3 - "$CO" <<'PY'
import sys
co = sys.argv[1]
for name, n, line in (("info.md", 7, "still fence, changed"), ("long.md", 4, "## Inside, changed"),
                      ("spaces.md", 6, "Two body, changed.")):
    p = "%s/%s" % (co, name)
    lines = open(p).read().split("\n")
    lines[n - 1] = line
    open(p, "w").write("\n".join(lines))
PY
commit head

# sends <file> <description>: audit.sh --base base <file> asks claude once, and sends what <description> says.
sends() {
  answers none
  audit_run --base base "$1"
  expect_status 0
  expect_stdout 'audit: none'
  expect_calls 1
  expect_message 1 HEAD "$1 $2"
}
sends info.md 'sent 1-8 named 7'
sends long.md 'sent 1-7 named 4'
sends spaces.md 'sent 5-6 named 6'

# A case file whose State holds a fence that a line with an info string seems to close keeps its Criterion.
fx_text case.md '## State' 'A state.' '```md' 'x' '```bash' 'y' '```' '' '## Criterion' 'The reader stops.'
answers none none
audit_run --case case.md info.md
expect_status 0
expect_stdout 'audit: none'
call_got 1 'The reader stops.'
