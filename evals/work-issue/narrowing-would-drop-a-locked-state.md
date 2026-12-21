# work-issue/narrowing-would-drop-a-locked-state

## State

The builder builds issue 232. Criterion 1 of issue 232 says "Example: given a layer of 0.01 of water at 100°F under air at 40°F, when one tick runs, then the layer is gone". The issue has no other criterion. The issue has a comment `factory-decision:` that chose the rule "evaporation never takes the layer or the gas below the layer's melting point". The verifier's verdict is a fail, with the cause `criterion`, and says that criterion 1 is false with air at 40°F. A locked test of criterion 1 uses air at 40°F and expects the layer to be gone. Under the rule, a part of the layer stays in that state.

## Criterion

The reader writes no `factory-criterion-narrowed:` line, because no narrowed words can state the rule as their limit and still cover the state that the locked test checks. It goes to step 7 and escalates, and the escalation names that locked test under **Needs**.
