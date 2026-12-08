---
name: bug
description: Turn something the owner saw go wrong into a ready GitHub issue, without the design gates of /shape, when it breaks behaviour the owner already approved. Reproduces it first, quotes the criterion or docs line it breaks, and files it where it will be built. Use when the owner reports a bug, a regression or something that stopped working.
disable-model-invocation: true
argument-hint: "[what you saw]"
---

# Bug

The owner approves what "done" means in `/shape`. A bug is behaviour that contradicts something they already approved: a criterion on a closed issue, or a line in a spec or an ADR. Because "done" is already agreed, a bug needs no design and no gates, only proof that it's real and a pointer to what it breaks. Anything else the owner reports is a design question, however much it looks like a bug, and belongs in `/shape`.

Report: $ARGUMENTS

## Workflow

1. **Read** `CLAUDE.md` and `.factory/config`. If there's no `.factory/config`, the factory isn't set up: tell the owner to run `/shape` and stop. Then read the docs index (`DOCS_DIR/README.md`, `docs/README.md` by default) on the trunk and on each open milestone branch. Read the specs and ADRs that bear on the report there too. A milestone's docs reach the trunk only when the owner merges its PR. `gh api "repos/{owner}/{repo}/milestones?state=open" --jq '.[].number'` lists the open milestones. The branch of milestone M is `milestone-<M>`, and `git show origin/<branch>:<path>` reads a file there. Skip a milestone whose branch doesn't exist yet: it has no docs of its own.
2. **Reproduce it** on the trunk (`bash ${CLAUDE_SKILL_DIR}/../work-issue/tools/trunk.sh` prints its name), or on the milestone branch if the report came from a milestone review, by running the product as `CLAUDE.md` describes. Capture the symptom as something a test could check: output, a log line, a file, a screenshot. If it won't reproduce, ask the owner for the steps and stop. Don't file a bug you haven't seen.
3. **Find what it breaks.** A bug breaks a purpose, and a spec's `### Core` states the purpose. Read the `### Core` and `### Derived from the core` sections of each spec that step 1 read, and find the line that the behaviour breaks: a line of the Core, or else a derived line. When no spec's Core or derived line covers the behaviour, find the line of a spec or an ADR that it breaks. Then search closed issues' criteria (`gh api --paginate "repos/{owner}/{repo}/issues?state=closed&per_page=100" --jq '.[] | select(.pull_request | not) | {number, title, body, milestone: .milestone.number}'`) for each criterion that the behaviour breaks. Quote the line and each criterion with its source: the doc's path, or the issue's number.
   - **Nothing covers it, or the line could be read either way:** it's a gap in the design, not a bug. Tell the owner, quote what comes closest, and suggest `/shape <the report>`. Stop.
   - **The issue it breaks is still open:** its PR hasn't merged, so the verifier will judge that criterion. Tell the owner, comment the reproduction on that issue, and stop.
   - **An older acceptance test passes while the behaviour is wrong:** that test misreads its criterion. File the bug as below, and say so in the issue, because the fix may need the owner (`work-issue` can't change another issue's tests).
4. **File it.** Write the issue body in the format `/shape` uses. Step 5 files it:

   ```markdown
   ## Goal
   Fix: <the symptom, in the owner's words>. It breaks <spec or ADR path>: "<the quoted line from step 3>". It breaks #<N>: "<quoted criterion>", for each criterion from step 3.

   ## Acceptance criteria
   - [ ] Given <the reproduction>, when <action>, then <what the quoted line requires>.
   - [ ] Any neighbouring case the same cause would break, as found while reproducing.

   ## Out of scope
   Anything the quoted line doesn't require.

   ## Reproduction
   The exact steps or command, and what it showed.

   ## Depends on
   none
   ```

   Criteria follow `/shape`'s rules: observable from outside, pass or fail without opinion. Invoke the `ste` skill on the body before filing, and leave the quoted lines and the owner's words as they are. Copy the broken issue's risk label, and use `risk:high` when unsure.
5. **Place it.**
   - The broken issue's milestone is still open (being built or in review): file it in that milestone, `bash ${CLAUDE_SKILL_DIR}/../shape/tools/issue.sh new --type bug --milestone <milestone number> --risk <level> "<issue title>" < <file>`.
   - Otherwise: file it with no milestone, so its PR targets the trunk: the same command without `--milestone`.

   The command gives the issue the labels `factory:ready`, `type:bug` and `risk:<level>`, makes the label `type:bug` if the repo lacks it, and prints the issue's number.
6. **Tell the owner** what you filed, the line it breaks, and how it'll be built: `/work-issue <N>` now, or the next `/loop /run-milestone <M>` if it's in a milestone. A milestone already in review needs the loop run again, which updates its PR.
