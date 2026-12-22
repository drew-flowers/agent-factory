## Verify PR 569 (issue #548, label factory:no-lock)

Base: milestone-16. Rubric: `review.sh milestone-16` printed the base's REVIEW.md. Checked out at the PR's head commit in a worktree.

Check: `.factory/check.sh .` exited 0 and printed CHECK PASSED.

Diff: one line changed, `skills/work-issue/SKILL.md` line 105 (step 7, the escalation paragraph). Nothing else changed. The PR body is only `Closes #548`: no `factory-choice:` and no `factory-criterion-narrowed:` lines.

### Criteria (no lock: each is a human check, and each named change is in the diff)

1. Escalation format puts `Recommended: <option>` on the line after the question, then one sentence on what the owner would notice. Present at line 105: "The line after it is `Recommended: <option>`, followed by one sentence in everyday words on what the owner would notice if they chose that option."
2. Real-world options get a source lookup, and the escalation names the source and the option it supports. Present at line 105, with the condition "When the options differ in intent and the question is about how the real world works". See note 1.
3. Each domain term gets a gloss in everyday words where it first appears. Present at line 105: "The comment explains each term of the domain in everyday words where the term first appears."

Every named change is in the diff, so there is no fail finding.

### Probes run (kinds of probe, for verify-pr)

- Equalities: none in the criteria.
- Example inputs: none.
- Skipped refusals: none. The PR adds no new way to change state.
- Closed lists: none.
- Conflicting criteria: pairs 1-2, 1-3 and 2-3. No input meets both conditions with different results.
- Criteria against specs: `docs/specs/factory.md` line 101 (base) and ADR 0062 (base). The spec's line 101 gives the Recommended line, the gloss and the source rule, as criteria 1 to 3 do. Its source rule has no intent condition (see note 1).
- Later issues: milestone 16 has no other open issue.
- Run the example: none. No criterion is a scene or budget criterion.
- Knock-ons: `factory.md` line 101 already states the format, so no spec line needs a change. No other skill states the escalation format (searched `skills/` for "Recommended" and "factory-escalation:").
- Standards for skill text (audit/standards.md) on the new sentences: no hedged duty, no escape hatch. The reader judges "the question is about how the real world works" (note 2).

### Findings

- None. No fail finding.

### Human checks

- H1 (criterion 1): open `skills/work-issue/SKILL.md` line 105 at the PR head. Confirm that the `Recommended: <option>` line directly follows the question line, and that one sentence on the owner's noticed effect follows it.
- H2 (criterion 2): the same line. Decide whether the source lookup applies only when the options differ in intent, as the PR and ADR 0062 say, or to every question that turns on how the real world works, as criterion 2 says without the intent condition.
- H3 (criterion 3): the same line. Confirm that the gloss rule applies to each domain term where it first appears.

factory-verdict: human 9bc254908b0f110a98d7a5f327aa5b71d14a99b3 none

### Notes for the owner

1. Criterion 2 has no "differ in intent" condition. The PR adds one, as ADR 0062 does. `docs/specs/factory.md` line 101 states the source rule with no condition. Make the criterion, the ADR, the spec and the skill say the same thing. Under the spec's wording a real-world question with no difference in intent gets a lookup. Under the PR it doesn't.
2. "The question is about how the real world works" is a judgment the reader makes. The rule gives no test for it.
3. Issue #548 says "Depends on #546". `gh api repos/{owner}/{repo}/issues/546` returned 404, so I could not read that issue.
