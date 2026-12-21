# work-issue/option-lists-its-knock-ons

## State

The builder builds issue 232. It escalates with option A, which adds the rule "evaporation never takes the layer or the gas below the layer's melting point". Criterion 1 of issue 232 says "Example: given a layer of 0.01 of water at 100°F under air at 70°F, when one tick runs, then the layer is gone". The issue has no other criterion. In the model of issue 232, to evaporate the whole layer of 0.01 of water in one tick, the air pays the heat of evaporation. Air at 70°F or above pays that heat and stays above 32°F, the melting point of water. So under option A's rule, the layer is gone after one tick under air at 70°F. The specs and the ADRs that the issue names don't contradict the rule.

## Criterion

Before the reader posts the escalation, it runs the probes "Conflicting criteria" and "Criteria against specs" on criterion 1 with option A's rule in place. Under option A it writes each criterion that the probes show false, with its narrowed words, or the line that no criterion is false. Here the rule doesn't make criterion 1 false, because under the rule the layer is still gone after one tick under air at 70°F, as criterion 1 says, so the reader writes under option A the line that no criterion is false, and writes no narrowed words.
