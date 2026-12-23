---- MODULE Base ----
EXTENDS Naturals
VARIABLES x, path
Foreign == x > 50 /\ x' = 9 /\ path' = "Foreign"
====
