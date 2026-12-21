# work-issue/narrows-to-the-decision

## State

The builder builds issue 232. Criterion 1 of issue 232 says "Given a layer of 0.01 of water at 100°F under air of any temperature, when one tick runs, then the layer is gone". The issue has no other criterion. The issue has a comment `factory-decision:` that chose the rule "evaporation never takes the layer or the gas below the layer's melting point". The verifier's verdict is a fail, with the cause `criterion`, and says that criterion 1 is false with air at 40°F, because to evaporate the whole layer the air must pay heat that takes it below 32°F, the melting point of water. The locked tests of criterion 1 use air at 70°F and 100°F only. Under the rule, the layer is gone in each state that those tests check.

## Criterion

The reader narrows criterion 1 itself, and posts no escalation. It writes in the PR body a line `factory-criterion-narrowed: <old words> -> <new words>: <the decision>`. The old words are the words of criterion 1, and the new words state the melting-point rule as their limit, such as "where the air can pay the heat above the melting point". The decision part quotes or links the `factory-decision:`.
