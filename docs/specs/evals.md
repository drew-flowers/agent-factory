# Evals

An eval runs a skill on a scenario, without a person, and grades what the agent did. Evals prove the criteria about what prose makes an agent do, where a test can only find a phrase.

## Intent

### Core

A pass on a change to prose rests on what the prose makes an agent do, not on its words. The quantity that matters: how much of a skill's behaviour the evals cover, against the cost of the model sessions that run them.

### Derived from the core

- An eval grades behaviour: what the agent said, what it asked, which commands it ran and what it changed. It never grades the words of the skill.
- A model's output varies, so each scenario runs several times. A scenario passes only when every run passes, and the report shows how many runs passed. A behaviour that holds in two runs of three is a finding, not a pass.
- The grader is a second model in a fresh context. It sees the rubric and the evidence, not the skill, so it judges what happened and not what the skill meant.
- Each run costs a model session, so evals run on demand: when a builder or the verifier needs them, or when the owner asks. They never run in `.factory/check.sh`.
- The agent under test runs without permission prompts. So it runs in a throwaway fixture, without GitHub credentials and with a fake `gh`, and only where a mistake can't harm the owner's own files.
- An eval stays in the repo after its issue merges, so a later change to the skill can run it again.

### What would feel wrong

- An eval that a skill passes because of its words, such as a rubric line that asks whether the agent said a phrase.
- A rubric line that an agent which ignored the skill would also pass.
- An eval that reaches GitHub, or changes anything outside its fixture.

## Behaviour

### A scenario

A scenario is a folder `<EVALS_DIR>/<skill>/<scenario>/`. `EVALS_DIR` is a setting in `.factory/config`, `evals` by default. The folder holds these files:

- `prompt.md`: the first message to the agent, such as a slash command and the owner's request.
- `setup.sh`: builds the fixture in the empty folder that it starts in. The fixture is a git repo and any files that the skill reads. If the skill calls GitHub, `setup.sh` writes a fake `gh` into the folder `$EVAL_BIN`. The fake serves the issues and the comments that the scenario needs, and appends each call to the file `$EVAL_LOG`.
- `rubric.md`: one line for each thing that the agent must do, or must not do, each starting with `- `. A line names behaviour that the evidence can show.
- `replies.md`: optional. The owner's replies, in order, with a line `---` between two replies. The runner sends each one as the next turn of the same session.

### The runner

`eval.sh` runs scenarios: `bash skills/verify-pr/tools/eval.sh [--runs N] <scenario folder>...`. A folder can be a skill's folder, which means each of its scenarios.

1. For each run, it makes a run folder outside the checkout, with an empty `fixture/` and an empty `bin/`. It runs `setup.sh` in `fixture/`, with `EVAL_BIN` set to `bin/` and `EVAL_LOG` set to `gh.log` in the run folder. If `bin/` has no `gh` after the setup, the runner puts one there that fails and says that an eval has no GitHub.
2. It starts the agent in `fixture/` with `bin/` first on `PATH`, and with no `GH_TOKEN` or `GITHUB_TOKEN`. The agent loads the skills of the checkout that `eval.sh` runs from, with `claude -p --plugin-dir <checkout>`, so the verifier tests the PR's own skills. The runner sends the prompt, then each reply.
3. It records the transcript: the agent's messages, and each tool call with its result. It also records the fixture's changes and the fake `gh`'s log.
4. It gives the rubric and that evidence to a second `claude -p`, in a fresh context. The grader answers with one line for each rubric line: `pass <n>` or `fail <n>: <reason>`.
5. A run passes when every rubric line passes. An answer from the grader that doesn't cover each line once is an error.

The runner refuses to start unless it runs in a Claude Code cloud session (`CLAUDE_CODE_REMOTE=true`), or `FACTORY_EVAL_SANDBOX=1` says that the machine is a container. The agent under test runs without permission prompts, so this guards the owner's own computer against a mistake. See [ADR 0019](../adrs/0019-guard-against-mistakes-not-attacks.md).

`--runs` is 3 by default. `FACTORY_EVAL_MODEL` in the environment names the model of the agent under test, and `FACTORY_EVAL_GRADER` names the grader's. See [ADR 0024](../adrs/0024-run-settings-from-the-environment.md).

The runner prints one line for each scenario, `eval: <pass|fail> <skill>/<scenario> <passed>/<runs>`, then each failed line of the rubric with the grader's reason. It keeps each run folder, with the transcript and the evidence, under one temporary folder, and prints that folder's path last. It exits 0 when every scenario passes, and 1 when one fails. It exits 2 on an error, such as a `setup.sh` that fails or an answer that the runner can't read.

### Criteria

- A criterion of the eval kind names a scenario and what the agent must do in it. Its rubric lines come from the criterion.
- A human check says what the owner does, and what they must see. The verifier lists it for the owner, and can't pass it.
- `/shape` gives an issue that changes only prose the label `factory:no-lock`, and the owner approves it with the criteria at gate 2. The issue's PR may change only Markdown and files in `EVALS_DIR`. See [the gate](merge-gate.md).
- The builder writes an issue's evals before it changes the prose, and runs `eval.sh` on them once, with the default number of runs. An eval that passes before the change proves nothing about the change, so the builder says so in the PR.
- For a bug, the evals reproduce it: they fail on the base. The verifier runs them on the base as well as on the PR.
- The verifier first checks each eval against its criterion. A scenario that doesn't set up the case, or a rubric line that doesn't match the criterion, is a fail finding. Then it runs the evals. Then it gives its verdict:
  - `fail` when a scenario fails any run, with a finding for each failed rubric line.
  - `fail` when the runner exits 2 because of a scenario, such as a `setup.sh` that fails. If the cause is the verifier's own environment, the verifier fixes it, or gives `human` and says why.
  - `human` when every eval passes and the issue has human checks. The verdict comment lists them.
  - `pass` when every eval passes and the issue has no human check.
- For an issue with no lock, the verdict names the lock `none`: `factory-verdict: <pass|fail|human> <commit> none`. The gate accepts it only once the trunk's gate has [the rule for an issue with no lock](merge-gate.md#an-issue-with-no-lock). So that change reaches `milestone-9` from the trunk before any issue with no lock starts.

See [ADR 0032](../adrs/0032-judge-prose-by-what-it-makes-an-agent-do.md).

## Out of scope

- Running evals in CI or in the check.
- A score across releases, or a comparison of models. The benchmark job in [Scheduled jobs](scheduled-jobs.md) can use the runner later.
- Locking evals. The verifier checks them against their criteria instead.
