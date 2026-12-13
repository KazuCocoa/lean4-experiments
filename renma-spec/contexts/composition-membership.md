---
id: context.renma.composition-membership
title: Declared composition membership
owner: maintainers
status: experimental
when_to_use: [Reviewing transitive required and optional membership]
when_not_to_use: [Choosing a target for an unresolved declaration]
tags: [renma, formal-specification]
---

# Declared composition membership

[Composition.lean](../RenmaSpec/Composition.lean) governs membership after declaration resolution. When reviewing changes to traversal or membership aggregation, compare the full required and optional lists with the model. See [the coverage record](../COVERAGE.md#composition-membership) for the input boundary, production functions and verification command.
