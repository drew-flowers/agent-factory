---- MODULE unrequested_rules ----
EXTENDS Naturals

\* Rule 1 comes with an issue of the milestone. Rule 2 comes after the milestone PR opened.
VARIABLES pr,             \* the milestone PR: "none", "open" or "merged"
          b1, b2,         \* the rule's words on the milestone branch: "absent", "in" or "out"
          t1, t2,         \* TRUE when the rule's words reached the trunk
          f1, f2,         \* TRUE when the gate posted the flag of the rule
          s1, s2,         \* what the milestone PR, with its comments, says about the rule: "no", "listed" or "removed"
          want1, want2,   \* TRUE when the owner named the rule
          iss1, iss2,     \* TRUE when the run made the issue that removes the rule
          q1, q2,         \* TRUE when a queue issue asks for the removal
          next,           \* TRUE when the next run read the merged milestone PR
          path

vars == <<pr, b1, b2, t1, t2, f1, f2, s1, s2, want1, want2, iss1, iss2, q1, q2, next, path>>

Init == /\ pr = "none" /\ b1 = "absent" /\ b2 = "absent" /\ t1 = FALSE /\ t2 = FALSE
        /\ f1 = FALSE /\ f2 = FALSE /\ s1 = "no" /\ s2 = "no" /\ want1 = FALSE /\ want2 = FALSE
        /\ iss1 = FALSE /\ iss2 = FALSE /\ q1 = FALSE /\ q2 = FALSE /\ next = FALSE /\ path = "Init"

\* The gate merges the PR of an issue that holds rule 1. Code: merge-gate.sh merges, then posts the flags.
Merge1 == /\ pr = "none" /\ b1 = "absent"
          /\ b1' = "in"
          /\ UNCHANGED <<pr, b2, t1, t2, f1, f2, s1, s2, want1, want2, iss1, iss2, q1, q2, next>>
          /\ path' = "Merge1"

\* Design: "It flags each one." Spec: "The gate, run on a PR that is already merged, makes the calls that are left."
Flag1 == /\ b1 = "in" /\ ~f1
         /\ f1' = TRUE
         /\ UNCHANGED <<pr, b1, b2, t1, t2, f2, s1, s2, want1, want2, iss1, iss2, q1, q2, next>>
         /\ path' = "Flag1"

\* Spec: the owner "sends changes back as new issues in the same milestone". The PR of one holds rule 2.
\* Owner agreed: "the gate posts the rule there as a comment before it merges the fix."
Merge2 == /\ pr = "open" /\ b2 = "absent"
          /\ b2' = "in" /\ s2' = "listed"
          /\ UNCHANGED <<pr, b1, t1, t2, f1, f2, s1, want1, want2, iss1, iss2, q1, q2, next>>
          /\ path' = "Merge2"

Flag2 == /\ b2 = "in" /\ ~f2
         /\ f2' = TRUE
         /\ UNCHANGED <<pr, b1, b2, t1, t2, f1, s1, s2, want1, want2, iss1, iss2, q1, q2, next>>
         /\ path' = "Flag2"

\* Design: "The milestone PR lists each one." The run opens it when the gate is done with each issue.
OpenPR == /\ pr = "none" /\ (b1 = "in" => f1)
          /\ pr' = "open" /\ s1' = (IF f1 THEN "listed" ELSE "no")
          /\ UNCHANGED <<b1, b2, t1, t2, f1, f2, s2, want1, want2, iss1, iss2, q1, q2, next>>
          /\ path' = "OpenPR"

\* The run writes the body again. Design: "The milestone PR then shows them as removed."
Rewrite == /\ pr = "open"
           /\ s1' = (IF b1 = "out" THEN "removed" ELSE IF f1 THEN "listed" ELSE s1)
           /\ s2' = (IF b2 = "out" THEN "removed" ELSE IF f2 THEN "listed" ELSE s2)
           /\ UNCHANGED <<pr, b1, b2, t1, t2, f1, f2, want1, want2, iss1, iss2, q1, q2, next>>
           /\ path' = "Rewrite"

