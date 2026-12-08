---
name: run-milestone
description: Work through a shaped GitHub milestone issue by issue, without the owner starting each one, then open one pull request for the owner to review. Use when the owner asks to run, build or work through a milestone.
argument-hint: "[milestone-number]"
---

# Run milestone

The owner designs and reviews deliverables. You do the coordination in between, so they never start an issue or approve one. Milestone: $ARGUMENTS.

Each run handles one batch of issues, so it can resume after a crash and is suited to `/loop /run-milestone <M>`. Under `/loop`, run again straight away until a stop below says to end the loop.

A batch holds up to `<P>` issues. When `FACTORY_PARALLEL` is set in the environment (`printenv FACTORY_PARALLEL`) to a whole number of 1 or more, use it as `<P>`. Otherwise use `PARALLEL` from `.factory/config`, and with neither, use 1. A run ignores `FACTORY_PARALLEL` with any other value, such as `0`, `-2`, `2.5` or `two`, and tells the owner which value it used instead. Only the batch size comes from the environment: the gate never reads `FACTORY_PARALLEL`. A setting that the gate reads comes only from the trunk, where a PR can't change it.

## Each run

1. **Read the state.**

   ```bash
   gh api "repos/{owner}/{repo}/milestones/<M>" --jq '{title, description, state}'
   gh api --paginate "repos/{owner}/{repo}/issues?milestone=<M>&state=all&per_page=100" --jq '.[] | select(.pull_request | not) | {number, title, state, labels: [.labels[].name], body}'
   git fetch origin && git branch -r --list 'origin/milestone-*'
   bash ${CLAUDE_SKILL_DIR}/../work-issue/tools/trunk.sh
   ```

   The last command prints the trunk, `<trunk>` below.

   - If the milestone is missing or has no issues, tell the owner to run `/shape`, and end the loop.
   - Milestones are built one at a time, in roadmap order. If another `milestone-*` branch isn't merged into the trunk (`git merge-base --is-ancestor origin/<branch> origin/<trunk>` fails), tell the owner which, and end the loop.
   - If `milestone-<M>` doesn't exist yet, cut it from the trunk now, so it starts current: `git push origin origin/<trunk>:refs/heads/milestone-<M>`.

2. **Pick the batch.**
   - First run `bash ${CLAUDE_SKILL_DIR}/../work-issue/tools/decision.sh <N>` for each open `factory:needs-human` issue. It prints the owner's decision, a comment that starts with `factory-decision:`, and exits 0 if the owner answered the issue's newest escalation. For an issue with a decision, remove the label (`gh api -X DELETE "repos/{owner}/{repo}/issues/<N>/labels/factory:needs-human"`). Then give the escalation and the decision to a fresh builder: the issue goes in the batch, and its brief holds both comments. Exit 1 means no decision yet. Exit 2 means it couldn't read GitHub: run it again.
   - Open issues labelled `factory:in-progress` or `factory:review` mean an earlier run stopped part way. They're the batch: resume them all.
   - Otherwise take open `factory:ready` issues whose `Depends on` issues are all closed, `type:bug` first, then lowest-numbered.
   - Skip `factory:needs-human` issues that have no decision, and anything that depends on them.
   - With `<P>` above 1, add issues to the batch in that order, up to `<P>`, while each one's **Touches** overlaps no other's in the batch. An issue with no **Touches** goes in a batch of its own.

3. **Build it.** With one issue, invoke the `work-issue` skill with its number, in this session, so `verify-pr` can still fork its own fresh context. An issue with a decision goes in a batch of its own instead, so that its builder starts fresh. Don't help it past the gate: if it escalates, that issue waits for the owner and you move on. With more than one, see [Building a batch](#building-a-batch).
4. **Report** one line per issue: the issue, the gate result, and any flags. Then start the next run.

## Building a batch

Builders work in parallel, each in its own checkout. You verify and gate one PR at a time, because the verifier needs its own fresh context and each merge moves the branch the next PR has to sit on.

