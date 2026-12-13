# Formal contracts for Renma

Given a finite catalog and a declared Skill target, which repository file, if any, does the evidence identify? The answer matters when selecting the wrong file would attach another Skill's lifecycle state or dependencies. This experiment runs entirely in the Lean lab against a separately checked-out Renma revision.

The second contract covers reachability and required/optional membership for declared composition. Its proofs, conformance command, limitations and the inventory of open contracts are in [behavioral coverage](COVERAGE.md).

Discovery contracts cover lifecycle, duplicate IDs, publication, repository adoption, [reachability and route cycles](COVERAGE.md#discovery-routes). See [proofs and comparison evidence](COVERAGE.md#skill-eligibility-and-discovery-adoption).

## Run the Skill target experiment

Install the toolchain named in `lean-toolchain` (Lean 4.15.0, with Lake) and Node 24.18.0. For the investigated baseline, run the following from `renma-spec/` in this repository. The clone path assumes sibling checkouts of the Lean lab and Renma.

```sh
git clone https://github.com/KazuCocoa/renma.git ../../renma
git -C ../../renma checkout --detach fb95f4a014e44d9a0c42c1a6c95cfbaef20465fe
lake build
node Conformance/verify.mjs ../../renma --mutation-control
```

For a proposed implementation change, supply the existing candidate checkout in the last command. It reads the working source, including uncommitted edits. The driver always builds the model, the JSON entrypoint and the theorem audit. Node imports the real TypeScript module using built-in type stripping. No npm install, Mathlib, remote service or running Renma CLI is needed for the comparison.

To query the executable model directly, supply a JSON array on stdin. Results are normalized paths or JSON null in request order.

```sh
echo '[{"assets":[{"id":"s","sourcePath":"./skills/s/SKILL.md"}],"target":"s"}]' | lake env lean --run Main.lean
```

## Contract and traceability

[Resolution.lean](RenmaSpec/Resolution.lean) defines the authoritative semantics. Inputs are decoded strings and catalog rows with effective IDs and repository path spellings. Matching accepts an exact, case-sensitive ID or equality of path keys. A path key replaces backslashes with slashes and removes one leading `./`. For this lookup a valid selection has at least one witness and all matching witnesses name the same path. Zero candidates or distinct file candidates preclude a selection. Duplicate IDs and repeated records are legal inputs to the analysis.

| Lean evidence | TypeScript observation | Regression coverage |
| --- | --- | --- |
| `resolve_iff_unique` proves both directions between executable success and the independent existential/universal predicate `UniqueTarget`. | Direct `resolveDependencyTarget` and indexed `prepareDependencyTargetResolver`, for both Skill declaration forms. Returned rows project to their normalized source path. | Exact ID, exact path across duplicate IDs, missing target, two spellings of one file, raw ID/path collision. |
| `reject_distinct_candidates` proves that two distinct matching paths force rejection. | Both entry points must return undefined in the ambiguous case. | The mutation control disables the prepared resolver's ambiguous-ID guard in a temporary copy of the production module. |
| `resolve_perm` proves that reordering any finite catalog preserves the optional path. | Generated input includes all orders and repetitions in its bounded domain. | Corresponding Renma tests preserve first/last representative ordering for callers that observe the entire row. |

The adapter observes the same path-or-null type on both sides. It supplies only the catalog fields read by the target lookup. Kind checking, diagnostic reasons, parser validation, ordinary Context lookup, transitive closure, readiness scores, filesystem semantics, JSON codec correctness and arbitrary JavaScript strings containing isolated UTF-16 surrogates are outside this proof. Missing and ambiguous inputs deliberately share one output at this layer. The implementation and the language bridge receive finite tests. No refinement proof connects TypeScript to Lean.

[The investigation](INVESTIGATION.md) ranks six candidates and records competing interpretations. [The catalog observation](OBSERVATION.md) is a separate, reproducible question about a consumer of dependency identity.

## Differential testing and evidence

[Handwritten cases](Fixtures/resolution.json) give 13 reviewed examples, including the existing resolver and Skill-composition regression shapes. Their expected paths also check the Lean executable. The generator enumerates all lists of length 0–3 over four rows with colliding IDs and paths, crossed with seven targets (595 inputs). Each input exercises direct/prepared and required/optional lookup, for 2,432 comparisons. Inputs go to Lean once in a JSON batch. Two matching TS implementations alone could share the same bug.

The driver writes JSON with both revisions, the actual resolver SHA-256, input digest, tool versions and counts. A discrepancy carries a complete input and both results. Exit 0 means the baseline matched and any requested control was detected. Exit 1 reports a TypeScript disagreement. Exit 2 reports a build, input, reviewed-example or harness/control failure on stderr. A change in the mutation site requires reviewing the control. Generated examples have stable names and can be replayed from their rows.

Bounded enumeration works well for short collisions and avoids a generator dependency. Renma already uses fast-check for catalog indexes. If the model grows to traversal, seeded graph generation and shrinking could find smaller failing cycles than exhaustive enumeration can afford. Keep a minimized failure as a reviewed fixture. Current coverage says nothing about all possible TS inventories.

## Agent workflow and governance

Read [AGENTS.md](AGENTS.md) when working on a relevant issue, then the governed [Skill](skills/verify-skill-resolution/SKILL.md). Record the invariant, implement the proposed change in Renma, run the driver against that working tree, and attach evidence to the review. A failure should produce a counterexample or proof diagnostic. An intentional change needs the prior and proposed invariant, a distinguishing case and human contract review. The Skill explicitly forbids changing the oracle to make an implementation pass. Human review remains necessary if an author changes both sides coherently.

Renma manages five experimental Context Assets: [target resolution](contexts/skill-target-resolution.md), [composition membership](contexts/composition-membership.md), [Discovery eligibility](contexts/discovery-eligibility.md), [Discovery routes](contexts/discovery-routes.md) and [readiness level](contexts/readiness-level.md). Each links to its authoritative Lean source. The focused verification Skill declares the target-resolution Context. The other four are independently maintained contracts reached via the coverage map and AGENTS.md. Renma scan reports `MAINT-ORPHANED-CONTEXT-ASSET` on each because the current governed graph has no incoming consumer for them. The Context links to the Lean source and engineering rationale. Git supplies revision history. The evidence ties verification to a resolver digest. These links to code and documentation are navigational. Renma's typed edge is the Skill-to-Context declaration. In particular, a catalog hash of the Markdown cannot attest to the bytes of a separately edited Lean file. Record the clean lab revision for reproducible proofs.

From this directory, `renma catalog . --format json`, `renma graph . --format json` and `renma bom . --format json` inspect the experiment using its scoped configuration. The `maintainers` owner follows Renma's repository convention and is provisional for the lab. The external developer or CI runner chooses the revision and executes verification. This prototype requires no Renma schema or runtime additions.

## CI and recommendation

Composition, Discovery and readiness comparisons use the candidate’s locked development dependencies and compile its TypeScript. The [manual GitHub Actions workflow](../.github/workflows/renma-spec.yml) accepts a Renma revision, builds with the pinned toolchain, runs the same comparison and mutation control, and uploads the evidence. It has no production CI trigger. Once the workflow is present on the lab's default branch it can be dispatched there. The [local verification record](RESULTS.md) distinguishes measurements from expectations for a hosted runner.

**Keep the pilot opt-in.** It clarified file versus record identity and detected an observable regression in optimized code. The adapter and proof fit one narrow seam. The toolchain download is the largest setup cost, and the negative control depends on a line of private implementation. The experiment establishes a reproducible review signal for agents. It has not measured a change in agent defect rate, reviewer time, or long-term proof maintenance. Before expanding, use it on a real resolver change and ask a second developer to update one reviewed case and explain its theorem. The [composition experiment](COVERAGE.md#composition-membership) extends the pilot to required/optional propagation on a pre-resolved graph. The [readiness contract](COVERAGE.md#readiness-level) covers the final level decision. The score formula and BOM-wide verification remain open.
