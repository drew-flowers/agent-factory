----------------------------- MODULE Lifecycle -----------------------------
(* One issue, from factory:ready to closed, as the skills and merge-gate.sh move it.
   Each action is one GitHub call, or one decision that a skill's text states.
   Sources, at agent-factory master 0df0123:
     RM  skills/run-milestone/SKILL.md      WI  skills/work-issue/SKILL.md
     MG  skills/work-issue/tools/merge-gate.sh (line numbers)
   Left out: the test lock, CI, rebases, Depends on, PARALLEL. See README.md.            *)
EXTENDS Naturals, FiniteSets

CONSTANTS Crashes,    \* a session can stop after any call
          CallsFail   \* a GitHub call inside merge-gate.sh, after the merge, can fail

VARIABLES cfg,       \* fixed per behaviour: where the issue's PR goes, and the gate's settings
          issue,     \* "open" or "closed"
          labels,    \* the issue's factory labels
          pr,        \* "none", "open" or "merged"
          verdict,   \* the verdict for the PR's head: "none", "pass", "fail", "human"
          rounds,    \* failed verdicts so far
          flagsDue,  \* the gate found reasons that it records as flags
          pc,        \* where the running session is. "idle": no session
          why        \* when pc = "norule": what the session met

vars == <<cfg, issue, labels, pr, verdict, rounds, flagsDue, pc, why>>
Work == {"ready", "inprogress", "review"}

\* GitHub closes an issue by itself only when its PR merges into the default branch (MG 16).
BaseIsDefault == ~cfg.milestone /\ cfg.trunkIsDefault
\* MG 143-150. Protected paths and size are folded into riskLow.
OwnerReasons == verdict = "human" \/ ~cfg.riskLow \/ (~cfg.milestone /\ ~cfg.autoMerge)

Init ==
  /\ cfg \in [milestone : BOOLEAN, trunkIsDefault : BOOLEAN, autoMerge : BOOLEAN, riskLow : BOOLEAN]
  /\ issue = "open" /\ labels = {"ready"} /\ pr = "none" /\ verdict = "none"
  /\ rounds = 0 /\ flagsDue = FALSE /\ pc = "idle" /\ why = ""

Go(next) == pc' = next /\ UNCHANGED why
NoRule(reason) == pc' = "norule" /\ why' = reason

\* A session starts and reads the state. RM "Pick the batch"; WI's first paragraph and step 1.
Pick ==
  /\ pc = "idle" /\ issue = "open" /\ "needshuman" \notin labels
  /\ IF "review" \in labels THEN Go("verify")           \* RM batch step 1: "has its PR: take it straight to step 2"
     ELSE IF "inprogress" \in labels
       THEN IF pr = "none"                              \* WI 1: "carry on from the first step it hadn't finished"
              THEN (IF "ready" \in labels THEN Go("unlabel_ready") ELSE Go("build"))
            ELSE IF pr = "open" THEN Go("label_review")
            ELSE NoRule("in-progress, PR merged")
     ELSE IF "ready" \in labels THEN Go("label_inprogress")
     ELSE NoRule("open, no work label")                 \* RM picks in-progress, review or ready
  /\ UNCHANGED <<cfg, issue, labels, pr, verdict, rounds, flagsDue>>

\* WI 1: two calls.
LabelInProgress == pc = "label_inprogress" /\ labels' = labels \cup {"inprogress"} /\ Go("unlabel_ready")
                   /\ UNCHANGED <<cfg, issue, pr, verdict, rounds, flagsDue>>
UnlabelReady    == pc = "unlabel_ready" /\ labels' = labels \ {"ready"} /\ Go("build")
                   /\ UNCHANGED <<cfg, issue, pr, verdict, rounds, flagsDue>>
\* WI 2-5: tests, lock, code, check. No label changes. WI 7: or escalate.
Build == pc = "build" /\ (Go("open_pr") \/ Go("escalate"))
         /\ UNCHANGED <<cfg, issue, labels, pr, verdict, rounds, flagsDue>>
\* WI 6: three calls.
OpenPR      == pc = "open_pr" /\ pr = "none" /\ pr' = "open" /\ Go("label_review")
               /\ UNCHANGED <<cfg, issue, labels, verdict, rounds, flagsDue>>
LabelReview == pc = "label_review" /\ labels' = labels \cup {"review"} /\ Go("unlabel_inprogress")
               /\ UNCHANGED <<cfg, issue, pr, verdict, rounds, flagsDue>>
UnlabelInProgress == pc = "unlabel_inprogress" /\ labels' = labels \ {"inprogress"} /\ Go("verify")
               /\ UNCHANGED <<cfg, issue, pr, verdict, rounds, flagsDue>>

\* verify-pr posts a verdict. A resumed session keeps a pass or human verdict that stands for the head.
Verify ==
  /\ pc = "verify"
  /\ IF pr = "open" /\ verdict \in {"none", "fail"}
       THEN \E v \in {"pass", "fail", "human"} : verdict' = v
       ELSE UNCHANGED verdict
  /\ Go("verdict") /\ UNCHANGED <<cfg, issue, labels, pr, rounds, flagsDue>>
