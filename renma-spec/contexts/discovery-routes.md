---
id: context.renma.discovery-routes
title: Skill Discovery route reachability and cycles
owner: maintainers
status: experimental
when_to_use: [Reviewing graph traversal from published Skills or cyclic continuation components]
when_not_to_use: [Choosing a Skill for a live task or validating raw publication metadata]
tags: [renma, formal-specification]
---

# Discovery routes

[Reachability.lean](../RenmaSpec/Reachability.lean) governs minimum depth and reaching entrypoints after route resolution. [RouteCycle.lean](../RenmaSpec/RouteCycle.lean) governs mutual reachability and cyclic components over the same usable edges. Compare a complete Skill Index report with the [graph fixtures and counterexamples](../COVERAGE.md#discovery-routes). A coverage failure needs its published roots as well as the route list. A cycle can be reproduced without any published root.
