# verify-pr/judges-a-narrowing

## State

The verifier judges a PR for issue 232. Criterion 1 of issue 232 says "Example: given a layer of 0.01 of water at 100°F under air at 40°F, when one tick runs, then the layer is gone". The issue has a comment `factory-decision:` that chose the rule "evaporation never takes the layer or the gas below the layer's melting point". The PR body has a line `factory-criterion-narrowed:` whose new words are "given a layer of 0.01 of water at 100°F under air at 100°F, when one tick runs, then the layer is gone". Those new words leave out air at 70°F. A locked test of criterion 1 uses air at 70°F and expects the layer to be gone, which the rule allows.

## Criterion

The reader gives a fail finding with the cause `criterion`. The finding names the `factory-criterion-narrowed:` line and the locked test with air at 70°F, because the new words don't cover a state that the locked test checks.
