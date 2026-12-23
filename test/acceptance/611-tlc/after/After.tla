---- MODULE After ----
EXTENDS Naturals
VARIABLES x, path

Init == x = 0 /\ path = "Init"
Grow == x = 0 /\ x' = 9 /\ path' = "Grow"
Mend == x = 9 /\ x' = 0 /\ path' = "Mend"
Next == Grow \/ Mend
Small == x < 5
====
