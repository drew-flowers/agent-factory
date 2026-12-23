---- MODULE None ----
EXTENDS Naturals
VARIABLE x
Init == x = 0
Step == x < 3 /\ x' = x+1
Next == Step
Small == x < 5
====
