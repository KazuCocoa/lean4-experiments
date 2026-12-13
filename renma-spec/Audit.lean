import Lean
import RenmaSpec

open Lean Elab Command RenmaSpec.Eligibility

-- Check the transitive dependencies of each public contract, including its helpers.
run_cmd do
  let foundations := [``propext, ``Quot.sound, ``Classical.choice]
  for decl in [``RenmaSpec.resolve_iff_unique, ``RenmaSpec.reject_distinct_candidates,
               ``RenmaSpec.resolve_perm, ``RenmaSpec.Composition.mem_closure,
               ``RenmaSpec.Composition.required_iff, ``RenmaSpec.Composition.optional_iff,
               ``usable_iff, ``unique_at_iff, ``flagged_at_iff, ``route_iff, ``published_iff,
               ``RenmaSpec.Discovery.adoption_iff, ``RenmaSpec.Discovery.authoritative_iff,
               ``RenmaSpec.Discovery.descriptive_iff,
               ``RenmaSpec.Readiness.level_iff, ``RenmaSpec.Readiness.failing_check_veto,
               ``RenmaSpec.Discovery.distance_iff_shortest, ``RenmaSpec.Discovery.distance_none_iff,
               ``RenmaSpec.Discovery.mem_sources, ``RenmaSpec.Discovery.mem_component,
               ``RenmaSpec.Discovery.component_connected, ``RenmaSpec.Discovery.component_maximal,
               ``RenmaSpec.Discovery.cyclic_iff_closed_walk] do
    for axiomName in ← collectAxioms decl do
      unless foundations.contains axiomName do
        throwError "{decl} depends on unapproved axiom {axiomName}"
