---- MODULE Base ----
EXTENDS Naturals
CONSTANT most
VARIABLES z, path
Lower(x) == x < most
Fall == z = 4 /\ Lower(z) /\ z' = 2 /\ path' = "Fall"
====
