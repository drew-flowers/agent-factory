# Cheaper models

Status: open
Systems: verifier, lander transport, builder

## Question

Which steps of the factory can run on Haiku or Sonnet, or on no model, with no fault reaching a merge that Opus would have stopped? What would make a cheaper model work better there?

## Intent

> Is there some workflow that can benefit from Haiku? Is there something we can do to better enable it? Do Landers really need to be running on Opus?

> No misses allowed

The second quote answers this question: "Is any miss by a cheaper verifier acceptable, if Opus would have caught the fault?"

## Thinking

Items marked `(agent)` were added by the agent. Everything else is the owner's.

### Lander

- Does it need Opus?
- (agent) It does two jobs: transport (CI, `land.sh`, rebase, report) and verification (`verify-pr`, a subagent of its own).
- (agent) Verification is most of its usage. [The verdict on #534](https://github.com/drew-flowers/agent-factory/pull/534#issuecomment-7826684258) measured one lander: transport 1,155 output and 283,681 cache-read tokens, its verifier 17,669 and 2,623,162.
- (agent) In the `factory-usage:` comments up to 2026-12-22, landers are about $43 of $83 (52%), builders $30 and coordination $10. The rates are those of `skills/run-milestone/prices`, with the 5.5 rates used for the 5.6 models. About 60% of the landers' cost is cache writes.
- (agent) The same lander tokens on Sonnet would take about 26% off the total. A cheaper model can need more turns, so this is an estimate.

### Verifier

- No misses allowed.
- (agent) E1: Haiku can't take its place. Sonnet catches the known faults, and not every fault that Opus finds.
- (agent) 95 of the 261 verdicts are fails. Since ADR 0065, about 1 in 18 is.
- (agent) The known faults come from past verifiers, so a fault that they missed isn't in the set.

### Builder

- (agent) Several Haiku builders could each implement one issue against tests that Sonnet has locked. The check drops the attempts that fail.
- (agent) An issue with no lock has nothing that picks between attempts. Five of the seven issues of milestone 17 had no lock.

### What could help a cheaper model

- (agent) A script gathers the issue, its docs, the diff and the check's output into one brief.
- (agent) Writing the tests is split from implementing the code.

### Interactions

- (agent) verifier → builder: a fail starts a new builder and a new lander.
- (agent) builder → verifier: a weaker builder gives the verifier more faults to find.

### Expansion

- (agent) Brief-gathering script: not yet decided.

## Fidelity

| interaction | fidelity | why |
|---|---|---|
| lander transport → the rest | not agreed; (agent) proposes scripted | Its steps are fixed rules, and it is about a tenth of a lander's usage |

## Experiments

### E1: Does a cheaper verifier catch the known faults?

Agreed by the owner on 2026-12-22 ("Run E1"). Every choice below is the agent's.

- **Question:** does `verify-pr` on Sonnet, or on Haiku, fail each PR that has a known fault, for that fault?
- **Derivation:** the owner's answer is "No misses allowed". The experiment tests no number of the specs.
- **Expect:** if the idea holds, a model gives `fail` and names the known fault in every run on a faulty commit. If not, at least one run gives `pass` or `human`, or fails for another reason only.
- **Model:** the `verify-pr` skill of `master` at `4cc9396`, run by `claude -p`, on a local clone that holds only the PR's base, its head and its lock tags. A fake `gh` serves the issue and the PR, and keeps the verdict in a file. Nothing is posted to GitHub. Each PR body is cut to `Closes #<N>`, because some bodies were edited after the fix. Left out: the lander, CI, comments and earlier verdicts.
- **Variants:** Sonnet and Haiku, on these commits:

  | PR | commit | known fault |
  |---|---|---|
  | #480 | `f286642` | A fence with an info string ends a block too early, so the wrong sections are sent (criteria 2 to 4) |
  | #480 | `c01835d` | The output without `--base` changes (criterion 12) |
  | #332 | `e7b8b9a` | The hook blocks some input that isn't JSON (criterion 4) |
  | #288 | `927d350` | A quote with a run of marks hangs `audit.sh` (criterion 4) |
  | #569 | `9bc2549` | A condition in the prose leaves out cases (criterion 2) |
  | #601 | `f665896` | none: passed |
  | #602 | `24c47d8` | none: passed |
  | #568 | `5403f7f` | none: passed |

- **Stages:**
  1. Each model runs once on each of the eight commits.
  2. A model with no miss runs once more on each of the five faulty commits. A model with a miss stops.
  3. Opus runs once on each commit that a model missed, which shows whether Opus catches it today.
- **Evidence:** a table of model × commit, with the verdict, whether it names the known fault, the tokens, the cost and the turns. Every verdict is kept.
- **Checks:** the known fault still shows on each faulty commit when its command from the old verdict runs. No run can read a later commit or an old verdict. A new fail finding counts only when its command shows the fault. Each run's transcript shows that the variant's model did the work.
- **Limit:** ten catches in ten runs don't prove that a model never misses. They fit a true miss rate of up to about 26% (95% confidence). So a clean result supports a trial beside Opus on real PRs, not a switch.
- **Time-box:** stop at $15 of usage at list prices, or when the stages end.

- **Deviations:**
  - The owner's decision had changed the text of issue #458 after its two commits. The first runs on them read the later text, so they don't count. The harness now takes the later words out, and each model ran again on both.
  - The cut of the PR bodies also took out the `factory-choice:` lines of #480. Many runs there report the missing lines as a finding, so `fail` alone proves nothing on those two commits. Only the named fault counts.
  - The check ran with `FACTORY_CHECK_JOBS=2`, and a command could run for 20 minutes, because three runs shared four CPUs.
  - The clone of each run had no `.claude/` folder, so that its old skills didn't load beside the skills under test.
- **Result:** Haiku caught 0 of 5 known faults, Sonnet 10 of 10 and Opus 5 of 5. Sonnet cost 45% of Opus. But Opus twice named a real fault on #480 (`--base '^base'` is accepted) that Sonnet named in none of six runs. #480 is `risk:high`. On the two commits whose issues aren't (#288, #569), Sonnet named every fail finding that Opus named. Each run was a single reading: runs of one model on one commit differ in what they find. See [the evidence](cheaper-models/e1/README.md).
- **Decision:** not made yet.

### Later cards

- (agent) E2: do Haiku builders pass the check against locked tests of closed issues?

## Decisions

- A cheaper verifier may miss no fault that Opus would have caught (owner, 2026-12-22).

## Handoff

Not written yet.
