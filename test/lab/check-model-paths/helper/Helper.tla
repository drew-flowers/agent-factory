---- MODULE Helper ----
EXTENDS Naturals
VARIABLES x, path
Do(p) == x < 3 /\ x' = x+1 /\ path' = p
\* The first state has the name of a path: the first state is no run of that path.
Init == x = 0 /\ path = "Jump"
Step == Do("Step")
Jump == x > 50 /\ Do("Jump")
Next == x < 100 /\ (Step \/ Jump)
Small == x < 5
====
