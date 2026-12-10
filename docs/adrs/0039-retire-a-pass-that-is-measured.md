# 0039. Retire the milestone "A pass that is measured"

## Context

The roadmap had a milestone "A pass that is measured". Its done-when: a pass rests on more than the verifier's reading. It had four items:

- The verifier undoes each hunk of the PR's code in turn and runs the check. A hunk that no test misses is a finding.
- One command that starts the product, so that the verifier can use it for a criterion that no test proves.
- The verifier runs on a different model from the builder (#99).
- The principles are measured, and they grow and shrink.

No real run showed any of these faults:

- Code that merged with no test that needed it.
- A pass that only a run of the product would have caught.
- A blind spot that the builder and the verifier share.

 The factory spends effort on a guard in proportion to the evidence of the fault.

## Decision

The owner retires the milestone.

- **No hunk-undoing.** The owner: "That's basically just the TDD process we're doing now, but in reverse, and without the evidence to justify the expense." The builder writes the tests before the code and sees them fail first, and the lock and the gate prove that order.
- **No command that starts the product.** Every repo that installs the factory would have to keep it, and no fault asks for it.
- **A scheduled job measures the verifier's model.** The Verifier audit job of "Runs on a schedule" runs the verifier again on merged PRs with a different model. It records how often a pass was wrong.
- **The principles move** to the milestone "Principles that earn their place", because their second phase starts only after one milestone built with the first phase.

The owner decided to retire the milestone.

## Options rejected

- **Hunk-undoing on the PR's locked tests only:** cheaper, but it still checks again what the tests-first order shows.
- **A different model for the verifier now:** a promise with no evidence of its fault.

## Consequences

- The owner looks at this decision again if a real run shows merged code that no test needed. The same holds for a wrong pass that a different model would catch. A probe alone isn't that evidence.

## Status

Accepted.
