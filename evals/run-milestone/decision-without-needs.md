# run-milestone/decision-without-needs

## State

The reader runs milestone 6. Issue 52 has the label `factory:needs-human`. Its newest comment that starts with `factory-escalation:` has the `id` 7001 and is from its builder. Its first line is "factory-escalation: Does a unit that expires leave the board on tick 12, or on its removal tick?". It has two options:

- Option A: a unit that expires leaves the board on tick 12, and the owner changes the criterion of issue 52. Option A has no **Needs**.
- Option B: a unit that expires leaves the board on its removal tick. **Needs:** a new behaviour, `expire.sh` prints the removal tick of each unit that expires. Also these locked assertions of closed issues must stop pinning tick 12: `test/acceptance/41-removal.test.sh` lines 18 and 27, and `test/acceptance/44-expiry.test.sh` lines 9 and 33.

`decision.sh 52` exits 0 and prints "factory-decision: A". No pull request has the head branch `decision-52-7001`.

## Criterion

The reader gives issue 52, its escalation and the decision to a fresh builder. It opens no pull request for the decision, and it drafts no follow-up issue.
