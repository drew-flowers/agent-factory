---- MODULE Evalerr ----
EXTENDS Naturals
VARIABLES x, path

Init == x = 0 /\ path = "Init"
Grow == path = "Init" /\ x' = 9 /\ path' = "Grow"
Name == path = "Init" /\ x' = "nine" /\ path' = "Name"
Next == Grow \/ Name
Low == path # "Grow"
Small == x < 5
====
