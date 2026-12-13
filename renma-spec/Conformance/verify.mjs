// Node 24 runs the production TS module directly. Its only import is type-only.
import { createHash } from "node:crypto";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const project = fileURLToPath(new URL("../", import.meta.url));
const sha256 = (bytes) => createHash("sha256").update(bytes).digest("hex");

function run(program, args, cwd, input) {
  const result = spawnSync(program, args, { cwd, input, encoding: "utf8", maxBuffer: 16 << 20 });
  if (result.error) throw result.error;
  if (result.status !== 0) {
    throw new Error(`${program} ${args.join(" ")} failed\n${result.stdout}\n${result.stderr}`);
  }
  return result.stdout.trim();
}

function generatedCases() {
  const a = "skills/a/SKILL.md";
  const b = "skills/b/SKILL.md";
  const pool = [
    { id: "shared", sourcePath: a },
    { id: "shared", sourcePath: b },
    { id: a, sourcePath: b },
    { id: "alias", sourcePath: "./skills\\a/SKILL.md" },
  ];
  const targets = ["shared", "alias", a, "./" + a, b, "skills\\b/SKILL.md", "missing"];
  const cases = [];
  let lists = [[]];
  for (let size = 0; size <= 3; size++) {
    for (const [i, assets] of lists.entries()) {
      for (const target of targets) cases.push({ name: `generated/${size}/${i}/${target}`, assets, target });
    }
    if (size < 3) lists = lists.flatMap(xs => pool.map(row => [...xs, row]));
  }
  return cases;
}

// Keep the counterexample compact, including the exact TS entry point that disagreed.
function compare(module, cases, expected) {
  let checks = 0;
  for (const [i, fixture] of cases.entries()) {
    const { assets, target } = fixture;
    const prepared = module.prepareDependencyTargetResolver(assets);
    for (const declaration of ["requires_skill", "optional_skill"]) {
      const edge = { from: "root", to: target, declaration,
        kind: declaration === "requires_skill" ? "requires" : "optional", sourcePath: "skills/root/SKILL.md" };
      for (const [entry, lookup] of [
        ["direct", () => module.resolveDependencyTarget(edge, assets)],
        ["prepared", () => prepared(edge)],
      ]) {
        const row = lookup();
        const actual = row === undefined ? null : module.normalizeDependencyReference(row.sourcePath);
        if (actual !== expected[i]) {
          return { status: "mismatch", checks: checks + 1, fixture: fixture.name, assets,
            target, declaration, entry, lean: expected[i], typescript: actual };
        }
        checks++;
      }
    }
  }
  return { status: "pass", checks };
}

async function runControl(source, cases, expected) {
  const original = "idMatch?.ambiguous ||";
  if (source.split(original).length !== 2) {
    throw new Error("Mutation site changed. Review the prepared resolver and update the negative control.");
  }
  const dir = mkdtempSync(join(tmpdir(), "renma-resolver-mutant-"));
  try {
    const mutant = join(dir, "dependency-resolution.mts");
    writeFileSync(mutant, source.replace(original, "false ||"));
    const failure = compare(await import(pathToFileURL(mutant)), cases, expected);
    if (failure.status !== "mismatch" || failure.fixture !== "duplicate id across files" ||
        failure.entry !== "prepared" || failure.lean !== null || failure.typescript !== "skills/b/SKILL.md") {
      throw new Error(`Negative control missed its expected counterexample: ${JSON.stringify(failure)}`);
    }
    return failure;
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

async function verify() {
  const [repoArg, option, ...rest] = process.argv.slice(2);
  if (!repoArg || (option && option !== "--mutation-control") || rest.length) {
    throw new Error("Usage: node Conformance/verify.mjs <renma-checkout> [--mutation-control]");
  }
  const repo = resolve(repoArg);
  const sourceFile = join(repo, "src/dependency-resolution.ts");
  const source = readFileSync(sourceFile, "utf8");
  const git = (dir, ...args) => run("git", args, dir);
  const leanVersion = run("lean", ["--version"], project);
  const toolchain = readFileSync(join(project, "lean-toolchain"), "utf8").trim();
  if (!leanVersion.includes(`version ${toolchain.split(":v")[1]},`)) {
    throw new Error(`Expected ${toolchain}, found ${leanVersion}`);
  }
  run("lake", ["build"], project);
  const fixtures = readFileSync(join(project, "Fixtures/resolution.json"));
  const named = JSON.parse(fixtures);
  const cases = [...named, ...generatedCases()];
  const batch = cases.map(({ target, assets }) => ({ target, assets }));
  const input = JSON.stringify(batch);
  const expected = JSON.parse(run("lake", ["env", "lean", "--run", "Main.lean"], project, input));
  if (!Array.isArray(expected) || expected.length !== cases.length) throw new Error("Incomplete Lean output");
  for (const [i, f] of named.entries()) {
    if (expected[i] !== f.expected) {
      throw new Error(`Contract example "${f.name}": reviewed ${JSON.stringify(f.expected)}, Lean ${JSON.stringify(expected[i])}`);
    }
  }
  const comparison = compare(await import(pathToFileURL(sourceFile)), cases, expected);
  const evidence = {
    schema: "renma-spec.resolution.v1", toolchain, leanVersion, node: process.version,
    specRevision: git(project, "rev-parse", "HEAD"),
    specDirty: Boolean(git(project, "status", "--porcelain", "--", ".")),
    renmaRevision: git(repo, "rev-parse", "HEAD"), resolverSha256: sha256(source),
    inputSha256: sha256(input), named: named.length, generated: cases.length - named.length,
    lakeBuild: "pass", comparison,
  };
  if (option && comparison.status === "pass") evidence.mutationControl = await runControl(source, cases, expected);
  return evidence;
}

try {
  const evidence = await verify();
  console.log(JSON.stringify(evidence, null, 2));
  if (evidence.comparison.status !== "pass") process.exitCode = 1;
} catch (error) {
  console.error(error.message);
  process.exitCode = 2;
}
