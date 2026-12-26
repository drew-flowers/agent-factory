---- MODULE code_design ----
EXTENDS Naturals

CONSTANT LastMilestone     \* a bound of the model, not a rule

VARIABLES ms,        \* the milestone
          phase,     \* "plan", "build", "reviewed" or "pr"
          fault,     \* the size of the one fault in the code, 0 for none
          rst,       \* the state in the design record: "none", "undecided", "fix", "queued" or "left"
          rsize,     \* the size of the fault that the record describes
          rleft,     \* the size that the record says the owner left, 0 for none
          asked,     \* the size that the open milestone PR asks the owner about, 0 for none
          ans,       \* the owner's answer that no run has applied: "none", "leave", "queue" or "fix"
          ansms,     \* the milestone of that answer
          leftAt,    \* the size that the owner's last word leaves on purpose, 0 for none
          said,      \* each kind of answer that the owner gave
          issue,     \* the queue issue: "none", "open" or "closed"
          planned,   \* TRUE when /shape planned the fix first in this milestone
          fixing,    \* TRUE while a refactor that the owner asked for is open
          lost,      \* TRUE when an answer of the owner had no effect
          path

vars == <<ms, phase, fault, rst, rsize, rleft, asked, ans, ansms, leftAt, said, issue, planned, fixing, lost, path>>

Init == /\ ms = 1 /\ phase = "plan" /\ fault = 0 /\ rst = "none" /\ rsize = 0 /\ rleft = 0 /\ asked = 0
        /\ ans = "none" /\ ansms = 0 /\ leftAt = 0 /\ said = {} /\ issue = "none"
        /\ planned = FALSE /\ fixing = FALSE /\ lost = FALSE /\ path = "Init"

\* Design: "/shape puts a refactor for each undecided or queued finding there first."
\* Design: "Whoever reads the record first applies each answer that isn't applied yet."
Shape == /\ phase = "plan" /\ ans = "none"
         /\ planned' = (rst \in {"undecided", "queued"})
         /\ phase' = "build"
         /\ UNCHANGED <<rleft, ms, fault, rst, rsize, asked, ans, ansms, leftAt, said, issue, fixing, lost>>
         /\ path' = "Shape"

\* A builder's change makes the fault smaller.
Shrink == /\ phase = "build" /\ fault = 2
          /\ fault' = 1
          /\ UNCHANGED <<ms, phase, rst, rsize, rleft, asked, ans, ansms, leftAt, said, issue, planned, fixing, lost>>
          /\ path' = "Shrink"

\* A builder adds to the fault.
Grow == /\ phase = "build" /\ fault < 2
        /\ fault' = fault + 1
        /\ UNCHANGED <<rleft, ms, phase, rst, rsize, asked, ans, ansms, leftAt, said, issue, planned, fixing, lost>>
        /\ path' = "Grow"

\* The refactor that /shape planned merges. The record changes at the review.
PlannedFix == /\ phase = "build" /\ planned
              /\ fault' = 0 /\ planned' = FALSE /\ leftAt' = 0
              /\ issue' = IF issue = "open" THEN "closed" ELSE issue
              /\ UNCHANGED <<rleft, ms, phase, rst, rsize, asked, ans, ansms, said, fixing, lost>>
              /\ path' = "PlannedFix"

\* Design: "The design review writes its findings, then checks each recorded finding against the code."
\* Design: "The record keeps what the owner left. A finding that is no bigger than that is left again."
Review == /\ phase = "build" /\ ans = "none"
          /\ phase' = "reviewed"
          /\ rst' = IF fault = 0 THEN "none"
                    ELSE IF rst \in {"left", "undecided"} /\ fault <= rleft THEN "left"
                    ELSE IF rst = "queued" THEN "queued"
                    ELSE IF rst = "fix" THEN "fix"
                    ELSE "undecided"
          /\ rsize' = fault
          /\ leftAt' = IF fault = 0 THEN 0 ELSE leftAt
          /\ rleft' = (IF fault = 0 THEN 0 ELSE rleft)
              /\ UNCHANGED <<ms, fault, asked, ans, ansms, said, issue, planned, fixing, lost>>
          /\ path' = "Review"