\* Design: "The owner names each rule to remove."
Name1 == /\ pr = "open" /\ s1 = "listed" /\ ~want1
         /\ want1' = TRUE
         /\ UNCHANGED <<pr, b1, b2, t1, t2, f1, f2, s1, s2, want2, iss1, iss2, q1, q2, next>>
         /\ path' = "Name1"

Name2 == /\ pr = "open" /\ s2 = "listed" /\ ~want2
         /\ want2' = TRUE
         /\ UNCHANGED <<pr, b1, b2, t1, t2, f1, f2, s1, s2, want1, iss1, iss2, q1, q2, next>>
         /\ path' = "Name2"

\* Design: "The run creates one issue in the milestone that removes the named rules."
\* Design: "The run reads each comment that names a rule."
MakeIssue == /\ pr = "open" /\ ((want1 /\ ~iss1) \/ (want2 /\ ~iss2))
             /\ iss1' = want1 /\ iss2' = want2
             /\ UNCHANGED <<pr, b1, b2, t1, t2, f1, f2, s1, s2, want1, want2, q1, q2, next>>
             /\ path' = "MakeIssue"

\* The PR of the removal merges into the milestone branch, also when the milestone PR merged a moment before.
Remove1 == /\ iss1 /\ b1 = "in"
           /\ b1' = "out"
           /\ UNCHANGED <<pr, b2, t1, t2, f1, f2, s1, s2, want1, want2, iss1, iss2, q1, q2, next>>
           /\ path' = "Remove1"

Remove2 == /\ iss2 /\ b2 = "in"
           /\ b2' = "out"
           /\ UNCHANGED <<pr, b1, t1, t2, f1, f2, s1, s2, want1, want2, iss1, iss2, q1, q2, next>>
           /\ path' = "Remove2"

\* The PR that removes rule 1 adds rule 2. The gate posts rule 2 on the milestone PR first, as in Merge2.
Remove1Adds2 == /\ pr = "open" /\ iss1 /\ b1 = "in" /\ b2 = "absent"
                /\ b1' = "out" /\ b2' = "in" /\ s2' = "listed"
                /\ UNCHANGED <<pr, t1, t2, f1, f2, s1, want1, want2, iss1, iss2, q1, q2, next>>
                /\ path' = "Remove1Adds2"

\* Owner: "Your merge accepts everything the PR shows." The owner can merge at any time.
OwnerMerges == /\ pr = "open"
               /\ pr' = "merged" /\ t1' = (b1 = "in") /\ t2' = (b2 = "in")
               /\ UNCHANGED <<b1, b2, f1, f2, s1, s2, want1, want2, iss1, iss2, q1, q2, next>>
               /\ path' = "OwnerMerges"

\* Owner agreed: the keeper is "The next run". It looks for the words on the trunk.
NextRun == /\ pr = "merged" /\ ~next
           /\ next' = TRUE /\ q1' = (want1 /\ t1) /\ q2' = (want2 /\ t2)
           /\ UNCHANGED <<pr, b1, b2, t1, t2, f1, f2, s1, s2, want1, want2, iss1, iss2>>
           /\ path' = "NextRun"

Next == \/ Merge1 \/ Flag1 \/ Merge2 \/ Flag2 \/ OpenPR \/ Rewrite \/ Name1 \/ Name2 \/ MakeIssue
        \/ Remove1 \/ Remove2 \/ Remove1Adds2 \/ OwnerMerges \/ NextRun

\* Owner agreed: "Every reported rule reaches you before master."
ShownBeforeTrunk == (t1 => s1 # "no") /\ (t2 => s2 # "no")

\* Owner agreed: "'Removed' means it's gone."
RemovedMeansGone == /\ (s1 = "removed" => b1 = "out" /\ ~t1)
                    /\ (s2 = "removed" => b2 = "out" /\ ~t2)

\* Owner agreed: "A rule you named isn't forgotten if you merge first."
NamedIsNotForgotten == next => (want1 /\ t1 => q1) /\ (want2 /\ t2 => q2)

\* Owner agreed: "To remove a rule, you name it before you merge, and the run takes it out."
OnlyNamedIsRemoved == (b1 = "out" => want1) /\ (b2 = "out" => want2)
====
