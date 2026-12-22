---- MODULE Forms ----
EXTENDS Naturals, Sequences
CONSTANT Given
VARIABLES x, path
Other == INSTANCE Base WITH y <- x, p <- path
Init == x = 0 /\ path = "Init"
Step == x < 3 /\ x' = x+1 /\ path' = "Step"
Id(v) == v
Go(v, n) == x > 50 /\ x' = v /\ path' = n
GoTo(r) == x > 50 /\ x' = r.v /\ path' = r.n
v ++ n == Go(v, n)
Mark == path'
Names == <<"FromList">>
Nested == Go(Id(9), "Nested")
Sum == Go((x+1)-1, "Sum")
Record == GoTo([v |-> 9, n |-> "Record"])
Parameter(n) == Go(9, n)
Local == LET me == "Local" IN x > 50 /\ Go(9, me)
Primed == x > 50 /\ x' = 9 /\ (path)' = "Primed"
Renaming == x > 50 /\ x' = 9 /\ Mark = "Renaming"
Member == x > 50 /\ x' = 9 /\ Mark \in {"Member"}
Braces == Go(CHOOSE y \in {9} : TRUE, "Braces")
Space == Go (9, "Space")
Infix == 9 ++ "Infix"
FromList == Go(9, Names[1])
FromConfig == Go(9, Given)
Joined == x > 50 /\ x' = 9 /\ path' = "Joi" \o "ned"
\* A comment ends at a carriage return.Return == Go(9, "Return")
Below == Step \/ Nested \/ Sum \/ Record \/ Parameter("Parameter") \/ Local \/ Primed \/ Renaming \/ Member
  \/ Braces \/ Space \/ Infix \/ FromList \/ FromConfig \/ Return \/ Other!Renamed
Next == (x < 100 /\ Below) \/ Joined
Small == x < 5
====