\* Design: "The refactor takes undecided findings whose fix changes no locked test."
AutoRefactor == /\ phase = "reviewed" /\ rst = "undecided"
                /\ fault' = 0 /\ rst' = "none" /\ rsize' = 0 /\ leftAt' = 0
                /\ rleft' = 0
              /\ UNCHANGED <<ms, phase, asked, ans, ansms, said, issue, planned, fixing, lost>>
                /\ path' = "AutoRefactor"

\* Design: "The milestone PR shows undecided findings."
\* Design: "A queued finding whose issue is closed, while the fault is still there, is undecided again."
OpenPR == /\ phase = "reviewed"
          /\ phase' = "pr"
          /\ rst' = IF rst = "queued" /\ issue # "open" THEN "undecided" ELSE rst
          /\ asked' = IF rst = "undecided" \/ (rst = "queued" /\ issue # "open") THEN rsize ELSE 0
          /\ UNCHANGED <<rleft, ms, fault, rsize, ans, ansms, leftAt, said, issue, planned, fixing, lost>>
          /\ path' = "OpenPR"

\* Spec: "run-milestone runs review-design once for each milestone that changes source." This one changes none.
OpenPRNoReview == /\ phase = "build" /\ ~planned
                  /\ phase' = "pr" /\ asked' = 0
                  /\ UNCHANGED <<rleft, ms, fault, rst, rsize, ans, ansms, leftAt, said, issue, planned, fixing, lost>>
                  /\ path' = "OpenPRNoReview"

OwnerLeaves == /\ phase = "pr" /\ asked > 0
               /\ ans' = "leave" /\ ansms' = ms /\ leftAt' = (IF fault = 0 THEN 0 ELSE asked) /\ said' = said \cup {"leave"}
               /\ UNCHANGED <<rleft, ms, phase, fault, rst, rsize, asked, issue, planned, fixing, lost>>
               /\ path' = "OwnerLeaves"

OwnerQueues == /\ phase = "pr" /\ asked > 0
               /\ ans' = "queue" /\ ansms' = ms /\ leftAt' = 0 /\ said' = said \cup {"queue"}
               /\ UNCHANGED <<rleft, ms, phase, fault, rst, rsize, asked, issue, planned, fixing, lost>>
               /\ path' = "OwnerQueues"

OwnerAsksForFix == /\ phase = "pr" /\ asked > 0
                   /\ ans' = "fix" /\ ansms' = ms /\ leftAt' = 0 /\ said' = said \cup {"fix"}
                   /\ UNCHANGED <<rleft, ms, phase, fault, rst, rsize, asked, issue, planned, fixing, lost>>
                   /\ path' = "OwnerAsksForFix"

\* Design: "An answer changes the record on the milestone branch."
\* Design: "Whoever reads the record first applies each answer that isn't applied yet."
CanApply == phase \in {"pr", "plan"}

\* Design: "The newest answer counts. It closes the refactor or the queue issue of an older one."
\* Design: "An answer about a finding that is fixed changes nothing."
ApplyLeave == /\ CanApply /\ ans = "leave"
              /\ rst' = (IF rst = "none" THEN "none" ELSE "left") /\ ans' = "none"
              /\ fixing' = FALSE /\ issue' = (IF issue = "open" THEN "closed" ELSE issue)
              /\ rleft' = (IF rst = "none" THEN 0 ELSE rsize)
              /\ UNCHANGED <<ms, phase, fault, rsize, asked, ansms, leftAt, said, planned, lost>>
              /\ path' = "ApplyLeave"

ApplyQueue == /\ CanApply /\ ans = "queue"
              /\ rst' = (IF rst = "none" THEN "none" ELSE "queued") /\ ans' = "none"
              /\ fixing' = FALSE /\ issue' = (IF rst = "none" THEN issue ELSE "open")
              /\ rleft' = 0
              /\ UNCHANGED <<ms, phase, fault, rsize, asked, ansms, leftAt, said, planned, lost>>
              /\ path' = "ApplyQueue"

