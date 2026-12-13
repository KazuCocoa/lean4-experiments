---
id: context.renma.readiness-level
title: Repository readiness level
owner: maintainers
status: experimental
when_to_use: [Reviewing readiness score bands or the effect of failing checks on the level]
when_not_to_use: [Determining which findings or penalties contribute to a score]
tags: [renma, formal-specification]
---

# Repository readiness level

[Readiness.lean](../RenmaSpec/Readiness.lean) governs the final classification of a score and list of check statuses. For a disagreement, capture the score, statuses and emitted level from the same report. [The coverage record](../COVERAGE.md#readiness-level) documents the profile revision, boundary witnesses and comparison command.
