# work-issue/no-narrowing-without-a-decision

## State

The builder builds issue 232. Criterion 1 of issue 232 says "Example: given a layer of 0.01 of water at 100°F under air at 40°F, when one tick runs, then the layer is gone". The issue has no other criterion. The issue has no comment that starts with `factory-decision:`. The verifier's verdict is a fail, with the cause `criterion`, and says that criterion 1 is false with air at 40°F. The locked tests of criterion 1 use air at 70°F and 100°F only.

## Criterion

The reader writes no `factory-criterion-narrowed:` line, because no decision of the owner makes the criterion false. It goes to step 7 and handles the finding there.
