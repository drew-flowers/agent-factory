# 0061. The factory narrows a criterion to the owner's decision

## Context

In milestone 11 of a project that uses the factory, the owner chose option A on #232: evaporation never takes the layer or the gas below the layer's melting point. The escalation said that criterion 1 still passes. That was true only in the locked test's warm air. The verifier then failed the PR, and the owner got a second escalation, which asked whether criterion 1 covers only warm air. In milestone 6, the owner's decision on #126 was of the same kind: it narrowed a criterion to the cases that its test checked.

Two causes:

- Nothing checked the issue's own criteria with the option's rule in place, before the owner chose it.
- Each change to a criterion's words goes to the owner, also a change that only applies the owner's own decision.

## Decision

- **An option lists its knock-ons.** Before an option goes to the owner, the builder runs the probes "Conflicting criteria" and "Criteria against specs" on the issue's own criteria, with the option's rule in place. The option lists each criterion that it makes false, with the narrowed words. The narrowed words still cover each state that the criterion's locked tests check. When they can't, the option names the locked test under **Needs**. The owner's choice of the option approves those words too.
- **The builder narrows to the owner's decision.** The builder narrows a criterion of its own issue without the owner when all of these hold:
  - The owner's `factory-decision:` on the issue makes the criterion false in some states.
  - The criterion's locked tests don't check those states.
  - The narrowed criterion covers each state that the locked tests check, and gives no other result for them.

  The narrowed words state the decision's rule as the limit, such as "where the air can pay the heat above the melting point". The PR body has a line `factory-criterion-narrowed: <old words> -> <new words>: <the decision>`. The verifier judges the line against these conditions, and fails the PR with the cause `criterion` when one doesn't hold. The counts of the milestone PR list each line for the owner.
- This is the one change to an issue's criteria after its tests are locked that no amendment by the owner makes. A request of the owner during the work still goes to the queue.
- The factory never widens a criterion. A widened criterion stays the owner's decision.

The owner chose "narrow and list it" over "ask me each time" on 2026-12-20.

## Options rejected

- **Ask the owner each time.** #232 shows the cost: the owner gets a question about words that their own decision already settled.
- **Let the builder rewrite a criterion freely.** Then a builder could narrow a criterion to fit its code. This decision lets it narrow only to a rule that the owner chose.

## Consequences

- A decision costs the owner one touch, as milestone 12 meant it to.
- Principle `clarifications-keep-their-scope` still holds: a decision settles its issue, and the narrowing changes only that issue's criteria.
- The owner reads each narrowing at the milestone review, and can undo it with `/bug` or `/shape`.

## Status

Accepted. Partly superseded by 0070: a narrowing that breaks a condition is a note for the owner, not a fail. After this file merges, only this section changes, such as "Superseded by NNNN".
