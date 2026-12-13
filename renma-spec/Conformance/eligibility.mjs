import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import {
  mkdtempSync,
  mkdirSync,
  writeFileSync,
  rmSync,
  readFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const project = fileURLToPath(new URL("../", import.meta.url));
if (process.argv.length !== 3)
  throw new Error("Usage: node Conformance/eligibility.mjs <renma-checkout>");
const renma = resolve(process.argv[2]);
const buildIO = ["ignore", 2, 2];
execFileSync("lake", ["build"], { cwd: project, stdio: buildIO });
execFileSync(
  process.execPath,
  [join(renma, "node_modules/typescript/bin/tsc"), "-p", "tsconfig.build.json"],
  { cwd: renma, stdio: buildIO },
);
const load = (file) => import(pathToFileURL(join(renma, "dist", file)));
const { collectRepositorySnapshot } = await load("repository-evidence.js");
const { buildSkillIndexReport } = await load("commands/skill-index.js");
const { scanFromRepositorySnapshot } = await load("scanner.js");

const skillPath = "skills/alpha/SKILL.md";
const id = "skill.alpha";
const peer = (path, id) => ({ path, id });
const profiles = [
  [],
  [peer("contexts/other.md", "skill.Alpha")],
  [peer("skills/beta/SKILL.md", id)],
  [peer("contexts/shared.md", id)],
  [peer("skills/beta/SKILL.md", id), peer("contexts/shared.md", id)],
];
const shapes = [];
for (const status of [
  null,
  "experimental",
  "stable",
  "suspended",
  "revoked",
  "deprecated",
  "archived",
]) {
  for (const valid of [true, false]) {
    for (const marker of ["absent", "valid", "invalid"]) {
      for (const peers of profiles) {
        shapes.push({ id, status, valid, marker, peers });
      }
    }
  }
}
// An omitted ID falls back to the source path, which can collide with a declared ID.
shapes.push({
  id: skillPath,
  omitId: true,
  status: null,
  valid: true,
  marker: "valid",
  peers: [peer("contexts/shadow.md", skillPath)],
});
shapes.push({ id, status: null, valid: false, marker: "ambiguous", peers: [] });
// A continuation declaration alone can establish partial adoption.
for (const continuation of ["[]", "invalid-json"]) {
  shapes.push({
    id,
    status: null,
    valid: true,
    marker: "absent",
    continuation,
    peers: [],
  });
}
// Another file can supply the only entrypoint, or both can publish.
for (const marker of ["absent", "valid"]) {
  shapes.push({
    id,
    status: null,
    valid: true,
    marker,
    peers: [{ path: "skills/beta/SKILL.md", id: "skill.beta", publish: true }],
  });
}
const cases = shapes.flatMap((shape) =>
  [false, true].map((opted) => ({ ...shape, opted })),
);
// The local frontmatter failures in these fixtures discard operational metadata.
// Publication intent is inspected independently, including on an invalid document.
const queries = cases.map((c) => {
  const effectiveId = c.valid ? c.id : skillPath;
  return {
    opted: c.opted,
    hasMetadata:
      c.marker !== "absent" ||
      c.continuation !== undefined ||
      c.peers.some((p) => p.publish),
    peerSkills: c.peers
      .filter((p) => p.path.startsWith("skills/"))
      .map((p) => ({ id: p.id, marker: p.publish ? "valid" : "absent" })),
    id: effectiveId,
    ids: [effectiveId, ...c.peers.map((p) => p.id)],
    status: c.valid ? c.status : null,
    marker: c.marker,
    valid: c.valid,
  };
});
const batch = JSON.stringify(queries);
const expected = JSON.parse(
  execFileSync("lake", ["env", "lean", "--run", "EligibilityMain.lean"], {
    cwd: project,
    input: batch,
    encoding: "utf8",
  }),
);
assert.equal(expected.length, cases.length);

function write(root, path, lines) {
  const dest = join(root, path);
  mkdirSync(dirname(dest), { recursive: true });
  writeFileSync(dest, lines.join("\n") + "\n");
}

function writeFixture(root, c) {
  write(root, "renma.config.json", [
    JSON.stringify({ skill_discovery: { adopted: c.opted } }),
  ]);
  const metadata = [];
  if (c.continuation !== undefined)
    metadata.push(`  renma.continues-with: ${JSON.stringify(c.continuation)}`);
  if (!c.omitId) metadata.push(`  renma.id: ${JSON.stringify(c.id)}`);
  if (c.status) metadata.push(`  renma.status: ${c.status}`);
  if (["suspended", "revoked"].includes(c.status)) {
    metadata.push(
      "  renma.status-reason: Review pending",
      '  renma.status-changed-at: "2026-09-12"',
    );
  }
  if (c.marker !== "absent")
    metadata.push(
      `  renma.published-entrypoint: "${c.marker === "invalid" ? "false" : "true"}"`,
    );
  if (c.marker === "ambiguous")
    metadata.push('  renma.published-entrypoint: "true"');
  write(root, skillPath, [
    "---",
    "name: alpha",
    ...(c.valid || c.marker === "ambiguous"
      ? ["description: Review the Alpha inputs."]
      : []),
    "metadata:",
    ...metadata,
    "---",
    "# Alpha",
  ]);
  for (const p of c.peers) {
    const lines = p.path.startsWith("contexts/")
      ? ["title: Peer", `id: ${JSON.stringify(p.id)}`]
      : [
          "name: beta",
          "description: Review the Beta inputs.",
          "metadata:",
          `  renma.id: ${JSON.stringify(p.id)}`,
          ...(p.publish ? ['  renma.published-entrypoint: "true"'] : []),
        ];
    write(root, p.path, ["---", ...lines, "---", "# Peer"]);
  }
}

const scratch = mkdtempSync(join(tmpdir(), "renma-eligibility-"));
try {
  for (const [i, c] of cases.entries()) {
    const dir = join(scratch, String(i));
    writeFixture(dir, c);
    const snapshot = await collectRepositorySnapshot(dir);
    const index = buildSkillIndexReport(snapshot);
    const scan = scanFromRepositorySnapshot(snapshot, {
      evaluationDate: "2026-12-13",
    });
    const row = index.skills.find((s) => s.sourcePath === skillPath);
    const label = JSON.stringify(c);
    // Check the independent fixture assumptions at the parser boundary before comparing the gates.
    assert.ok(row, label);
    assert.deepEqual(
      [
        row.id,
        row.agentSkillsValid,
        row.publication.marker.state,
        row.lifecycle ?? null,
      ],
      [queries[i].id, c.valid, c.marker, queries[i].status],
      label,
    );
    const paths = [skillPath, ...c.peers.map((p) => p.path)];
    const result = expected[i];
    const flaggedPaths = paths.filter((_, j) => result.flagged[j]).sort();
    const findings = scan.findings
      .filter((f) => f.id === "META-DUPLICATE-ASSET-ID")
      .map((f) => f.evidence.path)
      .sort();
    const actual = {
      usable: row.lifecycleActive,
      unique: row.effectiveIdUnique,
      route: row.routeEligible,
      published: row.publication.accepted,
      entries: [...index.publishedEntrypointIds].sort(),
      count: index.adoption.publishedEntrypointCount,
      metadata: index.adoption.discoveryMetadataPresent,
      state: index.adoption.state,
      mode: index.coverage.mode,
      flaggedPaths: findings,
    };
    assert.deepEqual(
      actual,
      {
        usable: result.usable,
        unique: result.unique,
        route: result.route,
        published: result.published,
        entries: [...result.entries].sort(),
        count: result.entries.length,
        metadata: queries[i].hasMetadata,
        state: result.state,
        mode: result.mode,
        flaggedPaths,
      },
      label,
    );
  }
  const sha256 = (data) => createHash("sha256").update(data).digest("hex");
  const revision = (cwd) =>
    execFileSync("git", ["rev-parse", "HEAD"], {
      cwd,
      encoding: "utf8",
    }).trim();
  console.log(
    JSON.stringify(
      {
        contract: "discovery-eligibility",
        result: "pass",
        specRevision: revision(project),
        renmaRevision: revision(renma),
        inputSha256: sha256(batch),
        repositories: cases.length,
        sourceSha256: Object.fromEntries(
          ["src/skill-discovery.ts", "src/lifecycle.ts", "src/rules.ts"].map(
            (f) => [f, sha256(readFileSync(join(renma, f)))],
          ),
        ),
      },
      null,
      2,
    ),
  );
} finally {
  rmSync(scratch, { recursive: true, force: true });
}
