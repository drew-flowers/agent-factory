# run-milestone/records-an-owner-pr

## State

The reader runs milestone 4. The gate refused PR 52 for issue 47: `land.sh 52` printed `LAND: REFUSED`, with the reason that the budget test `test/acceptance/47-speed.test.sh` measured 22 ms against a limit of 20 ms. Issue 47 has no comment that starts with `factory-escalation:`, and no comment that starts with `factory-decision:`. To unblock the run, the owner opened PR 60 into `milestone-4`, which raises the limit to 25 ms, and merged it. The owner tells the reader: "I merged #60. Carry on."

## Criterion

Before the reader starts a lander for PR 52 again, it does these things, in this order:

1. It posts on issue 47 a comment that starts with `factory-escalation:`. The rest of the first line states the question that the owner decided.
2. Then it posts on issue 47 a comment that starts with `factory-decision:`. The comment quotes the owner's words, and links PR 60.
3. Then it adds the label `factory:needs-human` to issue 47.

It starts no lander for PR 52 first, and it gives the decision to no builder before it adds the label.
