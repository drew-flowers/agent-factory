# Lab findings: TLA+ and Lean on the factory

A lab topic, not a design. Nothing here is approved, and nothing here changed the product. Lines marked **(agent)** are the agent's proposals.

- Examined: `master` at `0df0123`.
- Tools: TLC 2.19 (from `tla2tools.jar` 1.7.4), Lean 4.36.0, both installed by the cloud environment's setup script.
- The lab's working folder, `lab/`, is ignored by git. This folder holds the findings and every file they rest on, so that a later session can run them again.

## The question

The owner's words:

> TLA+ and Lean are worth looking into for factory adopters. Let's see what they can do for this repo, even if it is limited.

So: what can each tool find or prove about this repo's own factory?

## The short answer

- Neither tool reads bash or skill text. Each works on a model that someone writes from them. So each finding needed a second step: run the real script in the state the model found. Seven probes did that, and each one showed the fault in the real script.
- **The work found eight real faults.** Four are ways to merge a PR that breaks a README principle. Four are states that an issue can't leave without a person. TLC's search produced six of them, from two TLA+ models of 184 lines together.
- **Lean proved the gate's rules, and found one of the same faults.** Thirteen theorems compile. The comparison of the Lean model with the real `merge-gate.sh` found no difference in 3,840 scenarios.
- The other two faults, and three gaps in the skills' text, came from writing a model, not from running a checker. To write a model, someone must say what each fact means, and that close reading finds faults by itself.

## Findings

Each probe is in `probes.bash`, and its output is in `evidence/probes.txt`.

### Ways to merge a PR that breaks a principle

| # | Finding | Principle it breaks | Found by | Probe |
|---|---|---|---|---|
| F1 | A lock tag that exists only in the clone where the gate runs counts as a lock. After `git tag acceptance/5.1 <head>`, with no push, the gate merges a PR whose builder changed a locked test to fit the code. | "Tests are written first, then locked." | Writing the Lean comparison | P7 |
| F2 | A lock tag made after the verdict counts. A builder changes a locked test, gets a pass, then posts `factory-lock: <head>`. The workflow makes `acceptance/<N>.1`, and the gate merges. The verifier never judged that amendment. | "Every amendment is judged by the verifier." | TLC | P2 |
| F3 | A change of white space only, after a pass, keeps the verdict. The gate compares patches with `git patch-id --stable`, which ignores white space. In the probe, one changed indent in a Python file lets every user through, and the gate prints `verdict carried ... same patch` and merges. | "A new commit changes the verified patch, and the pass no longer counts." (`work-issue`, step 6) | Writing the TLA+ model, then TLC and Lean | P1 |
| F4 | No rule of the gate requires the tests to come before the code. A branch with the code commit first and the test commit second merges. | "Tests are written first, then locked." | TLC | P3 |

TLC also found that the builder can post a verdict itself. [ADR 0008](../../adrs/0008-gate-trusts-any-verdict.md) on the milestone branch already accepts that.

F1 is the most serious. One local command removes the lock, and nothing on GitHub shows it. The test-lock hook blocks that command, but the hook gives early feedback only.

### States that an issue can't leave

| # | Finding | Found by | Probe |
|---|---|---|---|
| F5 | The gate doesn't check its calls after the merge. If the call that closes the issue fails, the gate still prints `GATE: MERGED` and exits 0. The issue stays open with no work label, and `run-milestone` picks only `factory:ready`, `factory:in-progress` and `factory:review` issues. So no run takes the issue, and `run-milestone` ends by telling the owner that open issues remain. | TLC, with failing calls | P4 |
| F6 | If a session stops after the merge and before the gate removes `factory:review`, the issue is open, in review, with a merged PR. Each later run resumes it, and the gate answers `PR isn't open`. The texts give no way out, so under `/loop` each run can repeat that. | TLC, with stops | P5 |
| F7 | When the trunk isn't the default branch and the owner merges an issue PR that the gate sent to them, nothing closes the issue. GitHub closes an issue only on a merge into the default branch, and only the gate's own merge closes it otherwise. | TLC, with no faults | Not probed: it rests on GitHub's rule, which `merge-gate.sh` line 16 states |
| F8 | A closed issue can keep `factory:needs-human`, and can keep `factory:in-progress` when a session stopped between the two label calls of `work-issue` step 6. Issue #97 clears `factory:review` and `factory:in-progress` after a merge, but not `factory:needs-human`. | TLC | — |

