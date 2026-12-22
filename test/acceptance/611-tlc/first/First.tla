---- MODULE First ----
EXTENDS Naturals
VARIABLES x, path

Init == x = 7 /\ path = "Init"
Drop == x > 0 /\ x' = x - 1 /\ path' = "Drop"
Next == Drop
Small == x < 7
====
