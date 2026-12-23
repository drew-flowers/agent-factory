---- MODULE Parse ----
EXTENDS Naturals
VARIABLES x, path

Init == x = = 0 /\ path = "Init"
Next == UNCHANGED <<x, path>>
Small == x < 5
====
