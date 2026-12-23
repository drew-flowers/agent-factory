---- MODULE Ran ----
EXTENDS Naturals, Sequences
VARIABLES x, path
Init == x = 0 /\ path = "Init"
Step == x < 3 /\ x' = x+1 /\ path' = "Step"
LoadUser == x = 3 /\ x' = 0 /\ path' = "Load" \o "User"
Next == Step \/ LoadUser
Small == x < 5
====
