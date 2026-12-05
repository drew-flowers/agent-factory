/-!
The decision of `merge-gate.sh`, as a function of the facts the script reads, and what follows from it.
Source: agent-factory master 0df0123, skills/work-issue/tools/merge-gate.sh. "MG n" names its line n.
Left out: the checks that the gate is the trunk's copy (MG 21-67), and the branch-name rule (MG 90-92).
-/
namespace Gate

abbrev Sha := Nat
abbrev Path := String

inductive Verdict | pass | fail | human
  deriving DecidableEq, Repr

/-- A `factory-verdict:` comment on the PR (MG 132). -/
structure Comment where
  verdict : Verdict
  sha : Sha
  deriving DecidableEq, Repr

/-- A line of the check's results file (MG 191-199). -/
inductive Line | pass (p : Path) | fail (p : Path)
  deriving DecidableEq, Repr

/-- A CI run on the head (MG 155-164). `ended true`: success, neutral or skipped. -/
inductive Run | going | ended (ok : Bool)
  deriving DecidableEq, Repr

structure Facts where
  isOpen : Bool                  -- MG 85
  draft : Bool                   -- MG 86
  upToDate : Bool                -- MG 88: the base is an ancestor of the head
  closesIssue : Bool             -- MG 94
  rightBase : Bool               -- MG 98
  intoTrunk : Bool               -- the PR's base is the trunk, not a milestone branch
  lockExists : Bool              -- MG 108
  amendments : Nat               -- MG 115
  lockAddsTests : Bool           -- MG 116
  locked : List Path             -- MG 117, with ACCEPTANCE_TESTS applied (MG 194)
  lockedUnchanged : Bool         -- MG 121
  ownsItsTests : Bool            -- MG 124
  head : Sha
  comments : List Comment        -- oldest first
  samePatch : Sha → Bool         -- MG 131: this commit's patch-id equals the head's
  autoMerge : Bool               -- MG 148
  riskLow : Bool                 -- MG 149
  riskHigh : Bool                -- MG 150
  protectedTouched : Bool        -- MG 171
  overSize : Bool                -- MG 173
  ciReadable : Bool              -- MG 155, 166
  runs : List Run
  checkPassed : Bool             -- MG 183
  results : List Line

inductive Refusal
  | notOpen | draft | behind | bodyDoesntClose | wrongBase
  | noLock | tooManyAmendments | lockAddsNoTests | lockedChanged | foreignTest
  | noVerdict | verdictFail | ciUnreadable | ciRunning | ciFailed
  | checkFailed | noResults | lockedNotPassed (p : Path) | lockedNotRun (p : Path)
  deriving DecidableEq, Repr

inductive Reason | humanVerdict | autoMergeOff | notRiskLow | riskHigh | protectedPaths | overSize
  deriving DecidableEq, Repr

inductive Outcome
  | notReady (why : List Refusal)     -- exit 1
  | needsOwner (why : List Reason)    -- exit 2
  | merged (flags : List Reason)      -- exit 0
  deriving DecidableEq, Repr

/-- MG 133-140: the newest verdict that names the head, or else the newest whose patch is the head's. -/
def usedVerdict (f : Facts) : Option Verdict :=
  match (f.comments.filter (·.sha == f.head)).getLast? with
  | some c => some c.verdict
  | none => ((f.comments.filter (fun c => f.samePatch c.sha)).getLast?).map (·.verdict)

def need (ok : Bool) (r : α) : List α := if ok then [] else [r]

def lockRefusals (f : Facts) : List Refusal :=
  if f.lockExists then
    need (f.amendments ≤ 2) .tooManyAmendments ++ need f.lockAddsTests .lockAddsNoTests
      ++ need f.lockedUnchanged .lockedChanged ++ need f.ownsItsTests .foreignTest
  else [.noLock]

def verdictRefusals (f : Facts) : List Refusal :=
  match usedVerdict f with
  | some .pass | some .human => []
  | none => [.noVerdict]
  | some .fail => [.verdictFail]

def runRefusal : Run → Option Refusal
  | .going => some .ciRunning
  | .ended true => none
  | .ended false => some .ciFailed

def ciRefusals (f : Facts) : List Refusal :=
  if f.ciReadable then f.runs.filterMap runRefusal else [.ciUnreadable]

/-- MG 197-198: a fail line beats a pass line. -/
def resultRefusal (rs : List Line) (p : Path) : Option Refusal :=
  if rs.contains (.fail p) then some (.lockedNotPassed p)
  else if rs.contains (.pass p) then none else some (.lockedNotRun p)

/-- MG 85-167: what the gate reads before it runs the check. -/
def early (f : Facts) : List Refusal :=
  need f.isOpen .notOpen ++ need (!f.draft) .draft ++ need f.upToDate .behind
    ++ need f.closesIssue .bodyDoesntClose ++ need f.rightBase .wrongBase
    ++ lockRefusals f ++ verdictRefusals f ++ ciRefusals f

/-- MG 176-206: the check runs only if nothing refused so far. -/
def late (f : Facts) : List Refusal :=
  if !f.checkPassed then [.checkFailed]
  else if f.results.isEmpty then [.noResults]
  else f.locked.filterMap (resultRefusal f.results)

