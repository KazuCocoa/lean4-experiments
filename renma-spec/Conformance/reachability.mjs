// Only usable continuation edges go into the oracle. Rejected raw declarations are
// supplied separately to the real Markdown fixtures to exercise that boundary.
import assert from "node:assert/strict";
import { isDeepStrictEqual } from "node:util";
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

if (process.argv.length !== 3)
  throw new Error("Usage: node Conformance/reachability.mjs <renma-checkout>");
const project = fileURLToPath(new URL("../", import.meta.url));
const renma = resolve(process.argv[2]);
const buildIO = ["ignore", 2, 2];
execFileSync("lake", ["build"], { cwd: project, stdio: buildIO });
execFileSync(
  process.execPath,
  [join(renma, "node_modules/typescript/bin/tsc"), "-p", "tsconfig.build.json"],
  { cwd: renma, stdio: buildIO },
);
const load = (path) => import(pathToFileURL(join(renma, "dist", path)));
const { collectRepositorySnapshot } = await load("repository-evidence.js");
const { buildSkillIndexReport } = await load("commands/skill-index.js");

function fixture(name, vertices, roots, routes, opts = {}) {
  return {
    name,
    vertices,
    roots,
    routes,
    opted: true,
    ineligible: [],
    extras: [],
    ...opts,
  };
}
const examples = [
  fixture(
    "different entrypoint distances",
    ["a", "b", "c", "d"],
    ["a", "b"],
    [
      ["a", "c"],
      ["c", "d"],
      ["b", "d"],
    ],
  ),
  fixture(
    "cycle through both entrypoints and self-loop",
    ["a", "b", "c", "z"],
    ["a", "b"],
    [
      ["a", "c"],
      ["c", "b"],
      ["b", "a"],
      ["a", "a"],
    ],
  ),
  fixture(
    "short route competes with detour",
    ["a", "b", "c", "d", "e"],
    ["a"],
    [
      ["a", "b"],
      ["a", "c"],
      ["c", "d"],
      ["d", "e"],
      ["b", "e"],
    ],
  ),
  fixture(
    "rejected continuation cannot bridge to an eligible file",
    ["a", "b", "c", "d"],
    ["a"],
    [["a", "b"]],
    {
      ineligible: ["c"],
      extras: [
        ["a", "b"],
        ["a", "c"],
        ["c", "d"],
        ["a", "missing"],
        ["a", "context.peer"],
      ],
      context: true,
    },
  ),
  fixture("inactive row without evaluation", ["a", "b"], [], [], {
    opted: false,
    ineligible: ["b"],
  }),
];
// The one-way bridge cannot merge components. Publication is irrelevant to cycle diagnostics.
examples.push(
  fixture(
    "disconnected cycles with a one-way bridge",
    ["a", "b", "c", "d", "z"],
    [],
    [
      ["a", "b"],
      ["b", "a"],
      ["b", "b"],
      ["b", "c"],
      ["c", "c"],
      ["z", "d"],
    ],
    { opted: false },
  ),
);
const cases = [...examples];
const vertices = ["a", "b", "c"];
const slots = vertices.flatMap((a) =>
  vertices.filter((b) => b !== a).map((b) => [a, b]),
);
for (let mask = 0; mask < 2 ** slots.length; mask++) {
  const routes = slots.filter((_, i) => mask & (1 << i));
  for (const roots of [[], ["a"], ["a", "b"]]) {
    for (const opted of [false, true]) {
      cases.push(
        fixture(
          `mask-${mask}/roots-${roots.join("")}/adopted-${opted}`,
          vertices,
          roots,
          routes,
          { opted },
        ),
      );
    }
  }
}
function compareIds(left, right) {
  if (left === right) return 0;
  return left < right ? -1 : 1;
}
const queries = cases.map((c) => ({
  routes: [...c.routes].sort(
    ([from, to], [otherFrom, otherTo]) =>
      compareIds(from, otherFrom) || compareIds(to, otherTo),
  ),
  roots: [...c.roots].sort(),
  vertices: [...c.vertices].sort(),
  ineligible: c.ineligible,
  opted: c.opted,
  metadata: Boolean(c.roots.length || c.routes.length || c.extras.length),
}));
const batch = JSON.stringify(queries);
const oracle = JSON.parse(
  execFileSync("lake", ["env", "lean", "--run", "ReachabilityMain.lean"], {
    cwd: project,
    input: batch,
    encoding: "utf8",
    maxBuffer: 16 << 20,
  }),
);
assert.equal(oracle.length, cases.length);
assert.deepEqual(oracle[0].skills.d, {
  state: "reachable",
  reason: "reachable-through-usable-route",
  sourceEntrypointIds: ["a", "b"],
  minimumDepth: 1,
});
assert.equal(oracle[1].skills.a.minimumDepth, 0);
assert.deepEqual(oracle[1].skills.a.sourceEntrypointIds, ["a", "b"]);
assert.equal(oracle[2].skills.e.minimumDepth, 2);
assert.equal(oracle[3].skills.d.state, "not-reached");

