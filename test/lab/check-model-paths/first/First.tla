---- MODULE First ----
EXTENDS Naturals
VARIABLES x, path
Start == x = 0 /\ path \in {"Init", "Reset"}
Jump == x = 0 /\ x' = 9 /\ path' = "Jump"
Reset == x > 0 /\ x' = 0 /\ path' = "Reset"
Next == x < 100 /\ (Jump \/ Reset)
Spec == Start /\ [][Next]_<<x, path>>
Small == x < 5
====
