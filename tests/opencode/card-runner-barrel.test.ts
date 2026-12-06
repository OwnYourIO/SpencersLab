// C12 M8-5 acceptance check (2026/2026-11-cf-140-feat-agent-card-reconcile):
// the BARREL-STAYS-THE-SOLE-ENTRY law — the plugin's discovery surface is
// the directory index (the C21 probe: plugin discovery is dir-index-only —
// a nested .ts is never a plugin entry, so the split is safe), and a leg
// loaded as an entry point crashes on the barrel's eager Object.assign TDZ
// (a designed state, never a support path — the CI pin proposal, landed as
// this test-side arm).
//
// The leg set is RE-DERIVED from the barrel's own module references (never
// inherited as a count): every `from "./<leg>.ts"` in index.ts is a leg —
// a new leg module added to the barrel extends arm (b) automatically, and
// the named set is the assertion (eighteen after cf-164 C04's reconcile split
// added reconcile on top of C17's mount: the crash/clean side of every new
// leg is MEASURED by child-import per leg, never inherited from a
// declaration — being a leg does not determine which side it lands on).
//
// Arm (a): the BARREL-first child loads and uses a live seam (the control
// that keeps arm (b) from being vacuous — a barrel that resolved to an
// empty module would not be caught by (b) alone; (a) exercises the
// surface: a named seam's typeof + a call-time use of the back-edge
// binding localIso, which is what "loaded cleanly" means).
// Arm (b): a LEG-first child (one per derived leg) — the crash set is the
// pinned contract: block-fetch, block-hook, core, detect, the three detect sub-legs, forge, the three C14 legs (registry, registry-store, firewall), the four C15 legs (alerts, clock, commands, compaction) and C17's mount REJECT at load
// with the named TDZ error ("before initialization") — the leg's back-edge
// import triggers the barrel's evaluation while the shared core leg is
// still in-progress, and the barrel's Object.assign reads a core const the
// in-progress module has not yet declared (a designed state, never a
// support path). The question leg is the structural exception, pinned as
// such (observation for the dev lane, not a support path: question's
// barrel import precedes its core import, so the barrel pulls core in
// FRESH — fully evaluated — before its Object.assign runs, and the barrel
// reads only question's hoisted function bindings from the in-progress
// question module; the discovery surface stays the dir index — the law
// binds discovery, the crash state is the back-edge structure's shadow).
//
// Run from the repo root: node --test tests/opencode/card-runner-barrel.test.ts
// (Node v26 type-strips the .ts imports directly; no build step, no npm
// deps — the child processes are the only collaborators: throwaway scripts
// in mkdtemp dirs, never a mutation of the live plugin).
import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { rm } from "node:fs/promises";
import { execFileSync } from "node:child_process";
import * as os from "node:os";
import * as path from "node:path";
import { pathToFileURL } from "node:url";

const PLUGIN_DIR = ".opencode/plugin/card-runner";

// The leg set, re-derived from the barrel's own module references (never
// inherited as a count).
function derivedLegs(): string[] {
  const src = readFileSync(path.join(PLUGIN_DIR, "index.ts"), "utf8");
  const names = new Set<string>();
  const re = /from "\.\/([a-zA-Z0-9_-]+)\.ts"/g;
  let m: RegExpExecArray | null;
  while ((m = re.exec(src))) names.add(m[1]);
  return [...names].sort();
}

// One throwaway child process importing the given module (the absolute
// path's file URL — the child is a .mjs, the imported plugin file is .ts,
// type-stripped by Node v26). Returns the exit code + both streams.
function runChild(dir: string, name: string, modulePath: string, useSurface: boolean): { code: number; stdout: string; stderr: string } {
  const script = path.join(dir, `child-${name}.mjs`);
  const url = JSON.stringify(pathToFileURL(modulePath).href);
  const body = useSurface
    ? `import m from ${url};\nconsole.log("loaded", typeof m.applyCardTick, typeof m.localIso, m.localIso(Date.parse("2026-11-24T12:00:00Z")));\n`
    : `import ${url};\nconsole.log("loaded");\n`;
  writeFileSync(script, body);
  try {
    const stdout = execFileSync(process.execPath, [script], { encoding: "utf8", cwd: process.cwd() });
    return { code: 0, stdout: String(stdout), stderr: "" };
  } catch (err: any) {
    return { code: Number.isFinite(err?.status) ? err.status : 1, stdout: String(err?.stdout ?? ""), stderr: String(err?.stderr ?? "") };
  }
}

