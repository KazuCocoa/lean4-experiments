import Lean.Data.Json
import RenmaSpec.RouteCycle
import RenmaSpec.Adoption

open Lean RenmaSpec.Discovery

private structure Query where
  routes : List (String × String)
  roots : List String
  vertices : List String
  ineligible : List String
  opted : Bool
  metadata : Bool
  deriving FromJson

private def row (q : Query) (mode : Coverage) (v : String) : Json := Id.run do
  let plain := fun (state reason : String) => Json.mkObj [
    ("state", toJson state), ("reason", toJson reason), ("sourceEntrypointIds", Json.arr #[])]
  if v ∈ q.ineligible then return plain "not-evaluated" "skill-not-discovery-eligible"
  if mode == .notEvaluated then return plain "not-evaluated" "coverage-not-evaluated"
  match distance q.routes q.roots v with
  | none => return plain "not-reached" "no-usable-path-from-published-entrypoint"
  | some n =>
    let reason := if v ∈ q.roots then "published-entrypoint" else "reachable-through-usable-route"
    return Json.mkObj [("state", toJson "reachable"), ("reason", toJson reason),
      ("sourceEntrypointIds", toJson (sources q.routes q.roots v)), ("minimumDepth", toJson n)]

/-- Fixture inventories contain unique IDs in report order. The first member emits the group. -/
private def cycles (q : Query) : List Json := q.vertices.filterMap fun a => Id.run do
  let group := component q.routes q.vertices a
  unless group.head? == some a && cyclic q.routes q.vertices a do return none
  let internal := q.routes.filter fun e => group.contains e.1 && group.contains e.2
  return some (Json.mkObj [("members", toJson group), ("edges", toJson internal),
    ("selfLoop", toJson (group.length == 1))])

private def evaluate (q : Query) : Json :=
  let mode := coverage q.opted q.metadata (q.vertices.map q.roots.contains)
  let eligible := q.vertices.filter fun v => !q.ineligible.contains v
  let reached := eligible.filter fun v =>
    mode != .notEvaluated && (distance q.routes q.roots v).isSome
  let missed := eligible.filter fun v => mode != .notEvaluated && !reached.contains v
  let complete := if mode == .authoritative then toJson missed.isEmpty else Json.null
  Json.mkObj [("skills", Json.mkObj (q.vertices.map fun v => (v, row q mode v))),
    ("reachable", toJson reached), ("notReached", toJson missed), ("complete", complete),
    ("cycles", toJson (cycles q))]

def main : IO Unit := do
  let line ← (← IO.getStdin).getLine
  let result := do
    let queries : List Query ← fromJson? (← Json.parse line)
    return toJson (queries.map evaluate)
  match result with
  | .ok output => IO.println output.compress
  | .error msg => throw (IO.userError s!"invalid Discovery graph fixture: {msg}")
