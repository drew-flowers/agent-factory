---
name: run-milestone
description: Work through a shaped GitHub milestone issue by issue, without the owner starting each one, then open one pull request for the owner to review. Use only when the owner asks to run, build or work through a milestone, or says yes to an offer to start one. A builder, a lander or a verifier never invokes it.
argument-hint: "[milestone-number]"
---

# Run milestone

The owner designs and reviews deliverables. You do the coordination in between, so they never start an issue or approve one. Milestone: $ARGUMENTS.

Each run handles one batch of issues, so it can resume after a crash and is suited to `/loop /run-milestone <M>`. Under `/loop`, run again straight away until a stop below says to end the loop.

When a script of this skill exits 2, act as item 1 of step 7 of [`work-issue`](../work-issue/SKILL.md#workflow) says for a tool's error.

Invoke the `ste` skill on the body of each PR that this skill opens, before you open the PR or change its body, because the owner decides from it.

## Starting a run

A skill that offers the owner a run starts it this way once the owner says yes:

1. When the session has a tool that creates a new Claude Code session, create one with this repository, the current permission mode and the prompt `/loop /run-milestone <M>`, and tell the owner its name or link. A new session holds none of the context of this one, so no request of the run resends that context.
2. When the session has no such tool, or the tool returns an error, invoke the `loop` skill in this session with `/run-milestone <M>`, and tell the owner that the run is in this session.

## Each run

1. **Read the state.** First note the time that the run starts, `<start>`: `date -u +%Y-%m-%dT%H:%M:%SZ`. Step 4 needs it.

   ```bash
   gh api "repos/{owner}/{repo}/milestones/<M>" --jq '{title, description, state}'
   gh api --paginate "repos/{owner}/{repo}/issues?milestone=<M>&state=all&per_page=100" --jq '.[] | select(.pull_request | not) | {number, title, state, labels: [.labels[].name], body}'
   git fetch origin && git branch -r --list 'origin/milestone-*'
   bash ${CLAUDE_SKILL_DIR}/../work-issue/tools/trunk.sh
   ```

   The last command prints the trunk, `<trunk>` below.

   - If the milestone is missing or has no issues, end the loop, and ask the owner whether to run `/shape`. On a yes, invoke the `shape` skill.
   - Milestones are built one at a time, those of the roadmap in roadmap order. A milestone of bugs, whose issues are all `type:bug`, has no entry in the roadmap. It builds when the owner starts it and no branch of another milestone waits for its merge. If another `milestone-*` branch isn't merged into the trunk (`git merge-base --is-ancestor origin/<branch> origin/<trunk>` fails), tell the owner which, and end the loop.
   - If `milestone-<M>` doesn't exist yet, cut it from the trunk now, so it starts current: `git push origin origin/<trunk>:refs/heads/milestone-<M>`.

2. **Pick the batch.** Run `bash ${CLAUDE_SKILL_DIR}/tools/pick-batch.sh <M>` in the clone. It prints one line for each open issue of the milestone, and the line says what this run does with the issue. When it exits 0 and writes a line on standard error, tell the owner what the line says.
   - `wait <N>`, or `wait <N> depends on #<K>`: issue `<N>` waits for the owner. Give it to no builder. When `<N>` is the refactor issue of the design review, act as [A refactor issue that waits](#a-refactor-issue-that-waits) says.
   - `decided <N> <E>`, or `approval <N> <PR> <state>`: the owner decided on the newest escalation of issue `<N>`. Act on these lines before the other lines, one line at a time, in the order that `pick-batch.sh` prints them. For each line, `bash ${CLAUDE_SKILL_DIR}/../work-issue/tools/decision.sh <N>` prints the decision. Read the issue's newest escalation, the last item that this prints:

     ```bash
     gh api --paginate "repos/{owner}/{repo}/issues/<N>/comments?per_page=100" --jq '.[] | select((.body // "") | startswith("factory-escalation:")) | {id, created_at, body}'
     ```

     When the decision chooses an option of that escalation that has **Needs**, act as [A decision with Needs](#a-decision-with-needs) says, which also says when issue `<N>` gets a builder. When that section creates an issue, run `pick-batch.sh` again, and act on the lines that it prints then. Each other decision chooses an option with no **Needs**, or chooses no option. At the first such decision, stop acting on the lines: remove the label of issue `<N>` (`gh api -X DELETE "repos/{owner}/{repo}/issues/<N>/labels/factory:needs-human"`), and the batch of this run is issue `<N>` alone. Act on no later line in this run, and remove the label of no other issue: each other issue with a `decided` or an `approval` line keeps `factory:needs-human`, and a later run acts on it.
   - `batch <N> resume`, or `batch <N> ready`: issue `<N>` is in the batch. A `resume` line means that an earlier run stopped part way through the issue.
   - `skip <N> <reason>`: give issue `<N>` to no builder in this run.

   Give a builder only an issue that a `batch` line names, or the issue of a decision that this step makes the batch, as above.

3. **Build it.** Build the batch as [Building a batch](#building-a-batch) says. Don't invoke `work-issue` or `verify-pr` in this session, and don't run `ci-wait.sh` or `land.sh` here: this session only coordinates, so its context stays small.
4. **Post the usage.** Do this at the end of the run, also when an issue is escalated or fails. Each builder and each lander is a subagent with an agent id, which the agent tool gives when the subagent starts or reports. During step 3, write down the agent id of each builder and each lander, with its issue. Name each one's role `builder-<N>` or `lander-<N>`, for issue `<N>`. Several builders of one issue have the same role. The subagent of [The design review](#the-design-review) has the role `review-<N>`, for the refactor issue `<N>` that its report gave. When it gave no refactor issue, give `usage.sh` no role for it, so its usage counts as coordination. Then run `bash ${CLAUDE_SKILL_DIR}/tools/usage.sh --since <start> <role>=<agent id>...`, once, with each role and agent id of the run. Its lines for the roles that end with `-<N>` are the usage of issue `<N>`. It always prints the `coordination` line, the run's own usage. Post one comment on each issue of the batch: `gh api "repos/{owner}/{repo}/issues/<N>/comments" -F body=@<file>`. The comment starts with `factory-usage:`, then holds those lines, as the script printed them. The comment on the first issue of the batch also holds the `coordination` line. Post no comment on an issue of the milestone that is not in the batch, unless the run ran the design review. Such a run also posts a comment on the review's refactor issue `<N>`, with the lines of `review-<N>`. When the batch of such a run is empty, the comment with the `coordination` line goes on issue `<N>`, or, with no refactor issue, on the issue of the milestone with the lowest number. When `usage.sh` exits 1, an argument is wrong: fix it, and run the script again.
5. **Report** one line per issue: the issue, the gate result, and each flag of the gate with its reason. Then the run ends.

## Building a batch

Builders work in parallel, each in its own checkout. Landers take the PRs to the gate one at a time, because each merge moves the branch that the next PR has to sit on. Each builder and each lander is a fresh subagent: it starts with none of this session's context, and this session keeps only its report.

1. **Spawn one builder for each issue of the batch**, all at once, each in its own git worktree of `origin/milestone-<M>`: use the agent tool's worktree isolation if it has one, otherwise `git worktree add --detach ../<repo>-issue-<N> origin/milestone-<M>` and give the builder that path. Each brief says: invoke `work-issue <N>`, build only, and report the PR number and its branch, or the escalation. It names the docs of the issue's `## Docs` section, and each file that the issue's criteria name, so that the builder starts from them. The brief for the issue of a decision also holds the issue's newest escalation and the decision. A builder resuming a `factory:in-progress` issue gets the same brief, because `work-issue` carries on from its branch. An issue already in `factory:review` has its PR: take it straight to item 2.

   Before you start each builder, run `bash ${CLAUDE_SKILL_DIR}/tools/builder-model.sh <N>`. It prints the model of the builder of issue `<N>`. When it prints `session`, give the builder no model of its own, so it runs on the session's model. When it prints any other line, start the builder with the model that the line names.
2. **For each PR, start a lander**, a fresh subagent, with the brief that [The lander](#the-lander) gives. Give it no model of its own, so it runs on the session's model. Give it its own git worktree, as item 1 says for a builder. Start the landers in the order that the builders report their PRs, and start a lander only when no other lander runs: when a builder reports a PR while a lander runs, start the lander of that PR after the running lander reports. Then act on the lander's report:
   - **Merged**, with the flags: the issue is done. Step 5 reports each of its flags with its reason, as the lander's report gives them.
   - **Fail**, with the findings and the round count: give the findings, the PR's branch and the round count to a fresh builder for that issue, as item 1 says. Its brief also names each file that the findings name, and tells the builder to start from the findings, the PR's diff and those files. For each finding of the cause `copy`, the brief names both of its places, each with its file and its lines. Step 6 of `work-issue` says when the rounds stop.
   - **Work for a builder**, with what the script printed: start a fresh builder for that issue, as item 1 says, and give it the PR's branch and each line of the lander's report below its first line. When the owner has given you a decision on the issue, or told you that they merged a PR, [A decision outside an issue](#a-decision-outside-an-issue) comes first.
   - **Escalation:** the issue waits for the owner. Start no builder for it. The rest of the batch carries on. When the issue is the refactor issue of the design review, act as [A refactor issue that waits](#a-refactor-issue-that-waits) says.

   When a fresh builder reports the PR again, start a lander for it again, as this item says.

   When a builder or a lander reports, remove its worktree with `git worktree remove --force <path>`, before you start the next subagent of that issue. A worktree that holds the PR's branch, or that is at the path of the next worktree, makes the next subagent's `git worktree add` or check-out of the branch fail.
3. When every issue in the batch is merged or escalated, remove each worktree that is left, and the run ends.

This session writes to no builder's branch and fixes no builder's work: the builder, the verifier and the lander stay separate.

## The lander

The lander takes one PR through CI, the verifier and the gate. Its brief names the PR, its issue, its branch and the milestone, and tells it to do these things, in this order:

1. Run `bash ${CLAUDE_SKILL_DIR}/../work-issue/tools/ci-wait.sh <PR>`. The builder already waited, but a rebase starts CI again. Act on its exit:
   - **Exit 0:** go to item 2.
   - **Exit 1:** report work for a builder, with what `ci-wait.sh` printed.
   - **Exit 2:** run `ci-wait.sh <PR>` again, and act on its new exit as this list says.
2. Invoke the `verify-pr` skill with the PR. On a fail verdict, report the fail, with the verdict's findings and the round count: the number of `fail` verdicts on the PR. On a pass or a `human` verdict, go to item 3.
3. Run `bash ${CLAUDE_SKILL_DIR}/../work-issue/tools/land.sh <PR>`, and act on its last line:
   - `LAND: MERGED`: report the merge, with the flags of the PR's `factory-flags:` comment, when the PR has one.
   - `LAND: CI STILL RUNNING`: run `land.sh <PR>` again.
   - `LAND: NEEDS VERDICT`: go to item 2.
   - `LAND: BEHIND`: in its worktree, on the PR's branch, rebase and push as step 6 of `work-issue` says for `LAND: BEHIND`. When the rebase conflicts, abort it, push nothing, and report the conflict as work for a builder.
   - `LAND: CI FAILED` or `LAND: REFUSED`: report work for a builder, with what `land.sh` printed.
   - `LAND: NEEDS OWNER`: post an escalation on the issue, with the parts that step 7 of `work-issue` gives it, and report it. The rest of its first line asks the owner to merge the PR, and the comment names each locked test that the PR changes: each file that `git diff --name-only origin/milestone-<M>...<head> -- <ACCEPTANCE_DIR>` prints, where `<head>` is the PR's head commit.

The lander never fixes the work. It changes no file, and pushes nothing, except a rebase with no conflict on `LAND: BEHIND` and its push. Work for a builder goes to a builder, also when what the script printed names something that only the owner can change: the builder escalates it, as step 7 of `work-issue` says. When `verify-pr` stops with no verdict, or `land.sh` stops with no `LAND:` line, the lander runs it again once. When the second run also stops with no verdict or no `LAND:` line, the lander escalates on the issue as step 7 of `work-issue` says, and reports the escalation. Its report starts with one line that names one of these: the merge, the fail, work for a builder, or the escalation. Below that line, the report of a merge gives each flag, the report of a fail gives each finding of the verdict, with its cause, and the round count, and the report of work for a builder gives each line that the script printed, or the conflict of the rebase, unchanged.

## A decision with Needs

An option of an escalation that needs work outside its issue names that work under **Needs**, as step 7 of `work-issue` says. When the owner's decision on issue `<N>` chooses such an option, the owner approves that work with one merge of one PR into `milestone-<M>`, the approval PR. Its head branch is `decision-<N>-<E>`. `<E>` is the `id` of the escalation that the decision answers, the last item that the command of step 2 prints. The line of `pick-batch.sh` for issue `<N>` gives the approval PR: `approval <N> <PR> <state>` names it and its state, and `decided <N> <E>` means that issue `<N>` has no approval PR. Then act on the one case below that holds. Until the last item of the merged case, issue `<N>` keeps the label `factory:needs-human`, and no builder gets it or its decision.

- **No approval PR, `decided <N> <E>`:** prepare it, and give no builder anything for this decision in this run.
  1. When **Needs** names a new behaviour, draft the follow-up issue in `/shape`'s [issue format](../shape/SKILL.md#issue-format). Its criteria give each new behaviour that **Needs** names, as [/shape's Acceptance criteria](../shape/SKILL.md#acceptance-criteria) says. Give it a risk label, and its `## Risk` section, as [/shape's Risk labels](../shape/SKILL.md#risk-labels) says. Give it the label `factory:no-lock` when step 7 of [`/shape`](../shape/SKILL.md) says to.
  2. Make a new scratch folder outside the clone with `mktemp -d`, which prints its path, `<scratch>` below. Make a worktree in it with no branch checked out: `git worktree add --detach <scratch>/decision origin/milestone-<M>`. In it, record the decision in the specs and the ADRs, as the bullets of step 6 of [`/shape`](../shape/SKILL.md) say for a decision. Search the specs and the ADRs for each thing that the chosen option changes, such as a script, a value, a label or a line prefix, and change each line that names it so that the line gives the decision. Change each locked assertion that **Needs** names, so that it stops pinning its value. Change no other test. Commit, and push with `git push --force origin HEAD:refs/heads/decision-<N>-<E>`.
  3. When **Needs** names a new behaviour, write the drafted issue to a file in `<scratch>`, and invoke the `check-criteria` skill with the file's path and the branch `decision-<N>-<E>`, so that it reads the drafted docs and the changed assertions. For each finding that it reports, change the criterion, the drafted doc or the changed assertion that it names, or add a criterion, so that the fault that the finding names is gone: a contradiction, a line that the **Knock-ons** probe of `check-criteria` reports, or a word that its **Terms** probe reports. Fix a finding of the kind **Knock-ons** by a change to the drafted doc or by a new criterion. Fix a finding of the kind **Terms** by a change to the words of a criterion, or by a line in `## Terms` of the docs index on the branch `decision-<N>-<E>`. Commit each change to the drafted docs and the assertions, and push it as item 2 says.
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

Don't act on the decision in this run: don't give the issue to a builder, and start no lander for the issue's PR. In the next run, step 2 of [Each run](#each-run) finds the decision, and acts on it as for each other decision.

## Problems you notice

Write a problem that you notice as one line in the `## Notes` section of the milestone PR's body. Use the form that [work-issue's Problems you notice](../work-issue/SKILL.md#problems-you-notice) gives. File no issue for it.

## When nothing is left to pick

- **Every issue is closed:** when [The design review](#the-design-review) is due, run it first, and do what it says. When it creates a refactor issue, the run ends there. Otherwise finish the milestone (below), then notify the owner and end the loop.
- **Open issues remain, all blocked:** the refactor issue of the design review is no such issue: act on it first, as [A refactor issue that waits](#a-refactor-issue-that-waits) says. For the other issues, notify the owner which issues need them and why, and end the loop. They decide each one with a comment on the issue that starts with `factory-decision:`, or merge or close its open approval PR. When the owner says in this session that they have done so, invoke the `loop` skill with `/run-milestone <M>` again.

## The design review

The design review is due when all of these hold:

- Each issue of the milestone is closed.
- The milestone changed source. Read the names of the files that it changed, `git diff --name-only origin/<trunk>...origin/milestone-<M>`, and judge each by the section "Source" of [`review-design`](../review-design/SKILL.md#source).
- No milestone PR is open, as item 3 of [Finish the milestone](#finish-the-milestone) finds one.
- No issue of the milestone has a line in its body that starts with `factory-design-review:`.

Start a fresh subagent, with no model of its own, so it runs on the session's model. Its brief tells it to invoke `review-design <M>` and to report the output of the skill unchanged. A report starts with a line `design-review: <number of findings>`. When the subagent gives no report, do this once more with a new subagent. When that one gives no report either, the review gives no refactor issue.

Take the findings whose fix changes no file in `ACCEPTANCE_DIR`, in the order of the report, and put the first 10 in one refactor issue. When there is no such finding, the review gives no refactor issue.

When the review gives no refactor issue, post the usage as step 4 of [Each run](#each-run) says, so that the counts hold it, and go on to [Finish the milestone](#finish-the-milestone) at once, in this run.

Otherwise create the refactor issue. It gets no `check-criteria` and no approval, because it changes no behaviour:

```bash
bash ${CLAUDE_SKILL_DIR}/../shape/tools/issue.sh new --milestone <M> --refactor --risk high "Fix the findings of the design review of milestone <M>" < <file>
```

The file holds this body. Each finding in it has the form that the report gives it. `## Docs` names each spec and ADR that a finding in the issue quotes.

```markdown
## Goal
The source keeps to the written standards that the design review found it to break.

factory-design-review: milestone <M>

## Acceptance criteria
- [ ] <the fix of finding 1, as a named change>

## Findings
<each finding of the issue>

## Docs
`<path>`, `<path>`

## Risk
The design review chose these changes. The owner approved none of them.
```

When the report has findings that the issue doesn't hold, post them on the issue in one comment. The comment starts with the line `factory-design-review: milestone <M>`, and then holds each of them, in the order of the report and in the form that the report gives.

Then post the usage, as step 4 of [Each run](#each-run) says, and end the run without finishing the milestone. The next run builds the issue as any other issue.

### A refactor issue that waits

The refactor issue of the design review is the issue whose body has a line that starts with `factory-design-review:`. It waits for the owner when a builder or a lander reports an escalation on it, or when `pick-batch.sh` prints `wait <N>` for it. Ask the owner for no decision. Close its PR, when it has one, and then the issue, with no merge:

```bash
gh api -X PATCH "repos/{owner}/{repo}/pulls/<PR>" -f state=closed
gh api -X PATCH "repos/{owner}/{repo}/issues/<N>" -f state=closed -f state_reason=not_planned
gh api -X DELETE "repos/{owner}/{repo}/issues/<N>/labels/factory:needs-human"
```

Then, when no issue of the milestone is open, go on to [Finish the milestone](#finish-the-milestone) in this run.

## Finish the milestone

1. Merge the trunk into the branch so the PR is current: `git switch milestone-<M> && git pull && git merge origin/<trunk>`, then push. If it conflicts, abort the merge, notify the owner and end the loop.
2. Run the trunk's `.factory/check.sh` on the branch (`check="$(mktemp -d)/check.sh" && git show origin/<trunk>:.factory/check.sh > "$check" && bash "$check" .`). If it fails, notify the owner with the output and end the loop. Don't fix it here: a fix is a new issue.
3. Open the PR, or update its body if one is already open. Find an open one with `gh api "repos/{owner}/{repo}/pulls?head={owner}:milestone-<M>&base=<trunk>&state=open" --jq '.[].number'`. Open it with `gh api "repos/{owner}/{repo}/pulls" -f base=<trunk> -f head=milestone-<M> -f title="Milestone: <title>" -F body=@<file>`, or update its body with `gh api -X PATCH "repos/{owner}/{repo}/pulls/<PR>" -F body=@<file>`. The body:

   ```markdown
   ## Done when
   The milestone description: what the owner can now see or do, and how to try it.

   ## Issues
   - #12 <title>: merged, verdict pass
   - #13 <title>: merged, flagged

   ## Flags
   The flags of each `factory:flagged` issue's `factory-flags:` PR comment.

   ## Notes
   The notes of the milestone, as [The notes pass](#the-notes-pass) writes them.

   ## Design
   The findings of the design review that aren't fixed, as [The design section](#the-design-section) writes them.

   ## Counts
   The output of counts.sh.

   check: pass
   ```

   In the `## Flags` section, each line is one flag of one issue: the issue's number, and the flag's words as the comment gives them. Write no other line in the section. The words of each flag tell the owner what to review.

   Write the `## Notes` section as [The notes pass](#the-notes-pass) says, and the `## Design` section as [The design section](#the-design-section) says.

   In the `## Issues` section, the line of a refactor issue that was closed with no merge says so.

   For the `## Counts` section, run `bash ${CLAUDE_SKILL_DIR}/tools/counts.sh <M>` each time you write the body, and put its output in the body as it is.

The owner merges the milestone PR, with a merge commit, or sends changes back as new issues in the same milestone: through `/bug` for something that breaks what was approved, `/shape` for anything else. Never merge it yourself.

## The design section

When a milestone PR is open, keep the `## Design` section of its body as it is. A later write of the body starts no design review.

When you open the PR, write the section from the first case that holds:

- **The milestone changed no source**, as [The design review](#the-design-review) judges it: the section says so.
- **An issue of the milestone has a line in its body that starts with `factory-design-review:`.** The findings that aren't fixed are those of each comment on that issue that starts with `factory-design-review:`. When no PR of the issue merged, the findings of the issue's `## Findings` section aren't fixed either, and come first.
- **The review of this run gave a report:** the findings that aren't fixed are those of the report.
- **The review gave no report in two runs of it:** the section says that the design review didn't run.

List at most 10 of the findings that aren't fixed, in their order, each with its file and line, its standard and its fix. Below the list, write the number of findings that the list leaves out. When the review found nothing, the section says so. When each finding is fixed, the section says so.

## The notes pass

The `## Notes` section of the milestone PR is the one place where the problems that agents noticed in the milestone reach the owner. A finding of the design review is no note: it goes in the `## Design` section, not in `## Notes`. Write it each time you write the PR's body:

1. **Collect.** Take each `factory-note:` line of the bodies of the PRs of the milestone's issues. Take each note below the headings `Notes for the owner` and `Old faults` of their verdict comments, and each note that this skill wrote.
2. **Merge.** Two notes that name the same fault in the same file are one note. The note names each issue that it came from.
3. **Pick for each note.** Give it one of these picks:
   - `fix now`: the note names a criterion of the milestone or a line of a spec that the milestone's work breaks.
   - `queue`: the note names a real failure that showed the fault. A fail verdict, an escalation, a failed check and a run of the product are such failures.
   - `drop`: each other note.
4. **Cap.** Keep at most 10 notes: the notes marked `fix now` first, then `queue`, then `drop`, and in order of issue number within each pick. Below the list, write how many notes the cap left out. A note that the cap leaves out is gone.
5. **Write each note** as one numbered line: `<number>. <pick>: <what it is>: <what ignoring it would cost>. (#<issue>, ...)`.
6. **Ask once.** Below the list, write: "Reply on this PR with a comment that starts with `factory-notes: keep` and the numbers of the notes to keep, such as `factory-notes: keep 1, 4`. Each note that you don't keep is gone."

The owner can pick the notes in a conversation with you. Then first post the pick on the milestone PR, as a comment that starts with `factory-notes: keep`, with the numbers and the owner's words. Then act on the newest `factory-notes: keep` comment on the PR:

1. When a comment that starts with `factory-notes: filed` comes after it, the notes are filed: file nothing.
2. Otherwise, for each number that the comment names, create one queue issue: `bash ${CLAUDE_SKILL_DIR}/../shape/tools/queue.sh new --source owner "<what it is>"`, with the note's line and each issue that it names as the body.
3. Comment on the PR: `factory-notes: filed`, then each number with its queue issue. For each kept note marked `fix now`, the comment says that `/shape` can place it in this milestone before the merge.

File nothing for a note that the owner doesn't keep, and carry no note into the next milestone. A problem that blocks the work is no note, such as a criterion that contradicts a spec. It is an escalation, as step 7 of [`work-issue`](../work-issue/SKILL.md#workflow) says.

## Notify

Use a push notification if the session has one, otherwise end with the message. Say what happened and what the owner needs to do, with links.
