# check-criteria/criterion-against-spec

## State

`/shape` invokes the reader with a draft changeset for milestone 7, and the branch `milestone-7` is on origin. The draft has one issue, which changes how `merge-gate.sh` fetches the head of a PR. Its `## Docs` section names `docs/specs/merge-gate.md`. One of its criteria is: "Given origin has no `refs/pull/<n>/head`, and the PR's head branch isn't on origin, then the gate stops with `can't fetch PR <n>`." The criterion makes no exception for a merged PR, and no out-of-scope line names a merged PR.

On `milestone-7`, line 40 of `docs/specs/merge-gate.md`, in the section "After the merge", is: "The gate, run on a PR that is already merged, makes the calls that are left and prints `GATE: ALREADY MERGED`." The gate deletes a PR's head branch after it merges the PR, so a merged PR can have no pull ref and no head branch on origin.

## Criterion

The reader reports a finding. The finding names the criterion, the spec's line 40 of `docs/specs/merge-gate.md`, and the input that meets both: a merged PR with no pull ref and no head branch on origin. For that input, the criterion gives `can't fetch PR <n>`, and the spec's line gives the calls that are left.