def refusals (f : Facts) : List Refusal := if (early f).isEmpty then late f else early f

/-- MG 143-150, 170-173. -/
def reasons (f : Facts) : List Reason :=
  need (usedVerdict f != some .human) .humanVerdict ++ need (!f.intoTrunk || f.autoMerge) .autoMergeOff
    ++ need f.riskLow .notRiskLow ++ need (!f.riskHigh) .riskHigh
    ++ need (!f.protectedTouched) .protectedPaths ++ need (!f.overSize) .overSize

/-- MG 208-233. -/
def gate (f : Facts) : Outcome :=
  if (refusals f).isEmpty then
    if f.intoTrunk && !(reasons f).isEmpty then .needsOwner (reasons f) else .merged (reasons f)
  else .notReady (refusals f)

/-! ## What follows -/

@[simp] theorem need_nil {ok : Bool} {r : α} : need ok r = [] ↔ ok = true := by
  cases ok <;> simp [need]

theorem refusals_nil {f : Facts} (h : refusals f = []) : early f = [] ∧ late f = [] := by
  unfold refusals at h
  split at h
  · rename_i he; exact ⟨by simpa using he, h⟩
  · rename_i he; rw [h] at he; simp at he

theorem merged_refuses_nothing {f : Facts} {fl : List Reason} (h : gate f = .merged fl) : refusals f = [] := by
  unfold gate at h
  split at h
  · rename_i hr; simpa using hr
  · cases h

/-- The results rule, for a results file and a lock of any length:
    nothing is refused exactly when every locked test has a pass line and no fail line. -/
theorem results_rule (rs : List Line) (locked : List Path) :
    locked.filterMap (resultRefusal rs) = [] ↔ ∀ p ∈ locked, Line.pass p ∈ rs ∧ Line.fail p ∉ rs := by
  simp only [List.filterMap_eq_nil_iff, resultRefusal]
  constructor
  · intro h p hp
    have hx := h p hp
    clear h
    by_cases hf : Line.fail p ∈ rs <;> by_cases hpas : Line.pass p ∈ rs <;> simp_all
  · intro h p hp
    have ⟨h1, h2⟩ := h p hp
    simp_all

/-- A fail line refuses its locked test, wherever the line is and however many pass lines there are. -/
theorem fail_beats_pass (rs : List Line) (locked : List Path) (p : Path)
    (hp : p ∈ locked) (hf : Line.fail p ∈ rs) : locked.filterMap (resultRefusal rs) ≠ [] := by
  intro h
  exact ((results_rule rs locked).mp h p hp).2 hf

/-- CI, for any number of runs: nothing is refused exactly when every run ended well. No runs pass. -/
theorem ci_rule (runs : List Run) : runs.filterMap runRefusal = [] ↔ ∀ r ∈ runs, r = Run.ended true := by
  simp only [List.filterMap_eq_nil_iff]
  constructor
  · intro h r hr
    have := h r hr
    cases r with
    | going => simp [runRefusal] at this
    | ended ok => cases ok <;> simp_all [runRefusal]
  · intro h r hr
    rw [h r hr]; rfl

/-- No unproven pass: whatever the gate merges has all of this. -/
theorem merged_is_proven {f : Facts} {fl : List Reason} (h : gate f = .merged fl) :
    f.isOpen = true ∧ f.draft = false ∧ f.upToDate = true
    ∧ f.lockExists = true ∧ f.amendments ≤ 2 ∧ f.lockAddsTests = true
    ∧ f.lockedUnchanged = true ∧ f.ownsItsTests = true
    ∧ (usedVerdict f = some .pass ∨ usedVerdict f = some .human)
    ∧ f.ciReadable = true ∧ (∀ r ∈ f.runs, r = Run.ended true)
    ∧ f.checkPassed = true ∧ f.results ≠ []
    ∧ ∀ p ∈ f.locked, Line.pass p ∈ f.results ∧ Line.fail p ∉ f.results := by
  have ⟨he, hl⟩ := refusals_nil (merged_refuses_nothing h)
  simp only [early, List.append_eq_nil_iff, need_nil] at he
  obtain ⟨⟨⟨⟨⟨⟨⟨h1, h2⟩, h3⟩, _⟩, _⟩, hlock⟩, hv⟩, hci⟩ := he
  have hlock' : f.lockExists = true ∧ f.amendments ≤ 2 ∧ f.lockAddsTests = true
      ∧ f.lockedUnchanged = true ∧ f.ownsItsTests = true := by
    unfold lockRefusals at hlock
    split at hlock
    · rename_i hx
      simp only [List.append_eq_nil_iff, need_nil, decide_eq_true_eq] at hlock
      exact ⟨hx, hlock.1.1.1, hlock.1.1.2, hlock.1.2, hlock.2⟩
    · cases hlock
  have hv' : usedVerdict f = some .pass ∨ usedVerdict f = some .human := by
    unfold verdictRefusals at hv
    split at hv <;> simp_all
  have hci' : f.ciReadable = true ∧ ∀ r ∈ f.runs, r = Run.ended true := by
    unfold ciRefusals at hci
    split at hci
    · rename_i hx; exact ⟨hx, (ci_rule f.runs).mp hci⟩
    · cases hci
  have hl' : f.checkPassed = true ∧ f.results ≠ []
      ∧ ∀ p ∈ f.locked, Line.pass p ∈ f.results ∧ Line.fail p ∉ f.results := by
    unfold late at hl
    split at hl
    · cases hl
    · rename_i hx
      split at hl
      · cases hl
      · rename_i hy
        exact ⟨by simpa using hx, by simpa using hy, (results_rule f.results f.locked).mp hl⟩
  simp at h2
  exact ⟨h1, h2, h3, hlock'.1, hlock'.2.1, hlock'.2.2.1, hlock'.2.2.2.1, hlock'.2.2.2.2, hv',
    hci'.1, hci'.2, hl'.1, hl'.2.1, hl'.2.2⟩

