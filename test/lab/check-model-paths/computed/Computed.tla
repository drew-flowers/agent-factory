---- MODULE Computed ----
EXTENDS Naturals, Sequences
VARIABLES x, path
Init == x = 0 /\ path = "Init"
Go(v, n) == x' = v /\ path' = n
Step == x < 3 /\ Go(x+1, "Step")
Joined == x > 50 /\ Go(9, "Joi" \o "ned")
Cut == x > 50 /\ Go(9, SubSeq("xCut", 2, 4))
Choose == x > 50 /\ x' = 9 /\ path' = CHOOSE s \in DOMAIN [Choose |-> 1] : TRUE
Check(verb, what) == x > 50 /\ Go(9, verb \o what)
LoadUser == Check("Load", "User")
Next == (x < 100 /\ (Step \/ Joined \/ Cut \/ Choose)) \/ \E j \in 1..x : LoadUser
Small == x < 5
====
