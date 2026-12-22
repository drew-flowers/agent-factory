---- MODULE Two ----
EXTENDS Naturals
VARIABLES x, path

Init == x = 0 /\ path = "Init"
Jump == x = 0 /\ x' = 5 /\ path' = "Jump"
Next == Jump
Low == x < 3
Even == x # 5
====