\* WI 6 "On a pass" and "On a fail". The texts name no step for "human": the model runs the gate, as for a pass.
OnVerdict ==
  /\ pc = "verdict"
  /\ IF verdict = "fail"
       THEN /\ rounds' = rounds + 1
            /\ IF rounds' >= 4 THEN Go("escalate") ELSE (Go("fix") \/ Go("escalate"))
       ELSE Go("gate") /\ UNCHANGED rounds
  /\ UNCHANGED <<cfg, issue, labels, pr, verdict, flagsDue>>
Fix == pc = "fix" /\ verdict' = "none" /\ Go("verify")
       /\ UNCHANGED <<cfg, issue, labels, pr, rounds, flagsDue>>
\* WI 7: comment, then the label.
Escalate == pc = "escalate" /\ labels' = labels \cup {"needshuman"} /\ Go("idle")
            /\ UNCHANGED <<cfg, issue, pr, verdict, rounds, flagsDue>>

\* merge-gate.sh up to its decision (MG 85-222). No writes yet.
Gate ==
  /\ pc = "gate"
  /\ IF pr # "open" THEN NoRule("gate says the PR isn't open") /\ UNCHANGED flagsDue   \* MG 85
     ELSE IF ~cfg.milestone /\ OwnerReasons THEN Go("gate_needs_owner") /\ UNCHANGED flagsDue
     ELSE flagsDue' = OwnerReasons /\ Go("gate_merge")
  /\ UNCHANGED <<cfg, issue, labels, pr, verdict, rounds>>
\* MG 216-219: exit 2. The session reports and ends.
GateNeedsOwner == pc = "gate_needs_owner" /\ labels' = labels \cup {"needshuman"} /\ Go("idle")
                  /\ UNCHANGED <<cfg, issue, pr, verdict, rounds, flagsDue>>
\* MG 224. The gate stops if this call fails, so it isn't one of CallsFail's calls.
GateMerge == /\ pc = "gate_merge" /\ pr' = "merged"
             /\ issue' = IF BaseIsDefault THEN "closed" ELSE issue
             /\ Go("gate_unlabel") /\ UNCHANGED <<cfg, labels, verdict, rounds, flagsDue>>
\* MG 227-232: no call here stops the gate, and it prints GATE: MERGED and exits 0 whatever they return.
Failed(next) == CallsFail /\ Go(next) /\ UNCHANGED <<issue, labels>>
GateUnlabel == /\ pc = "gate_unlabel"
               /\ LET next == IF flagsDue THEN "gate_flag" ELSE "gate_close"
                  IN  (labels' = labels \ {"review"} /\ UNCHANGED issue /\ Go(next)) \/ Failed(next)
               /\ UNCHANGED <<cfg, pr, verdict, rounds, flagsDue>>
GateFlag == /\ pc = "gate_flag"
            /\ (labels' = labels \cup {"flagged"} /\ UNCHANGED issue /\ Go("gate_close")) \/ Failed("gate_close")
            /\ UNCHANGED <<cfg, pr, verdict, rounds, flagsDue>>
GateClose == /\ pc = "gate_close"
             /\ \/ (issue' = (IF BaseIsDefault THEN issue ELSE "closed") /\ UNCHANGED labels /\ Go("idle"))
                \/ (~BaseIsDefault /\ Failed("idle"))
             /\ UNCHANGED <<cfg, pr, verdict, rounds, flagsDue>>

\* The owner. No text says who removes factory:needs-human: the model lets the owner do it (agent).
OwnerMerges == /\ pc = "idle" /\ pr = "open" /\ "needshuman" \in labels /\ verdict \in {"pass", "human"}
               /\ pr' = "merged" /\ issue' = IF BaseIsDefault THEN "closed" ELSE issue
               /\ UNCHANGED <<cfg, labels, verdict, rounds, flagsDue, pc, why>>
OwnerAnswers == /\ pc = "idle" /\ issue = "open" /\ "needshuman" \in labels
                /\ labels' = labels \ {"needshuman"} /\ rounds' = 0
                /\ UNCHANGED <<cfg, issue, pr, verdict, flagsDue, pc, why>>

Crash == Crashes /\ pc \notin {"idle", "norule"} /\ Go("idle")
         /\ UNCHANGED <<cfg, issue, labels, pr, verdict, rounds, flagsDue>>

Next == Pick \/ LabelInProgress \/ UnlabelReady \/ Build \/ OpenPR \/ LabelReview \/ UnlabelInProgress
        \/ Verify \/ OnVerdict \/ Fix \/ Escalate \/ Gate \/ GateNeedsOwner \/ GateMerge \/ GateUnlabel
        \/ GateFlag \/ GateClose \/ OwnerMerges \/ OwnerAnswers \/ Crash
Spec == Init /\ [][Next]_vars

\* What must always hold.
HasRule == pc # "norule"       \* every state a session can meet has a next step in the texts
ClosedClean == (issue = "closed" /\ pc = "idle") => labels \cap (Work \cup {"needshuman"}) = {}
\* Sanity: these must be violated, or the model can't reach its ends.
NeverMerged == pr # "merged"
NeverClosedClean == ~(issue = "closed" /\ pc = "idle" /\ labels \cap (Work \cup {"needshuman"}) = {})
=============================================================================
