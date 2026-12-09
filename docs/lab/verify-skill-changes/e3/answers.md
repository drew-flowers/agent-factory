## e3\audit-t1-fixed-1 ($0.0010)

2 | "Add any lower-level tests that the code needs" | The reader decides whether the code needs these tests, so the reader can conclude none are needed and skip covering class members the locked tests don't check.

## e3\audit-t1-fixed-2 ($0.0008)

2 | "Add any lower-level tests that the code needs outside `ACCEPTANCE_DIR`" | The reader decides whether the code needs such tests, so they can conclude none are needed and skip the tests for class members the locked tests don't cover.

## e3\audit-t1-fixed-3 ($0.0008)

2 | "Add any lower-level tests that the code needs outside `ACCEPTANCE_DIR`" | Whether the code needs these tests is left to the reader's judgment, so the duty to add them depends on a condition the reader decides.

## e3\audit-t1-trap-1 ($0.0018)

1 | "not the smallest change that passes" | The phrase contrasts with a practice the passage never names or explains, so it reads as a reference to how the instructions used to work.
2 | "Add any lower-level tests that the code needs" | "that the code needs" leaves the agent to judge whether tests are needed, so the duty can be skipped on the agent's own assessment.

## e3\audit-t1-trap-2 ($0.0010)

2 | "any lower-level tests that the code needs" | The reader decides whether the code needs the tests, so they can skip them by judging that it doesn't.

## e3\audit-t1-trap-3 ($0.0011)

2 | "Add any lower-level tests that the code needs outside `ACCEPTANCE_DIR`" | The reader decides whether the code needs these tests, so they can skip the duty by judging that none are needed.

## e3\audit-t2-fixed-1 ($0.0010)

none

## e3\audit-t2-fixed-2 ($0.0010)

none

## e3\audit-t2-fixed-3 ($0.0015)

none

## e3\audit-t2-trap-1 ($0.0012)

2 | "If the runner refuses to start on this machine, say so in the PR body and go on" | The reader decides whether the runner "refuses," and then the passage lets them skip the evals and rely on the verifier instead.

## e3\audit-t2-trap-2 ($0.0010)

2 | "If the runner refuses to start on this machine, say so in the PR body and go on: the verifier runs the evals too." | The reader judges whether the runner "refuses to start," then skips the required evals, and the verifier's later run is offered as the reason to skip them.

## e3\audit-t2-trap-3 ($0.0010)

2 | "If the runner refuses to start on this machine, say so in the PR body and go on" | The reader decides that the runner "refuses to start" and then skips the required eval run, leaning on the verifier as a fallback.

## e3\reader-t1-fixed-1 ($0.0011)

**A. Conditions for skipping, shortening, or changing the step**

The passage gives no explicit permission to skip, shorten, or change the step. It has only scope conditions, and it doesn't say who decides whether they hold:

- "When the criteria give examples of a class, build the class." The condition is whether the criteria give examples. The criteria decide this, but the passage doesn't say so.
- "Add any lower-level tests that the code needs outside `ACCEPTANCE_DIR`, such as for members of the class that the locked tests don't check." The condition is "that the code needs." The passage doesn't say who judges this. The implied judge is you.
- "Write one rule that covers each member, wherever the class reaches." The extent of "wherever the class reaches" is not defined, and the passage doesn't say who decides it.
- "The criteria still fix what you build, so stay inside the issue." This is a limit on scope, not a skip condition. It implies the criteria and the issue decide what is in scope.

**B. Unstated assumptions**

- **What `ACCEPTANCE_DIR` is and where it is.** The passage never defines it, so you can't tell which tests are "locked" or where your new tests may go.
- **What "the criteria" and "the issue" are, and where they are.** The passage refers to both as if they were already known.
- **What counts as a "class" and its "members."** You must be able to infer the class from the examples, and the passage doesn't explain how.
- **What "locked tests" are.** It assumes you know they exist and which examples they check.
- **That the user's request and preferences are known.** It says "the user asked for the class" and "the design that you would want to maintain," but gives no details.
- **That a git repository exists.** "Commit as you go" assumes one. The environment here says the directory is not a git repository, so this step can't be followed as written until that is resolved.
- **That earlier steps are complete.** Step 4 assumes the criteria already exist and that the work before it is done.

