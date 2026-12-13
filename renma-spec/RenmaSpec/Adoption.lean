import Std

namespace RenmaSpec.Discovery

inductive Adoption where
  | notAdopted | partialUse | incomplete | adopted
  deriving DecidableEq, Repr

inductive Coverage where
  | notEvaluated | descriptive | authoritative
  deriving DecidableEq, Repr

/-- A flag is the result of effective publication for one visible Skill. -/
def adoption (opted metadata : Bool) (flags : List Bool) : Adoption :=
  if opted then
    if flags.contains true then .adopted else .incomplete
  else if metadata then .partialUse else .notAdopted

def AdoptionSpec (opted metadata : Bool) (flags : List Bool) : Adoption → Prop
  | .notAdopted => opted = false ∧ metadata = false
  | .partialUse => opted = false ∧ metadata = true
  | .incomplete => opted = true ∧ true ∉ flags
  | .adopted => opted = true ∧ true ∈ flags

theorem adoption_iff (opted metadata : Bool) (flags : List Bool) (state : Adoption) :
    adoption opted metadata flags = state ↔ AdoptionSpec opted metadata flags state := by
  cases opted <;> cases metadata <;> cases state <;> by_cases h : true ∈ flags <;>
    simp [adoption, AdoptionSpec, List.contains_iff_mem, h]

def coverage (opted metadata : Bool) (flags : List Bool) : Coverage :=
  match adoption opted metadata flags with
  | .adopted => .authoritative
  | .partialUse => if flags.contains true then .descriptive else .notEvaluated
  | _ => .notEvaluated

theorem authoritative_iff (opted metadata : Bool) (flags : List Bool) :
    coverage opted metadata flags = .authoritative ↔ opted = true ∧ true ∈ flags := by
  cases opted <;> cases metadata <;> by_cases h : true ∈ flags <;>
    simp [coverage, adoption, List.contains_iff_mem, h]

theorem descriptive_iff (opted metadata : Bool) (flags : List Bool) :
    coverage opted metadata flags = .descriptive ↔
      opted = false ∧ metadata = true ∧ true ∈ flags := by
  cases opted <;> cases metadata <;> by_cases h : true ∈ flags <;>
    simp [coverage, adoption, List.contains_iff_mem, h]

end RenmaSpec.Discovery