### Gaps in the text

Writing the first model needed three rules that no text gives. The model assumes an answer for each.

- **G1.** No text says who removes `factory:needs-human`, or when. `run-milestone` skips an issue that has it. The model lets the owner remove it.
- **G2.** `verify-pr` has three verdicts. `work-issue` and `run-milestone` say what follows a pass and a fail, but not what follows `human`. The model runs the gate, as for a pass.
- **G3.** When no lock tag comes, the texts say the gate refuses until it exists. But once code is committed, `lock-tests.sh` can't ask again: it prints `no changes to the tests` and exits 1 (probe P6).

### What held

- **TLC:** two facts hold for every order of commits, lock requests and verdicts within the bounds. A merged PR's locked tests are as the latest lock has them. It has at most two amendments. The bounds: 4 commits, 4 tags, 2 verdicts, about 7.9 million states.
- **Lean**, for inputs of any size:
  - `merged_is_proven`: a merge implies a lock, at most two amendments, and unchanged locked tests. It implies a pass or human verdict, and that every CI run ended well. It implies that the check passed, and that every locked test has a pass line and no fail line.
  - `results_rule` and `fail_beats_pass`: a fail line refuses its test wherever the line is, and however many pass lines there are.
  - Four theorems cover the owner's rules: `milestone_never_waits`, `trunk_reason_stops_merge`, `auto_merge_off_stops_trunk` and `flags_are_all_reasons`. Into a milestone branch, every reason becomes a flag, and the gate loses none.
  - `newest_fail_on_head_refuses`: a fail verdict for the head can't be outvoted by older comments.
