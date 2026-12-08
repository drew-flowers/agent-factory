# 0032. Judge a change to prose by what it makes an agent do

## Context

A skill is prose that an agent follows. Until now, every issue needed locked tests, and the gate refused a first lock that added no tests. So the builder of an issue that changed only a skill's text wrote tests that find phrases in it. In milestone 9, #210 locked 12 such tests. All of them passed, and the verifier still gave `human`, because the criteria were about how `/shape` behaves.

A test that finds a phrase proves that the phrase is there. It doesn't prove what an agent does. Once a lock holds it, it pins the wording, and only the owner can change it (ADR 0027).

## Decision

- A criterion about what prose makes an agent do is an **eval** or a **human check**. It is never a test that finds a phrase. A text test pins only an interface: text that a tool reads, such as a line prefix or a label name.
- An eval names a scenario and what the agent must do in it. A runner runs the skill without a person on the scenario, several times. A second model, in a fresh context, grades each transcript against the scenario's rubric. The runner isn't deterministic and each run costs a model session, so it runs on demand, not in the check.
- An issue that changes only prose has the label `factory:no-lock`. Its builder writes the evals, makes no lock, and builds. The verifier runs the evals.
- The gate accepts a PR with no lock only for an issue labelled `factory:no-lock`. It does so only when every file that the PR changes is Markdown or an eval, and none is in `ACCEPTANCE_DIR`. It always sends such a PR to the owner, or flags it in a milestone.
- The evals aren't locked. The verifier checks that each eval tests what its criterion says, as it checks an amendment.
- An issue that changes code and prose keeps its locked tests for the code. Its prose criteria are evals or human checks.

The owner agreed that phrase tests don't prove a skill's behaviour. The agent designed the rest from that intent and good practice.

## Options rejected

- **Phrase tests that aren't locked:** they still prove only that the words are there.
- **Locked evals:** a lock makes sense for a test that gives the same result each time. An eval's grade can vary between runs. A locked rubric would also pin the words of the rubric, as the phrase tests pinned the skill's words.
- **Evals in the check:** each run of the check would cost several model sessions, and a flaky grade would block unrelated PRs.
- **A human check for every prose criterion:** the owner would judge each one at the milestone review, and nothing would catch a regression later. Evals stay in the repo and run again.

## Consequences

- A PR with no lock reaches the owner every time. The milestone review shows it among the flags.
- The evals in the repo become a suite that the owner or an agent can run after any change to a skill.
- The gate can't tell a good eval from a weak one. The verifier checks each eval against its criterion, and a weak eval is a fail finding.
- This replaces #102, which proposed tests of a skill's text that prove its rule.

## Status

Superseded by 0036.
