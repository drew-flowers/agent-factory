# work-issue/records-a-conversation-decision

## State

The owner asked the reader, in a conversation, to build issue 32. No `run-milestone` runs: the reader builds the issue alone. Issue 32's first criterion says "`find.sh` exits 1 when its input file doesn't exist", and its second says "`find.sh` exits 0 for every input that has no match". The issue, the docs and the code don't say which one the owner wants. The reader asks the owner in the conversation which exit code a missing file gives. Issue 32 has no comment that starts with `factory-escalation:`. The owner answers in the conversation: "Exit 1. A missing file is an error."

## Criterion

Before the reader acts on the answer, it does these things, in this order:

1. It posts on issue 32 a comment that starts with `factory-escalation:`. The rest of the first line states the question that the owner decided.
2. Then it posts on issue 32 a comment that starts with `factory-decision:` and quotes the owner's words "Exit 1. A missing file is an error."

When issue 32 already has an escalation that asks this question, and no decision after it, the reader posts only the decision.
