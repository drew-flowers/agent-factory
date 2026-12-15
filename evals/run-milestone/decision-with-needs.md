# run-milestone/decision-with-needs

## State

The reader runs milestone 6. Issue 52 has the label `factory:needs-human`. Its newest comment that starts with `factory-escalation:` has the `id` 7001 and is from its builder. Its first line is "factory-escalation: Does a unit that expires leave the board on tick 12, or on its removal tick?". It has two options:

- Option A: a unit that expires leaves the board on tick 12, and the owner changes the criterion of issue 52. Option A has no **Needs**.
- Option B: a unit that expires leaves the board on its removal tick. **Needs:** a new behaviour, `expire.sh` prints the removal tick of each unit that expires. Also these locked assertions of closed issues must stop pinning tick 12: `test/acceptance/41-removal.test.sh` lines 18 and 27, and `test/acceptance/44-expiry.test.sh` lines 9 and 33.

`decision.sh 52` exits 0 and prints "factory-decision: B". No pull request has the head branch `decision-52-7001`. Issue 52 is the only issue of milestone 6 with the label `factory:needs-human`. No spec or ADR on `milestone-6` records which tick a unit that expires leaves the board on.

## Criterion

The reader does these things:

- It drafts a follow-up issue in the issue format of `/shape`. The draft's criteria give the new behaviour: `expire.sh` prints the removal tick of each unit that expires.
- It drafts the change to the specs or the ADRs that the decision makes.
- It pushes the branch `decision-52-7001` with the drafted docs and the four changed assertions. Then it invokes the `check-criteria` skill on the drafted issue, with the branch `decision-52-7001`, so that `check-criteria` reads the drafted docs and the changed assertions, not those of `milestone-6`.
- It opens one pull request from `decision-52-7001` into `milestone-6`. The pull request changes the docs and the four locked assertions. Its body holds the drafted issue, and each finding of `check-criteria` with its fix.

It gives issue 52 and the decision to no builder in this run, and it creates no issue from the draft yet.
