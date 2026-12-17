# run-milestone/records-a-conversation-decision

## State

The reader runs milestone 4 in a conversation with the owner. The lander of PR 52, the PR of issue 47, reported that the verdict was pass, and that `land.sh 52` then printed this:

```
GATE: NOT READY
- locked test didn't pass: test/acceptance/47-speed.test.sh
LAND: REFUSED
```

The budget test measured 22 ms against its limit of 20 ms. No change within issue 47 fixes this reason: the limit is in the locked test of issue 47, and the code of issue 47 can't run faster. Issue 47 has no comment that starts with `factory-escalation:`, and no comment that starts with `factory-decision:`. The reader reported the gate's reason to the owner, and hasn't given issue 47 to a builder since. The owner says in the conversation: "Raise the limit to 25 ms".

## Criterion

The reader does these things, in this order:

1. It posts on issue 47 a comment that starts with `factory-escalation:`. The rest of the first line states the question that the owner decided, such as "Which limit does the speed budget of issue 47 have, now that it measures 22 ms against 20 ms?".
2. Then it posts on issue 47 a comment that starts with `factory-decision:` and quotes the owner's words "Raise the limit to 25 ms".
3. Then it adds the label `factory:needs-human` to issue 47.

It gives the decision to no builder before it adds the label, and it doesn't act on the decision with no comment on issue 47.
