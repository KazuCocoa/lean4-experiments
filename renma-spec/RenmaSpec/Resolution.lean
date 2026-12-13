import Std

namespace RenmaSpec

/-- Only the two catalog fields used for file identity at this stage. -/
structure Entry where
  id : String
  sourcePath : String
  deriving DecidableEq, Repr

def pathKey (raw : String) : String :=
  let path := raw.replace "\\" "/"
  if path.startsWith "./" then path.drop 2 else path

/-- Evidence that a particular file is a candidate for a declared target. -/
def Candidate (entries : List Entry) (target path : String) : Prop :=
  ∃ e ∈ entries, (e.id = target ∨ pathKey e.sourcePath = pathKey target) ∧
    pathKey e.sourcePath = path

def UniqueTarget (entries : List Entry) (target path : String) : Prop :=
  Candidate entries target path ∧ ∀ p, Candidate entries target p → p = path

private def matchingPaths (entries : List Entry) (target : String) : List String :=
  (entries.filter fun e => e.id == target || pathKey e.sourcePath == pathKey target).map
    fun e => pathKey e.sourcePath

private theorem mem_matchingPaths {es : List Entry} {t p : String} :
    p ∈ matchingPaths es t ↔ Candidate es t p := by
  simp [matchingPaths, Candidate, and_assoc]

/-- A nonempty list names one file precisely when every remaining path agrees. -/
private def onePath : List String → Option String
  | [] => none
  | p :: ps => if ps.all (· == p) then some p else none

private theorem onePath_spec (xs : List String) (p : String) :
    onePath xs = some p ↔ p ∈ xs ∧ ∀ q ∈ xs, q = p := by
  cases xs with
  | nil => simp [onePath]
  | cons head tail =>
    constructor
    · intro h
      simp only [onePath] at h
      split at h
      next all =>
        cases h
        exact ⟨List.mem_cons_self _ _, fun q hq => (List.mem_cons.mp hq).elim id
          (fun ht => beq_iff_eq.mp (List.all_eq_true.mp all q ht))⟩
      next => contradiction
    · rintro ⟨_, agree⟩
      have hp := agree head (List.mem_cons_self _ _)
      subst p
      have ht : tail.all (· == head) = true := List.all_eq_true.mpr
        (fun q hq => beq_iff_eq.mpr (agree q (List.mem_cons_of_mem _ hq)))
      simp [onePath, ht]

/-- Executable output. Both missing and ambiguous identity produce none. -/
def resolve (es : List Entry) (target : String) : Option String :=
  onePath (matchingPaths es target)

/-- Soundness and completeness for arbitrary finite catalogs, including duplicate rows. -/
theorem resolve_iff_unique (es : List Entry) (target path : String) :
    resolve es target = some path ↔ UniqueTarget es target path := by
  simp only [resolve, onePath_spec, mem_matchingPaths, UniqueTarget]

theorem reject_distinct_candidates {es : List Entry} {t a b : String}
    (ha : Candidate es t a) (hb : Candidate es t b) (different : a ≠ b) :
    resolve es t = none := by
  cases h : resolve es t with
  | none => rfl
  | some p =>
    have unique := ((resolve_iff_unique es t p).mp h).2
    exact False.elim (different ((unique a ha).trans (unique b hb).symm))

/-- Ordering can change the representative row but cannot change this projection. -/
theorem resolve_perm {xs ys : List Entry} (perm : xs.Perm ys) (t : String) :
    resolve xs t = resolve ys t := by
  have same (p : String) : (resolve xs t = some p) ↔ (resolve ys t = some p) := by
    simp only [resolve_iff_unique, UniqueTarget, Candidate, perm.mem_iff]
  cases hx : resolve xs t with
  | some p => exact ((same p).mp hx).symm
  | none =>
    cases hy : resolve ys t with
    | none => rfl
    | some p => have := (same p).mpr hy; simp_all

end RenmaSpec
