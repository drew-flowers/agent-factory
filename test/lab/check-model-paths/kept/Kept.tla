---- MODULE Kept ----
EXTENDS Naturals, Sequences
VARIABLES x, seen,
          path \* the name of the path
\* path' = "Comment"
(* UNCHANGED path (* path' = "Nested" *) path' = "Comment" *)
all == <<x, seen, path>>
Slow == INSTANCE Base WITH most <- 5
Init == x = 0 /\ seen = <<>> /\ path = "Init"
Step == x < 3 /\ x' = x + 1 /\ path' = "Step" /\ UNCHANGED seen
\* The words Next and Idle are values here.
Turn(n) ==
  /\ x = n
  /\ x' = 4 /\ path (* the name *) '
     = "Turn"
  /\ seen' = <<"Next", "path' = \"Idle\"">>
Move == CASE x = 1 -> x' = 3 /\ seen' = seen /\ (path' = "Move")
          [] x = 2 -> x' = 1 /\ seen' = seen /\ path' = "Move"
          [] OTHER -> FALSE
\* It only leads back to the first state, but for the value of path.
Back == x = 1 /\ x' = 0 /\ path'="Back"/\seen' = <<>> /\ 0 \in 0..x'
Wait == x = 2 \land UNCHANGED <<x, seen>> \land path' = "Wait" \land TRUE
Fall ==
  LET RECURSIVE Sum(_)
      Sum(s) == IF s = <<>> THEN 0 ELSE Head(s) + Sum(Tail(s))
      one[n \in 1..2] == LET RECURSIVE Down(_) Down(m) == IF m = 1 THEN m ELSE Down(m - 1) IN Down(n)
      a \prec b == a < b
      Base5 == INSTANCE Base WITH most <- 5
      low == IF 1 \prec 2 /\ Base5!Lower(1) THEN Sum(<<one[2], 1>>) ELSE 0
  IN  /\ Slow!Lower(x) /\ x = 4
      /\ IF seen = <<>> THEN path' = "Fall" ELSE path' = "Fall"
      /\ x' = low
      /\ UNCHANGED seen
\* A definition that starts with a symbol.
-. a == 0 - a
Next == x < 100 /\ (Step \/ (\E n \in 2..3 : Turn(n)) \/ Move \/ Back \lor Wait \/ Fall)
Spec == Init /\ [][Next]_all /\ WF_all(Step) /\ SF_<<x, seen, path>>(Fall) /\ WF_path(Back) /\ WF_(all)(Turn(2)) /\ SF_(path)(Move)
THEOREM Spec => [](path /= "Idle")
Small == x < 5 /\ (path = "Turn" => x = 4) /\ path # "Idle" /\ path \notin {"Next"}
Known == path \in {"Init", "Step", "Turn", "Move", "Back", "Wait", "Fall"}
====
