import Lean.Data.Json
import RenmaSpec.Eligibility

open Lean RenmaSpec.Eligibility

deriving instance FromJson for Status
deriving instance FromJson for Marker

private structure Query where
  ids : List String
  id : String
  status : Option Status
  valid : Bool
  marker : Marker
  deriving FromJson

private def evaluate (q : Query) : Json :=
  Json.mkObj [
    ("usable", toJson (usable q.status)),
    ("unique", toJson (uniqueId q.ids q.id)),
    ("route", toJson (routeEligible q.valid q.status q.ids q.id)),
    ("published", toJson (published q.marker q.valid q.status q.ids q.id)),
    ("flagged", toJson (q.ids.map (flagged q.ids)))]

def main : IO Unit := do
  let line ← (← IO.getStdin).getLine
  let result := do
    let queries : List Query ← fromJson? (← Json.parse line)
    return toJson (queries.map evaluate)
  match result with
  | .ok output => IO.println output.compress
  | .error msg => throw (IO.userError s!"invalid eligibility fixture: {msg}")
