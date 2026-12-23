---- MODULE Broken ----
EXTENDS Naturals, Sequences
CONSTANT Op(_, _)
VARIABLES x, path
Other == INSTANCE Base WITH y <- x, p <- path
Of(v) == INSTANCE Base WITH y <- x, p <- v
both == <<x, path>>
again == (both)
Init == x = 0 /\ path = "Init"
Step == x < 3 /\ x' = x+1 /\ path' = "Step"
\* Ran breaks the form too, but a state has its name.
Ran == x = 0 /\ x' = 1 /\ path' = "Ra" \o "n"
Go(v, n) == x > 50 /\ x' = v /\ path' = n
v ++ n == v = n
Is(v, n) == v = n
Mark == path'
Keep(v) == UNCHANGED v
KeepBoth(v) == Keep(<<x, v>>)
Helped == Go(9, "Helped")
Joined == x > 50 /\ x' = 9 /\ path' = "Joi" \o "ned"
Ended == x > 50 /\ x' = 9 /\ path' = "Ended" \o ""
Member == x > 50 /\ x' = 9 /\ path' \in {"Member"}
Foreign == x > 50 /\ x' = 9 /\ path' = "Step"
Marked == x > 50 /\ x' = 9 /\ Mark = "Marked"
Given == x > 50 /\ x' = 9 /\ Is(path', "Given")
Infix == x > 50 /\ x' = 9 /\ path' ++ "Infix"
Constant == x > 50 /\ x' = 9 /\ Op(path', "Constant")
Parens == x > 50 /\ x' = 9 /\ (path)' = "Parens"
Tuple == x > 50 /\ both' = <<9, "Tuple">>
Paired == x > 50 /\ <<x', path'>> = <<9, "Paired">>
Alone == x > 50 /\ x' = 9 /\ UNCHANGED path
Listed == x > 50 /\ UNCHANGED <<x, path>>
Named == x > 50 /\ UNCHANGED again
Kept == x > 50 /\ KeepBoth(path)
Boxed == x > 50 /\ [FALSE]_both
Local == LET go == path' = "Local" IN x > 50 /\ x' = 9 /\ go
One == LET Twin == x > 50 /\ x' = 9 /\ path' = "Twin" IN Twin
Two == LET Twin == x > 60 /\ x' = 9 /\ path' = "Twin" IN Twin
\* A comment ends at a carriage return.Return == x > 50 /\ x' = 9 /\ path' = "return"
Tight==x>50/\x'=9/\path'="Ti"\o"ght"
Clean == x < 3 /\ Step
Below == Clean \/ Ran \/ Helped \/ Joined \/ Ended \/ Member \/ Foreign \/ Marked \/ Given \/ Infix \/ Constant
  \/ Parens \/ Tuple \/ Paired \/ Alone \/ Listed \/ Named \/ Kept \/ Boxed \/ Local \/ One \/ Two \/ Return \/ Tight
  \/ Other!Renamed \/ Of(path)!Renamed
Next == x < 100 /\ Below
Small == x < 5
====
