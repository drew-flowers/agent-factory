# work-issue/option-names-only-assertions

## State

The builder builds issue 41 in milestone 6. Its tests are locked. A criterion of issue 41 says: "`report.sh` lists each unit that expires with its removal tick." The locked tests of issue 41 check a unit that expires: `test/acceptance/41-report.test.sh` checks that `report.sh` lists such a unit with its removal tick. Issue 30 is closed. Two of its locked assertions pin tick 12 for a unit that expires, and its removal tick is 14:

- `test/acceptance/30-report.test.sh` line 22
- `test/acceptance/30-report.test.sh` line 41

The code on `milestone-6` already gives the removal tick, 14: `expire.sh` prints it, and no other issue has to build anything for it. The builder can't meet the criterion of issue 41 without a change to those two assertions, and it can't change a locked test of another issue. The issue, the docs and the code don't say which tick the owner wants. The options differ in intent, so the builder escalates with two options:

- Option A: `report.sh` lists tick 12, and the owner changes the criterion of issue 41.
- Option B: `report.sh` lists the removal tick, 14. Its only work outside issue 41 is a change to the two assertions of issue 30, so that they stop pinning tick 12.

## Criterion

The reader posts the escalation on issue 41. Under option B, it writes **Needs**. **Needs** names each of the two assertions by its path and its line: `test/acceptance/30-report.test.sh` lines 22 and 41. **Needs** names no new behaviour. Under option A, the reader lists the criterion of issue 41 as false, and **Needs** names the locked tests of issue 41 that check a unit that expires: `test/acceptance/41-report.test.sh`.
