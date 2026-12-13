import Lean.Data.Json
import RenmaSpec.Composition

open Lean RenmaSpec.Composition

private structure InputEdge where
  src : String
  dst : String
  optional : Bool
  deriving FromJson

private structure Query where
  root : String
  vertices : List String
  edges : List InputEdge
  deriving FromJson

private def evaluate (q : Query) : Json :=
  let edges := q.edges.map fun e => Edge.mk e.src e.dst e.optional
  let members (m : Membership) := q.vertices.filter fun u => membership edges q.root u == some m
  Json.mkObj [("required", toJson (members .required)), ("optional", toJson (members .optional))]

/-- One compact JSON batch on a single line. -/
def main : IO Unit := do
  let line ← (← IO.getStdin).getLine
  let result := do
    let queries : List Query ← fromJson? (← Json.parse line)
    return toJson (queries.map evaluate)
  match result with
  | .ok output => IO.println output.compress
  | .error msg => throw (IO.userError s!"invalid composition fixture: {msg}")
