---- MODULE code_design ----
EXTENDS Naturals

CONSTANT LastMilestone     \* a bound of the model, not a rule

VARIABLES ms,        \* the milestone
          phase,     \* "plan", "build", "reviewed" or "pr"
          fault,     \* the size of the one fault in the code, 0 for none
          rst,       \* the state in the design record: "none", "open" or "left"
          rsize,     \* the size of the fault that the record describes
          rleft,     \* the size that the record says the owner left, 0 for none
          shown,     \* the size that the open milestone PR lists, 0 for none
          ans,       \* the owner's answer that no session has applied: "none", "leave" or "reopen"
          leftAt,    \* the size that the owner's last word leaves on purpose, 0 for none
          said,      \* TRUE when the owner has said "leave"
          planned,   \* TRUE when /shape planned the fix first in this milestone
          waiting,   \* TRUE while a refactor waits for the owner's merge, because it changes a locked test
          against,   \* TRUE when a fix that the owner didn't merge ran on a finding that the owner left
          path

vars == <<ms, phase, fault, rst, rsize, rleft, shown, ans, leftAt, said, planned, waiting, against, path>>

Init == /\ ms = 1 /\ phase = "plan" /\ fault = 0 /\ rst = "none" /\ rsize = 0 /\ rleft = 0 /\ shown = 0
        /\ ans = "none" /\ leftAt = 0 /\ said = FALSE /\ planned = FALSE /\ waiting = FALSE
        /\ against = FALSE /\ path = "Init"

\* Spec: "It puts a refactor for each open finding there first in the milestone."
\* Spec: "/shape and run-milestone apply each such answer before they use the record."
Shape == /\ phase = "plan" /\ ans = "none"
         /\ planned' = (rst = "open" /\ ~waiting)
         /\ phase' = "build"
         /\ UNCHANGED <<ms, fault, rst, rsize, rleft, shown, ans, leftAt, said, waiting, against>>
         /\ path' = "Shape"

\* A builder adds to the fault.
Grow == /\ phase = "build" /\ fault < 2
        /\ fault' = fault + 1
        /\ UNCHANGED <<ms, phase, rst, rsize, rleft, shown, ans, leftAt, said, planned, waiting, against>>
        /\ path' = "Grow"

\* A builder's change makes the fault smaller.
Shrink == /\ phase = "build" /\ fault = 2
          /\ fault' = 1
          /\ UNCHANGED <<ms, phase, rst, rsize, rleft, shown, ans, leftAt, said, planned, waiting, against>>
          /\ path' = "Shrink"

\* The refactor that /shape planned merges. The record changes at the review.
PlannedFix == /\ phase = "build" /\ planned
              /\ against' = (against \/ (leftAt > 0 /\ leftAt >= rsize))
              /\ fault' = 0 /\ planned' = FALSE /\ leftAt' = 0
              /\ UNCHANGED <<ms, phase, rst, rsize, rleft, shown, ans, said, waiting>>
              /\ path' = "PlannedFix"

\* Spec: "After it writes its findings, the review reads the design record."
\* Spec: "The record keeps what the owner left. A finding that is no bigger than that stays left on purpose."
Review == /\ phase = "build"
          /\ phase' = "reviewed"
          /\ rst' = IF fault = 0 THEN "none"
                    ELSE IF rst # "none" /\ fault <= rleft THEN "left"
                    ELSE "open"
          /\ rsize' = fault
          /\ rleft' = (IF fault = 0 THEN 0 ELSE rleft)
          /\ leftAt' = (IF fault = 0 THEN 0 ELSE leftAt)
          /\ UNCHANGED <<ms, fault, shown, ans, said, planned, waiting, against>>
          /\ path' = "Review"

\* Spec: "After the review, run-milestone fixes each open finding, with no word from the owner."
FixRound == /\ phase = "reviewed" /\ rst = "open"
            /\ against' = (against \/ (leftAt > 0 /\ leftAt >= rsize))
            /\ fault' = 0 /\ rst' = "none" /\ rsize' = 0 /\ rleft' = 0 /\ leftAt' = 0 /\ waiting' = FALSE
            /\ UNCHANGED <<ms, phase, shown, ans, said, planned>>
            /\ path' = "FixRound"

\* Spec: "Its PR waits for the owner's merge, because only the owner's merge changes a locked test."
FixWaits == /\ phase = "reviewed" /\ rst = "open" /\ ~waiting
            /\ waiting' = TRUE
            /\ UNCHANGED <<ms, phase, fault, rst, rsize, rleft, shown, ans, leftAt, said, planned, against>>
            /\ path' = "FixWaits"

\* Spec: "It lists each finding that is still open."
OpenPR == /\ phase = "reviewed"
          /\ phase' = "pr"
          /\ shown' = (IF rst = "open" THEN rsize ELSE 0)
          /\ UNCHANGED <<ms, fault, rst, rsize, rleft, ans, leftAt, said, planned, waiting, against>>
          /\ path' = "OpenPR"