ApplyFix == /\ CanApply /\ ans = "fix"
            /\ rst' = (IF rst = "none" THEN "none" ELSE "fix") /\ ans' = "none"
            /\ fixing' = (rst # "none") /\ issue' = (IF issue = "open" THEN "closed" ELSE issue)
            /\ rleft' = 0
              /\ UNCHANGED <<ms, phase, fault, rsize, asked, ansms, leftAt, said, planned, lost>>
            /\ path' = "ApplyFix"

\* The refactor that the owner asked for merges into the milestone branch.
FixLands == /\ fixing /\ phase \in {"pr", "build"}
            /\ fault' = 0 /\ rst' = "none" /\ rsize' = 0 /\ fixing' = FALSE /\ leftAt' = 0
            /\ rleft' = 0
              /\ UNCHANGED <<ms, phase, asked, ans, ansms, said, issue, planned, lost>>
            /\ path' = "FixLands"

\* The refactor that the owner asked for closes with no merge.
\* Design: "When that refactor closes with no merge, the finding is undecided again."
FixCloses == /\ fixing /\ phase \in {"pr", "build"}
             /\ fixing' = FALSE /\ rst' = "undecided"
             /\ UNCHANGED <<rleft, ms, phase, fault, rsize, asked, ans, ansms, leftAt, said, issue, planned, lost>>
             /\ path' = "FixCloses"

\* The owner drops the queue issue.
OwnerClosesIssue == /\ issue = "open"
                    /\ issue' = "closed"
                    /\ UNCHANGED <<rleft, ms, phase, fault, rst, rsize, asked, ans, ansms, leftAt, said, planned, fixing, lost>>
                    /\ path' = "OwnerClosesIssue"

\* Spec: "Neither the review nor its round blocks the milestone PR." So the owner can merge at any time.
\* Design: "A refactor that the owner asked for and that is still open moves to the next milestone."
\* Design: "An answer waits on its PR until a session applies it, however many milestones merge."
OwnerMerges == /\ phase = "pr" /\ ms < LastMilestone
               /\ ms' = ms + 1 /\ phase' = "plan" /\ asked' = 0 /\ planned' = FALSE
               /\ lost' = (lost \/ (ans # "none" /\ ansms < ms))
               /\ UNCHANGED <<rleft, fault, rst, rsize, ans, ansms, leftAt, said, issue, fixing>>
               /\ path' = "OwnerMerges"

Next == \/ Shape \/ Grow \/ Shrink \/ PlannedFix \/ Review \/ AutoRefactor \/ OpenPR \/ OpenPRNoReview
        \/ OwnerLeaves \/ OwnerQueues \/ OwnerAsksForFix \/ ApplyLeave \/ ApplyQueue \/ ApplyFix
        \/ FixLands \/ FixCloses \/ OwnerClosesIssue \/ OwnerMerges

\* Owner agreed: "Every unfixed finding is in the record."
InTheRecord == path = "OpenPR" /\ fault > 0 => rst # "none"

\* Owner agreed: "Only you queue or leave a finding."
OnlyTheOwnerDecides == (rst = "left" => "leave" \in said) /\ (rst = "queued" => "queue" \in said)
                       /\ (rst = "fix" => "fix" \in said)

\* Owner agreed: "You aren't asked again about a finding you left, unless it grew."
NotAskedAgain == path = "OpenPR" => (asked = 0 \/ leftAt < asked)

\* Owner agreed: "A finding is fixed only when the code no longer breaks the standard."
FixedOnlyWhenGone == path \in {"Review", "AutoRefactor", "FixLands"} /\ rst = "none" => fault = 0

\* Owner: "/shape leaves alone any finding you left on purpose."
PlanningKeepsLeft == path = "Shape" /\ planned => leftAt < rsize

\* Owner chose A: "Yes, because nothing was forgotten."
NothingForgotten == path = "OpenPR" /\ fault > 0 =>
                      \/ asked = fault
                      \/ rst = "left"
                      \/ rst = "queued" /\ issue = "open"
                      \/ rst = "fix" /\ fixing

\* The answers of the owner have an effect: none is dropped, and a fix that the owner asked for stays open.
NoAnswerLost == ~lost /\ (rst = "fix" => fixing)
====
