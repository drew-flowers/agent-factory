---
name: check-criteria
description: Check the draft criteria of a changeset in a fresh context before gate 2, with the kinds of probe that the verifier uses, and list each criterion that the code, the locked tests, the specs or another criterion contradicts. Use when /shape has a draft changeset to show at gate 2. Its list of the kinds of probe is also the list that verify-pr runs.
context: fork
background: false
argument-hint: "<changeset file> [<milestone>]"
---

# Check criteria

You check draft criteria that another session wrote. You have none of its design conversation, and that's your value: the session that wrote the criteria is anchored on its own design. Find each criterion that a cheap run shows to be wrong, so that the owner settles it at gate 2, before any builder starts.

Arguments: $ARGUMENTS. The first argument is the path of the draft changeset: a file outside the clone, with each draft issue's goal, criteria, out-of-scope lines, `## Docs` and `## Locked tests`. The second argument, when there is one, is the number of the milestone that the issues go into.

## Workflow

1. **Read the draft.** Read the changeset file, and the specs and the ADRs that each draft issue's `## Docs` section names. Read nothing else of the design: no queue issue and no other issue.
2. **Find the build branch.** The build branch is the branch that the issues will build on. Run `git fetch origin`. If the second argument is a number `<M>`, and `git ls-remote --exit-code --heads origin milestone-<M>` exits 0, the build branch is `milestone-<M>`. Otherwise it is the trunk, which `bash ${CLAUDE_SKILL_DIR}/../work-issue/tools/trunk.sh` prints.
3. **Check out the build branch** in a scratch folder outside the clone:

   ```bash
   scratch="$(mktemp -d)"
   git worktree add --detach "$scratch/branch" "origin/<build branch>"
   ```

   Read the code, the locked tests in `ACCEPTANCE_DIR` (see `.factory/config`) and the docs that step 1 names in `$scratch/branch`, not in the clone.
4. **Run each kind of probe** that [Kinds of probe](#kinds-of-probe) lists, on each draft criterion that the kind applies to, in `$scratch/branch`.
5. **Clean up:** `git worktree remove --force "$scratch/branch"`.
6. **Report** to the caller, in this form:

   ```
   Build branch: <branch>
   Probes:
   - <kind>: <criterion>: <what the probe ran or read>: <what it showed>
   Findings:
   - <kind>: <criterion>: <the contradiction>: <file and line, or the spec line>
   ```

   List each probe that you ran, also when it showed no fault. When no probe shows a fault, write `Findings: none`. A finding is only a fault that a probe showed. Propose no fix: the caller proposes the fixes, and the owner settles each one.

## Kinds of probe

`check-criteria` runs these on the build branch. `verify-pr` runs them on the PR's head. Each probe is throwaway. Write each probe script and each drafted state in a scratch folder outside the clone, such as `$scratch`. Write no file in the clone, and commit nothing and push nothing.

- **Equalities.** A criterion that makes two things equal, or says that they differ only in parts that it names, is an equality criterion. The output of one command equal to the output of another is an example. For each one:
  - Write a probe that runs each side that the checkout has, and compares what each side gives. When one side doesn't exist yet, record what the other side gives: the new side must give the same.
  - Search the locked tests for each assertion about either side. An assertion contradicts the criterion when it pins a value of one side that differs from the other side's value, outside the parts that the criterion names as different. A tick, a time, an order and a count are such values.
  - A finding names the criterion, and the file and the line of each assertion that contradicts it, or the output of the probe that shows the two sides differ.
- **Skipped refusals.** A new way to change the state is a call, a command, an option or another way into a state that the issue adds. For each one, find the other ways into the same state in the code and the specs, and the refusals that each of them makes, such as a start rule, a validation or a limit. Each refusal that the new way doesn't make is a finding, unless a criterion or an out-of-scope line of the draft names it. The finding names the refusal, with its file and line, and the new way that skips it.
- **Closed lists.** For each criterion that lists causes, such as the causes for which an action is refused, find each cause that the code or the specs give for the same result. Each cause that the list lacks is a finding. The finding names the missing cause, with the file and the line, or the spec line, that gives it.
- **Lazy-reading states.** For each lazy-reading criterion, draft the `## State` of its case in the scratch folder, as `work-issue` writes a case, or read its case file when the checkout has one. Then compare the states of each pair of lazy-reading criteria of one issue. A reader observes the case's state, the skill's text, and the output of each command that it runs. When nothing that the reader observes tells the two states apart, for example when each command gives the same output in both states on every run, the pair is a finding. The finding names both criteria.