1. **Spawn one builder per issue**, all at once, each in its own git worktree of `origin/milestone-<M>`: use the agent tool's worktree isolation if it has one, otherwise `git worktree add --detach ../<repo>-issue-<N> origin/milestone-<M>` and give the builder that path. Each brief says: invoke `work-issue <N>`, build only, and report the PR number, or the escalation. For an issue with a decision, the brief also holds the escalation and the decision. A builder resuming a `factory:in-progress` issue gets the same brief, because `work-issue` carries on from its branch. An issue already in `factory:review` has its PR: take it straight to step 2.
2. **As each PR arrives**, run `ci-wait.sh <PR>` from `work-issue`'s tools. The builder already waited, but a rebase starts CI again. Then invoke `verify-pr` with it, in this session. If CI failed, give the PR back to a fresh builder instead, as for a fail.
   - **Pass or `human`:** a `human` verdict goes to the gate, as a pass does. Run `land.sh <PR>` from `work-issue`'s tools. It waits for CI, runs the trunk's copy of the gate, and waits and runs the gate again while the gate says `CI still running`. Its last line says what to do:
     - `LAND: MERGED`: the PR is merged.
     - `LAND: CI STILL RUNNING`: run it again.
     - `LAND: CI FAILED`: give the PR back to a fresh builder, as for a fail, with the run links that `land.sh` printed.
     - `LAND: BEHIND`: rebase the branch in its worktree (`git rebase origin/milestone-<M>`, then `git push --force-with-lease`) and run `land.sh` again. A rebase that leaves the patch unchanged keeps the verdict. If the rebase conflicts, abort it and give the issue to a fresh builder, saying the branch must be rebased and the conflict resolved within the issue.
     - `LAND: NEEDS VERDICT`: verify the PR again, then run `land.sh` again. This is the case after a rebase that changed the patch.
     - `LAND: NEEDS OWNER`: the issue waits for the owner, as for an escalation.
     - `LAND: REFUSED`: read the reasons above it. Give the issue to a fresh builder with them, as for a fail.
   - **Fail:** give the findings to a fresh builder for that issue, with its branch, the verdict comment and the round count. `work-issue`'s rules on converging and escalating still decide when to stop: four failed rounds, a finding that comes back, or a fix that would reinterpret a criterion.
   - **Escalated:** the issue waits for the owner, and the rest of the batch carries on.
3. When every issue in the batch is merged or escalated, remove the worktrees you made, and the run ends.

Never write to a builder's branch except to rebase it as above, and never fix code yourself: the builder and the verifier stay separate.

## Problems you notice

File a problem you notice as an issue labelled `factory:needs-refinement`, without asking the owner. `/shape` designs it later, so it never goes in the milestone PR. Create it with `gh api "repos/{owner}/{repo}/issues" -f title="<the problem>" -f body="<what you saw, and where>" -f 'labels[]=factory:needs-refinement'`.

## When nothing is left to pick

- **Every issue is closed:** finish the milestone (below), then notify the owner and end the loop.
- **Open issues remain, all blocked:** notify the owner which issues need them and why, and end the loop. They decide each one with a comment on the issue that starts with `factory-decision:`, then restart it.

## Finish the milestone

1. Merge the trunk into the branch so the PR is current: `git switch milestone-<M> && git pull && git merge origin/<trunk>`, then push. If it conflicts, abort the merge, notify the owner and end the loop.
2. Run the trunk's `.factory/check.sh` on the branch (`git show origin/<trunk>:.factory/check.sh > /tmp/check.sh && bash /tmp/check.sh .`). If it fails, notify the owner with the output and end the loop. Don't fix it here: a fix is a new issue.
3. Open the PR, or update its body if one is already open. Find an open one with `gh api "repos/{owner}/{repo}/pulls?head={owner}:milestone-<M>&base=<trunk>&state=open" --jq '.[].number'`. Open it with `gh api "repos/{owner}/{repo}/pulls" -f base=<trunk> -f head=milestone-<M> -f title="Milestone: <title>" -F body=@<file>`, or update its body with `gh api -X PATCH "repos/{owner}/{repo}/pulls/<PR>" -F body=@<file>`. Invoke the `ste` skill on the body first, because it's the one text the owner reviews. The body:

   ```markdown
   ## Done when
   The milestone description: what the owner can now see or do, and how to try it.

   ## Issues
   - #12 <title>: merged, verdict pass
   - #13 <title>: merged, flagged

   ## Flags
   What needs the owner's eyes, from each `factory:flagged` issue's `factory-flags:` PR comment:
   risk:high work, `human` verdicts, protected paths, oversized PRs.

   ## Counts
   The output of counts.sh.

   check: pass
   ```

   For the `## Counts` section, run `bash ${CLAUDE_SKILL_DIR}/tools/counts.sh --file <M>` each time you write the body, and put its output in the body as it is. It counts each issue's fail verdicts, amendments, escalations and causes. It files a queue issue for a cause other than `code` that two issues share, once for each cause and milestone. A cause that comes up again can become a rule. Exit 2 means it couldn't reach GitHub: run it again.

The owner merges the milestone PR, with a merge commit, or sends changes back as new issues in the same milestone: through `/bug` for something that breaks what was approved, `/shape` for anything else. Never merge it yourself.

## Notify

Use a push notification if the session has one, otherwise end with the message. Say what happened and what the owner needs to do, with links.
