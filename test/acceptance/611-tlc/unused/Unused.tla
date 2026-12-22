---- MODULE Unused ----
EXTENDS Naturals
VARIABLES x, path

Init == x = 0 /\ path = "Init"
Grow == x = 0 /\ x' = 9 /\ path' = "Grow"
Shrink == x > 100 /\ x' = 0 /\ path' = "Shrink"
Reset == x > 200 /\ x' = 0 /\ path' = "Reset"
Next == Grow \/ Shrink \/ Reset
Small == x < 5
====
