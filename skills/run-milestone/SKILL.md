---
name: run-milestone
description: Work through a shaped GitHub milestone issue by issue, without the owner starting each one, then open one pull request for the owner to review. Use when the owner asks to run, build or work through a milestone.
disable-model-invocation: true
argument-hint: "[milestone-number]"
---

# Run milestone

The owner designs and reviews deliverables. You do the coordination in between, so they never start an issue or approve one. Milestone: $ARGUMENTS.

Each run handles one issue, so it can resume after a crash and is suited to `/loop /run-milestone <M>`. Under `/loop`, run again straight away until a stop below says to end the loop.

## Each run

1. **Read the state.**

   ```bash
   gh api "repos/{owner}/{repo}/milestones/<M>" --jq '{title, description, state}'
   gh issue list --milestone "<title>" --state all --json number,title,state,labels,body
   git fetch origin && git branch -r --list 'origin/milestone-*'
   ```

   - If the milestone is missing or has no issues, tell the owner to run `/shape`, and end the loop.
   - Milestones are built one at a time, in roadmap order. If another `milestone-*` branch isn't merged into `main` (`git merge-base --is-ancestor origin/<branch> origin/main` fails), tell the owner which, and end the loop.
   - If `milestone-<M>` doesn't exist yet, cut it from `main` now, so it starts current: `git push origin origin/main:refs/heads/milestone-<M>`.

2. **Pick an issue.**
   - An open issue labelled `factory:in-progress` or `factory:review` means an earlier run stopped part way. Resume it.
   - Otherwise take the lowest-numbered open `factory:ready` issue whose `Depends on` issues are all closed.
   - Skip `factory:needs-human` issues and anything that depends on them.

3. **Build it.** Invoke the `work-issue` skill with the issue number, in this session, so `verify-pr` can still fork its own fresh context. Don't help it past the gate: if it escalates, that issue waits for the owner and you move on.
4. **Report** one line: the issue, the gate result, and any flags. Then start the next run.

## When nothing is left to pick

- **Every issue is closed:** finish the milestone (below), then notify the owner and end the loop.
- **Open issues remain, all blocked:** notify the owner which issues need them and why, and end the loop. They restart it after deciding.

## Finish the milestone

1. Merge `main` into the branch so the PR is current: `git switch milestone-<M> && git pull && git merge origin/main`, then push. If it conflicts, abort the merge, notify the owner and end the loop.
2. Run `main`'s `.factory/check.sh` on the branch (`git show origin/main:.factory/check.sh > /tmp/check.sh && bash /tmp/check.sh .`). If it fails, notify the owner with the output and end the loop. Don't fix it here: a fix is a new issue.
3. Open the PR, or update its body if one is already open: `gh pr create --base main --head milestone-<M> --title "Milestone: <title>" --body-file <file>`. The body:

   ```markdown
   ## Done when
   The milestone description: what the owner can now see or do, and how to try it.

   ## Issues
   - #12 <title>: merged, verdict pass
   - #13 <title>: merged, flagged

   ## Flags
   What needs the owner's eyes, from each `factory:flagged` issue's `factory-flags:` PR comment:
   risk:high work, `human` verdicts, protected paths, oversized PRs.

   ## For /shape
   Requests collected from the issue PRs' `## For /shape` sections, quoted.

   check: pass
   ```

The owner merges the milestone PR, with a merge commit, or sends changes back through `/shape` as new issues in the same milestone. Never merge it yourself.

## Notify

Use a push notification if the session has one, otherwise end with the message. Say what happened and what the owner needs to do, with links.
