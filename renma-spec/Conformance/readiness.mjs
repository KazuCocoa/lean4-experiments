// Compare the final level assigned by the real readiness report builder.
// Inputs to Lean are the observed score and check statuses of each report.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";
import { resolve, join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const project = fileURLToPath(new URL("../", import.meta.url));
if (process.argv.length !== 3)
  throw new Error("Usage: node Conformance/readiness.mjs <renma-checkout>");
const renma = resolve(process.argv[2]);
const streams = ["ignore", 2, 2];
execFileSync("lake", ["build"], { cwd: project, stdio: streams });
execFileSync(
  process.execPath,
  [join(renma, "node_modules/typescript/bin/tsc"), "-p", "tsconfig.build.json"],
  { cwd: renma, stdio: streams },
);
const { buildReadinessReport } = await import(
  pathToFileURL(join(renma, "dist/commands/readiness.js"))
);

// Twenty nodes let ownership penalties span single-point increments. Other
// findings shift the interval and introduce a score-independent failing check.
function graph(unowned) {
  const nodes = Array.from({ length: 20 }, (_, i) => {
    const owner = i < unowned ? null : "maintainers";
    return {
      id: `skill.s${i}`,
      kind: "skill",
      sourcePath: `skills/s${i}/SKILL.md`,
      status: "stable",
      tags: [],
      ownership: {
        declaredOwner: owner,
        effectiveOwner: owner,
        source: owner ? "declared" : "unowned",
      },
    };
  });
  return {
    root: "/fixture",
    view: "full",
    scannedFileCount: nodes.length,
    nodeCount: nodes.length,
    edgeCount: 0,
    nodes,
    edges: [],
  };
}

function finding(id, severity, category) {
  return {
    id,
    title: id,
    severity,
    category,
    confidence: "high",
    evidence: {
      path: "skills/s0/SKILL.md",
      startLine: 1,
      endLine: 1,
      snippet: id,
    },
    whyItMatters: "Readiness fixture.",
    remediation: "Review the fixture.",
  };
}
const warnings = [
  finding("QUAL-MISSING-ROUTING-CLARITY", "medium", "quality"),
  finding("QUAL-MISSING-COMPLETION-CRITERIA", "medium", "quality"),
];
const blocker = finding("SUPPORT-MISSING-PATH", "high", "structure");
const cases = [];
for (let unowned = 0; unowned <= 20; unowned++) {
  for (let warningCount = 0; warningCount <= warnings.length; warningCount++) {
    for (const blocked of [false, true]) {
      const findings = warnings.slice(0, warningCount);
      if (blocked) findings.push(blocker);
      const report = buildReadinessReport(graph(unowned), findings);
      cases.push({
        unowned,
        warningCount,
        blocked,
        score: report.score,
        checks: report.checks.map((c) => c.status),
        actual: report.level,
      });
    }
  }
}
const input = JSON.stringify(
  cases.map(({ score, checks }) => ({ score, checks })),
);
const levels = JSON.parse(
  execFileSync("lake", ["env", "lean", "--run", "ReadinessMain.lean"], {
    cwd: project,
    input,
    encoding: "utf8",
  }),
);
assert.equal(levels.length, cases.length);
for (const [i, c] of cases.entries()) {
  assert.equal(c.actual, levels[i], JSON.stringify({ ...c, lean: levels[i] }));
}
// Ensure the generated reports really reach both sides of both documented thresholds.
for (const [score, level] of [
  [69, "not_ready"],
  [70, "needs_attention"],
  [89, "needs_attention"],
  [90, "ready"],
  [100, "ready"],
]) {
  assert.ok(
    cases.some(
      (c) =>
        c.score === score && !c.checks.includes("fail") && c.actual === level,
    ),
    `Missing no-failure witness for score ${score}`,
  );
  assert.ok(
    cases.some(
      (c) =>
        c.score === score &&
        c.checks.includes("fail") &&
        c.actual === "not_ready",
    ),
    `Missing veto witness for score ${score}`,
  );
}
const revision = (cwd) =>
  execFileSync("git", ["rev-parse", "HEAD"], { cwd, encoding: "utf8" }).trim();
const hash = (bytes) => createHash("sha256").update(bytes).digest("hex");
console.log(
  JSON.stringify(
    {
      contract: "readiness-level",
      result: "pass",
      renmaRevision: revision(renma),
      specRevision: revision(project),
      reports: cases.length,
      distinctScores: new Set(cases.map((c) => c.score)).size,
      inputSha256: hash(input),
      sourceSha256: hash(
        readFileSync(join(renma, "src/commands/readiness.ts")),
      ),
    },
    null,
    2,
  ),
);