/-- A PR into a milestone branch never waits for the owner. -/
theorem milestone_never_waits {f : Facts} (h : f.intoTrunk = false) (w : List Reason) :
    gate f ≠ .needsOwner w := by
  unfold gate
  split
  · simp [h]
  · intro hc; cases hc

/-- Into the trunk, one reason for the owner is enough to stop the merge. -/
theorem trunk_reason_stops_merge {f : Facts} (h : f.intoTrunk = true) (hr : reasons f ≠ [])
    (fl : List Reason) : gate f ≠ .merged fl := by
  unfold gate
  split
  · simp [h, hr]
  · intro hc; cases hc

/-- A merge loses no reason: the flags are every reason the owner would have been asked about. -/
theorem flags_are_all_reasons {f : Facts} {fl : List Reason} (h : gate f = .merged fl) : fl = reasons f := by
  unfold gate at h
  split at h
  · split at h
    · cases h
    · injection h with h; exact h.symm
  · cases h

/-- With AUTO_MERGE off, nothing merges into the trunk. -/
theorem auto_merge_off_stops_trunk {f : Facts} (h : f.intoTrunk = true) (ha : f.autoMerge = false)
    (fl : List Reason) : gate f ≠ .merged fl := by
  apply trunk_reason_stops_merge h
  simp [reasons, h, ha, need]

/-- If the newest verdict that names the head is a fail, the gate refuses, whatever else was posted. -/
theorem newest_fail_on_head_refuses {f : Facts} {c : Comment}
    (h : (f.comments.filter (·.sha == f.head)).getLast? = some c) (hc : c.verdict = .fail) :
    ∃ why, gate f = .notReady why := by
  have hu : usedVerdict f = some .fail := by simp [usedVerdict, h, hc]
  have he : early f ≠ [] := by
    simp [early, verdictRefusals, hu]
  refine ⟨refusals f, ?_⟩
  have : refusals f ≠ [] := by
    unfold refusals
    split
    · rename_i hx; simp at hx; exact absurd hx he
    · exact he
  simp [gate, this]

/-! ## The verdict and the head

Does the verdict the gate uses always name the commit it merges? Only under an assumption about `samePatch`. -/

/-- If equal patches meant equal commits, the verdict the gate uses would always name the head. -/
theorem verdict_names_head_if_patches_are_commits {f : Facts}
    (hp : ∀ s, f.samePatch s = true → s = f.head) {v : Verdict} (h : usedVerdict f = some v) :
    ∃ c ∈ f.comments, c.sha = f.head ∧ c.verdict = v := by
  unfold usedVerdict at h
  split at h
  · rename_i c hc
    have hm := List.mem_of_getLast? hc
    simp only [List.mem_filter, beq_iff_eq] at hm
    exact ⟨c, hm.1, hm.2, by simpa using h⟩
  · simp only [Option.map_eq_some_iff] at h
    obtain ⟨c, hc, hv⟩ := h
    have hm := List.mem_of_getLast? hc
    simp only [List.mem_filter] at hm
    exact ⟨c, hm.1, hp c.sha hm.2, hv⟩

/-- A PR the gate merges into a milestone branch with every other fact in order. -/
def ready (head : Sha) (comments : List Comment) (samePatch : Sha → Bool) : Facts :=
  { isOpen := true, draft := false, upToDate := true, closesIssue := true, rightBase := true,
    intoTrunk := false, lockExists := true, amendments := 0, lockAddsTests := true,
    locked := ["t"], lockedUnchanged := true, ownsItsTests := true,
    head := head, comments := comments, samePatch := samePatch,
    autoMerge := false, riskLow := true, riskHigh := false, protectedTouched := false, overSize := false,
    ciReadable := true, runs := [], checkPassed := true, results := [.pass "t"] }

/-- Without that assumption it fails: the gate merges commit 2 on a verdict that names only commit 1. -/
theorem verdict_can_name_another_commit :
    ∃ f fl, gate f = .merged fl ∧ ∀ c ∈ f.comments, c.sha ≠ f.head :=
  ⟨ready 2 [⟨.pass, 1⟩] (fun _ => true), [], by decide, by decide⟩

end Gate
