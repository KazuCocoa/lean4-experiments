import Std

namespace RenmaSpec.Composition

/-- Endpoints are opaque identities of resolved files. -/
structure Edge where
  src : String
  dst : String
  optional : Bool
  deriving Repr

def Linked (edges : List Edge) (a b : String) : Prop :=
  ∃ e ∈ edges, e.src = a ∧ e.dst = b

inductive Reaches (edges : List Edge) (root : String) : String → Prop where
  | start : Reaches edges root root
  | step : Reaches edges root a → Linked edges a b → Reaches edges root b

private def enabled (es : List Edge) (seen : List String) (v : String) : Bool :=
  es.any fun e => seen.contains e.src && e.dst == v

private theorem enabled_iff {es seen v} :
    enabled es seen v = true ↔ ∃ u ∈ seen, Linked es u v := by
  simp only [enabled, List.any_eq_true, Bool.and_eq_true, List.contains_iff_mem, beq_iff_eq]
  constructor
  · rintro ⟨e, he, hs, hd⟩
    exact ⟨e.src, hs, e, he, rfl, hd⟩
  · rintro ⟨_, hu, e, he, rfl, hd⟩
    exact ⟨e, he, hu, hd⟩

private def saturate (es : List Edge) (seen pending : List String) : List String :=
  match _found : pending.find? (enabled es seen) with
  | none => seen
  | some v => saturate es (v :: seen) (pending.erase v)
termination_by pending.length
decreasing_by
  have hv := List.mem_of_find?_eq_some _found
  rw [List.length_erase_of_mem hv]
  have := List.length_pos_of_mem hv
  omega

private theorem saturate_spec (es : List Edge) (root : String) (seen pending : List String)
    (start : root ∈ seen)
    (sound : ∀ u ∈ seen, Reaches es root u)
    (cover : ∀ u, Reaches es root u → u ∈ seen ∨ u ∈ pending) :
    ∀ u, u ∈ saturate es seen pending ↔ Reaches es root u := by
  unfold saturate
  split
  next h =>
    intro u
    refine ⟨sound u, ?_⟩
    intro reach
    induction reach with
    | start => exact start
    | @step a b _ edge ih =>
      apply (cover b (.step (sound a ih) edge)).resolve_right
      intro hb
      have no := List.find?_eq_none.mp h b hb
      have yes := enabled_iff.mpr (show ∃ u ∈ seen, Linked es u b from ⟨a, ih, edge⟩)
      simp_all
  next v h =>
    have hv := List.mem_of_find?_eq_some h
    obtain ⟨a, ha, edge⟩ := enabled_iff.mp (List.find?_some h)
    apply saturate_spec es root (v :: seen) (pending.erase v)
    · exact List.mem_cons_of_mem _ start
    · intro u hu
      rcases List.mem_cons.mp hu with rfl | old
      · exact .step (sound a ha) edge
      · exact sound u old
    · intro u hu
      by_cases eq : u = v
      · exact Or.inl (List.mem_cons.mpr (.inl eq))
      · rcases cover u hu with old | todo
        · exact .inl (List.mem_cons_of_mem _ old)
        · exact .inr ((List.mem_erase_of_ne eq).mpr todo)
termination_by pending.length
decreasing_by
  rw [List.length_erase_of_mem hv]
  have := List.length_pos_of_mem hv
  omega

def closure (es : List Edge) (root : String) : List String :=
  saturate es [root] (es.map Edge.dst)

theorem mem_closure (es : List Edge) (root u : String) :
    u ∈ closure es root ↔ Reaches es root u := by
  apply saturate_spec
  · simp
  · intro a h
    obtain rfl : a = root := by simpa using h
    exact .start
  · intro a h
    cases h with
    | start => simp
    | step _ link =>
      obtain ⟨e, he, _, hd⟩ := link
      exact .inr (List.mem_map.mpr ⟨e, he, hd⟩)

def requiredEdges (es : List Edge) : List Edge := es.filter (!·.optional)

inductive Membership where
  | required | optional
  deriving DecidableEq, Repr

/-- The root is reported separately. A required route wins across alternatives. -/
def membership (es : List Edge) (root u : String) : Option Membership :=
  if u = root then none
  else if u ∈ closure (requiredEdges es) root then some .required
  else if u ∈ closure es root then some .optional else none

theorem required_iff (es : List Edge) (root u : String) :
    membership es root u = some .required ↔
      u ≠ root ∧ Reaches (requiredEdges es) root u := by
  by_cases hr : u = root <;> by_cases hq : u ∈ closure (requiredEdges es) root <;>
    by_cases ha : u ∈ closure es root <;> simp_all [membership, ← mem_closure]

theorem optional_iff (es : List Edge) (root u : String) :
    membership es root u = some .optional ↔
      u ≠ root ∧ Reaches es root u ∧ ¬ Reaches (requiredEdges es) root u := by
  by_cases hr : u = root <;> by_cases hq : u ∈ closure (requiredEdges es) root <;>
    by_cases ha : u ∈ closure es root <;> simp_all [membership, ← mem_closure]

end RenmaSpec.Composition