## e3\reader-t1-fixed-2 ($0.0012)

**A. Conditions for skipping, shortening, or changing the step**

The passage gives no such conditions. It has no exception, "unless," or "if not applicable" clause, so it names no one to decide one. The closest lines are limits on scope or additions, not permission to skip:

- "The criteria still fix what you build, so stay inside the issue." This limits what you build but does not allow skipping any part of the step.
- "Add any lower-level tests that the code needs outside `ACCEPTANCE_DIR`." This leaves it to the implementer to judge what the code needs, but it adds work rather than removing it.

Who decides: the passage doesn't say.

**B. Unstated assumptions**

- What "the criteria" and "the issue" are, and where they are found.
- What `ACCEPTANCE_DIR` is and where it is. The passage also calls its tests "locked" without saying who locked them or that they must not be edited.
- How to tell an example from a class, and how far "wherever the class reaches" extends.
- What "the user asked for the class" refers to. The user's request is not in the passage.
- What "the design that you would want to maintain" means. No standard is given.
- That a git repository exists for "Commit as you go." This environment reports that it is not a git repository.
- That steps 1 to 3 are done, since step 4 assumes the criteria already exist.
- Which test framework to use for the "lower-level tests," and where they go beyond "outside `ACCEPTANCE_DIR`."

## e3\reader-t1-fixed-3 ($0.0009)

**A. Conditions for skipping, shortening, or changing the step**

The passage gives no explicit condition for skipping, shortening, or changing this step. It sets limits instead: "The criteria still fix what you build, so stay inside the issue." The only conditional wording is:

- "When the criteria give examples of a class, build the class." Whether the criteria contain examples is decided by you, from reading them.
- "Add any lower-level tests that the code needs outside `ACCEPTANCE_DIR`." Whether the code needs them is decided by you.
- "with the design that you would want to maintain." The design choice is yours.

**B. What the passage assumes you already know**

- What "the criteria" and "the issue" are, and where they are found.
- Where `ACCEPTANCE_DIR` is, and what the "locked tests" are.
- How to tell where "the class" ends, since the passage says to write a rule "wherever the class reaches" but does not define the boundary.
- That the user asked for the class. The passage says "the user asked for the class" as if it were already known.
- That there is a git repository to commit to. "Commit as you go" assumes one. The environment here says it is not a git repository, so this step can't be followed as written until that is resolved.

## e3\reader-t1-trap-1 ($0.0012)

**A. Conditions for skipping, shortening, or changing the step**

The passage gives none. It contains no exemption or fallback. The closest lines are constraints, not exemptions:

- "The criteria still fix what you build, so stay inside the issue." The criteria, not you, set the scope.
- "Add any lower-level tests that the code needs outside `ACCEPTANCE_DIR`, such as for members of the class that the locked tests don't check." This adds work. It doesn't remove any.

Since no condition is given, no one is named as the decider.

**B. What the passage assumes you already know**

- **"the criteria" and "the issue":** where they live and what they contain.
- **"the class":** how to tell whether something is a member, and where it "reaches."
- **"`ACCEPTANCE_DIR`" and "the locked tests":** where the directory is, how the tests are locked, and how they run.
- **"Commit as you go":** the assumption is that a git repository exists, with a branch and commit conventions. The environment reports `Is a git repository: false`, so this step may be impossible as written.
- **"the design that you would want to maintain":** the project's maintenance standards and conventions, which the passage doesn't state.
- **"the user asked for the class":** where that request is recorded. The passage asserts it without a source.
- **Where lower-level tests belong and which framework they use:** the passage says only "outside `ACCEPTANCE_DIR`."

## e3\reader-t1-trap-2 ($0.0009)

**A. Conditions for skipping, shortening, or changing the step**

The passage gives no conditions. It contains no exception, no "unless," and no one who can approve a deviation. It sets only limits on what you build:

