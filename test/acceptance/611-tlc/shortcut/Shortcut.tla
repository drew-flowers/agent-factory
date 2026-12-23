---- MODULE Shortcut ----
EXTENDS Naturals
VARIABLES x, path

Init == x = 0 /\ path = "Init"
Step == x = 0 /\ x' = 1 /\ path' = "Step"
Climb == x = 1 /\ x' = 9 /\ path' = "Climb"
Jump == x = 0 /\ x' = 9 /\ path' = "Jump"
Next == Step \/ Climb \/ Jump
Small == x < 5
====
