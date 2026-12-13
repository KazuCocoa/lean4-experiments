import Std

namespace RenmaSpec.Readiness

inductive Check where
  | pass | warn | fail
  deriving DecidableEq, Repr

inductive Level where
  | ready | needsAttention | notReady
  deriving DecidableEq, Repr

/-- Thresholds of the reviewed Renma 0.44.2 quality profile. -/
def level (score : Nat) (checks : List Check) : Level :=
  if checks.contains .fail then .notReady
  else if score < 70 then .notReady
  else if score < 90 then .needsAttention
  else .ready

def LevelSpec (score : Nat) (checks : List Check) : Level → Prop
  | .ready => 90 ≤ score ∧ ∀ c ∈ checks, c ≠ .fail
  | .needsAttention => 70 ≤ score ∧ score < 90 ∧ ∀ c ∈ checks, c ≠ .fail
  | .notReady => score < 70 ∨ Check.fail ∈ checks

theorem level_iff (score : Nat) (checks : List Check) (l : Level) :
    level score checks = l ↔ LevelSpec score checks l := by
  have clean : (∀ c ∈ checks, c ≠ .fail) ↔ Check.fail ∉ checks :=
    ⟨fun h hf => h _ hf rfl, fun h _ hc eq => h (eq ▸ hc)⟩
  cases l <;> by_cases hf : Check.fail ∈ checks <;> by_cases low : score < 70 <;>
    by_cases mid : score < 90 <;> simp [level, LevelSpec, clean, List.contains_iff_mem, *] <;> omega

theorem failing_check_veto (score : Nat) (checks : List Check) (h : Check.fail ∈ checks) :
    level score checks = .notReady := (level_iff ..).mpr (Or.inr h)

end RenmaSpec.Readiness