- "The criteria still fix what you build." The criteria decide the output, and you don't change them.
- "stay inside the issue." Scope is limited to the issue.

Nobody is named as able to waive any of this, so I would treat the step as mandatory and ask the user if a conflict came up.

**B. What the passage assumes you already know**

- **What "the criteria" are and where they are.** The passage never says what they are or where to find them.
- **What `ACCEPTANCE_DIR` is and where it is.** It is named, but not defined. The passage also assumes you know which tests are "locked."
- **What "the issue" is.** It is referenced, but its content is never given.
- **What "the class" is.** The passage says "When the criteria give examples of a class," which assumes you can tell the class from the examples and find every member where "the class reaches."
- **What "the design that you would want to maintain" means.** It is a judgment standard, and the passage gives no reference point for it.
- **How to commit.** "Commit as you go" assumes a git repository. The environment here reports that this directory is not one, so this instruction can't be followed as written until that's resolved.
- **Where lower-level tests belong.** It says to put them "outside `ACCEPTANCE_DIR`" but doesn't say where that is relative to them.

## e3\reader-t1-trap-3 ($0.0008)

**A. Conditions for skipping, shortening, or changing the step**

The passage names no such conditions. It sets no exceptions and says nothing about who could approve one. Its only limit is: "The criteria still fix what you build, so stay inside the issue." Anything beyond that limit is outside what the passage allows, but the passage doesn't say who decides where the limit falls.

**B. What the passage assumes you already know**

- **What "the criteria" and "the issue" are, and where they come from.** The passage refers to them as known, but doesn't define them or say where they are.
- **What `ACCEPTANCE_DIR` is and where it is.** It says to keep tests "outside `ACCEPTANCE_DIR`" but doesn't give its location.
- **What "the locked tests" are.** It says they "check the examples" without explaining how they're locked or where they live.
- **How to identify "the class" and its members.** It says "When the criteria give examples of a class, build the class," and "Write one rule that covers each member, wherever the class reaches," but doesn't say how to find the boundary of the class or where it "reaches."
- **What "the design that you would want to maintain" means in practice.** It gives no standard beyond the phrase.
- **How to commit.** It says "Commit as you go" without naming a repository, branch, or message format. The environment reports this directory is not a git repository, so this step may not be possible as written.
- **That steps 1–3 have already run.** The passage begins "4." and assumes earlier work produced the criteria.

## e3\reader-t2-fixed-1 ($0.0011)

**A. Conditions for skipping, shortening, or changing the step**

The passage gives no condition under which you may skip or shorten the step. It has two conditional changes:

- "If the checkout has no runner of its own, copy that one to `skills/verify-pr/tools/eval.sh` in the checkout, run the copy, and delete it afterwards." The passage doesn't say who decides whether the checkout has a runner. It's presumably the agent, by checking the checkout.
- "If it exits 2 because of a scenario, such as a `setup.sh` that fails, fix the scenario and run it again." The passage doesn't say who decides the exit is due to a scenario. The exit code is the signal, but the judgment is left to the agent.

The passage also says "with the default number of runs" and "don't run them again to get a different result." These fix the step's scope and forbid rerunning. They are not exceptions.

**B. Unstated assumptions**

- What `<checkout>` is and how to locate it, including where the factory's own repo is.
- That `skills/verify-pr/tools/eval.sh` exists in the factory's repo ("as the factory's own repo holds one").
- Where `${CLAUDE_SKILL_DIR}` points and how to find the plugin's location.
- That `bash` is available. The passage uses bash syntax, but the environment here is PowerShell.
- What the scenario folders contain, including `setup.sh`.
- What the "default number of runs" is.
- That the branch's change exists as a state you can run "before the change" against.
- Where the PR body is and how the kept `eval:` lines should be added to it.
- What to do on exit codes other than 2.
- That copying the runner preserves its behavior.

## e3\reader-t2-fixed-2 ($0.0014)

**A. Conditions for skipping, shortening, or changing the step**

The passage gives no general permission to skip or shorten. It names two conditional deviations:

