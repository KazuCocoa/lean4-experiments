import Std

namespace RenmaSpec.Discovery

/-- A directed usable continuation between effective Skill IDs. -/
abbrev Route := String × String

/-- Length counts route edges. Published entrypoints have a zero-edge walk. -/
inductive Walk (routes : List Route) (roots : List String) : String → Nat → Prop where
  | start : v ∈ roots → Walk routes roots v 0
  | step : Walk routes roots u n → (u, v) ∈ routes → Walk routes roots v (n+1)

def Shortest (routes : List Route) (roots : List String) (v : String) (n : Nat) : Prop :=
  Walk routes roots v n ∧ ∀ k, Walk routes roots v k → n ≤ k

private def nextSeen (seen : List String) (pending : List Route) :=
  seen ++ ((pending.filter fun e => seen.contains e.1).map Prod.snd)

private def remaining (seen : List String) (pending : List Route) :=
  pending.filter fun e => !seen.contains e.1

/-- Each round consumes all edges with sources in the current distance ball. -/
private def search (v : String) (d : Nat) (seen : List String) (pending : List Route) :
    Option Nat :=
  if v ∈ seen then some d
  else if _progress : (remaining seen pending).length < pending.length then
    search v (d+1) (nextSeen seen pending) (remaining seen pending)
  else none
termination_by pending.length

private theorem nextSeen_iff {seen pending v} :
    v ∈ nextSeen seen pending ↔ v ∈ seen ∨ ∃ u ∈ seen, (u,v) ∈ pending := by
  simp only [nextSeen, List.mem_append, List.mem_map, List.mem_filter, List.contains_iff_mem]
  constructor
  · rintro (old | ⟨⟨a,b⟩, ⟨he, ha⟩, rfl⟩)
    · exact .inl old
    · exact .inr ⟨a, ha, he⟩
  · rintro (old | ⟨a, ha, he⟩)
    · exact .inl old
    · exact .inr ⟨(a,v), ⟨he, ha⟩, rfl⟩

private def ResultSpec (es : List Route) (roots : List String) (v : String) : Option Nat → Prop
  | some n => Shortest es roots v n
  | none => ∀ n, ¬Walk es roots v n

private theorem search_spec (es : List Route) (roots : List String) (v : String) (d : Nat)
    (seen : List String) (pending : List Route)
    (ball : ∀ x, x ∈ seen ↔ ∃ k, Walk es roots x k ∧ k ≤ d)
    (sub : ∀ e ∈ pending, e ∈ es)
    (accounted : ∀ e ∈ es, e ∈ pending ∨ e.2 ∈ seen)
    (lower : ∀ k, Walk es roots v k → d ≤ k) :
    ResultSpec es roots v (search v d seen pending) := by
  unfold search
  split
  next found =>
    obtain ⟨k, w, le⟩ := (ball v).mp found
    have := lower k w
    obtain rfl : k = d := by omega
    exact ⟨w, lower⟩
  next missing =>
    split
    next progress =>
      apply search_spec es roots v (d+1) (nextSeen seen pending) (remaining seen pending)
      · intro x
        rw [nextSeen_iff]
        constructor
        · rintro (old | ⟨u, hu, e⟩)
          · obtain ⟨k, w, le⟩ := (ball x).mp old
            exact ⟨k, w, by omega⟩
          · obtain ⟨k, w, le⟩ := (ball u).mp hu
            exact ⟨k+1, .step w (sub _ e), by omega⟩
        · rintro ⟨k, w, le⟩
          cases w with
          | start h => exact .inl ((ball _).mpr ⟨0, .start h, Nat.zero_le _⟩)
          | @step u k _ prev edge =>
            rcases accounted _ edge with unused | old
            · exact .inr ⟨u, (ball u).mpr ⟨k, prev, by omega⟩, unused⟩
            · exact .inl old
      · intro e he
        exact sub e (List.mem_filter.mp he).1
      · intro e he
        rcases accounted e he with unused | old
        · by_cases fromSeen : e.1 ∈ seen
          · exact .inr (nextSeen_iff.mpr (.inr ⟨e.1, fromSeen, unused⟩))
          · exact .inl (by simp [remaining, unused, List.contains_iff_mem, fromSeen])
        · exact .inr (nextSeen_iff.mpr (.inl old))
      · intro k w
        have notLe : ¬k ≤ d := fun le => missing ((ball v).mpr ⟨k, w, le⟩)
        omega
    next stopped =>
      have closed {a b : String} (ha : a ∈ seen) (edge : (a,b) ∈ es) : b ∈ seen := by
        rcases accounted _ edge with unused | old
        · apply False.elim (stopped ?_)
          apply List.length_filter_lt_length_iff_exists.mpr
          exact ⟨(a,b), unused, by simp [List.contains_iff_mem, ha]⟩
        · exact old
      intro k w
      apply missing
      clear lower missing
      induction w with
      | start h => exact (ball _).mpr ⟨0, .start h, Nat.zero_le _⟩
      | step _ edge ih => exact closed ih edge
termination_by pending.length

def distance (es : List Route) (roots : List String) (v : String) : Option Nat :=
  search v 0 roots es

private theorem distance_spec (es : List Route) (roots : List String) (v : String) :
    ResultSpec es roots v (distance es roots v) := by
  apply search_spec
  · intro x
    constructor
    · intro hx
      exact ⟨0, .start hx, Nat.zero_le _⟩
    · rintro ⟨k, w, le⟩
      obtain rfl : k = 0 := by omega
      cases w with | start hx => exact hx
  · exact fun _ h => h
  · exact fun _ h => .inl h
  · exact fun _ _ => Nat.zero_le _

theorem distance_iff_shortest (es : List Route) (roots : List String) (v : String) (n : Nat) :
    distance es roots v = some n ↔ Shortest es roots v n := by
  have spec := distance_spec es roots v
  cases h : distance es roots v with
  | none =>
    rw [h] at spec
    exact ⟨by simp, fun sh => False.elim (spec n sh.1)⟩
  | some k =>
    rw [h] at spec
    constructor
    · rintro ⟨⟩
      exact spec
    · intro sh
      exact congrArg some (Nat.le_antisymm (spec.2 n sh.1) (sh.2 k spec.1))

theorem distance_none_iff (es : List Route) (roots : List String) (v : String) :
    distance es roots v = none ↔ ∀ n, ¬Walk es roots v n := by
  have spec := distance_spec es roots v
  cases h : distance es roots v with
  | none =>
    rw [h] at spec
    exact ⟨fun _ => spec, fun _ => rfl⟩
  | some k =>
    rw [h] at spec
    exact ⟨by simp, fun unreachable => False.elim (unreachable k spec.1)⟩

def sources (es : List Route) (roots : List String) (v : String) : List String :=
  roots.filter fun s => (distance es [s] v).isSome

theorem mem_sources (es : List Route) (roots : List String) (v s : String) :
    s ∈ sources es roots v ↔ s ∈ roots ∧ ∃ n, Walk es [s] v n := by
  simp only [sources, List.mem_filter]
  apply and_congr_right
  intro _
  cases h : distance es [s] v with
  | none => simp [(distance_none_iff ..).mp h]
  | some k => simp [show ∃ n, Walk es [s] v n from ⟨k, ((distance_iff_shortest ..).mp h).1⟩]

end RenmaSpec.Discovery
