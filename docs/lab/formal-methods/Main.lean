
/-! Run the model on scenarios, one a line, to compare it with the real script. See differ.py. -/
open Gate in
def facts (w : List String) : Option Facts :=
  match w with
  | [v, base, auto, risk, prot, ci, lock, check] =>
    let comments : List Comment := match v with
      | "pass" => [⟨.pass, 1⟩] | "fail" => [⟨.fail, 1⟩] | "human" => [⟨.human, 1⟩] | _ => []
    let runs : List Run := match ci with
      | "ok" => [.ended true] | "failed" => [.ended false] | "going" => [.going] | _ => []
    let results : List Line := match check with
      | "noresults" => [] | "testfail" => [.pass "t", .fail "t"] | "testmissing" => [.pass "other"] | _ => [.pass "t"]
    some { isOpen := true, draft := false, upToDate := true, closesIssue := true, rightBase := true,
           intoTrunk := base == "trunk", lockExists := lock == "ok", amendments := 0, lockAddsTests := true,
           locked := ["t"], lockedUnchanged := true, ownsItsTests := true,
           head := 1, comments := comments, samePatch := fun _ => false,
           autoMerge := auto == "on", riskLow := risk == "low", riskHigh := risk == "high",
           protectedTouched := prot == "1", overSize := false,
           ciReadable := true, runs := runs, checkPassed := check != "fail", results := results }
  | _ => none

open Gate in
def refusalName : Refusal → String
  | .notOpen => "notOpen" | .draft => "draft" | .behind => "behind" | .bodyDoesntClose => "bodyDoesntClose"
  | .wrongBase => "wrongBase" | .noLock => "noLock" | .tooManyAmendments => "tooManyAmendments"
  | .lockAddsNoTests => "lockAddsNoTests" | .lockedChanged => "lockedChanged" | .foreignTest => "foreignTest"
  | .noVerdict => "noVerdict" | .verdictFail => "verdictFail" | .ciUnreadable => "ciUnreadable"
  | .ciRunning => "ciRunning" | .ciFailed => "ciFailed" | .checkFailed => "checkFailed"
  | .noResults => "noResults" | .lockedNotPassed _ => "lockedNotPassed" | .lockedNotRun _ => "lockedNotRun"

open Gate in
def reasonName : Reason → String
  | .humanVerdict => "humanVerdict" | .autoMergeOff => "autoMergeOff" | .notRiskLow => "notRiskLow"
  | .riskHigh => "riskHigh" | .protectedPaths => "protectedPaths" | .overSize => "overSize"

open Gate in
def show' : Outcome → String
  | .notReady w => "notReady " ++ ",".intercalate (w.map refusalName)
  | .needsOwner w => "needsOwner " ++ ",".intercalate (w.map reasonName)
  | .merged w => "merged " ++ ",".intercalate (w.map reasonName)

partial def loop (h : IO.FS.Stream) : IO Unit := do
  let line ← h.getLine
  if line.isEmpty then return
  let key := line.trimAscii.toString
  match facts (key.splitOn " ") with
  | some f => IO.println s!"{key}\t{show' (Gate.gate f)}"
  | none => IO.println s!"{key}\tbad scenario"
  loop h

def main : IO Unit := do loop (← IO.getStdin)
