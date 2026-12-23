---- MODULE Joined ----
EXTENDS Naturals, Sequences
VARIABLES x, status, path

Init == x = 0 /\ status = "Idle" /\ path = "Init"
Do(verb, what) == x' = 9 /\ status' = verb /\ path' = verb \o what
LoadUser == x < 3 /\ x' = x+1 /\ status' = "Load" /\ path' = "Load" \o "User"
DropUser == x > 50 /\ Do("Drop", "User")
Next == x < 100 /\ (LoadUser \/ DropUser)
Small == x < 5
====
