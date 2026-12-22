---- MODULE Base ----
EXTENDS Naturals
VARIABLES x, path
Step == x < 3 /\ x' = x+1 /\ path' = "Step"
Jump == x > 50 /\ x' = 9 /\ path' = "Jump"
====