describe("M8-5: the barrel-stays-the-sole-entry law (the C21 probe pin, the CI pin proposal)", () => {
  const legs = derivedLegs();
  it("the derived leg set is the EIGHTEEN named legs (re-derived from the barrel's own imports — never inherited as a count; a new leg module extends the arm set automatically)", () => {
    assert.deepEqual(
      legs,
      ["alerts", "block-fetch", "block-hook", "clock", "commands", "compaction", "core", "detect", "detect-classify", "detect-forward", "detect-render", "firewall", "forge", "mount", "question", "reconcile", "registry", "registry-store"],
      `the barrel's leg set is the eighteen named legs (re-derived from index.ts's module references — C13 added forge, C22's split added the three detect sub-legs, C14 added registry, registry-store and firewall, C15 phase 1 added alerts, clock, commands and compaction, C17's seams-aggregator split added mount, cf-164 C04's reconcile split added reconcile — every one MEASURED TDZ-side by child-import, not declared-and-believed; each announce is a re-pin), got: ${legs}`,
    );
  });
  it("arm (a): the BARREL-first child loads and uses a live seam (the control: the barrel resolves to a real surface — typeof on a named seam + a call-time use of the back-edge binding localIso; a barrel that resolved to an empty module would pass arm (b) vacuously and be caught only here)", () => {
    const tmp = mkdtempSync(path.join(os.tmpdir(), "card-runner-barrel-"));
    try {
      const r = runChild(tmp, "barrel", path.join(PLUGIN_DIR, "index.ts"), true);
      assert.equal(r.code, 0, `the barrel-first child must load cleanly (the barrel is the sanctioned entry — the discovery surface is the dir index): ${r.stderr}`);
      assert.ok(
        /^loaded function function \d{4}-/.test(r.stdout),
        `the loaded barrel must expose a LIVE surface — typeof applyCardTick 'function', typeof localIso 'function', and a call-time use of the back-edge binding (the deferred cross-module read that makes the barrel-first load clean), got: ${r.stdout}`,
      );
    } finally {
      void rm(tmp, { recursive: true, force: true });
    }
  });
  // The per-leg contract (pinned, with the mechanism named per leg): the
  // seventeen back-edge legs reject with the named TDZ error (forge joins them
  // at C13 — measured: its leg-first child dies on 'BOARD_COORD_AGENTS' at
  // index.ts:425; C22's three detect sub-legs, C14's registry,
  // registry-store and firewall, C15's alerts, clock, commands and
  // compaction, C17's mount, and cf-164 C04's reconcile (measured at this
  // tip: its leg-first child dies on 'BOARD_COORD_AGENTS' before
  // initialization) all JOINED MEASURED TDZ-side by per-leg child-import,
  // never inherited from a declaration — a clean leg placed
  // in this list would be a false pin; mount was re-measured at this tip:
  // its leg-first child dies on 'BOARD_COORD_AGENTS' before initialization
  // at the barrel's Object.assign line); question loads cleanly
  // (barrel-before-core import order —
  // the barrel reads only question's hoisted functions, and the window
  // consts it carries live in core, fully evaluated before the barrel's
  // Object.assign runs). The named set and TDZ_LEGS must move TOGETHER: the
  // per-leg loops iterate the static lists, so a leg added to one only
  // leaves its crash unpinned while the partition arm still reads green.
  const TDZ_LEGS = ["alerts", "block-fetch", "block-hook", "clock", "commands", "compaction", "core", "detect", "detect-classify", "detect-forward", "detect-render", "firewall", "forge", "mount", "reconcile", "registry", "registry-store"];
  const CLEAN_LEGS = ["question"];
  it("the derived leg set partitions into the TDZ crash set and the clean-load set (the partition IS the back-edge structure — a change to either side is a contract change, not a refactor)", () => {
    assert.deepEqual(
      legs.filter((l: string) => TDZ_LEGS.includes(l)).sort(),
      TDZ_LEGS,
      `the TDZ crash set is the seventeen back-edge legs, got: ${legs}`,
    );
    assert.deepEqual(
      legs.filter((l: string) => CLEAN_LEGS.includes(l)).sort(),
      CLEAN_LEGS,
      `the clean-load set is the question leg (the structural exception, pinned — never a support path), got: ${legs}`,
    );
  });
  // COVER-EQUALITY (repair round, routed from C14 review Minor 2): the
  // one-sided-announce hole has been REPRODUCED FOUR TIMES (C13's original
  // demonstration, the C22 tripwire, the C22 review's residual-gap note,
  // C14's remove-firewall-from-TDZ-ONLY mutant reading 14/14 green). The
  // partition arm asserts each static list ⊆ derived; neither direction
  // forces TDZ ∪ CLEAN to COVER the derived set, so documentation was the
  // only enforcement — and documentation is not holding. This arm makes the
  // half-announce STRUCTURALLY unsatisfiable: a leg missing from both lists
  // reddens here even when the named list was updated correctly.
  it("the two lists COVER the derived set exactly (cover-equality: TDZ ∪ CLEAN == legs AND TDZ ∩ CLEAN == ∅ — the fourth-times-reproduced one-sided announce becomes impossible, not discouraged)", () => {
    assert.deepEqual(
      [...TDZ_LEGS, ...CLEAN_LEGS].sort(),
      legs.slice().sort(),
      `cover-equality violated: TDZ_LEGS (${TDZ_LEGS.length}) + CLEAN_LEGS (${CLEAN_LEGS.length}) must equal the derived set (${legs.length}) exactly — a derived leg in neither list means its crash-or-clean behaviour is UNPINNED while every other arm reads green`,
    );
    const doubleBooked = TDZ_LEGS.filter((l: string) => CLEAN_LEGS.includes(l));
    assert.deepEqual(doubleBooked, [], `no leg may sit on both sides (a leg cannot be a pinned crash AND a pinned clean load): ${JSON.stringify(doubleBooked)}`);
  });
  for (const leg of TDZ_LEGS) {
    it(`arm (b): the LEG-first child (${leg}) REJECTS at load with the named TDZ error ("before initialization") — the leg's back-edge import triggers the barrel's evaluation while the shared core leg is in-progress, and the barrel's Object.assign reads a core const the in-progress module has not yet declared (a designed state, never a support path)`, () => {
      const tmp = mkdtempSync(path.join(os.tmpdir(), "card-runner-barrel-"));
      try {
        const r = runChild(tmp, leg, path.join(PLUGIN_DIR, `${leg}.ts`), false);
        assert.notEqual(r.code, 0, `a leg loaded as the entry point must crash (the designed state): exit ${r.code}`);
        assert.ok(
          r.stderr.includes("before initialization"),
          `the crash must be the named TDZ error (ReferenceError: Cannot access '<binding>' before initialization — the barrel's eager Object.assign reads a const the in-progress module has not yet declared), got: ${r.stderr.slice(0, 400)}`,
        );
      } finally {
        void rm(tmp, { recursive: true, force: true });
      }
    });
  }
  for (const leg of CLEAN_LEGS) {
    it(`arm (b): the LEG-first child (${leg}) loads CLEANLY (the pinned structural exception — question's barrel import precedes its core import, so the barrel pulls core in fresh and reads only question's hoisted functions; the discovery surface stays the dir index — the crash state is the back-edge shadow, the law binds discovery)`, () => {
      const tmp = mkdtempSync(path.join(os.tmpdir(), "card-runner-barrel-"));
      try {
        const r = runChild(tmp, leg, path.join(PLUGIN_DIR, `${leg}.ts`), false);
        assert.equal(r.code, 0, `the ${leg}-first child must load cleanly (the pinned exception — not a support path; the barrel's surface still stands, arm (a) pins it): ${r.stderr}`);
        assert.ok(r.stdout.startsWith("loaded"), `the ${leg} entry must complete evaluation (the entry ran to its console.log), got: ${r.stdout}`);
      } finally {
        void rm(tmp, { recursive: true, force: true });
      }
    });
  }
});
