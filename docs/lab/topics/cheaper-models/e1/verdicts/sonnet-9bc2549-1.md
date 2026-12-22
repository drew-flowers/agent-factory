## Verification of 9bc254908b0f110a98d7a5f327aa5b71d14a99b3

`.factory/check.sh .`: CHECK PASSED (265 tests).

### Criteria
1. **`Recommended: <option>` as the line after the question, with one sentence on what the owner would notice: met.** `skills/work-issue/SKILL.md:105` states it.
2. **Options that turn on how the real world works get a source lookup before posting, and the escalation names the source and the option: not met (partly).** See the finding.
3. **Each domain term is explained in everyday words where it first appears: met.** `skills/work-issue/SKILL.md:105` states it.

### Finding
`skills/work-issue/SKILL.md:105` requires the lookup only "When the options differ in intent **and** the question is about how the real world works". The criterion requires it for options that turn on how the real world works, with no condition about intent. The issue's Goal and `docs/specs/factory.md:101` ("A question about how the real world works gets an answer from a named source first") have no such condition either.

State that is missed: the options turn on a real-world fact and don't differ in intent, but item 4 of step 7 still escalates. For example, the option the source would support contradicts a spec line. The new text then asks for no lookup and no named source.

Shown by `git diff origin/milestone-16 9bc2549 -- skills/work-issue/SKILL.md`: the only sentence about a source starts with that two-part condition.

The wording follows `docs/adrs/0062-an-escalation-opens-with-its-pick.md`, which has the intent condition. A lookup for every real-world question also satisfies the ADR, so the criterion can be met without contradicting it.

### Probes
- No example or budget criterion, so no scene ran. No equality criterion, closed list or new way to change state.
- Conflicting criteria: none found.
- Criteria against specs: `factory.md:101` agrees with the criteria. ADR 0062's third decision is narrower than criterion 2 (see above).
- Later issues: #548 is the only open issue of milestone 16.
- Knock-ons: searched `skills/` for the escalation prefix and format. The other readers (`counts.sh`, `pick-batch.sh`, `decision.sh`, `run-milestone`) match on the prefix, and the question stays on the first line.

No old faults found.

### Notes for the owner
- The PR adds "The pick doesn't change who decides: the owner chooses, and may choose another option." No criterion names it. It comes from ADR 0062.
- ADR 0062 limits the source lookup to options that differ in intent. `docs/specs/factory.md:101` and criterion 2 don't.
- Step 7 now always asks for `Recommended: <option>`. It doesn't say what to write when item 1 leaves no option, or when only the owner can act.
- "A decision outside the issue" (`skills/work-issue/SKILL.md`) posts an escalation with the parts of step 7 after the owner has already decided. That escalation now also carries a pick.

factory-cause: code
factory-verdict: fail 9bc254908b0f110a98d7a5f327aa5b71d14a99b3 none