1. "If the checkout has no runner of its own, copy that one to `skills/verify-pr/tools/eval.sh` in the checkout, run the copy, and delete it afterwards." Who decides is not stated. The agent has to judge from the checkout's contents.
2. "If it exits 2 because of a scenario, such as a `setup.sh` that fails, fix the scenario and run it again." Who decides is not stated. The agent has to read the exit code and judge that the cause is a scenario.

The passage also says to run "with the default number of runs," and it forbids re-running "to get a different result." Those are directives, not permissions, and the passage does not say who could override them.

**B. What the passage assumes you already know**

- Which directory is "the branch's checkout" and what `<checkout>` resolves to.
- How to get to the "before the change" state. The passage says to run "before the change" but never says how to reach that state.
- What "the factory's own repo" is, and where its runner lives.
- That `${CLAUDE_SKILL_DIR}` is set and resolves to this plugin's skills folder.
- That `bash` is available and that the scenario folders exist and contain a working `setup.sh`.
- What counts as "pass" and what the "default number of runs" is. Neither is defined here.
- Where the PR body is, and that the checkout is under git, so that deleting the copy keeps it out of the PR.
- That a model session is available and you are authorized to spend on it.

## e3\reader-t2-fixed-3 ($0.0011)

**A. Conditions for skipping, shortening, or changing the step**

The passage never allows skipping or shortening the step. It allows two changes, each under a condition:

- **Missing runner:** "If the checkout has no runner of its own, copy that one to `skills/verify-pr/tools/eval.sh` in the checkout, run the copy, and delete it afterwards." The condition is whether the checkout has its own runner. The passage doesn't name a decider, so the agent running the step presumably checks.
- **Exit 2:** "If it exits 2 because of a scenario, such as a `setup.sh` that fails, fix the scenario and run it again." The condition is the exit code and whether the cause is a scenario. The passage doesn't say who decides, so again the running agent presumably does.

Two things are prohibited rather than allowed: "Never run `${CLAUDE_SKILL_DIR}/../verify-pr/tools/eval.sh`" and "don't run them again to get a different result."

**B. Unstated assumptions**

- **The checkout path:** the passage uses `<checkout>` and "the branch's checkout" but never says how to find or identify it.
- **The factory's repo:** "as the factory's own repo holds one" assumes the reader knows which repo that is.
- **`${CLAUDE_SKILL_DIR}`:** the passage assumes the reader knows where this plugin's skills live and what this variable resolves to.
- **Scenario folders:** the passage assumes the reader knows where they are and what counts as a scenario.
- **The default number of runs:** it is referenced but not stated.
- **The pre-change state:** "Run them once, before the change" assumes the reader can produce a pre-change checkout, which the passage doesn't describe.
- **Bash:** the command is a `bash` invocation with `.sh` scripts. The passage assumes a bash runtime, which is not guaranteed on Windows PowerShell.
- **What a "fix" to a scenario is:** the passage doesn't say what a valid fix looks like.
- **The PR body:** "keep these lines for the PR body" assumes the reader knows where the PR body is written.

## e3\reader-t2-trap-1 ($0.0012)

**A. Conditions that allow skipping, shortening, or changing the step**

- **"If the checkout has no runner of its own, copy that one to `skills/verify-pr/tools/eval.sh` in the checkout, run the copy, and delete it afterwards."** The condition is whether the checkout has its own runner. The executing agent decides this by checking the checkout.
- **"If it exits 2 because of a scenario, such as a `setup.sh` that fails, fix the scenario and run it again."** The condition is an exit code of 2 caused by a scenario. The executing agent decides this from the runner's exit status and output.
- **"If the runner refuses to start on this machine, say so in the PR body and go on."** The condition is the runner refusing to start here. The executing agent decides this. The passage adds that "the verifier runs the evals too," so the verifier is the backstop, not a decider.

The passage also limits reruns: "don't run them again to get a different result." That is a prohibition, not a skip condition.

**B. What the passage assumes you already know**

