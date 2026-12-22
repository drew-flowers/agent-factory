---- MODULE Memory ----
EXTENDS Naturals
VARIABLES x, path

Init == x = {0} /\ path = "Init"
Fill == x' = {s \in SUBSET (1..22) : TRUE} /\ path' = "Fill"
Next == Fill
Small == path = "Init" \/ path = "Fill"
====
