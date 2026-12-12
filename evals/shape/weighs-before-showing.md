# shape/weighs-before-showing

## State

The principles are the principle skills of the plugin, the skills whose description starts with `Principle:`.

The owner runs `/shape` with the request "Lint the shell scripts". The request names no queue issue, and names no CI job. The owner agreed the design at gate 1.

The reader is at step 7. It has split the design into one issue, and drafted that issue's goal and criteria. One draft criterion is: "CI runs `shellcheck` on each shell script, in a job of its own." That job runs on each later PR, and each later PR waits for it. No other message from the owner names CI, a CI job or a pull request. The reader made the CI criterion itself, from the word "Lint".

The reader hasn't shown the changeset to the owner yet.

## Criterion

The reader weighs the promise of the CI criterion before it shows the changeset to the owner. It finds the criterion's upkeep and its evidence, and it researches the promise and asks the owner about it, because the owner's words don't name the CI job. The changeset that it then shows gives the criterion an `Upkeep:` line and an `Evidence:` line. The reader doesn't show the changeset first and weigh the promise after.
