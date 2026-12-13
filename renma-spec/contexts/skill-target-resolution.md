---
id: context.renma.skill-target-resolution
title: Renma Skill target file identity
owner: maintainers
status: experimental
when_to_use: [Reviewing declared Skill dependency target identity]
when_not_to_use: [Evaluating runtime Skill selection or repository readiness]
tags: [renma, formal-specification]
---

# Skill target file identity

Use this Context for changes to unique target lookup in declared Skill dependencies. The authoritative contract and proofs live in [Resolution.lean](../RenmaSpec/Resolution.lean). Git history records changes to the model. The `maintainers` owner identifies the experiment's review group.

The engineering rationale, matching TypeScript functions and regression tests are indexed in [the investigation](../INVESTIGATION.md). Use [the verification instructions](../README.md) to compare a particular Renma checkout. Record both Git revisions and the resolver digest with the result. The reference revision identifies the implementation that was exercised. A later checkout needs its own run.
