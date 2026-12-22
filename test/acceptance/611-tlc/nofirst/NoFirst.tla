---- MODULE NoFirst ----
EXTENDS Naturals
VARIABLES x, path

Init == x = 1 /\ x = 2 /\ path = "Init"
Stay == x' = x /\ path' = "Stay"
Next == Stay
Small == x < 7
====
