---- MODULE Empty ----
EXTENDS Naturals
CONSTANT Users
VARIABLES x, path
Init == x = 0 /\ path = "Init"
Step == x < 3 /\ x' = x+1 /\ path' = "Step"
StepN(n) == x < 3 /\ x' = x+1 /\ path' = "StepN"
Next == Step \/ \E u \in Users : StepN(u)
Small == x < 5
====
