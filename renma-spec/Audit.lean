import Lean
import RenmaSpec

open Lean Elab Command

-- Check the transitive dependencies of each public contract, including its helpers.
run_cmd do
  let foundations := [``propext, ``Quot.sound, ``Classical.choice]
  for decl in [``RenmaSpec.resolve_iff_unique, ``RenmaSpec.reject_distinct_candidates,
               ``RenmaSpec.resolve_perm, ``RenmaSpec.Composition.mem_closure,
               ``RenmaSpec.Composition.required_iff, ``RenmaSpec.Composition.optional_iff] do
    for axiomName in ← collectAxioms decl do
      unless foundations.contains axiomName do
        throwError "{decl} depends on unapproved axiom {axiomName}"
