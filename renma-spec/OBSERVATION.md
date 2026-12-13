# Open question about catalog Markdown dependents

**Observed at fb95f4a.** A Skill named `a` requires `skill.b`. Two files declare `skill.b`. The full graph reports one unresolved edge. Declared Composition reports an ambiguous required target with both candidate paths and an empty required asset list. Catalog Markdown lists `Dependents: requires:skill.a` under **both** files.

Reproduce in an empty directory with these three files. Use the indicated name and ID in each file and add the final metadata line only for `a`.

| File | name | renma.id |
| --- | --- | --- |
| skills/a/SKILL.md | a | skill.a |
| skills/b1/SKILL.md | b1 | skill.b |
| skills/b2/SKILL.md | b2 | skill.b |

```yaml
---
name: a
description: Review the a fixture.
metadata:
  renma.id: skill.a
  renma.requires-skill: '["skill.b"]'
---
# Fixture
```

Run against that directory with Renma 0.44.2:

```sh
renma graph . --format json
renma graph . --view composition --focus skill.a --format json
renma catalog . --format markdown
```

The Markdown renderer selects a first match, indexes inbound edges by target *ID*, and reads that bucket for both entries. Its equivalence test generates ordinary dependencies with unique target IDs. The stricter Skill ambiguity regression is in a different test suite. See [renderer](https://github.com/KazuCocoa/renma/blob/fb95f4a/src/commands/catalog.ts), [catalog index tests](https://github.com/KazuCocoa/renma/blob/fb95f4a/test/catalog-markdown-indexes.test.ts) and [resolver tests](https://github.com/KazuCocoa/renma/blob/fb95f4a/test/dependency-resolution.test.ts).

**Decision requested of Renma maintainers.** Should Markdown dependents describe raw ID-level declarations or uniquely resolved incoming file relationships? The label and the internal index name suggest different readings. The Lean contract covers the unique resolver. A decision about Markdown belongs in its own issue and regression test.
