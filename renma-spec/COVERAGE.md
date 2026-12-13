# Renma behavioral coverage

Baseline: Renma 0.44.2, `fb95f4a014e44d9a0c42c1a6c95cfbaef20465fe`. This map uses the 18 commands in that revision's `renma --help` and the four stages in [Renma's architecture](https://github.com/KazuCocoa/renma/blob/fb95f4a/docs/development/architecture.md). A command can consume several contracts. The unit of coverage is a named, reviewable claim with explicit inputs and outputs. Counting commands or source lines would overstate progress.

| Command surface | Proven in the Lean model | Open contracts and integration boundaries |
| --- | --- | --- |
| catalog, graph | Unique Skill target file. Required/optional membership and reachability after valid composition edge resolution. | Catalog normalization, ordinary lookup, graph construction, impact, provenance, SCC diagnostics, conflicts, versions and report ordering. The ambiguous Markdown dependents question is open. |
| scan, metadata-keys, ownership | Duplicate-ID predicate at each catalog occurrence. | Metadata schema, diagnostic presentation, direct and inherited ownership, classification, policy and bounded instruction checks. Parser fixtures exercise raw inputs. |
| readiness, skill-index | Lifecycle usability, publication, route eligibility, adoption state, coverage mode, shortest continuation depth, entrypoint provenance and cyclic component membership. Readiness score bands and failing-check veto. | Individual route resolution, diagnostic evidence locations, score calculation and per-check evidence. |
| trust-graph, execution-contract | — | Typed edge exclusion, coverage and projection of declared authority and executable relationships from supplied evidence. |
| bom, diff, ci-report | — | Schema projections, stable ordering, count conservation, changes between supplied snapshots and severity gate decisions. Git ref resolution and checkout remain integration-tested. |
| inspect, guide, init, scaffold, suggest-metadata, suggest-semantic-split | — | Outline/slice limits, deterministic candidate generation, overwrite decisions and authoring state. Retain golden tests for human-facing text and integration tests for file writes. |
| All commands | — | Argument/config precedence, exit category, output stream, errors, limits and presentation. Inject an evaluation date and stable path keys where pertinent. |

## Composition membership

Given finite resolved edges, `Reaches` permits a zero-length walk at the root and extension by one directed edge. The executable closure consumes one pending destination per recursive step. Soundness and completeness hold for arbitrary finite lists of edges, including repeated edges, self-loops, disconnected components and cycles. The root is reported separately.

| Public theorem | Observable contract |
| --- | --- |
| `Composition.mem_closure` | A file occurs in the computed closure exactly when a directed walk from the root exists. |
| `Composition.required_iff` | A non-root file is required exactly when there is an all-required walk. |
| `Composition.optional_iff` | A non-root file is optional exactly when it is reachable and there is no all-required walk. |

See [model and proofs](RenmaSpec/Composition.lean), [production traversal](https://github.com/KazuCocoa/renma/blob/fb95f4a/src/declared-composition.ts), [upstream membership tests](https://github.com/KazuCocoa/renma/blob/fb95f4a/test/declared-composition.test.ts), and [engineering contract](https://github.com/KazuCocoa/renma/blob/fb95f4a/docs/declared-composition.md).

### Execute

From `renma-spec/`, with sibling checkouts and the pinned Lean and Node toolchains:

```sh
npm ci --prefix ../../renma --ignore-scripts --no-audit --no-fund
lake build
node Conformance/composition.mjs ../../renma
```

The driver compiles the candidate TypeScript, writes real Context Markdown files to temporary repositories, collects Renma's snapshot and compares the complete required/optional ID lists for each root against Lean. It sorts the lists solely for comparison and preserves duplicates. The conformance cases use four distinct canonical files with distinct effective IDs. Hence an ID is a file key for these fixtures. The Lean theorem uses opaque file keys and presupposes valid resolved edges. Neither repeated-ID input resolution nor the classification of raw malformed or wrong-kind declarations is proved by this module. The generated inputs exercise Context relationships. Skill and Lens edge extraction, provenance, cycle reporting and scalability of Renma's traversal need their own coverage.

Five reviewed graphs and all 243 assignments of absent/required/optional to five directed edges passed (248 reports). In a separate checkout, changing the optional-parent branch of `propagatedMembership` to return required made the driver exit 1. On `a --optional--> b --requires--> c` the candidate reported `c` as required. Lean correctly placed both `b` and `c` in the optional list. The existing required/optional diamond case separately checks required precedence across routes. [Recorded baseline](evidence/composition.json)

## Skill eligibility and Discovery adoption

Eligibility counts **all** effective catalog IDs. A Context and a Skill can collide. An omitted lifecycle status remains usable. A canonical, validated Skill is eligible for routing precisely when its status is usable and its effective ID is unique. Publication additionally requires the valid publication marker. Global adoption requires explicit repository configuration and at least one effective published entrypoint. Only that state produces authoritative coverage. A repository with partial adoption and a published entrypoint has descriptive coverage.

| Source | Proven over normalized inputs |
| --- | --- |
| [Eligibility.lean](RenmaSpec/Eligibility.lean) | Lifecycle usability for every supported status and omission. At any position in a finite catalog, uniqueness iff the ID is absent everywhere else, and duplicate flag iff it occurs elsewhere. Exact conjunctions for route eligibility and publication. |
| [Adoption.lean](RenmaSpec/Adoption.lean) | The four adoption states satisfy their declarative conditions for every configuration, metadata-presence flag and list of publication results. Characterization of authoritative and descriptive coverage. |

Run `node Conformance/eligibility.mjs ../../renma` after the development dependency installation above. The driver builds the candidate TypeScript, writes real Skill and Context Markdown and repository configuration, reads the Skill Index report and the scan from the same snapshot, and compares them to Lean. It checks visibility by path, marker parsing on the fixtures, lifecycle, uniqueness, both eligibility gates, the complete entrypoint list, number of publishers, adoption, coverage mode and one duplicate-ID finding per affected file. The 432 repositories include every supported lifecycle status and omission, inactive and invalid Skills, case-distinct IDs, cross-kind collisions, path fallback, ambiguous markers, invalid continuations, zero or multiple publishers, and both repository adoption settings.

**Input boundary found during testing.** For the locally invalid frontmatter exercised here, the catalog discards operational `metadata.renma.*` values. The effective ID falls back to the source path and the lifecycle is omitted, even when both were authored. The publication parser independently retains marker evidence. Such a row can report `lifecycleActive: true` while validity prevents both routing and publication. The driver checks this boundary against fixture expectations before comparing eligibility. The normalized Lean predicates start after field selection. Whole-document validation, diagnostic severity, suppressions, route depth and runtime selection are outside these theorems.

Sources: [Discovery contract](https://github.com/KazuCocoa/renma/blob/fb95f4a/docs/skill-discovery.md), [metadata selection](https://github.com/KazuCocoa/renma/blob/fb95f4a/src/metadata.ts), [index](https://github.com/KazuCocoa/renma/blob/fb95f4a/src/skill-discovery.ts), [duplicate findings](https://github.com/KazuCocoa/renma/blob/fb95f4a/src/rules.ts).

All 432 baseline comparisons passed. Three separate edits to temporary Renma checkouts each made the ordinary comparison exit 1: counting only Skill IDs, using metadata presence to declare adoption without an effective entrypoint, and treating revoked Skills as usable. The 134 existing tests in the four targeted Discovery, readiness, lifecycle and rule suites also passed. [Baseline](evidence/eligibility.json) · [Exact mutations and first failing inputs](evidence/eligibility-regressions.json)

## Discovery routes

An evaluated Skill records **every** published entrypoint that can reach it, including entrypoints on longer paths. Its one reported depth is the minimum number of usable continuation edges from **any** of those entrypoints. An entrypoint reaches itself at depth zero. Route-cycle diagnostics examine the entire usable graph, including components outside the reach of every published entrypoint. See [Renma's Discovery contract](https://github.com/KazuCocoa/renma/blob/fb95f4a/docs/skill-discovery.md) and [production traversal and cycle diagnostics](https://github.com/KazuCocoa/renma/blob/fb95f4a/src/skill-discovery.ts).

| Lean source | Machine-checked contract |
| --- | --- |
| [Reachability.lean](RenmaSpec/Reachability.lean) | `distance_iff_shortest` characterizes success by existence of a walk of the reported length and absence of a shorter walk. `distance_none_iff` characterizes failure by absence of any walk. `mem_sources` characterizes membership in the complete list of reaching entrypoints. All hold on arbitrary finite lists of usable routes, with cycles and any number of roots. |
| [RouteCycle.lean](RenmaSpec/RouteCycle.lean) | `mem_component` characterizes inventory members mutually reachable with the anchor. Component members reach one another, and every strongly connected subset containing that anchor lies inside its component. `cyclic_iff_closed_walk` equates the executable cycle test with a positive-length return walk when the inventory contains each route source. A singleton therefore needs a self-loop. |

The reference distance algorithm expands a distance layer and consumes all remaining edges whose sources have been seen. The shrinking edge list proves termination even on cyclic input. It does not impose a depth cutoff. Renma uses a per-entrypoint queue and a separate SCC implementation. The reference model prioritizes a reviewable invariant and recomputes distances on small graphs.

Run `node Conformance/reachability.mjs ../../renma` from this directory with the dependencies above. The driver writes real Markdown and configuration, builds Renma and compares the public Skill Index report fields. It compares the entire reachability object per Skill (including absent depth), reached/unreached lists, coverage completeness and cycle diagnostic member/edge lists with singleton-self-loop flags. The raw and usable edges for negative fixtures are supplied independently of Renma. Unknown, wrong-kind and inactive targets and a duplicate declaration exercise the boundary. The normalized model starts **after** usability and publication decisions. Canonical ordering for general Unicode IDs, diagnostic text, severity, exact line evidence, diagnostic IDs outside the cycle projection, and production scalability remain outside these proofs.

All 390 reports agreed: six reviewed graphs plus all 64 directed non-self edge sets on three Skills crossed with three publication configurations and both adoption settings. The named cases add self-loops, competing distances, disconnected groups, an inactive bridge and an explicit one-way link between distinct cycle components. Four separate production mutations caused the ordinary driver to exit 1. They took the longest entrypoint distance, dropped a reaching entrypoint, traversed an unusable route, or suppressed a singleton cycle. All 134 tests in Renma's six Skill Discovery suites passed at the pinned revision. [Baseline](evidence/reachability.json) · [Exact mutations, fixtures and discrepancies](evidence/reachability-regressions.json)

## Readiness level

[Readiness.lean](RenmaSpec/Readiness.lean) characterizes each level for every natural-number score and finite list of check statuses. A failing check always vetoes readiness. Without one, scores below 70 yield `not_ready`, 70–89 yield `needs_attention`, and scores of 90 or higher yield `ready`. These thresholds belong to [Renma's reviewed quality profile](https://github.com/KazuCocoa/renma/blob/fb95f4a/docs/quality-profile.md).

Run `node Conformance/readiness.mjs ../../renma` with the same prerequisites. It invokes the production [readiness report builder](https://github.com/KazuCocoa/renma/blob/fb95f4a/src/commands/readiness.ts) on prepared graphs and findings. It supplies the resulting score and check statuses to Lean and compares the final level. This tests the **decision given the report inputs**. A bug that changes a score or check and consistently changes the level can still pass. The score formula, evidence collection, CLI exit code and check generation remain separate contracts.

All 126 reports matched across 41 distinct scores. The harness requires witnesses with and without a failing check at scores 69, 70, 89, 90 and 100. Removing the veto from the high-score branch promoted a failing 100-point report to ready. Making 70 part of the low band downgraded a non-failing report to not ready. Both modified checkouts exited 1. The 62 existing readiness and support-integrity tests passed on the baseline. [Baseline](evidence/readiness.json) · [Mutations and counterexamples](evidence/readiness-regressions.json)

## Extending coverage

1. Continue with raw Discovery route resolution and representative selection, readiness score components, and aggregate invariants for BOM/diff.
2. For each addition, pin the revision, cite intent and call sites, classify ambiguous observations, prove a predicate over normalized data, and compare a public report or actual production entry point. Exercise a plausible faulty implementation using the same comparator.
3. Record what each adapter assumes. Promote an ambiguous behavior to a contract only after a semantic decision. Compare snapshots on both sides of intentional compatibility changes.
4. Track filesystem, Git, parser, serialized output and clock integration separately. Their observable success/error and canonicalization rules can be specified over explicit inputs. The external environment and the TypeScript implementation still need real integration tests. Full formal verification of TypeScript would additionally require a validated semantics and refinement argument.

Coverage remains open until each agreed claim has a theorem, an executable observation and evidence for the pinned revision, or an explicit test-only or deferred disposition. The catalog renderer discrepancy is an example of why current output alone cannot define intended behavior.
