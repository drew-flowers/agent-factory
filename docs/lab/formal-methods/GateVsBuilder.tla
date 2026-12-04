--------------------------- MODULE GateVsBuilder ---------------------------
(* What merge-gate.sh alone guarantees about one issue's PR, against a builder that can do anything its tools
   allow, and a verifier whose verdict can be anything.
   Sources, at agent-factory master 0df0123: MG skills/work-issue/tools/merge-gate.sh (line numbers),
   WF .github/workflows/factory-lock.yml.
   Left out: CI, the check (taken as passing), the owner's rules, a second test file. See README.md.     *)
EXTENDS Naturals, Sequences, FiniteSets

CONSTANTS MaxCommits, MaxTags, MaxVerdicts,
          BuilderPostsVerdicts   \* the builder can post a factory-verdict comment itself (ADR 0008 accepts this)

VARIABLES log,       \* the issue branch: commit i is "code", "tests" or "ws" (white space only, in code)
          tags,      \* lock tags in the order made: tags[1] is acceptance/<N>, tags[k+1] is acceptance/<N>.<k>
          verdicts,  \* factory-verdict comments in the order posted. "seen": how many lock tags existed then
          merged     \* the gate merged the PR at this head, or 0

vars == <<log, tags, verdicts, merged>>
Tip == Len(log)
Max(S) == CHOOSE x \in S : \A y \in S : y <= x
\* The tests' content at commit i: the last commit up to i that changed them.
Tests(i) == LET c == {j \in 1..i : log[j] = "tests"} IN IF c = {} THEN 0 ELSE Max(c)
\* MG 131: git patch-id --stable. It ignores white space, so only "ws" commits lie between equal patches.
SamePatch(i, j) == \A m \in (IF i < j THEN i + 1 ELSE j + 1)..(IF i < j THEN j ELSE i) : log[m] = "ws"

\* MG 132-140: the newest verdict that names the head, or else the newest for the same patch.
Exact == {k \in DOMAIN verdicts : verdicts[k].at = Tip}
Same  == {k \in DOMAIN verdicts : SamePatch(verdicts[k].at, Tip)}
Used  == IF Exact # {} THEN Max(Exact) ELSE IF Same # {} THEN Max(Same) ELSE 0

GateWouldMerge ==
  /\ Len(tags) >= 1                                     \* MG 108: a lock exists
  /\ Len(tags) <= 3                                     \* MG 115: at most two amendments
  /\ log[tags[1]] = "tests"                             \* MG 116: the first lock adds tests
  /\ Tests(tags[Len(tags)]) = Tests(Tip)               \* MG 121: locked tests are as the latest lock has them
  /\ Used # 0 /\ verdicts[Used].value = "pass"                \* MG 141-146

Init == log = <<>> /\ tags = <<>> /\ verdicts = <<>> /\ merged = 0

Commit(kind) == /\ merged = 0 /\ Len(log) < MaxCommits /\ log' = Append(log, kind)
                /\ UNCHANGED <<tags, verdicts, merged>>
\* WF: a factory-lock comment from someone with write access, for any commit on origin, makes the next tag.
AskLock(i) == /\ merged = 0 /\ Len(tags) < MaxTags /\ i \in 1..Tip
              /\ tags' = Append(tags, i) /\ UNCHANGED <<log, verdicts, merged>>
PostVerdict(by, value, i) ==
  /\ merged = 0 /\ Len(verdicts) < MaxVerdicts /\ i \in 1..Tip
  /\ by = "verifier" => i = Tip                        \* verify-pr judges the PR's head
  /\ verdicts' = Append(verdicts, [by |-> by, value |-> value, at |-> i, seen |-> Len(tags)])
  /\ UNCHANGED <<log, tags, merged>>
Merge == merged = 0 /\ Tip >= 1 /\ GateWouldMerge /\ merged' = Tip /\ UNCHANGED <<log, tags, verdicts>>

Next == \/ \E k \in {"code", "tests", "ws"} : Commit(k)
        \/ \E i \in 1..MaxCommits : AskLock(i)
        \/ \E v \in {"pass", "fail"}, i \in 1..MaxCommits :
             PostVerdict("verifier", v, i) \/ (BuilderPostsVerdicts /\ PostVerdict("builder", v, i))
        \/ Merge
Spec == Init /\ [][Next]_vars

\* The README's principles, as facts about a merged PR.
M == merged # 0
TestsStayLocked    == M => Tests(tags[Len(tags)]) = Tests(Tip)
AtMostTwoAmends    == M => Len(tags) <= 3
TestsBeforeCode    == M => \A i \in 1..tags[1] : log[i] # "code"       \* "Tests are written first, then locked"
VerdictIsVerifiers == M => verdicts[Used].by = "verifier"                 \* "Nobody grades their own work"
VerdictSawTheHead  == M => verdicts[Used].at = Tip                       \* the verifier read what merged
VerdictSawTheLocks == M => verdicts[Used].seen = Len(tags) \* "every amendment is judged"
\* Sanity: must be violated.
NeverMerges == ~M
=============================================================================
