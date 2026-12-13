import Std

namespace RenmaSpec.Eligibility

inductive Status where
  | experimental | stable | suspended | revoked | deprecated | archived
  deriving DecidableEq, Repr

/-- The input is normalized metadata. An omitted declaration is a distinct case. -/
def usable : Option Status → Bool
  | some .suspended | some .revoked | some .deprecated | some .archived => false
  | _ => true

def Usable (status : Option Status) : Prop :=
  status = none ∨ status = some .experimental ∨ status = some .stable

theorem usable_iff (s : Option Status) : usable s = true ↔ Usable s := by
  cases s with
  | none => simp [usable, Usable]
  | some s => cases s <;> simp [usable, Usable]

/-- Count all catalog entries, including assets outside the Skill inventory. -/
def uniqueId (ids : List String) (id : String) : Bool := ids.count id == 1

/-- Focus any occurrence in the catalog. Another occurrence on either side is a collision. -/
theorem unique_at_iff (before after : List String) (id : String) :
    uniqueId (before ++ id :: after) id = true ↔ id ∉ before ∧ id ∉ after := by
  simp [uniqueId, List.count_append, ← List.count_eq_zero]
  omega

def flagged (ids : List String) (id : String) : Bool := decide (1 < ids.count id)

theorem flagged_at_iff (before after : List String) (id : String) :
    flagged (before ++ id :: after) id = true ↔ id ∈ before ∨ id ∈ after := by
  simp only [flagged, decide_eq_true_eq, List.count_append, List.count_cons_self]
  rw [← List.count_pos_iff, ← List.count_pos_iff]
  omega

inductive Marker where
  | absent | unsupported | invalid | ambiguous | valid
  deriving DecidableEq, Repr

def routeEligible (valid : Bool) (s : Option Status) (ids : List String) (id : String) : Bool :=
  valid && usable s && uniqueId ids id

def published (marker : Marker) (valid : Bool) (s : Option Status) (ids : List String)
    (id : String) : Bool :=
  marker == .valid && routeEligible valid s ids id

theorem route_iff (v : Bool) (s : Option Status) (before after : List String) (id : String) :
    routeEligible v s (before ++ id :: after) id = true ↔
      v = true ∧ Usable s ∧ id ∉ before ∧ id ∉ after := by
  simp [routeEligible, usable_iff, unique_at_iff, and_assoc]

theorem published_iff (m : Marker) (v : Bool) (s : Option Status)
    (before after : List String) (id : String) :
    published m v s (before ++ id :: after) id = true ↔
      m = .valid ∧ v = true ∧ Usable s ∧ id ∉ before ∧ id ∉ after := by
  simp [published, route_iff]

end RenmaSpec.Eligibility
