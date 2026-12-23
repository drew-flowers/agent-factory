---- MODULE Live ----
EXTENDS Naturals, Sequences
VARIABLES x, last, path
Init == x = 0 /\ last = "None" /\ path = "Init"
Log == last' = path'
Step == x < 3 /\ x' = x+1 /\ path' = "St" \o "ep" /\ Log
Up == x = 3 /\ x' = 4 /\ path' = "Move" /\ Log
Down == x = 4 /\ x' = 3 /\ path' = "Move" /\ Log
Move == Up \/ Down
Next == x < 100 /\ (Step \/ Move)
Small == x < 5
====
