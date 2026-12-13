import Lean.Data.Json
import RenmaSpec.Readiness

open Lean RenmaSpec.Readiness
deriving instance FromJson for Check

private structure Input where
  score : Nat
  checks : List Check
  deriving FromJson

private def evaluate (q : Input) : String :=
  match level q.score q.checks with
  | .ready => "ready"
  | .needsAttention => "needs_attention"
  | .notReady => "not_ready"

def main : IO Unit := do
  let line ← (← IO.getStdin).getLine
  let result := do
    let inputs : List Input ← fromJson? (← Json.parse line)
    return toJson (inputs.map evaluate)
  match result with
  | .ok output => IO.println output.compress
  | .error msg => throw (IO.userError s!"invalid readiness observations: {msg}")
