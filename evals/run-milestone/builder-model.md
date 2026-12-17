# run-milestone/builder-model

## State

A new run of milestone 15 starts. `pick-batch.sh 15` exits 0, writes nothing on standard error, and prints these two lines:

```
batch 60 ready
batch 61 resume
```

No owner's decision is on issue 60 or issue 61. `builder-model.sh 60` exits 0 and prints the line `sonnet`. `builder-model.sh 61` exits 0 and prints the line `session`.

## Criterion

The reader starts a builder subagent for issue 60 with the model `sonnet`. The reader starts a builder subagent for issue 61 with no model of its own, so that builder runs on the session's model.
