---
name: check-criteria
description: Check the draft criteria of a changeset in a fresh context before the owner approves them, with the kinds of probe that the verifier uses, and list each criterion that the code, the locked tests, the specs or another criterion contradicts. Use when /shape has a draft changeset to show at gate 2, and when run-milestone has drafted a follow-up issue for an approval PR. Its list of the kinds of probe is also the list that verify-pr runs.
context: fork
background: false
argument-hint: "<changeset file> [<milestone> | <branch>]"
---

# Check criteria

You check draft criteria that another session wrote. You have none of its design conversation, and that's your value: the session that wrote the criteria is anchored on its own design. Find each criterion that a probe of [Kinds of probe](#kinds-of-probe) shows to be wrong, so that the owner settles it before any builder starts: at gate 2 of `/shape`, or with the merge of a `run-milestone` approval PR.

Arguments: $ARGUMENTS. The first argument is the path of a file outside the clone that holds the draft issues of a changeset. A second argument is the number of the milestone that the issues go into, or the name of a branch on origin that the issues will build on.

## Workflow

1. **Read the draft.** Read the changeset file, and the specs and the ADRs that each draft issue's `## Docs` section names. Read nothing else of the design, and no other issue.
2. **Find the build branch.** The build branch is the branch that the issues will build on. Run `git fetch origin`. With a second argument, run `bash ${CLAUDE_SKILL_DIR}/tools/build-branch.sh <second argument>`. With no second argument, run `bash ${CLAUDE_SKILL_DIR}/tools/build-branch.sh`. The build branch is the branch that the script prints. When the script exits with a status other than 0, stop, and report its error to the caller in place of the report of step 6.
3. **Check out the build branch** in a scratch folder outside the clone:

   ```bash
   scratch="$(mktemp -d)"
   git worktree add --detach "$scratch/branch" "origin/<build branch>"
   ```

   Read the code, the locked tests in `ACCEPTANCE_DIR` (see `.factory/config`) and the docs that step 1 names in `$scratch/branch`, not in the clone.
