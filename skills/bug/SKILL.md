---
name: bug
description: Turn something the owner saw go wrong into a ready GitHub issue, without the design gates of /shape, when it breaks behaviour the owner already approved. Reproduces it first, quotes the criterion or docs line it breaks and the purpose that line serves, writes criteria for the cases that purpose covers, and files it where it will be built. Use when the owner reports a bug, a regression or something that stopped working.
disable-model-invocation: true
argument-hint: "[what you saw]"
---

# Bug

The owner approves what "done" means in `/shape`. A bug is behaviour that contradicts something they already approved: a criterion on a closed issue, or a line in a spec or an ADR. Because "done" is already agreed, a bug needs no design and no gates, only proof that it's real, a pointer to what it breaks, and the purpose behind what it breaks. Anything else the owner reports is a design question, however much it looks like a bug, and belongs in `/shape`.

Report: $ARGUMENTS

## Workflow

1. **Read** `CLAUDE.md` and `.factory/config`. If there's no `.factory/config`, the factory isn't set up: tell the owner to run `/shape` and stop. Then read the docs index (`DOCS_DIR/README.md`, `docs/README.md` by default) on the trunk and on each open milestone branch. Read the specs and ADRs that bear on the report there too. A milestone's docs reach the trunk only when the owner merges its PR. `gh api "repos/{owner}/{repo}/milestones?state=open" --jq '.[].number'` lists the open milestones. The branch of milestone M is `milestone-<M>`, and `git show origin/<branch>:<path>` reads a file there. Skip a milestone whose branch doesn't exist yet: it has no docs of its own.
2. **Reproduce it** by running the product as `CLAUDE.md` describes, in each of these places: the trunk (`bash ${CLAUDE_SKILL_DIR}/../work-issue/tools/trunk.sh` prints its name), the branch of each open milestone that step 1 read, and the head of each open PR that the report names. Record where it reproduces and where it doesn't. Capture the symptom as something a test could check: output, a log line, a file, a screenshot. If it won't reproduce, ask the owner for the steps and stop. Don't file a bug you haven't seen.
3. **Find what it breaks.** Search closed issues' criteria (`gh api --paginate "repos/{owner}/{repo}/issues?state=closed&per_page=100" --jq '.[] | select(.pull_request | not) | {number, title, body, milestone: .milestone.number}'`) and those docs for the behaviour, and quote the line with its source. Then quote the purpose that the line serves, with its source:
   - A criterion of a closed issue serves the `## Goal` of that issue.
   - A line of a spec serves the spec's Core. A line of the Core serves itself.
   - A line of an ADR serves the Core of each spec that links to the ADR.

   Then:
   - **Nothing covers it, the line could be read either way, or the line's source has no purpose as above:** it's a gap in the design, not a bug. Tell the owner, quote what comes closest, and suggest `/shape <the report>`. Stop.
   - **The fault is in an open PR's work:** it reproduces only on the head of an open PR, or the issue it breaks is still open. Read the newest verdict of that PR, the open issue's PR: `gh api --paginate "repos/{owner}/{repo}/issues/<PR>/comments?per_page=100" --jq '.[].body | split("\n")[] | select(startswith("factory-verdict:"))' | tail -n 1`.
     - **Its verdict is `pass`:** the PR merges without the fix, so file the bug now, as below. It depends on the PR's issue.
     - **Otherwise, or the issue has no PR:** the verifier judges the PR. Tell the owner, comment the reproduction on the PR's issue, and stop.
   - **An older acceptance test passes while the behaviour is wrong:** that test misreads its criterion. File the bug as below, and say so in the issue, because the fix may need the owner (`work-issue` can't change another issue's tests).
4. **File it.** Write the issue body in the format `/shape` uses. Step 5 files it:

   ```markdown
   ## Goal
   Fix: <the symptom, in the owner's words>. It breaks #<N>: "<quoted criterion>" (or <spec or ADR path>: "<quoted line>"). That line serves #<N>: "<quoted Goal>" (or <spec path>: "<quoted Core>").

   ## Acceptance criteria
   - [ ] Given <the reproduction>, when <action>, then <what the quoted line requires>.
   - [ ] Given <each other case of the class that the quoted purpose covers>, when <action>, then <what the quoted line requires>.

   ## Out of scope
   Anything the quoted line doesn't require.

   ## Reproduction
   The exact steps or command, and what it showed.

   ## Depends on
   #<the PR's issue>, when step 3 found the fault in an open PR's work, or none

   ## Risk
   Only for a `risk:high` bug: its lines, as the paragraph below this block says.
   ```

   Draft the criteria as `criteria-fit-the-purpose` says, with the quoted purpose as their purpose. Criteria follow [`/shape`'s Acceptance criteria](../shape/SKILL.md#acceptance-criteria). Invoke the `ste` skill on the body before filing, and leave the quoted lines and the owner's words as they are. Copy the broken issue's risk label, and use `risk:high` when unsure. For a `risk:high` bug, copy each line of the broken issue's `## Risk` section into the bug's `## Risk` section, as it is. When the broken line is in a spec or an ADR, or the broken issue has no `## Risk` section, write the lines as [`/shape`'s Risk labels](../shape/SKILL.md#risk-labels) says.
5. **Place it.** File it where its fault is. Take the first of these that applies:
   1. The bug depends on an open PR's issue: its fault is only in that PR's work. File it in the milestone of that issue, or with no milestone when that issue has none. `run-milestone` builds it after that issue closes.
   2. The broken issue's milestone is still open (being built or in review): file it in that milestone.
   3. Otherwise: file it with no milestone, so its PR targets the trunk.

   File it with `bash ${CLAUDE_SKILL_DIR}/../shape/tools/issue.sh new --type bug --milestone <milestone number> --risk <level> "<issue title>" < <file>`, or the same command without `--milestone` for no milestone.

   The command prints the issue's number.
6. **Tell the owner** what you filed, the line it breaks and the purpose it serves, and how it'll be built. A bug in a milestone builds in the next `/loop /run-milestone <M>`. A bug with no milestone builds with `/work-issue <N>` once each issue in its `Depends on` section is closed, because its fault reaches the trunk only then. With `Depends on: none`, that is now. A milestone already in review needs the loop run again, which updates its PR.