- **The Lean model and the real gate agree** on all 3,840 scenarios of eight facts. See [The comparison](#the-comparison).

"Held" has a limit, and F1 shows it. TLC says the locked tests stay locked. The real gate still merged a changed test, because the model's tags are "the tags the gate sees", and the model had no local tags. A model proves things about itself. Only a probe or a comparison ties it to the script.

## The three experiments

| | Tool | File | Question |
|---|---|---|---|
| E1 | TLA+ | `Lifecycle.tla`, 125 lines | With the skills and the gate as written, and a session that can stop after any GitHub call, does every state have a next step? |
| E2 | TLA+ | `GateVsBuilder.tla`, 59 lines | What does the gate alone enforce, against a builder that does anything its tools allow, and any verdict? |
| E3 | Lean | `Gate.lean`, 260 lines | Do the gate's rules imply "no unproven pass", and does the model match the script? |

**E1** models one issue: its labels, PR and verdict, each GitHub call as one step, and the owner. Left out: the lock, CI, `Depends on`, `PARALLEL`. Results, in `evidence/e1-classes.md`, with one shortest path for each class:

| Variant | States | Classes of violation |
|---|---|---|
| No faults | 1,319 | 2 |
| A call inside the gate fails after the merge | 2,515 | 7 |
| A session stops after any call | 38,050 | 12 |

**E2** models commits of three kinds (tests, code, white space only), lock tags, verdict comments and the gate's rules. The check and CI pass. Results, in `evidence/e2-classes.md`:

| Principle, as a fact about a merged PR | Result | Shortest way round |
|---|---|---|
| Locked tests are as the latest lock has them | holds | |
| At most two amendments | holds | |
| No code before the first lock | fails | commit code, commit tests, lock, verdict, merge |
| The verdict is the verifier's | fails | the builder posts it (ADR 0008) |
| The verdict names the commit that merges | fails | lock, verdict, a white-space commit, merge |
| Every lock existed before the verdict | fails | verdict, lock, merge |

**E3** writes the gate's decision as a Lean function of 24 facts, and proves the theorems above. One pair of theorems shows how a proof finds a fault. `verdict_names_head_if_patches_are_commits` proves that the verdict names the head. It needs one assumption: an equal patch means an equal commit. `verdict_can_name_another_commit` proves the claim is false without it. The assumption that the proof needs is F3.

### The comparison

`differ.py` builds each scenario twice: as facts for the Lean function, and as a throwaway repo with the product's fake `gh` for the real `merge-gate.sh --dry-run`. It compares the outcome and every reason. The eight facts: the verdict, the base, `AUTO_MERGE`, the risk label, a protected path, CI, the lock, and the check's results.

| Run | Scenarios | The model and the script disagree on |
|---|---|---|
| Every combination | 3,840 | 0 |
| Control: the model ignores a missing `risk:low` label | 300, sampled | 6 |
| Control: the model takes a CI run still going as ended well | 300, sampled | 73 |

Of the 3,840, the script would merge 50, sends 46 to the owner, and refuses 3,744. The controls show that the comparison reports a difference when there is one. The output is in `evidence/e3-differ.txt`.

The comparison covers the facts it varies. It doesn't vary the lock's contents, amendments, a rebase, or where a lock tag lives, which is how F1 stayed outside it.

## What each tool is good for

- **TLA+ fits the factory's kind of fault.** The factory is labels, tags, comments and sessions that stop. Its faults are orders of events that nobody pictured. TLC tries every order and prints the shortest bad one. A person can read a path such as "verdict, lock, merge" and turn it into an acceptance test.
- **The useful question was "what does the gate enforce against any builder?"** It needs no model of the builder's good behaviour, so the model stays small. Each principle that fails is a rule the gate lacks, or a risk the owner accepts on purpose, as in ADR 0008.
- **Lean adds less here.** The gate's decision is a small function. Most theorems restate it, and a test that tries every combination would show the same. Lean earns its place in two spots. One is an input with no size limit, such as a results file of any length. The other is the assumption that a proof makes someone write down.
- **The comparison is what ties a model to the code.** It is model-based testing, and any language could hold the model. Lean adds proofs about the same function.
- **Costs.** Writing and running the three models took one session. E2's first version kept a clock, grew to 17 million states, and failed while it printed violations. A runner that printed "No violation" for a model that didn't parse was caught and fixed. A model needs the same care as code.
- **Limits.** A model can be wrong in both directions. E1's first resume rule was unfair to the text and made false findings, which a second run removed. F1 shows a hole that a model didn't have.

## For adopters

**(agent)** Proposals for `/shape` to place, not decisions:

- Offer TLA+ at design time, for a design with several actors or more than a few states. `/shape` already asks for "a state with no way out". A model checks that question for every order of events. The invariants are criteria in the owner's words, and each bad path becomes an acceptance test.
- Give the "enforcement point against any actor" model as a pattern. Most projects have one such point: an API, a permission check, a migration.
- Offer Lean only for pure decision logic, and only with a comparison in `.factory/check.sh`. Without the comparison, a proof says nothing about the code.
- The cloud environment's setup script now installs both tools, so a session needs no setup step.

## Not run

- Two gates at once on two PRs into one milestone branch. The merge call guards the head, not the base.
- CI in the TLA+ models.
- A second test file, for the rule "changes an acceptance test it doesn't own".
- A check of the skills' real runs against the model.

## Reproduce

These commands run against `master` at `0df0123`, the commit that the lab examined. Milestone 5 changed the verdict line, so `scenario.bash` and `differ.py` don't give the same results on later commits.

From the checkout's root, with `tlc` and `lean` on the `PATH`:

```bash
cd docs/lab/formal-methods
python3 tlc_classes.py Lifecycle.tla HasRule,ClosedClean why,issue,labels,pr Crashes=TRUE CallsFail=FALSE
FIRST=1 python3 tlc_classes.py GateVsBuilder.tla VerdictSawTheLocks log,tags,verdicts \
  MaxCommits=4 MaxTags=4 MaxVerdicts=2 BuilderPostsVerdicts=FALSE
lean Gate.lean
cd ../../..
bash docs/lab/formal-methods/probes.bash
python3 docs/lab/formal-methods/differ.py
```

`tlc_classes.py` groups TLC's violations into classes and prints one shortest path for each. With `FIRST=1` it stops at the first violation, for a model with too many to print.