\* Spec: "run-milestone runs review-design once for each milestone that changes source." This one changes none.
OpenPRNoReview == /\ phase = "build" /\ ~planned
                  /\ phase' = "pr" /\ shown' = 0
                  /\ UNCHANGED <<ms, fault, rst, rsize, rleft, ans, leftAt, said, planned, waiting, against>>
                  /\ path' = "OpenPRNoReview"

OwnerLeaves == /\ phase = "pr" /\ shown > 0
               /\ ans' = "leave" /\ said' = TRUE /\ leftAt' = (IF fault = 0 THEN 0 ELSE shown)
               /\ UNCHANGED <<ms, phase, fault, rst, rsize, rleft, shown, planned, waiting, against>>
               /\ path' = "OwnerLeaves"

\* The owner takes back an earlier "leave".
OwnerReopens == /\ phase = "pr" /\ (rst = "left" \/ ans = "leave")
                /\ ans' = "reopen" /\ leftAt' = 0
                /\ UNCHANGED <<ms, phase, fault, rst, rsize, rleft, shown, said, planned, waiting, against>>
                /\ path' = "OwnerReopens"

\* Spec: "An answer waits on its PR until a session applies it."
CanApply == phase \in {"pr", "plan"}

\* Spec: "An answer about a finding that is fixed changes nothing."
\* Spec: "A leave also closes the refactor that waits for the owner's merge."
ApplyLeave == /\ CanApply /\ ans = "leave"
              /\ rst' = (IF rst = "none" THEN "none" ELSE "left")
              /\ rleft' = (IF rst = "none" THEN 0 ELSE rsize)
              /\ ans' = "none" /\ waiting' = FALSE
              /\ UNCHANGED <<ms, phase, fault, rsize, shown, leftAt, said, planned, against>>
              /\ path' = "ApplyLeave"

ApplyReopen == /\ CanApply /\ ans = "reopen"
               /\ rst' = (IF rst = "none" THEN "none" ELSE "open")
               /\ rleft' = 0 /\ ans' = "none"
               /\ UNCHANGED <<ms, phase, fault, rsize, shown, leftAt, said, planned, waiting, against>>
               /\ path' = "ApplyReopen"

\* The owner merges the refactor that waits. That is the owner's own word, after any earlier one.
OwnerMergesFix == /\ waiting /\ phase \in {"pr", "build"}
                  /\ fault' = 0 /\ rst' = "none" /\ rsize' = 0 /\ rleft' = 0 /\ leftAt' = 0
                  /\ waiting' = FALSE /\ planned' = FALSE
                  /\ UNCHANGED <<ms, phase, shown, ans, said, against>>
                  /\ path' = "OwnerMergesFix"

\* The owner closes that refactor with no merge.
OwnerClosesFix == /\ waiting /\ phase \in {"pr", "build"}
                  /\ waiting' = FALSE
                  /\ UNCHANGED <<ms, phase, fault, rst, rsize, rleft, shown, ans, leftAt, said, planned, against>>
                  /\ path' = "OwnerClosesFix"

\* Spec: "The milestone PR waits for no merge of the owner." So the owner can merge at any time.
\* Spec: "The refactor that waits moves to the next milestone with its PR."
OwnerMerges == /\ phase = "pr" /\ ms < LastMilestone
               /\ ms' = ms + 1 /\ phase' = "plan" /\ shown' = 0
               /\ UNCHANGED <<fault, rst, rsize, rleft, ans, leftAt, said, planned, waiting, against>>
               /\ path' = "OwnerMerges"

Next == \/ Shape \/ Grow \/ Shrink \/ PlannedFix \/ Review \/ FixRound \/ FixWaits \/ OpenPR \/ OpenPRNoReview
        \/ OwnerLeaves \/ OwnerReopens \/ ApplyLeave \/ ApplyReopen \/ OwnerMergesFix \/ OwnerClosesFix
        \/ OwnerMerges

\* Owner agreed: "Every unfixed finding is in the record." With it, the owner's "nothing was forgotten" holds,
\* because each fix round takes each finding that the record holds as open.
InTheRecord == path = "OpenPR" /\ fault > 0 => (rst # "none" /\ rsize = fault)

\* Owner agreed: "Only you queue or leave a finding."
OnlyTheOwnerLeaves == rst = "left" => said

\* Owner agreed: "You aren't asked again about a finding you left, unless it grew."
NotShownAgain == path = "OpenPR" => (shown = 0 \/ leftAt < shown)

\* Owner agreed: "A finding is fixed only when the code no longer breaks the standard."
FixedOnlyWhenGone == path \in {"Review", "FixRound", "OwnerMergesFix"} /\ rst = "none" => fault = 0

\* Owner agreed: "/shape leaves alone any finding you left on purpose." The fix round does too.
NoFixAgainstTheOwner == ~against /\ (path = "Shape" /\ planned => leftAt < rsize)

\* The owner's last word counts, once a session has read it.
LastWordCounts == ans = "none" /\ path = "Shape" /\ leftAt > 0 /\ rst # "none" /\ rsize <= leftAt => rst = "left"
====
