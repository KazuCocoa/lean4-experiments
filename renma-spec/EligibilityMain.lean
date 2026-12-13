import Lean.Data.Json
import RenmaSpec.Eligibility

import RenmaSpec.Adoption

open Lean RenmaSpec.Eligibility RenmaSpec.Discovery

deriving instance FromJson for Status
deriving instance FromJson for Marker

private structure PeerSkill where
  id : String
  marker : Marker
  deriving FromJson

private structure Query where
  opted : Bool
  hasMetadata : Bool
  peerSkills : List PeerSkill
  ids : List String
  id : String
  status : Option Status
  valid : Bool
  marker : Marker
  deriving FromJson

private def evaluate (q : Query) : Json :=
  let accepted := published q.marker q.valid q.status q.ids q.id
  let peers := q.peerSkills.map fun peer =>
    (peer.id, published peer.marker true none q.ids peer.id)
  let skills := (q.id, accepted) :: peers
  let entries := skills.filter (·.2)
  let flags := skills.map Prod.snd
  let state := match adoption q.opted q.hasMetadata flags with
    | .adopted => "adopted" | .incomplete => "incomplete"
    | .partialUse => "partial" | .notAdopted => "not-adopted"
  let mode := match coverage q.opted q.hasMetadata flags with
    | .authoritative => "authoritative" | .descriptive => "descriptive"
    | .notEvaluated => "not-evaluated"
  Json.mkObj [
    ("state", toJson state), ("mode", toJson mode),
    ("entries", toJson (entries.map Prod.fst)),
    ("usable", toJson (usable q.status)),
    ("unique", toJson (uniqueId q.ids q.id)),
    ("route", toJson (routeEligible q.valid q.status q.ids q.id)),
    ("published", toJson accepted),
    ("flagged", toJson (q.ids.map (flagged q.ids)))]

def main : IO Unit := do
  let line ← (← IO.getStdin).getLine
  let result := do
    let queries : List Query ← fromJson? (← Json.parse line)
    return toJson (queries.map evaluate)
  match result with
  | .ok output => IO.println output.compress
  | .error msg => throw (IO.userError s!"invalid eligibility fixture: {msg}")
