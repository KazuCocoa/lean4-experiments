import RenmaSpec.Reachability

namespace RenmaSpec.Discovery

def Connects (es : List Route) (a b : String) : Prop := ∃ n, Walk es [a] b n

private theorem appendWalk {es roots a b n m} (left : Walk es roots a n)
    (right : Walk es [a] b m) : Walk es roots b (n+m) := by
  induction right with
  | start h =>
    obtain rfl := List.mem_singleton.mp h
    exact left
  | step _ he ih => exact .step ih he

private theorem connects_trans {es a b c} (ab : Connects es a b) (bc : Connects es b c) :
    Connects es a c := by
  obtain ⟨_, p⟩ := ab
  obtain ⟨_, q⟩ := bc
  exact ⟨_, appendWalk p q⟩

private theorem found_iff (es : List Route) (a b : String) :
    (distance es [a] b).isSome = true ↔ Connects es a b := by
  simpa [sources, Connects] using mem_sources es [a] b a

/-- All members of the anchor's strongly connected component, in inventory order. -/
def component (es : List Route) (vertices : List String) (anchor : String) : List String :=
  vertices.filter fun v => (distance es [anchor] v).isSome && (distance es [v] anchor).isSome

theorem mem_component (es : List Route) (vs : List String) (a x : String) :
    x ∈ component es vs a ↔ x ∈ vs ∧ Connects es a x ∧ Connects es x a := by
  simp [component, found_iff]

theorem component_connected {es vs a x y} (hx : x ∈ component es vs a)
    (hy : y ∈ component es vs a) : Connects es x y := by
  exact connects_trans ((mem_component ..).mp hx).2.2 ((mem_component ..).mp hy).2.1

/-- Every pairwise-connected subset containing the anchor fits inside this component. -/
theorem component_maximal {es vs a} (group : List String) (inside : group ⊆ vs)
    (anchor : a ∈ group) (connected : ∀ x ∈ group, ∀ y ∈ group, Connects es x y) :
    group ⊆ component es vs a := by
  intro x hx
  exact (mem_component ..).mpr ⟨inside hx, connected a anchor x hx, connected x hx a anchor⟩

def cyclic (es : List Route) (vs : List String) (a : String) : Bool :=
  es.contains (a,a) || (component es vs a).any (· != a)

/-- The vertex inventory contains the source of every usable route. -/
theorem cyclic_iff_closed_walk (es : List Route) (vs : List String) (a : String)
    (inventory : ∀ e ∈ es, e.1 ∈ vs) :
    cyclic es vs a = true ↔ ∃ n, 0 < n ∧ Walk es [a] a n := by
  simp only [cyclic, Bool.or_eq_true, List.contains_iff_mem, List.any_eq_true, bne_iff_ne,
    mem_component]
  constructor
  · rintro (loop | ⟨v, ⟨_, ⟨k, p⟩, ⟨m, q⟩⟩, ne⟩)
    · exact ⟨1, by decide, .step (.start (by simp)) loop⟩
    · have hk : k ≠ 0 := by
        rintro rfl
        cases p with | start h => exact ne (List.mem_singleton.mp h)
      exact ⟨k+m, by omega, appendWalk p q⟩
  · rintro ⟨n, pos, w⟩
    cases w with
    | start => omega
    | @step u k _ p e =>
      by_cases same : u = a
      · exact .inl (same ▸ e)
      · exact .inr ⟨u, ⟨inventory _ e, ⟨k, p⟩, ⟨1, .step (.start (by simp)) e⟩⟩, same⟩

end RenmaSpec.Discovery
