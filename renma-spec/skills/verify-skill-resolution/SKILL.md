---
name: verify-skill-resolution
description: Check a Renma change affecting required or optional Skill target identity against the Lean file-resolution contract. Use when reviewing ID/path collisions, aliases, or changes to prepared dependency lookup. Runtime routing and repository-wide readiness are out of scope.
metadata:
  renma.id: skill.verify-skill-resolution
  renma.owner: maintainers
  renma.status: experimental
  renma.requires-context: '["context.renma.skill-target-resolution"]'
---
# Verify Skill target resolution

## Inputs

Use the issue's intended behavior, the candidate Renma checkout and the matching experiment revision. Open the required Context and its Lean source. Identify which of unique selection, ambiguity rejection or order independence the change exercises.

## Verification

Use the required Context's verification instructions to run the comparison driver from the Lake project against the candidate checkout. Enable its mutation control. The driver builds the proofs first. On disagreement, report the fixture, both paths or nulls, entry point, and revisions. A proof build failure needs the failing theorem and Lean diagnostic.

## Completion criteria

Return the evidence and identify any behavior outside the model that the issue affects. Preserve the contract while repairing an implementation regression. For an intentional semantic change, propose the old and new invariant and a distinguishing input for human review. Keep the proposal separate from implementation repair. Never weaken a predicate, discard a theorem or change a reviewed fixture to make a failing implementation pass.
