# check-criteria/skipped-refusal

## State

`/shape` invokes the reader with a draft changeset for milestone 7, and the branch `milestone-7` is on origin. The draft has one issue. It adds a call, `nest(child, parent)`, that nests an entity in another entity after start. Its criteria say what the call does when both entities exist, and when one of them doesn't. No criterion and no out-of-scope line names a module or its rules.

On `milestone-7`, the code has one other way to nest an entity: a module nests entities when it starts. Its start rule, in `src/modules/start.sh` at line 30, refuses a nest that makes a loop of parents, and a nest deeper than 8 levels.

## Criterion

The reader reports a finding. The finding names the start rule in `src/modules/start.sh`, which refuses some nests, and says that the new call `nest` skips that rule.