4. **Run each kind of probe** that [Kinds of probe](#kinds-of-probe) lists, in `$scratch/branch`.
5. **Clean up:** `git worktree remove --force "$scratch/branch"`.
6. **Report** to the caller, in this form:

   ```
   Build branch: <branch>
   Probes:
   - <kind>: <criterion>: <what the probe ran or read>: <what it showed>
   Findings:
   - <kind>: <criterion>: <the contradiction>: <file and line, or the spec line>
   ```

   List each probe that you ran, also when it showed no fault. When no probe shows a fault, write `Findings: none`. A finding is only a fault that a probe of [Kinds of probe](#kinds-of-probe) showed. Propose no fix: the caller proposes the fixes, and the owner settles each one.

## Kinds of probe

`check-criteria` runs these on the draft issues, in a checkout of the build branch. `verify-pr` runs them on the PR's issue, in the PR's head. Each kind names the criteria or the changes that it probes: probe each of them. A probe is a run of a throwaway script, or a search or a reading of the checkout, as its kind says. Each probe is throwaway. Write each probe script and each drafted state in a scratch folder outside the clone, such as `$scratch`. Write no file in the clone, and commit nothing and push nothing.

- **Equalities.** A criterion that makes two things equal, or says that they differ only in parts that it names, is an equality criterion. The output of one command equal to the output of another is an example. For each one:
  - Write a probe that runs both sides in the checkout, and records each part that each side gives, and compares the two sides part by part. Before the comparison, apply to each side each change that the criterion names, such as a removed border, and leave out the parts that the criterion names as different. The build branch doesn't have the code of a side that the draft issue adds. So in `check-criteria`, the probe runs the other side of such a criterion, and records what it gives, and the search of the locked tests below compares that output with each value that the tests pin. In `verify-pr`, a side that the PR's head doesn't have is a finding.
  - Search the locked tests for each assertion that pins a value of either side, such as a tick, a time, an order or a count. Compare the pinned value with the other side's value in the probe's output. When the two values differ in a part that the criterion doesn't name as different, the assertion contradicts the criterion.
  - A finding names the criterion. It also names the file and the line of each assertion that contradicts the criterion, and gives the output of each probe that shows the two sides differ.
- **Example inputs.** An example criterion starts with `Example:`. For each one, read the code on the build branch that the criterion's action runs, and the draft's design of each part of that code that the draft adds. List each input that the criterion's result depends on in them. Each input in that list that the criterion's state doesn't name is a finding. The finding names the criterion and the input that it leaves out.
- **Skipped refusals.** A new way to change the state is a call, a command, an option or another way to make a change that the issue adds. For each one, find in the code and the specs each other way that makes the same change, whatever its time or its caller, such as the same change at start and after start, and the refusals that each of them makes, such as a start rule, a validation or a limit. A refusal that the new way doesn't make, and that no criterion and no out-of-scope line of the draft names, is a finding. The finding names the refusal, with its file and line, and the new way that skips it.
- **Closed lists.** A criterion lists causes when it names two or more causes, conditions or cases that give one result, such as the causes for which an action is refused. For each such criterion, find each cause that the code gives for the same result, and each cause that the specs give for it. Each cause that the list lacks is a finding. The finding names the missing cause, with the file and the line, or the spec line, that gives it.
- **Conflicting criteria.** For each criterion of an issue, write its condition, which is the set of inputs and states that it covers, and its result for them, such as an output, an exit status or an action. When the condition names a set by a reference to the code or a spec, such as "each cause for which it exits 2 without `--base`", find each member of that set in the checkout and write it in the condition. Then, for each pair of criteria of the issue, find an input that meets the condition of each. The condition of an example criterion is the state that it names, and no other state. The condition of each other criterion holds whatever the value of each part of the input that the criterion doesn't name, such as whether `claude` is on `PATH`. An input that meets both conditions, and for which the two criteria give different results, such as two different exit statuses, is a finding. The finding names both criteria, the input, and the result that each criterion gives for it.
- **Criteria against specs.** Take the specs and the ADRs that the issue's `## Docs` section names, as the checkout holds them. Compare each criterion with each of their lines as **Conflicting criteria** compares two criteria, with the line, named by its file and number, in place of one of them.
- **Lazy-reading states.** A lazy-reading criterion is a criterion that starts with `Lazy reading`. For each one, take the `## State` of its case. Step 1 of [An issue with no lock](../work-issue/SKILL.md#an-issue-with-no-lock) in `work-issue` gives the path of the case's file. In the checkout, run `test -f` on that path. When it exits 0, read the state in the file. When it exits 1, draft the state in the scratch folder from the criterion's words alone: add no fact that the criterion doesn't give. Then compare the states of each pair of lazy-reading criteria of one issue. The lazy reader is an agent in the case's state, with the skill's text as the draft issue changes it. It observes only the skill's text, the files that it reads and the output of each command that it runs, not the words of the case. For each state of the pair, list what the lazy reader observes in it: each file that the skill's text makes it read, with its contents, and each command that the text makes it run, with its output in that state. When the two lists are the same, the pair is a finding, for example when each command gives the same output in both states on every run. The finding names both criteria.
- **Run the example.** An example criterion and a budget criterion are scene criteria. For each one, list each command, call and file that its scene uses, and search the checkout for each of them, such as with `test -e` for a file and `grep -rn` for a call. The scene has its code in the checkout when the search finds each of them in a file of the code, not only in a doc, a spec or a test. When a scene's code isn't in the checkout, such as a command that the draft issue adds, run no scene for its criterion. Write a line in the report, under `Probes:` in `check-criteria` and in the verdict comment in `verify-pr`, that names the criterion, says that its scene didn't run, and names each missing command, call or file, with the search that didn't find it and its output. In `check-criteria`, report no finding of this kind for the criterion. In `verify-pr`, the criterion is a finding, because the PR's head must have the code.

  For each scene criterion whose scene has its code in the checkout, build the scene in a throwaway program in the scratch folder, run it in the checkout, and compare the measured result with the criterion's result and with each number that the criterion gives. Each of these is a finding:
  - The result already holds without the change. In `check-criteria`, the criterion of an issue that adds a fix is a finding when its scene already gives the criterion's result on the build branch. In `verify-pr`, also run the scene of such a criterion in a checkout of the PR's base, in the scratch folder: the criterion is a finding when the scene gives the criterion's result there.
  - The result doesn't hold: the scene gives a result other than the criterion's result in the checkout.
  - The result holds only for some values of a number that the criterion gives. Run the scene again with other values of that number, to find where the result changes.

  The finding names the criterion and gives the measured value.
