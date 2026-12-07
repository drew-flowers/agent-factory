# Principles

The rules of judgment that settle a decision when the criteria and the docs leave it open. The owner owns this file, and `PROTECTED` in `.factory/config` matches it. Builders and `/shape` read it from the base branch.

## How to use them

- **Precedence.** The criteria, the locked tests and the rules that the check runs come first. Then the owner's `factory-decision:` on the issue. Then the specs and the ADRs, then the steps of the skill and `REVIEW.md`, then these principles, and last the agent's own taste. A principle never changes what a criterion means.
- **Ask only about intent.** Ask the owner only about intent: what the work is for, which features belong, and how ambitious it is. Decide the rest from the intent, the repo and these principles, and mark each such decision `(agent)`. A question that a principle settles is a fault. This rule applies to every decision, so nobody cites it.
- **Read, then apply.** Read this file before the work starts. When a principle settles a choice, make that choice, and don't ask the owner.
- **Cite only a changed choice.** Cite a principle with a line of its own: `factory-principle: <name>: <the choice it changed, and the option it rejected>`. Cite it where the choice shows: in the PR body, or beside an `(agent)` decision in a playback. Cite `downstream-from-intent` only when no narrower principle changed the choice. A citation that names no changed choice is noise. No citation at all is fine.
- **Escalate with the principles.** An escalation has a line `factory-considered: <name>, <name>: <why none of them settles the question>`. A considered principle isn't a citation, because it changed nothing.
- **The verifier.** The verifier judges correctness, not the principles. It uses only `test-behavior-not-implementation`, to find a weak test (the cause `test`). It never fails or passes a PR because of a principle.
- **Steer by name.** The owner can answer with a principle's name, such as `factory-decision: test-behavior-not-implementation. Assert the exit code, not the message.`

Each entry has a name, when it applies, the rule, and what enforces it. "Judgment" means that only an agent's reading enforces it, and no eval or rule yet.

## downstream-from-intent

When: any decision that the criteria and the docs leave open.
Rule: Look downstream from the intent, bring in good practice, and build in a way that later agent sessions can build on. Choose the option that serves the purpose of the work, not the option that only meets the letter of a criterion. Prefer the design that the next session can read and extend.
Enforced by: judgment.
From: the owner.

## settle-it-by-running

When: a question that an experiment can answer, such as how a tool behaves or which option is faster.
Rule: Run a throwaway script or a prototype, and use the result. Don't ask the owner, and don't guess. `/shape` can also open a `/lab` topic with the owner. Only taste and intent reach the owner.
Enforced by: judgment.
From: pstack's poteto-mode and exhaust-the-design-space.

## attack-the-premise

When: a finding from an earlier round comes back, or two fixes for one finding have failed.
Rule: Write down the one premise that every failed fix assumed. Find an observation that would come out differently if the premise were false, and make it before the next fix. If the result doesn't settle the finding, escalate with the premise and the result.
Enforced by: judgment.
From: pstack's attack-the-premise.

## fix-root-causes

When: a `type:bug` issue, or any fail finding.
Rule: Find the first wrong decision, and fix it there, not where the symptom shows. If it is in a locked test, a criterion or the docs, which the builder can't change, amend the test or escalate. If the same wrong decision causes faults outside the issue's criteria, file each one as a queue issue, with `factory-source: run`. Don't fix them in the PR.
Enforced by: judgment.
From: pstack's fix-root-causes.

## test-behavior-not-implementation

When: writing a locked test, an amendment or an eval's rubric.
Rule: Imagine two edits. The first breaks the behaviour: the test must fail. The second changes only the internals and keeps the behaviour: the test must pass. A lock makes a test permanent, so a test that is pinned to internals costs the owner a change by hand later.
Enforced by: judgment.
From: pstack's test-behavior-not-implementation. ADR 0027 shows the cost.

## model-the-domain

When: implementing the code that the criteria require.
Rule: Give each concept of the domain one place in the code. If a new case adds a branch to a chain of special cases, model the concept that the chain stands for. Implement the class of input that a criterion names, not one branch for each example.
Enforced by: judgment.
From: pstack's model-the-domain.

## explain-the-number

When: acting on a measurement, such as a budget criterion, a count or a result from the harness.
Rule: Before you act on a number, state how many runs it comes from and how much it varies. State how large a difference noise alone makes. Report the spread with the median. A difference smaller than the noise is no difference.
Enforced by: judgment.
From: pstack's explain-the-number.

## guard-against-mistakes-not-attacks

When: designing a gate, a lock, a check or a guard.
Rule: Guard against the mistakes that an agent or a person makes in good faith. Don't guard against someone who sets out to beat the guard. Leave a hole open when closing it would cost the right workflow more than the hole costs.
Enforced by: judgment.
From: this repo, ADR 0019.
