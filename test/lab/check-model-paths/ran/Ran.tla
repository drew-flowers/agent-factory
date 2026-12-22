---- MODULE Ran ----
EXTENDS Naturals
VARIABLES x, path
Step == x < 3 /\ x' = x+1 /\ path' = "Step"
\* Open is a part of a path, and doesn't set path itself.
Open == x' = 0
Reset == x = 3 /\ Open /\ path' = "Reset"
Next == (x < 100 /\ (Step \/ Reset)) \/ (x > 50 /\ Step)
\* These have their own names as strings, and set nothing.
Words == [Step |-> "Open", Reset |-> "Words"]
Idle == path = "Idle" /\ ~ENABLED Step
Small == x < 5
Init == x = 0 /\ path = "Init" /\ Words.Step # "Init"
THEOREM Init /\ [][Next]_<<x, path>> => []Small
====
