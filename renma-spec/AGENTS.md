# Working on Renma's formal contracts

For a Renma issue affecting `resolveDependencyTarget`, `prepareDependencyTargetResolver`, or Skill target ambiguity, consult `contexts/skill-target-resolution.md` and `skills/verify-skill-resolution/SKILL.md`. The mapping to source, tests and out-of-scope callers is in `INVESTIGATION.md`.

For a change to declared composition membership, open the [coverage map](COVERAGE.md) and the three named theorems in `RenmaSpec/Composition.lean`. Run the composition driver against the candidate checkout.

For changes affecting lifecycle gates, duplicate IDs, Skill publication or adoption, consult the Discovery section of `COVERAGE.md` and run `Conformance/eligibility.mjs` with Node against the candidate checkout.

For changes to reachable Skills, minimum depth, source entrypoints or route-cycle diagnostics, consult `contexts/discovery-routes.md` and run `node Conformance/reachability.mjs <renma-checkout>`. Preserve the usable-route boundary in counterexamples.

For readiness score bands or failing-check vetoes, run `Conformance/readiness.mjs` with Node and consult `RenmaSpec/Readiness.lean`. Changes to score calculation also require independent score fixtures.

Record the issue's intended behavior and affected theorem before editing TypeScript. Run the proof and comparison driver against the actual candidate checkout. Attach the exit status and JSON evidence, or the build diagnostic. Preserve the smallest failing input.

Treat a change to the declarative predicate, theorem statements, observed output, reviewed fixtures or audit as a semantic review item. Show the prior and proposed rule, the counterexample and affected callers. Obtain human contract review before accepting the new semantics. Never weaken a specification, remove a theorem or update expected results merely to pass a failing implementation.
