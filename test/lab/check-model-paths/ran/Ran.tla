---- MODULE Ran ----
EXTENDS Naturals
VARIABLES x, path
Init == x = 0 /\ path = "Init"
Step == x < 3 /\ x' = x+1 /\ path' = "Step"
Reset == x = 3 /\ x' = 0 /\ path' = "Reset"
Next == x < 100 /\ (Step \/ Reset)
Small == x < 5
====
