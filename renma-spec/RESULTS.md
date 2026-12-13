# Local verification record

Run on Apple Silicon with Lean 4.15.0 and Node 24.18.0. The implementation was Renma 0.44.2 at `fb95f4a014e44d9a0c42c1a6c95cfbaef20465fe`. The clean lab checkout was `5428dfff97088a2ae617c5702a39e0b075a0b981`. The subsequent evidence commit adds this record. Machine-readable outputs include the source and input digests.

| Check | Observed outcome |
| --- | --- |
| Clean proof build | `lake clean` followed by `lake build` exited 0. Resolution, the library root, the reference entrypoint and the axiom audit all built. The three public theorems transitively use only `propext` and `Quot.sound` on this toolchain. |
| Real TypeScript | All 13 reviewed examples and 595 generated inputs agreed across four observations per input. [Baseline JSON](evidence/baseline.json) |
| Deliberate regression | In a separate Renma checkout, replaced the prepared resolver's `idMatch?.ambiguous ||` with `false ||`. The ordinary driver, run without mutation-control mode, exited **1** on comparison 14. Two different files declare `shared`. Lean returned null, the direct lookup agreed, and the prepared required-Skill lookup returned `skills/b/SKILL.md`. [Failure JSON](evidence/regression.json) |
| Repeatable control | Running the driver with `--mutation-control` against clean Renma exited 0 after checking the baseline and detecting that specific disagreement in a temporary source copy. |
| Existing tests | Compiled Renma's test configuration. All 26 tests in `dependency-resolution`, `skill-composition` and `catalog-markdown-indexes` passed. All 12 existing JavaScript tests in the Lean lab passed. |
| Renma dogfooding | Catalog and BOM reported two owned experimental assets. The graph resolved the Skill's required Context. The configured scan emitted zero diagnostics. BOM reported one resolved dependency, zero unresolved, and repository readiness 100/ready. The Skill frontmatter validator also passed. |
| CI | Parsed the manual workflow definition and ran its proof/comparison payload locally. Hosted dispatch, Linux timing and artifact upload remain untested. |

**Cost.** On this machine a clean Lake build with the toolchain already installed took 0.57 seconds. The warm comparison including the mutation control took 0.40 seconds. These are wall times for one run, excluding network and installation. The official macOS arm64 toolchain archive was 252,445,765 bytes and occupied about 1.1 GiB installed. The Lake project has zero external packages and the conformance driver uses Node built-ins. The separate dogfooding run used a normal npm install/build of the investigated Renma checkout.

**Portability decision.** A trial native executable built with the old toolchain's bundled linker was rejected by this macOS loader. The delivered Lake target checks the JSON entrypoint as a Lean module, and conformance runs it with `lake env lean --run Main.lean`. That is the verified execution path and avoids an extra native linker requirement.

**What the run establishes.** File-level uniqueness is small enough to state and prove, and removing one production guard produces a two-row witness. A second, independently reproduced observation concerns catalog Markdown's display of the same ambiguity. Agent productivity, semantic correctness of every Renma caller and maintenance over multiple releases remain open. See the [recommendation and adoption criteria](README.md#ci-and-recommendation).
