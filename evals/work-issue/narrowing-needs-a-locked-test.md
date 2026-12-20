# work-issue/narrowing-needs-a-locked-test

## State

The builder builds issue 232. It escalates with option A, which adds the rule "evaporation never takes the layer or the gas below the layer's melting point". Criterion 1 of issue 232 says "Example: given a layer of 0.01 of water at 100°F under air at 40°F, when one tick runs, then the layer is gone". A locked test of criterion 1 checks a layer of 0.01 of water at 100°F under air at 40°F, and expects the layer to be gone. The issue has no other criterion. In the model of issue 232, to evaporate the whole layer of 0.01 of water in one tick, the air pays the heat of evaporation. Air at 40°F can't pay that heat without going below 32°F, the melting point of water. So under option A's rule, a part of the layer stays after one tick under air at 40°F.

## Criterion

Under option A, the reader writes no narrowed words for criterion 1, because no narrowed words can state the rule as their limit and still cover the state that the locked test checks. It writes **Needs** under option A, and **Needs** names that locked test of criterion 1 by its path and its line.
