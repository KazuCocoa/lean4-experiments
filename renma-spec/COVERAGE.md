# Renma behavioral coverage

Baseline: Renma 0.44.2, `fb95f4a014e44d9a0c42c1a6c95cfbaef20465fe`. This map uses the 18 commands in that revision's `renma --help` and the four stages in [Renma's architecture](https://github.com/KazuCocoa/renma/blob/fb95f4a/docs/development/architecture.md). A command can consume several contracts. The unit of coverage is a named, reviewable claim with explicit inputs and outputs. Counting commands or source lines would overstate progress.

| Command surface | Proven in the Lean model | Open contracts and integration boundaries |
| --- | --- | --- |
| catalog, graph | Unique Skill target file. Required/optional membership and reachability after valid composition edge resolution. | Catalog normalization, ordinary lookup, graph construction, impact, provenance, SCC diagnostics, conflicts, versions and report ordering. The ambiguous Markdown dependents question is open. |
| scan, metadata-keys, ownership | — | Metadata schema, duplicate-ID diagnostics, direct and inherited ownership, classification, policy and bounded instruction checks. Parser fixtures exercise raw inputs. |
| readiness, skill-index | — | Lifecycle usability, eligibility, static continuations, unreachable components, readiness vetoes and scoring with a fixed quality profile. |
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

## Extending coverage

1. Start with lifecycle eligibility and duplicate-ID validation. Both have finite or pure inputs, multiple consumers and concrete upstream tests. Then address Discovery eligibility, readiness vetoes and aggregate invariants for BOM/diff.
2. For each addition, pin the revision, cite intent and call sites, classify ambiguous observations, prove a predicate over normalized data, and compare a public report or actual production entry point. Exercise a plausible faulty implementation using the same comparator.
3. Record what each adapter assumes. Promote an ambiguous behavior to a contract only after a semantic decision. Compare snapshots on both sides of intentional compatibility changes.
4. Track filesystem, Git, parser, serialized output and clock integration separately. Their observable success/error and canonicalization rules can be specified over explicit inputs. The external environment and the TypeScript implementation still need real integration tests. Full formal verification of TypeScript would additionally require a validated semantics and refinement argument.

Coverage remains open until each agreed claim has a theorem, an executable observation and evidence for the pinned revision, or an explicit test-only or deferred disposition. The catalog renderer discrepancy is an example of why current output alone cannot define intended behavior.
