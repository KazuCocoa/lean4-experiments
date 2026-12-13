import Lean.Data.Json
import RenmaSpec

open Lean RenmaSpec

private structure Row where
  id : String
  sourcePath : String
  deriving FromJson

private structure Request where
  assets : List Row
  target : String
  deriving FromJson

/-- Read a shared JSON batch from stdin and return path-or-null in input order. -/
def main : IO Unit := do
  let stdin ← IO.getStdin
  let mut input := ""
  repeat
    let line ← stdin.getLine
    if line.isEmpty then break
    input := input ++ line
  let result : Except String Json := do
    let json ← Json.parse input
    let cases : List Request ← fromJson? json
    return toJson (cases.map fun (c : Request) =>
      resolve (c.assets.map fun e => ⟨e.id, e.sourcePath⟩) c.target)
  match result with
  | .ok output => IO.println output.compress
  | .error msg => throw (IO.userError s!"invalid resolution fixture: {msg}")
