---- MODULE Symbols ----
EXTENDS Naturals, Sequences
VARIABLES x, y, path
Init == x = 0 /\ y = 0 /\ path = "Init"
Step == x < 3 /\ x' = x+1 /\ path' = "Step" /\ y' = y
Tight == x>50/\x'=9/\path'="Ti"\o"ght"/\y'=y
Tuple == x > 50 /\ x' = 9 /\ path' = "Tu" \o "ple" /\ UNCHANGED <<y>>
Next == x < 100 /\ (Step \/ Tight \/ Tuple)
Small == x < 5
====
