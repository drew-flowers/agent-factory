`Crashes=FALSE CallsFail=FALSE`: 1508 states generated, 1319 distinct states found, 0 states left on queue.

| # | invariant | why | issue | labels | pr | states | settings that reach it |
|---|---|---|---|---|---|---|---|
| 1 | ClosedClean | "" | "closed" | {"review", "needshuman"} | "merged" | 28 | trunk is default |
| 2 | HasRule | "gate says the PR isn't open" | "open" | {"review"} | "merged" | 7 | trunk isn't default |

1. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → UnlabelInProgress → Verify → OnVerdict → Gate → GateNeedsOwner → OwnerMerges
2. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → UnlabelInProgress → Verify → OnVerdict → Gate → GateNeedsOwner → OwnerMerges → OwnerAnswers → Pick → Verify → OnVerdict → Gate

`Crashes=FALSE CallsFail=TRUE`: 2704 states generated, 2515 distinct states found, 0 states left on queue.

| # | invariant | why | issue | labels | pr | states | settings that reach it |
|---|---|---|---|---|---|---|---|
| 1 | ClosedClean | "" | "closed" | {"review", "needshuman"} | "merged" | 28 | trunk is default |
| 2 | ClosedClean | "" | "closed" | {"review"} | "merged" | 72 | milestone, trunk is default, trunk isn't default |
| 3 | HasRule | "open, no work label" | "open" | {} | "merged" | 68 | milestone, trunk isn't default |
| 4 | ClosedClean | "" | "closed" | {"review", "flagged"} | "merged" | 48 | milestone |
| 5 | HasRule | "open, no work label" | "open" | {"flagged"} | "merged" | 48 | milestone |
| 6 | HasRule | "gate says the PR isn't open" | "open" | {"review"} | "merged" | 75 | milestone, trunk isn't default |
| 7 | HasRule | "gate says the PR isn't open" | "open" | {"review", "flagged"} | "merged" | 48 | milestone |

1. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → UnlabelInProgress → Verify → OnVerdict → Gate → GateNeedsOwner → OwnerMerges
2. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → UnlabelInProgress → Verify → OnVerdict → Gate → GateMerge → GateUnlabel → GateClose
3. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → UnlabelInProgress → Verify → OnVerdict → Gate → GateMerge → GateUnlabel → GateClose → Pick
4. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → UnlabelInProgress → Verify → OnVerdict → Gate → GateMerge → GateUnlabel → GateFlag → GateClose
5. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → UnlabelInProgress → Verify → OnVerdict → Gate → GateMerge → GateUnlabel → GateFlag → GateClose → Pick
6. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → UnlabelInProgress → Verify → OnVerdict → Gate → GateNeedsOwner → OwnerMerges → OwnerAnswers → Pick → Verify → OnVerdict → Gate
7. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → UnlabelInProgress → Verify → OnVerdict → Gate → GateMerge → GateUnlabel → GateFlag → GateClose → Pick → Verify → OnVerdict → Gate

`Crashes=TRUE CallsFail=FALSE`: 58974 states generated, 38050 distinct states found, 239 states left on queue.

| # | invariant | why | issue | labels | pr | states | settings that reach it |
|---|---|---|---|---|---|---|---|
| 1 | ClosedClean | "" | "closed" | {"review", "needshuman"} | "merged" | 252 | trunk is default |
| 2 | ClosedClean | "" | "closed" | {"review"} | "merged" | 36 | trunk is default |
| 3 | ClosedClean | "" | "closed" | {"inprogress", "review", "needshuman"} | "merged" | 245 | trunk is default |
| 4 | ClosedClean | "" | "closed" | {"inprogress", "review"} | "merged" | 35 | trunk is default |
| 5 | HasRule | "open, no work label" | "open" | {} | "merged" | 595 | milestone, trunk isn't default |
| 6 | ClosedClean | "" | "closed" | {"inprogress"} | "merged" | 210 | milestone, trunk is default, trunk isn't default |
| 7 | HasRule | "in-progress, PR merged" | "open" | {"inprogress"} | "merged" | 595 | milestone, trunk isn't default |
| 8 | HasRule | "open, no work label" | "open" | {"flagged"} | "merged" | 420 | milestone |
| 9 | ClosedClean | "" | "closed" | {"inprogress", "flagged"} | "merged" | 420 | milestone |
| 10 | HasRule | "gate says the PR isn't open" | "open" | {"review"} | "merged" | 590 | milestone, trunk isn't default |
| 11 | HasRule | "in-progress, PR merged" | "open" | {"inprogress", "flagged"} | "merged" | 411 | milestone |
| 12 | HasRule | "gate says the PR isn't open" | "open" | {"inprogress", "review"} | "merged" | 585 | milestone, trunk isn't default |

1. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → UnlabelInProgress → Verify → OnVerdict → Gate → GateNeedsOwner → OwnerMerges
2. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → UnlabelInProgress → Verify → OnVerdict → Gate → GateMerge → Crash
3. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → Crash → Pick → Verify → OnVerdict → Gate → GateNeedsOwner → OwnerMerges
4. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → Crash → Pick → Verify → OnVerdict → Gate → GateMerge → Crash
5. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → UnlabelInProgress → Verify → OnVerdict → Gate → GateMerge → GateUnlabel → Crash → Pick
6. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → Crash → Pick → Verify → OnVerdict → Gate → GateMerge → GateUnlabel → GateClose
7. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → Crash → Pick → Verify → OnVerdict → Gate → GateMerge → GateUnlabel → Crash → Pick
8. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → UnlabelInProgress → Verify → OnVerdict → Gate → GateMerge → GateUnlabel → GateFlag → Crash → Pick
9. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → Crash → Pick → Verify → OnVerdict → Gate → GateMerge → GateUnlabel → GateFlag → GateClose
10. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → UnlabelInProgress → Verify → OnVerdict → Gate → GateMerge → Crash → Pick → Verify → OnVerdict → Gate
11. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → Crash → Pick → Verify → OnVerdict → Gate → GateMerge → GateUnlabel → GateFlag → Crash → Pick
12. Pick → LabelInProgress → UnlabelReady → Build → OpenPR → LabelReview → Crash → Pick → Verify → OnVerdict → Gate → GateMerge → Crash → Pick → Verify → OnVerdict → Gate

