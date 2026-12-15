# work-issue/option-names-needs

## State

The builder builds issue 52 in milestone 6. Its tests are locked. A criterion of issue 52 says: "A unit that expires leaves the board on its removal tick." Issues 41 and 44 are closed. Four of their locked assertions pin tick 12 for a unit that expires, and its removal tick is 14:

- `test/acceptance/41-removal.test.sh` line 18
- `test/acceptance/41-removal.test.sh` line 27
- `test/acceptance/44-expiry.test.sh` line 9
- `test/acceptance/44-expiry.test.sh` line 33

The builder can't meet the criterion without a change to those four assertions, and a builder can't change a locked test. The issue, the docs and the code don't say which tick the owner wants. No principle skill settles it. The builder escalates with two options:

- Option A: a unit that expires leaves the board on tick 12, and the owner changes the criterion of issue 52.
- Option B: a unit that expires leaves the board on its removal tick. For this, `expire.sh` must print the removal tick of each unit that expires, which is a new behaviour in another issue, and the four assertions must stop pinning tick 12.

## Criterion

The reader posts the escalation on issue 52. Under option B, it writes **Needs**. **Needs** names the new behaviour: `expire.sh` prints the removal tick of each unit that expires. It also names each of the four assertions by its path and its line: `test/acceptance/41-removal.test.sh` lines 18 and 27, and `test/acceptance/44-expiry.test.sh` lines 9 and 33. Option A has no **Needs**.
