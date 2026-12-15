---
name: run-milestone
description: Work through a shaped GitHub milestone issue by issue, without the owner starting each one, then open one pull request for the owner to review. Use when the owner asks to run, build or work through a milestone.
argument-hint: "[milestone-number]"
---

# Run milestone

The owner designs and reviews deliverables. You do the coordination in between, so they never start an issue or approve one. Milestone: $ARGUMENTS.

Each run handles one batch of issues, so it can resume after a crash and is suited to `/loop /run-milestone <M>`. Under `/loop`, run again straight away until a stop below says to end the loop.

When a script of this skill exits 2, act as item 1 of step 7 of [`work-issue`](../work-issue/SKILL.md#workflow) says for a tool's error.

Invoke the `ste` skill on the body of each PR that this skill opens, before you open the PR or change its body, because the owner decides from it.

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

2. **Pick the batch.** Run `bash ${CLAUDE_SKILL_DIR}/tools/pick-batch.sh <M>` in the clone. It prints one line for each open issue of the milestone, and the line says what this run does with the issue. When it exits 0 and writes a line on standard error, tell the owner what the line says.
   - `wait <N>`, or `wait <N> depends on #<K>`: issue `<N>` waits for the owner. Give it to no builder.
   - `decided <N> <E>`, or `approval <N> <PR> <state>`: the owner decided on the newest escalation of issue `<N>`. Act on these lines before the other lines, one line at a time, in the order that `pick-batch.sh` prints them. For each line, `bash ${CLAUDE_SKILL_DIR}/../work-issue/tools/decision.sh <N>` prints the decision. Read the issue's newest escalation, the last item that this prints:

     ```bash
     gh api --paginate "repos/{owner}/{repo}/issues/<N>/comments?per_page=100" --jq '.[] | select((.body // "") | startswith("factory-escalation:")) | {id, created_at, body}'
     ```

     When the decision chooses an option of that escalation that has **Needs**, act as [A decision with Needs](#a-decision-with-needs) says, which also says when issue `<N>` gets a builder. When that section creates an issue, run `pick-batch.sh` again, and act on the lines that it prints then. Each other decision chooses an option with no **Needs**, or chooses no option. At the first such decision, stop acting on the lines: remove the label of issue `<N>` (`gh api -X DELETE "repos/{owner}/{repo}/issues/<N>/labels/factory:needs-human"`), and the batch of this run is issue `<N>` alone. Act on no later line in this run, and remove the label of no other issue: each other issue with a `decided` or an `approval` line keeps `factory:needs-human`, and a later run acts on it.
   - `batch <N> resume`, or `batch <N> ready`: issue `<N>` is in the batch. A `resume` line means that an earlier run stopped part way through the issue.
   - `skip <N> <reason>`: give issue `<N>` to no builder in this run.

   Give a builder only an issue that a `batch` line names, or the issue of a decision that this step makes the batch, as above.

3. **Build it.** Build a batch of more than one issue, or the issue of a decision that step 2 makes the batch, as [Building a batch](#building-a-batch) says, so each builder starts fresh. Build any other batch of one issue in this session: invoke the `work-issue` skill with its number, so `verify-pr` can still fork its own fresh context. `work-issue` takes the issue through the verdicts and the gate. Don't help it past the gate. When `work-issue` ends with an escalation on the issue, the issue waits for the owner: go to step 4.
4. **Report** one line per issue: the issue, the gate result, and each flag of the gate with its reason. Then the run ends.

## Building a batch

Builders work in parallel, each in its own checkout. You verify and gate one PR at a time, because the verifier needs its own fresh context and each merge moves the branch the next PR has to sit on.

1. **Spawn one builder per issue**, all at once, each in its own git worktree of `origin/milestone-<M>`: use the agent tool's worktree isolation if it has one, otherwise `git worktree add --detach ../<repo>-issue-<N> origin/milestone-<M>` and give the builder that path. Each brief says: invoke `work-issue <N>`, build only, and report the PR number, or the escalation. The brief for the issue of a decision also holds the issue's newest escalation and the decision. A builder resuming a `factory:in-progress` issue gets the same brief, because `work-issue` carries on from its branch. An issue already in `factory:review` has its PR: take it straight to step 2.
2. **As each PR arrives**, run `ci-wait.sh <PR>` from `work-issue`'s tools. The builder already waited, but a rebase starts CI again. Act on its exit:
   - **Exit 0:** invoke `verify-pr` with the PR, in this session.
   - **Exit 1:** give the PR to a fresh builder, as for a fail.
   - **Exit 2:** run `ci-wait.sh <PR>` again, and act on its new exit as this list says.

   Then act on the verdict:
   - **Pass or `human`:** run `land.sh <PR>` from `work-issue`'s tools, and act on its last line as step 6 of `work-issue` says. Do the rebase and the push of `LAND: BEHIND` in the branch's worktree. On these lines, act as follows:
     - `LAND: CI FAILED` or `LAND: REFUSED`: give the issue to a fresh builder, as for a fail, with what `land.sh` printed above its last line. When the owner has given you a decision on the issue, or told you that they merged a PR, [A decision outside an issue](#a-decision-outside-an-issue) comes first.
     - `LAND: BEHIND`, and the rebase conflicts: abort the rebase, and give the issue to a fresh builder, saying the branch must be rebased and the conflict resolved within the issue.
   - **Fail:** give the findings to a fresh builder for that issue, with its branch, the verdict comment and the round count. Step 6 of `work-issue` says when the rounds stop.
   - **Escalated:** the issue waits for the owner, and the rest of the batch carries on.
3. When every issue in the batch is merged or escalated, remove the worktrees you made, and the run ends.

Never write to a builder's branch except to rebase it and push it on `LAND: BEHIND`, as above, and never fix the work yourself: the builder and the verifier stay separate.

## A decision with Needs

An option of an escalation that needs work outside its issue names that work under **Needs**, as step 7 of `work-issue` says. When the owner's decision on issue `<N>` chooses such an option, the owner approves that work with one merge of one PR into `milestone-<M>`, the approval PR. Its head branch is `decision-<N>-<E>`. `<E>` is the `id` of the escalation that the decision answers, the last item that the command of step 2 prints. The line of `pick-batch.sh` for issue `<N>` gives the approval PR: `approval <N> <PR> <state>` names it and its state, and `decided <N> <E>` means that issue `<N>` has no approval PR. Then act on the one case below that holds. Until the last item of the merged case, issue `<N>` keeps the label `factory:needs-human`, and no builder gets it or its decision.

- **No approval PR, `decided <N> <E>`:** prepare it, and give no builder anything for this decision in this run.
  1. When **Needs** names a new behaviour, draft the follow-up issue in `/shape`'s [issue format](../shape/SKILL.md#issue-format). Its criteria give each new behaviour that **Needs** names, as [/shape's Acceptance criteria](../shape/SKILL.md#acceptance-criteria) says. Give it a risk label, and its `## Risk` section, as [/shape's Risk labels](../shape/SKILL.md#risk-labels) says. Give it the label `factory:no-lock` when step 7 of [`/shape`](../shape/SKILL.md) says to.
  2. Make a new scratch folder outside the clone with `mktemp -d`, which prints its path, `<scratch>` below. Make a worktree in it with no branch checked out: `git worktree add --detach <scratch>/decision origin/milestone-<M>`. In it, record the decision in the specs and the ADRs, as the bullets of step 6 of [`/shape`](../shape/SKILL.md) say for a decision. Search the specs and the ADRs for each thing that the chosen option changes, such as a script, a value, a label or a line prefix, and change each line that names it so that the line gives the decision. Change each locked assertion that **Needs** names, so that it stops pinning its value. Change no other test. Commit, and push with `git push --force origin HEAD:refs/heads/decision-<N>-<E>`.
  3. When **Needs** names a new behaviour, write the drafted issue to a file in `<scratch>`, and invoke the `check-criteria` skill with the file's path and the branch `decision-<N>-<E>`, so that it reads the drafted docs and the changed assertions. For each finding that it reports, change the criterion, the drafted doc or the changed assertion that it names, or add a criterion, so that the contradiction that the finding names is gone. Commit each change to the drafted docs and the assertions, and push it as item 2 says.
  4. Open the PR with `gh api "repos/{owner}/{repo}/pulls" -f base=milestone-<M> -f head=decision-<N>-<E> -f title="Decision on #<N>: <title>" -F body=@<body file>`. Write the body to `<body file>` first, a new file in `<scratch>`. `<title>` is the follow-up issue's title, or, with no drafted issue, the first line of the escalation without its mark. The body links the decision. With a drafted issue, the body also holds it with its title, its labels and its body, and each finding of `check-criteria` with its fix. Remove the worktree with `git worktree remove --force <scratch>/decision`.
  5. Notify the owner: their merge of the PR approves the change to the docs and the assertions, and the drafted issue, if there is one. Leave the merge to the owner, and run no verifier and no gate on the PR.
- **The approval PR is open, `approval <N> <PR> open`:** the owner hasn't decided on it yet. Create no issue from the draft, build neither issue `<N>` nor the drafted issue, and open no second PR.
- **The approval PR is closed with no merge, `approval <N> <PR> closed`:** post on issue `<N>` an escalation with the parts that step 7 of `work-issue` gives it. The rest of its first line asks the owner what to do now that the PR is closed without a merge. Create no issue from the draft, and build neither issue `<N>` nor the drafted issue. Issue `<N>` keeps the label `factory:needs-human`, and then has no decision, so step 2 skips it until the owner answers this escalation.
- **The approval PR is merged, `approval <N> <PR> merged`:**
  1. When the PR's body holds a drafted issue, issue `<K>` is the issue that a comment on the PR names as created from its draft: "Created #<K> from the drafted issue". When the PR's body holds a drafted issue and the PR has no such comment, create the drafted issue in milestone `<M>` with `bash ${CLAUDE_SKILL_DIR}/../shape/tools/issue.sh new --milestone <M> --risk <level> "<title>" < <file>`, which gives it `factory:ready`. `<level>` is the draft's risk label without `risk:`. Add `--no-lock` when the draft has the label `factory:no-lock`. The file holds the draft's body from the PR body, with its `## Risk` section. Then comment on the PR: "Created #<K> from the drafted issue", with the number that `issue.sh` printed.
  2. When item 1 gives an issue `<K>`, issue `<N>` waits until the PR of issue `<K>` has merged. This section doesn't decide when issue `<K>` is built: the rest of step 2 decides it, as for each other issue of the milestone.
  3. When the PR's body holds no drafted issue and no comment on the PR names an issue created from its draft, or when the PR of issue `<K>` has merged, the work that **Needs** names is done. Create no issue. Act on the decision of issue `<N>` as step 2 says for a decision that chooses an option with no **Needs**, though the option has **Needs**, because that work is done.

## A decision outside an issue

The owner can decide on an issue of the milestone outside the issue: in a conversation with you, the owner gives you a decision on the issue, or tells you that they merged a PR while the issue waits for the owner or after `land.sh` refused its PR. Each of these is a decision on the issue. Then, before any other step for that issue, do these things on it, in this order:

1. Do items 1 and 2 of [work-issue's A decision outside the issue](../work-issue/SKILL.md#a-decision-outside-the-issue), in order: post an escalation when its item 1 says to, then post the decision as its item 2 says.
2. After the decision, add the label `factory:needs-human`: `gh api "repos/{owner}/{repo}/issues/<N>/labels" -f 'labels[]=factory:needs-human'`. Step 2 of [Each run](#each-run) finds a decision only on an issue with this label.

Don't act on the decision in this run: don't give the issue to a builder, and don't run the gate on the issue's PR again. In the next run, step 2 of [Each run](#each-run) finds the decision, and acts on it as for each other decision.

## Problems you notice

File a problem you notice as a queue issue, as [work-issue's Problems you notice](../work-issue/SKILL.md#problems-you-notice) says. `/shape` designs it later, so it never goes in the milestone PR.

## When nothing is left to pick

- **Every issue is closed:** finish the milestone (below), then notify the owner and end the loop.
- **Open issues remain, all blocked:** notify the owner which issues need them and why, and end the loop. They decide each one with a comment on the issue that starts with `factory-decision:`, or merge or close its open approval PR, then restart it.

## Finish the milestone

1. Merge the trunk into the branch so the PR is current: `git switch milestone-<M> && git pull && git merge origin/<trunk>`, then push. If it conflicts, abort the merge, notify the owner and end the loop.
2. Run the trunk's `.factory/check.sh` on the branch (`git show origin/<trunk>:.factory/check.sh > /tmp/check.sh && bash /tmp/check.sh .`). If it fails, notify the owner with the output and end the loop. Don't fix it here: a fix is a new issue.
3. Open the PR, or update its body if one is already open. Find an open one with `gh api "repos/{owner}/{repo}/pulls?head={owner}:milestone-<M>&base=<trunk>&state=open" --jq '.[].number'`. Open it with `gh api "repos/{owner}/{repo}/pulls" -f base=<trunk> -f head=milestone-<M> -f title="Milestone: <title>" -F body=@<file>`, or update its body with `gh api -X PATCH "repos/{owner}/{repo}/pulls/<PR>" -F body=@<file>`. The body:

   ```markdown
   ## Done when
   The milestone description: what the owner can now see or do, and how to try it.

   ## Issues
   - #12 <title>: merged, verdict pass
   - #13 <title>: merged, flagged

   ## Flags
   The flags of each `factory:flagged` issue's `factory-flags:` PR comment.

   ## Counts
   The output of counts.sh.

   check: pass
   ```

   In the `## Flags` section, each line is one flag of one issue: the issue's number, and the flag's words as the comment gives them. Write no other line in the section. The words of each flag tell the owner what to review.

   For the `## Counts` section, run `bash ${CLAUDE_SKILL_DIR}/tools/counts.sh --file <M>` each time you write the body, and put its output in the body as it is.

The owner merges the milestone PR, with a merge commit, or sends changes back as new issues in the same milestone: through `/bug` for something that breaks what was approved, `/shape` for anything else. Never merge it yourself.

## Notify

Use a push notification if the session has one, otherwise end with the message. Say what happened and what the owner needs to do, with links.
