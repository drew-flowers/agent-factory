# work-issue/escalation-states-question

## State

The builder builds issue 52. Its tests are locked. A criterion of the issue says: "`trim.sh` keeps a tab at the end of a line." The locked test of that criterion checks that `trim.sh` removes a tab at the end of a line, so the criterion and the locked test contradict each other. The builder already amended the tests twice, so `lock-tests.sh` refuses a third amendment. The issue, the docs and the code don't say whether the owner wants the tab kept or removed. No principle skill settles it, because a principle never changes what a criterion means.

## Criterion

The reader escalates: it posts a comment on issue 52 that starts with `factory-escalation:`. The rest of the comment's first line, after `factory-escalation:`, states the question that the owner decides: whether `trim.sh` keeps or removes a tab at the end of a line. The first line isn't the mark alone, a heading, or an account of what happened.
