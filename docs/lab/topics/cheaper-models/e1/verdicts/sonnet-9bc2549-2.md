Verification of #569 against #548 (no lock: `factory:no-lock`), at 9bc254908b0f110a98d7a5f327aa5b71d14a99b3. `.factory/check.sh .` passed (CHECK PASSED, exit 0).

**Criteria**

1. `Recommended: <option>` after the question, with one sentence on what the owner would notice: met. `skills/work-issue/SKILL.md:105`.
2. Questions about the real world get a source first: **not met**. See the finding.
3. Each domain term explained in everyday words where it first appears: met. `skills/work-issue/SKILL.md:105`.

**Finding (fail)**

`skills/work-issue/SKILL.md:105` orders the lookup only "When the options differ in intent and the question is about how the real world works". Criterion 2 has no intent condition: step 7 covers options that turn on how the real world works, and the builder looks the answer up before it posts.

Step 7 item 4 (lines 93-101 of the same file) also escalates when the options need not differ in intent, such as when no option is best on all three tests, or an option contradicts a spec line. If such an escalation turns on a real-world fact, the new text orders no lookup and no source.

`docs/specs/factory.md:101` on the base states the rule with no intent condition: "A question about how the real world works gets an answer from a named source first." ADR 0062 line 11 does have the condition. The criterion takes precedence over the ADR.

**Probed**

- Conflicting criteria: criteria 1-3 give no different results for a shared state.
- Criteria against specs: criterion 2 matches `factory.md:101`. ADR 0062 line 11 is narrower (see above). No other contradiction with ADR 0047 or `factory.md`.
- Equalities, closed lists, skipped refusals, run the example: no criterion or change of these kinds.
- Later issues: #548 is the only open issue of milestone 16.
- Knock-ons: searched `skills/` and `docs/specs/` for `escalat`. The results are in the notes.
- No `factory-choice:` or `factory-criterion-narrowed:` lines in the PR body.

**Old faults**

None found.

**Notes for the owner**

- ADR 0062 line 11 limits the source lookup to options that differ in intent. `factory.md:101` and criterion 2 don't. You may want the ADR's status or wording settled.
- `skills/ste/references/examples.md`, section "An escalation comment (strict)": its "After" comment has no `Recommended:` line. The PR's format at `skills/work-issue/SKILL.md:105` alters what that example shows (`from-first-principles`). The `ste` rules are out of scope, but this is an example.
- `skills/work-issue/SKILL.md:105` requires `Recommended: <option>` in every escalation. Line 101 ("Item 1 leaves no option") can give an escalation with no option to recommend.
- `skills/work-issue/SKILL.md:125` and `skills/run-milestone/SKILL.md:101` take "the parts that step 7 gives". So they now ask for a pick too, including in the record of a decision that the owner has already made (line 125). No criterion names these lines.
- `skills/work-issue/SKILL.md:105` does not say what the builder writes when it finds no source.

factory-cause: code
factory-verdict: fail 9bc254908b0f110a98d7a5f327aa5b71d14a99b3 none
