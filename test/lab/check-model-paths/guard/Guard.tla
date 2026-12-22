---- MODULE Guard ----
EXTENDS Base
Init == x = 0 /\ path = "Init"
Next == x < 100 /\ (Step \/ Jump)
Small == x < 5
====
