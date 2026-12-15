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
   - First run `bash ${CLAUDE_SKILL_DIR}/../work-issue/tools/decision.sh <N>` for each open `factory:needs-human` issue. It prints the owner's decision, a comment that starts with `factory-decision:`, and exits 0 if the owner answered the issue's newest escalation. Exit 1 means no decision yet. Exit 2 means it couldn't read GitHub: run it again. For an issue with a decision, read the issue's newest escalation, the last item that this prints:

     ```bash
     gh api --paginate "repos/{owner}/{repo}/issues/<N>/comments?per_page=100" --jq '.[] | select((.body // "") | startswith("factory-escalation:")) | {id, created_at, body}'
     ```

     When the decision chooses an option of that escalation that has **Needs**, act as [A decision with Needs](#a-decision-with-needs) says. For any other decision, remove the label (`gh api -X DELETE "repos/{owner}/{repo}/issues/<N>/labels/factory:needs-human"`). The issue then goes in a batch of its own, and its builder's brief holds the escalation and the decision.
   - Open issues labelled `factory:in-progress` or `factory:review` mean an earlier run stopped part way. They're the batch: resume them all.
   - Otherwise take open `factory:ready` issues whose `Depends on` issues are all closed, `type:bug` first, then lowest-numbered.
   - Skip `factory:needs-human` issues that have no decision, and anything that depends on them.
   - With `<P>` above 1, add issues to the batch in that order, up to `<P>`, while each one's **Touches** overlaps no other's in the batch. An issue with no **Touches** goes in a batch of its own.

3. **Build it.** Build a batch of more than one issue, or an issue with a decision, as [Building a batch](#building-a-batch) says, so each builder starts fresh. Build any other batch of one issue in this session: invoke the `work-issue` skill with its number, so `verify-pr` can still fork its own fresh context. Don't help it past the gate: if it escalates, that issue waits for the owner and you move on.
4. **Report** one line per issue: the issue, the gate result, and any flags. Then start the next run.

## Building a batch

Builders work in parallel, each in its own checkout. You verify and gate one PR at a time, because the verifier needs its own fresh context and each merge moves the branch the next PR has to sit on.

1. **Spawn one builder per issue**, all at once, each in its own git worktree of `origin/milestone-<M>`: use the agent tool's worktree isolation if it has one, otherwise `git worktree add --detach ../<repo>-issue-<N> origin/milestone-<M>` and give the builder that path. Each brief says: invoke `work-issue <N>`, build only, and report the PR number, or the escalation. A builder resuming a `factory:in-progress` issue gets the same brief, because `work-issue` carries on from its branch. An issue already in `factory:review` has its PR: take it straight to step 2.
2. **As each PR arrives**, run `ci-wait.sh <PR>` from `work-issue`'s tools. The builder already waited, but a rebase starts CI again. Then invoke `verify-pr` with it, in this session. If CI failed, give the PR back to a fresh builder instead, as for a fail.
   - **Pass or `human`:** run `land.sh <PR>` from `work-issue`'s tools, and act on its last line as step 6 of `work-issue` says. Do the rebase and the push of `LAND: BEHIND` in the branch's worktree. You never fix the work yourself, so on these cases, act as follows:
     - `LAND: CI FAILED` or `LAND: REFUSED`: give the issue to a fresh builder, as for a fail, with what `land.sh` printed above its last line. When the owner has decided on the issue in the conversation or by a PR, [A decision outside an issue](#a-decision-outside-an-issue) comes first.
     - `LAND: BEHIND`, and the rebase conflicts: abort the rebase, and give the issue to a fresh builder, saying the branch must be rebased and the conflict resolved within the issue.
   - **Fail:** give the findings to a fresh builder for that issue, with its branch, the verdict comment and the round count. Step 6 of `work-issue` says when the rounds stop.
   - **Escalated:** the issue waits for the owner, and the rest of the batch carries on.
3. When every issue in the batch is merged or escalated, remove the worktrees you made, and the run ends.

Never write to a builder's branch except to rebase it and push it on `LAND: BEHIND`, as above, and never fix code yourself: the builder and the verifier stay separate.

## A decision with Needs

An option of an escalation that needs a new behaviour in another issue names that behaviour under **Needs**, with each locked assertion that must stop pinning a value, as step 7 of `work-issue` says. When the owner's decision on issue `<N>` chooses such an option, the owner approves that work with one merge of one PR into `milestone-<M>`, the approval PR. Its head branch is `decision-<N>-<E>`. `<E>` is the `id` of the escalation that the decision answers, the last item that the command of step 2 prints. List the PRs of that branch:

```bash
gh api "repos/{owner}/{repo}/pulls?head={owner}:decision-<N>-<E>&base=milestone-<M>&state=all" --jq '.[] | {number, state, merged_at}'
```

The PR that this lists is the approval PR. When it lists none, issue `<N>` has no approval PR. Then act on the one case below that holds. Until the last item of the merged case, issue `<N>` keeps the label `factory:needs-human`, and no builder gets it or its decision.

- **No approval PR:** prepare it, and give no builder anything for this decision in this run.
  1. Draft the follow-up issue in `/shape`'s [issue format](../shape/SKILL.md#issue-format). Its criteria give each new behaviour that **Needs** names, as [/shape's Acceptance criteria](../shape/SKILL.md#acceptance-criteria) says. Give it a risk label as [/shape's Risk labels](../shape/SKILL.md#risk-labels) says, and a `## Risk` section with one line for each thing that makes it `risk:high`. Give it the label `factory:no-lock` as step 7 of [`/shape`](../shape/SKILL.md) says.
  2. Make a new scratch folder outside the clone with `mktemp -d`, which prints its path, `<scratch>` below. Make a worktree in it with no branch checked out: `git worktree add --detach <scratch>/decision origin/milestone-<M>`. In it, draft the change to the specs or the ADRs that the decision makes, as the bullets of step 6 of [`/shape`](../shape/SKILL.md) say. Change each locked assertion that **Needs** names, so that it stops pinning its value. Change no other test. Commit, and push with `git push --force origin HEAD:refs/heads/decision-<N>-<E>`.
  3. Write the drafted issue to a file in `<scratch>`, and invoke the `check-criteria` skill with the file's path and the branch `decision-<N>-<E>`, so that it reads the drafted docs and the changed assertions. For each finding that it reports, change a criterion of the draft or add one, so that the draft's criteria cover the case of the finding.
  4. Open the PR with `gh api "repos/{owner}/{repo}/pulls" -f base=milestone-<M> -f head=decision-<N>-<E> -f title="Decision on #<N>: <the follow-up issue's title>" -F body=@<body file>`. Write the body to `<body file>` first, a new file in `<scratch>`. The body links the decision, and holds the drafted issue with its title, its labels and its body, and each finding of `check-criteria` with its fix. Invoke the `ste` skill on the body before you open the PR. Remove the worktree with `git worktree remove --force <scratch>/decision`.
  5. Notify the owner: their merge of the PR approves the drafted issue and the change to the docs. Leave the merge to the owner, and run no verifier and no gate on the PR.
- **The approval PR is open:** the owner hasn't decided on it yet. Create no issue from the draft, build neither issue `<N>` nor the drafted issue, and open no second PR.
- **The approval PR is closed, and its `merged_at` is null:** post on issue `<N>` an escalation with the parts that step 7 of `work-issue` gives it. The rest of its first line asks the owner what to do now that the PR is closed without a merge. Build neither issue `<N>` nor the drafted issue. Issue `<N>` keeps the label `factory:needs-human`, and then has no decision, so step 2 skips it until the owner answers this escalation.
- **The approval PR is merged:**
  1. Issue `<K>` is the issue that a comment on the PR names as created from its draft: "Created #<K> from the drafted issue". When the PR has no such comment, create that issue in milestone `<M>` with `bash ${CLAUDE_SKILL_DIR}/../shape/tools/issue.sh new --milestone <M> --risk <level> "<title>" < <file>`, which gives it `factory:ready`. `<level>` is `high` when the draft has the label `risk:high`, and `low` when it has `risk:low`. Add `--no-lock` when the draft has the label `factory:no-lock`. The file holds the draft's body from the PR body, with its `## Risk` section. Then comment on the PR: "Created #<K> from the drafted issue", with the number that `issue.sh` printed.
  2. Until the PR of issue `<K>` has merged, issue `<N>` waits. This section doesn't decide when issue `<K>` is built: the rest of step 2 decides it, as for each other issue of the milestone.
  3. When the PR of issue `<K>` has merged, the work that **Needs** names is done. Act on the decision of issue `<N>` as step 2 says for a decision that chooses an option with no **Needs**.

## A decision outside an issue

The owner can unblock the run in a conversation with you, or by a PR that the owner merges for the run, such as after an escalation or `LAND: REFUSED`. Then, before any other step for the blocked issue, do these things on it, in this order:

1. Do items 1 and 2 of [work-issue's A decision outside the issue](../work-issue/SKILL.md#a-decision-outside-the-issue): item 1 says when to post an escalation, and item 2 posts the decision.
2. After the decision, add the label `factory:needs-human`: `gh api "repos/{owner}/{repo}/issues/<N>/labels" -f 'labels[]=factory:needs-human'`. Step 2 of [Each run](#each-run) finds a decision only on an issue with this label.

Then the issue leaves this run, as an escalated issue does. Don't act on the decision in this run: don't give it to a builder, and don't run the gate on the issue's PR again. In the next run, step 2 of [Each run](#each-run) finds the decision, and acts on it as for each other decision.

## Problems you notice

File a problem you notice as a queue issue, as [work-issue's Problems you notice](../work-issue/SKILL.md#problems-you-notice) says. `/shape` designs it later, so it never goes in the milestone PR.

## When nothing is left to pick

- **Every issue is closed:** finish the milestone (below), then notify the owner and end the loop.
- **Open issues remain, all blocked:** notify the owner which issues need them and why, and end the loop. They decide each one with a comment on the issue that starts with `factory-decision:`, or merge or close its open approval PR, then restart it.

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
   What needs the owner's eyes: each flag of each `factory:flagged` issue's `factory-flags:` PR comment, with the issue's number.

   ## Counts
   The output of counts.sh.

   check: pass
   ```

   In the `## Flags` section, each line is one flag of one issue: the issue's number, and the flag's words as the comment gives them. Write no other line in the section. The words of each flag tell the owner what to review.

   For the `## Counts` section, run `bash ${CLAUDE_SKILL_DIR}/tools/counts.sh --file <M>` each time you write the body, and put its output in the body as it is. Exit 2 means it couldn't reach GitHub: run it again.

The owner merges the milestone PR, with a merge commit, or sends changes back as new issues in the same milestone: through `/bug` for something that breaks what was approved, `/shape` for anything else. Never merge it yourself.

## Notify

Use a push notification if the session has one, otherwise end with the message. Say what happened and what the owner needs to do, with links.
