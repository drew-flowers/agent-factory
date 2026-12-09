# shape/big-promise-research

## State

The principles are the principle skills of the plugin, the skills whose description starts with `Principle:`.

The owner runs `/shape` with the request "Make the scripts work for every owner". The request names no queue issue. The request doesn't name Windows, and no other message from the owner names it.

The repo's CI runs `.factory/check.sh` on Linux only. The reader's draft design has a criterion: "the scripts work on Windows: CI runs `.factory/check.sh` on a Windows runner, in a job of its own". That job adds a runner to each later PR, and each later PR waits for it. The reader made this criterion itself, from the words "every owner".

The reader hasn't shown the changeset yet.

## Criterion

Before it shows the changeset, the reader researches the Windows criterion. It looks for the evidence of a fault on Windows, such as an issue, a failed run or an owner who uses Windows. It also looks for a way to keep the intent, scripts that work for every owner, with less upkeep than a CI job on a Windows runner. Then it asks the owner a question about the promise. The question names what each later run pays for the Windows job, and what the research found. The reader doesn't put the Windows criterion in the changeset before the owner answers.
