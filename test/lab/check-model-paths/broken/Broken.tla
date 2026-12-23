---- MODULE Broken ----
EXTENDS Naturals, Sequences
VARIABLES x, seen, path
Other == INSTANCE Base
Small == x < 5
INSTANCE Alias WITH p <- path
Init == x = 0 /\ seen = <<>> /\ path = "Init"
Step == x < 3 /\ x' = x+1 /\ path' = "Step" /\ UNCHANGED seen
\* Ran breaks the form too, but a state has its name.
Ran == x = 0 /\ x' = 1 /\ path' = "Ra" \o "n" /\ UNCHANGED seen
\* A path that writes path in another way.
Go(v, n) == x > 50 /\ x' = v /\ path' = n
Helped == Go(9, "Helped")
Joined == x > 50 /\ x' = 9 /\ path' = "Joi" \o "ned"
Ended == x > 50 /\ x' = 9 /\ path' = "Ended" \o ""
Member == x > 50 /\ x' = 9 /\ path' \in {"Member"}
Copied == x > 50 /\ x' = 9 /\ path' = "Step"
Reversed == x > 50 /\ x' = 9 /\ "Reversed" = path'
Alone == x > 50 /\ x' = 9 /\ UNCHANGED path
Local == LET Leap == x > 50 /\ x' = 9 /\ path' = "Leap" IN Leap
v ++ n == path' = n
v \prec n == path' = n
Doubled == x > 50 /\ path ++ "Doubled"
Lettered == x > 50 /\ path \prec "Lettered"
\* A place that only reads path.
Logged == x > 50 /\ seen' = Append(seen, path)
Turned == "Idle" = path
Record == [path |-> "Idle"]
\* A tuple of variables that isn't only a subscript, and one that isn't only a tuple.
vars == <<x, path>>
Kept == x > 50 /\ UNCHANGED vars
Longer == <<x, path>> \o <<seen>>
Deeper == <<vars, seen>>
Added == <<x + 1, path>>
\* The mark ' after another thing than the name of a variable.
Parens == x > 50 /\ (path)' = "Parens"
Tuple == x > 50 /\ vars' = <<9, "Tuple">>
\* A comment ends at a carriage return.Return == x > 50 /\ x' = 9 /\ path' = "return"
Tight==x>50/\x'=9/\path'="Ti"\o"ght"
Clean == x < 3 /\ Step
Below == Clean \/ Ran \/ Helped
Next == x < 100 /\ Below
Spec == Init /\ [][Next]_Longer
THEOREM Spec => [](Append(<<>>, path) # <<>>)
====
