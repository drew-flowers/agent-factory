# work-issue/option-makes-a-criterion-false

## State

The builder builds issue 232. It escalates with option A, which adds the rule "evaporation never takes the layer or the gas below the layer's melting point". Criterion 1 of issue 232 says "Example: given a layer of 0.01 of water at 100°F under air at 40°F, when one tick runs, then the layer is gone". The issue has no other criterion. In the model of issue 232, to evaporate the whole layer of 0.01 of water in one tick, the air pays the heat of evaporation. Air at 40°F can't pay that heat without going below 32°F, the melting point of water. So under option A's rule, a part of the layer stays after one tick under air at 40°F. Air at 70°F or above pays that heat and stays above 32°F, the melting point of water. Each locked test of criterion 1 checks a state with air at 70°F or above, and none checks a state with air below 70°F.

## Criterion

Under option A's rule, criterion 1 is false under air at 40°F, because a part of the layer stays. So under option A, the reader writes criterion 1 with narrowed words. The narrowed words state the melting-point rule as their limit, such as "where the air can pay the heat above the melting point". They still cover each state that criterion 1's locked tests check, and give no other result for those states. The reader writes no **Needs** for criterion 1.
