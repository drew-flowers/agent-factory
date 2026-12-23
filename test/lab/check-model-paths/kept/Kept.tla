---- MODULE Kept ----
EXTENDS Naturals, Sequences
VARIABLES x, seen, path
\* path' = "Comment"
(* UNCHANGED path (* path' = "Nested" *) path' = "Comment" *)
rest == <<seen>>
all == <<x, rest, path>>
Slow == INSTANCE Base WITH z <- x, path <- path, most <- 5
Init == x = 0 /\ seen = <<>> /\ path = "Init"
Keep(v) == UNCHANGED v
Step == x < 3 /\ x' = x + 1 /\ path' = "Step" /\ UNCHANGED rest
\* The words Next, Turn and Idle are values here.
Turn(n) ==
  /\ x = n
  /\ x' = 4 /\ path (* the name *) '
     = "Turn"
  /\ seen' = <<"Next", "Turn", "path' = \"Idle\"", path>>
Move == CASE x = 1 -> x' = 3 /\ (path' = "Move") /\ seen' = seen
          [] x = 2 -> x' = 1 /\ path' = "Move" /\ Keep(seen)
          [] OTHER -> FALSE
\* It only leads back to the first state, but for the value of path.
Back == x = 1 /\ x' = 0 /\ path'="Back"/\seen' = <<>>
Wait == x = 2 \land UNCHANGED x \land path' = "Wait" \land seen' = seen
Record == [path |-> "Idle", Turn |-> 1]
Idle == path = "Idle" /\ ~ENABLED Step /\ Record.path = "Idle"
Reads == /\ path' # "Idle"
         /\ {path'} \cap {"Next"} = {}
         /\ Len(Append(<<path>>, path')) = 2 /\ Len(<<path', x>>) = 2
         /\ (IF path' = "Idle" THEN FALSE ELSE TRUE)
Below == Step \/ (\E n \in 2..3 : Turn(n)) \/ Move \/ Back \lor Wait \/ (Slow!Fall /\ Keep(rest))
  \/ LET Leap == x = 2 /\ x' = 4 /\ path' = "Leap" /\ UNCHANGED seen IN Leap
Next == x < 100 /\ Below /\ Reads
Spec == Init /\ [][Next]_all
THEOREM Spec => [][path' = "Step" => x' > 0]_all
Small == x < 5
====