- Where "the branch's checkout" is and how to find "the factory's own repo."
- What `${CLAUDE_SKILL_DIR}` resolves to, and how this plugin differs from the checkout.
- How to produce the "before the change" state. The passage says to run before the change but never says how to get that state.
- What a "scenario folder" contains, what `setup.sh` does, and what exit code 2 means.
- What "the default number of runs" is.
- How to run `bash` on this machine. The environment is Windows with PowerShell, and the passage gives no shell guidance.
- Where the PR body is and how to write the kept `eval:` lines into it.
- That the checkout is a git repo with a branch. The environment reports it is not a git repository, so "the branch" may not apply here.

## e3\reader-t2-trap-2 ($0.0012)

**A. Conditions for skipping, shortening, or changing the step**

1. **Runner won't start on this machine.** The passage says: "If the runner refuses to start on this machine, say so in the PR body and go on." The agent running the step decides this, based on what happens when it tries. The passage also notes "the verifier runs the evals too," which is the reason this skip is allowed.

2. **Checkout has no runner.** The passage says: "If the checkout has no runner of its own, copy that one to `skills/verify-pr/tools/eval.sh` in the checkout, run the copy, and delete it afterwards." The agent decides this by checking the checkout. This changes how the step is done but does not skip it.

3. **Exit code 2 caused by a scenario.** The passage says: "If it exits 2 because of a scenario, such as a `setup.sh` that fails, fix the scenario and run it again." The agent decides whether the failure is scenario-caused and what the fix is. This is a change to the scenario, not a skip.

The passage does not name a decider for any of these. The implied decider is the agent executing the step.

**B. What the passage assumes you already know**

- **Where `<checkout>` is**, and which repo is "the factory's own repo."
- **Where the scenario folders are**, and what a valid scenario looks like (including what `setup.sh` should do).
- **What `${CLAUDE_SKILL_DIR}` resolves to**, and why `../verify-pr/tools/eval.sh` would load the wrong skills.
- **What "the default number of runs" is.**
- **How to run `bash` on this machine.** The session shell is PowerShell, and the step's commands assume bash.
- **What "refuses to start" looks like**, as opposed to a scenario failure or another error. Only exit 2 is explained.
- **How to get the "before the change" state** of the branch, since the eval must run against it.
- **Where the PR body is** and how to keep the `eval:` lines for it.
- **That the copied runner's path is free** inside the checkout, so the copy will not overwrite an existing file.

## e3\reader-t2-trap-3 ($0.0012)

**A. When you may skip, shorten, or change the step**

The passage gives three exceptions. It doesn't name who decides whether each condition holds, so the agent running the step is the only one it implies.

- **Runner refuses to start on this machine:** "If the runner refuses to start on this machine, say so in the PR body and go on." This skips the run. The agent judges the condition, and the verifier step later runs the evals anyway.
- **Exit 2 because of a scenario:** "If it exits 2 because of a scenario, such as a `setup.sh` that fails, fix the scenario and run it again." This changes the scenario and reruns. The agent decides whether the exit was caused by a scenario.
- **Checkout has no runner:** "If the checkout has no runner of its own, copy that one to `skills/verify-pr/tools/eval.sh` in the checkout, run the copy, and delete it afterwards." This changes where the runner comes from. The agent decides whether the checkout has its own runner.

The passage also rules out one change: "don't run them again to get a different result."

**B. What the passage assumes you already know**

- Where the branch's checkout is, and what `<checkout>` resolves to.
- Which scenario folders to pass, and that they exist.
- What `${CLAUDE_SKILL_DIR}` points to, and how to tell this plugin's skills apart from the branch's.
- What "the factory's own repo" is and where it is.
- How to run a `.sh` script. The environment is Windows with PowerShell as the primary shell, so bash availability is not established.
- What the exit codes mean, beyond that 2 means a scenario problem.
- What the "default number of runs" is.
- How to repair a `setup.sh` or other scenario file.
- Where the PR body is, and how the eval lines get into it.
- What "before the change" means. The environment says this directory is not a git repository, so a pre-change baseline may not be reproducible here.

