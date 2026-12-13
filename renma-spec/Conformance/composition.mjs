// Run from renma-spec with a checkout containing Renma's locked development dependencies.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import {
  mkdirSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const project = fileURLToPath(new URL("../", import.meta.url));
if (process.argv.length !== 3)
  throw new Error("Usage: node Conformance/composition.mjs <renma-checkout>");
const renma = resolve(process.argv[2]);
execFileSync("lake", ["build"], { cwd: project, stdio: ["ignore", 2, 2] });
execFileSync(
  process.execPath,
  [join(renma, "node_modules/typescript/bin/tsc"), "-p", "tsconfig.build.json"],
  {
    cwd: renma,
    stdio: ["ignore", 2, 2],
  },
);
const { collectRepositorySnapshot } = await import(
  pathToFileURL(join(renma, "dist/repository-evidence.js"))
);
const { resolveDeclaredComposition } = await import(
  pathToFileURL(join(renma, "dist/declared-composition.js"))
);

const vertices = ["a", "b", "c", "d"];
const root = "a";
function edge(src, dst, optional = false) {
  return { src, dst, optional };
}
const examples = [
  { name: "isolated root", edges: [], required: [], optional: [] },
  {
    name: "optional parent with required child",
    edges: [edge("a", "b", true), edge("b", "c")],
    required: [],
    optional: ["b", "c"],
  },
  {
    name: "diamond upgrades the shared file",
    edges: [
      edge("a", "b", true),
      edge("a", "c"),
      edge("b", "d"),
      edge("c", "d"),
    ],
    required: ["c", "d"],
    optional: ["b"],
  },
  {
    name: "cycle back to the root",
    edges: [edge("a", "b"), edge("b", "a", true), edge("b", "b")],
    required: ["b"],
    optional: [],
  },
  {
    name: "parallel declarations",
    edges: [edge("a", "b", true), edge("a", "b"), edge("b", "d")],
    required: ["b", "d"],
    optional: [],
  },
];

// All 3^5 assignments of absent, required, optional to five directed edges.
const slots = [
  ["a", "b"],
  ["a", "c"],
  ["b", "c"],
  ["c", "b"],
  ["c", "d"],
];
function* combinations(index, edges) {
  if (index === slots.length) {
    yield edges;
    return;
  }
  const [src, dst] = slots[index];
  yield* combinations(index + 1, edges);
  for (const optional of [false, true]) {
    yield* combinations(index + 1, [...edges, edge(src, dst, optional)]);
  }
}
const cases = [
  ...examples,
  ...Array.from(combinations(0, []), (edges, i) => ({
    name: `graph-${i}`,
    edges,
  })),
];
const input = JSON.stringify(
  cases.map(({ edges }) => ({ vertices, root, edges })),
);
const expected = JSON.parse(
  execFileSync("lake", ["env", "lean", "--run", "CompositionMain.lean"], {
    cwd: project,
    input,
    encoding: "utf8",
  }),
);
assert.equal(expected.length, cases.length);

async function fromRepository(dir, edges) {
  const contexts = join(dir, "contexts");
  mkdirSync(contexts, { recursive: true });
  for (const id of vertices) {
    const declarations = [];
    for (const [optional, field] of [
      [false, "requires_context"],
      [true, "optional_context"],
    ]) {
      const targets = edges
        .filter((e) => e.src === id && e.optional === optional)
        .map((e) => e.dst);
      if (targets.length)
        declarations.push(`${field}: ${JSON.stringify(targets)}`);
    }
    writeFileSync(
      join(contexts, id + ".md"),
      [
        "---",
        `id: ${id}`,
        `title: Context ${id}`,
        "owner: maintainers",
        ...declarations,
        "---",
        `# Context ${id}`,
        "",
      ].join("\n"),
    );
  }
  const { catalog } = await collectRepositorySnapshot(dir);
  const report = resolveDeclaredComposition(catalog, root, {
    evaluationDate: "2026-12-13",
  });
  // Sorting removes report presentation order. Retain duplicates so they fail comparison.
  return {
    required: report.requiredAssets.map((a) => a.id).sort(),
    optional: report.optionalAssets.map((a) => a.id).sort(),
  };
}

const scratch = mkdtempSync(join(tmpdir(), "renma-composition-"));
try {
  for (const [i, c] of cases.entries()) {
    if (i < examples.length) {
      assert.deepEqual(
        expected[i],
        { required: c.required, optional: c.optional },
        `reviewed fixture: ${c.name}`,
      );
    }
    const actual = await fromRepository(join(scratch, String(i)), c.edges);
    assert.deepEqual(
      actual,
      expected[i],
      JSON.stringify({
        fixture: c.name,
        edges: c.edges,
        lean: expected[i],
        typescript: actual,
      }),
    );
  }
  const revision = (cwd) =>
    execFileSync("git", ["rev-parse", "HEAD"], {
      cwd,
      encoding: "utf8",
    }).trim();
  const digest = (data) => createHash("sha256").update(data).digest("hex");
  console.log(
    JSON.stringify(
      {
        contract: "composition-membership",
        result: "pass",
        renmaRevision: revision(renma),
        specRevision: revision(project),
        inputSha256: digest(input),
        compositionSourceSha256: digest(
          readFileSync(join(renma, "src/declared-composition.ts")),
        ),
        named: examples.length,
        generated: cases.length - examples.length,
        reportsCompared: cases.length,
      },
      null,
      2,
    ),
  );
} finally {
  rmSync(scratch, { recursive: true, force: true });
}