assert.deepEqual(oracle[5].cycles, [
  {
    members: ["a", "b"],
    edges: [
      ["a", "b"],
      ["b", "a"],
      ["b", "b"],
    ],
    selfLoop: false,
  },
  { members: ["c"], edges: [["c", "c"]], selfLoop: true },
]);

function writeRepository(dir, c) {
  mkdirSync(dir);
  writeFileSync(
    join(dir, "renma.config.json"),
    JSON.stringify({ skill_discovery: { adopted: c.opted } }),
  );
  if (c.context) {
    mkdirSync(join(dir, "contexts"));
    writeFileSync(
      join(dir, "contexts", "peer.md"),
      "---\nid: context.peer\ntitle: Peer\n---\n# Peer\n",
    );
  }
  for (const id of c.vertices) {
    const targets = [...c.routes, ...c.extras]
      .filter(([a]) => a === id)
      .map(([, b]) => b);
    const lines = [
      "---",
      `name: ${id}`,
      `description: Review the ${id} inputs.`,
      "metadata:",
      `  renma.id: ${id}`,
    ];
    if (c.roots.includes(id))
      lines.push('  renma.published-entrypoint: "true"');
    if (c.ineligible.includes(id)) lines.push("  renma.status: deprecated");
    if (targets.length)
      lines.push(`  renma.continues-with: '${JSON.stringify(targets)}'`);
    mkdirSync(join(dir, "skills", id), { recursive: true });
    writeFileSync(
      join(dir, "skills", id, "SKILL.md"),
      [...lines, "---", `# ${id}`, ""].join("\n"),
    );
  }
}

const scratch = mkdtempSync(join(tmpdir(), "renma-discovery-walks-"));
try {
  for (const [i, c] of cases.entries()) {
    const dir = join(scratch, String(i));
    writeRepository(dir, c);
    const index = buildSkillIndexReport(await collectRepositorySnapshot(dir));
    const actual = {
      skills: Object.fromEntries(
        index.skills.map((s) => [s.id, s.reachability]),
      ),
      reachable: index.reachableDiscoveryEligibleSkillIds,
      notReached: index.notReachedDiscoveryEligibleSkillIds,
      complete: index.coverage.complete,
      cycles: index.diagnostics.discovery
        .filter((d) => d.code === "DISCOVERY-ROUTE-CYCLE")
        .map((d) => ({
          members: d.details.cycleSkillIds,
          selfLoop: d.details.selfLoop,
          edges: d.details.cycleRoutes.map((r) => [r.sourceId, r.targetId]),
        })),
    };
    if (!isDeepStrictEqual(actual, oracle[i])) {
      const mismatch = { fixture: c, lean: oracle[i], typescript: actual };
      throw new Error(
        "Discovery comparison failed: " + JSON.stringify(mismatch),
      );
    }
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
        contract: "discovery-reachability",
        result: "pass",
        renmaRevision: revision(renma),
        specRevision: revision(project),
        named: examples.length,
        generated: cases.length - examples.length,
        reportsCompared: cases.length,
        inputSha256: digest(JSON.stringify(cases)),
        discoverySourceSha256: digest(
          readFileSync(join(renma, "src/skill-discovery.ts")),
        ),
      },
      null,
      2,
    ),
  );
} finally {
  rmSync(scratch, { recursive: true, force: true });
}
