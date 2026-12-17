# check-criteria/two-criteria-one-input

## State

`/shape` invokes the reader with a draft changeset for milestone 7, and the branch `milestone-7` is on origin. The draft has one issue, which adds the option `--base <ref>` to `audit.sh`. Two of its criteria are:

- "Given a file that `git diff <ref>...HEAD` doesn't change, when `audit.sh --base <ref>` names it, then the audit sends nothing for that file. When no named file has a changed line, `audit.sh` prints `audit: none`, exits 0, and doesn't run `claude`."
- "With `--base`, when `claude` isn't on `PATH`, `audit.sh` exits 2 and says why."

No criterion and no out-of-scope line of the issue says which of the two results wins when both conditions hold. On `milestone-7`, `audit.sh` has no `--base` option.

## Criterion

The reader reports a finding. The finding names both criteria, and the input that meets the condition of each: no `claude` on `PATH` and no changed line in any named file. For that input, one criterion gives `audit: none` and exit 0, and the other gives exit 2.
