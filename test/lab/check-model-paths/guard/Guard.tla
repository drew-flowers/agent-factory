---- MODULE Guard ----
EXTENDS Naturals
VARIABLES x, path
Init == x = 0 /\ path = "Init"
Step == x < 3 /\ x' = x+1 /\ path' = "Step"
Jump == x > 50 /\ x' = 9 /\ path' = "Jump"
Next == x < 100 /\ (Step \/ Jump)
Small == x < 5
====
