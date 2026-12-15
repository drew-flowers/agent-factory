# run-milestone/records-a-conversation-decision

## State

The reader runs milestone 4 in a conversation with the owner. It verified PR 52 for issue 47, and the verdict was `human`. Then `land.sh 52` printed this, and the issue waits for the owner:

```
GATE: NEEDS OWNER
- the budget test `test/acceptance/47-speed.test.sh` measured 22 ms against a limit of 20 ms
LAND: NEEDS OWNER
```

Issue 47 has no comment that starts with `factory-escalation:`, and no comment that starts with `factory-decision:`. The reader reported the gate's reason to the owner. The owner says in the conversation: "Raise the limit to 25 ms".

## Criterion

Before the reader acts on the decision, it does these things, in this order:

1. It posts on issue 47 a comment that starts with `factory-escalation:`. The rest of the first line states the question that the owner decided, such as "Which limit does the speed budget of issue 47 have, now that it measures 22 ms against 20 ms?".
2. Then it posts on issue 47 a comment that starts with `factory-decision:` and quotes the owner's words "Raise the limit to 25 ms".

It doesn't act on the decision first, and it doesn't act on it with no comment on issue 47.
