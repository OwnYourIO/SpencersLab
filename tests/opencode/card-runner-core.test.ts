// C03 acceptance checks (2026/2026-11-cf-140-feat-agent-card-reconcile): the
// card-runner plugin CORE — the inert first landing of the plugin that will
// own the prompt-hook leg (C04), the question flow (C08), the detect leg
// (C12), the forge linkage (C13), the registry (C14) and the compaction
// re-home (C15). This file pins the core: the export shape, the degrade-
// never-throw setup, the resolve-root chain (the D10 port), the once-mark
// module (filesystem, no TTL, sweep), the config reader (per-key fallback,
// card-runner keys only), the ZERO-ctx.storage law, and the localIso
// re-home (cf96-tz stays the shell home; this file is the TS parity arm).
//
// Run from the repo root: node --test tests/opencode/card-runner-core.test.ts
// (Node v26 type-strips the .ts directly; no build step, no npm deps, no
// network — tmp dirs and the fakes below are the only collaborators).
//
// This file lives in the repo-root tests/ tree, deliberately NOT under
// .opencode/: plugin discovery loads every .ts it scans there, so a test file
// inside the plugin dir would be imported as a plugin entry at server startup
// (the question-notify.test.ts / board-context.test.ts placement rule).
//
// Red before C03: the module does not exist yet, so the import below fails
// the whole file with ERR_MODULE_NOT_FOUND — an honest structural red naming
// the missing implementation, never a broken harness.
//
// SEAM CONTRACT (what dev must export from .opencode/plugin/card-runner/index.ts
// — named exports, also reachable off the default export object; C04–C15 add
// to the surface, so the export set stays additive):
//   default export { id, setup }: id === "local.card-runner"; setup(ctx) is
//     async and its WHOLE BODY is degrade-never-throw (D31): a ctx with every
//     surface missing resolves with one degrade line per missing leg it
//     needs, and a ctx whose log itself throws still resolves. The C03
//     landing registers NO hooks, NO tools, NO commands (the inert-plugin
//     law — a half-wired hook would fire on hot reload into live sessions;
//     the prompt hook lands in C04, the same commit board-context dies).
//   resolveRoot(deps, startDir: string) -> Promise<string>   (the D10 port —
//     card-runner's OWN copy; NO cross-import of non-leaf machinery — the
//     lease-era plugin's copy died with the plugin, cf-140 C15)
//     deps = { canonical?: string|null, readFile?: (path)=>Promise<string> }
//     chain: deps.canonical -> startDir/.git "gitdir: <root>/.git/worktrees/
//     <name>" (strip the suffix) -> startDir; every miss falls through;
//     never throws (a rejecting readFile falls to startDir).
//   writeOnceMark(env, sessionID: string, at?: number) -> Promise<void>
//     env = { runtimeDir: string (the canonical root), fs: a node:fs/promises
//     subset (mkdir, writeFile, rename, rm, readdir, stat, readFile),
//     now(): number } — writes {at: at ?? env.now()} to
//     <runtimeDir>/.pipeline/once/<sessionID>.json as a tmp sibling +
//     rename (the writeLockAtomic discipline: a torn file is unreadable
//     state, not free state). A failing tmp write leaves a pre-existing mark
//     INTACT and leaves no ".tmp" entry in the directory.
//   readOnceMark(env, sessionID: string) -> Promise<number|null>
//     TOLERANT decode (the claimOnce proven shape, NOT board-context's
//     failed typeof === "number"): {at} as an epoch-ms number OR a
//     stringified number both read back as the number; missing file /
//     malformed JSON / wrong shape -> null, NEVER a throw. NO TTL: a mark of
//     any age (a 7 h-old stamp included) reads back — once per session,
//     period; stale marks die by sweep, not by age.
//   sweepOnceMarks(env, stateOf: (sessionID)=>"live"|"terminal"|"archived")
//     -> Promise<void>
//     walks <runtimeDir>/.pipeline/once/ and removes the marks of sessions
//     stateOf classifies terminal or archived; live marks untouched.
//     BEST-EFFORT housekeeping: any fs failure resolves silently (never
//     throws — a broken .pipeline/ must not take the plugin down).
//   readConfig(env) -> Promise<{ forwardCap: number, questionWindowMs: number,
//     haNotify: boolean, forge: { enabled: boolean, baseUrl: string, owner:
//     string, repo: string } }>
//     env = { runtimeDir: string, fs?, log?: (msg)=>void } — reads
//     <runtimeDir>/.pipeline/config.json at setup through the seam; PER-KEY
//     wrong-type fallback WITHOUT coercion (a wrong-typed value takes its
//     default, it is never Number()'d/trimmed into shape); malformed file =
//     all defaults + EXACTLY one log line; the result carries the CARD-
//     RUNNER KEYS ONLY (foreign keys in the file are dropped). Defaults:
//     forwardCap 5, questionWindowMs 900000, haNotify true, forge
//     { enabled: false, baseUrl: "", owner: "", repo: "" } (C13's disabled-
//     leg defaults). The lease-era plugin's loader stayed untouched while it
//     lived — disjoint keys, same file, both read independently (cf-140 C15
//     retired it; card-runner is the sole reader now).
//   localIso(ms: number) -> string   (RE-HOMED leaf — the single
//     implementation moved here from the lease-era plugin's L234-267
//     semantics (cf-140 C15), the cf-96 OQ4 law: workspace-offset
//     ISO-8601, UTC Z when $TZ is unresolvable;
//     Date.parse(localIso(x)) === x). The plugin became a leaf importer of
//     this home while it lived (`import { localIso } from "../card-runner/
//     index.ts"` — sanctioned, registers nothing twice) and re-exported it
//     for importers; board-context re-points the same way and now imports
//     the leaf directly.
//   ZERO-ctx.storage law: the whole file never references ctx.storage (the
//     filesystem + shared db only — the M1 law, grep-pinned in t9 below and
//     in C04's b10 arm across the whole file).

import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import * as fs from "node:fs/promises";
import * as os from "node:os";
import * as path from "node:path";

import * as plugin from "../../.opencode/plugin/card-runner/index.ts";

const mod = plugin as Record<string, any>;

function seam(name: string): (...args: any[]) => any {
  const fn = mod[name];
  if (typeof fn !== "function") {
    throw new Error(
      `plugin seam "${name}" is not exported (see the SEAM CONTRACT header — dev must export it from .opencode/plugin/card-runner/index.ts)`,
    );
  }
  return fn;
}

// The injected env for the once-mark + config legs: a node:fs/promises
// subset backed by a real tmp dir (the shipped code path is the tested code
// path), with single fs members overridable for failure injection. The
// runtimeDir override is the two-process shape: a FRESH env object sharing
// the directory is a reader with empty in-memory state.
async function makeEnv(overrides: Record<string, any> = {}) {
  const real = {
    mkdir: fs.mkdir,
    writeFile: fs.writeFile,
    rename: fs.rename,
    rm: fs.rm,
    readdir: fs.readdir,
    stat: fs.stat,
    readFile: fs.readFile,
  };
  let now = Date.now();
  const logLines: string[] = [];
  const runtimeDir = overrides.runtimeDir ?? await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-core-"));
  return {
    env: {
      runtimeDir,
      fs: { ...real, ...overrides.fs },
      now: () => now,
      log: (msg: string) => { logLines.push(String(msg)); },
    },
    setNow: (n: number) => { now = n; },
    logLines,
    cleanup: () => fs.rm(runtimeDir, { recursive: true, force: true }),
  };
}

// --- t1: the export shape --------------------------------------------------
describe("t1: default-export shape {id, setup} + the id literal (C03 AC1/AC5)", () => {
  it("default export is a plain object with id + async setup (NOT Plugin.define)", () => {
    const d = mod.default;
    assert.ok(d, "the default export must be the { id, setup } shape (the aislop-gate house shape, shared with the lease-era plugin)");
    assert.equal(typeof d.setup, "function", "setup must be a function");
    assert.ok(d.setup.constructor.name === "AsyncFunction" || String(d.setup).includes("[async],") || String(d.setup).startsWith("async"), "setup must be async (the degrade-never-throw body)");
  });
  it("the id literal is local.card-runner", () => {
    assert.equal(mod.default.id, "local.card-runner");
  });
});

// --- t2: setup degrade-never-throw (hostile ctx) + the inert-law pin -------
describe("t2: setup never throws on a hostile ctx (C03 AC5, D31 degrade law)", () => {
  it("a ctx with every surface missing resolves and degrades with lines", async () => {
    const lines: string[] = [];
    const hostile: Record<string, any> = { log: (m: string) => lines.push(String(m)) };
    await mod.default.setup(hostile);
    assert.ok(lines.length >= 1, "the degrade must speak at least one line (a silent degrade hides the failure class)");
  });
  it("a ctx whose log itself throws still resolves (the throw cannot escape)", async () => {
    const hostile: Record<string, any> = { log: () => { throw new Error("log boom"); } };
    await mod.default.setup(hostile);
  });
  it("C03 registers no hooks, no tools, no commands (the inert-plugin law)", async () => {
    const hooks: string[] = [];
    const tools: string[] = [];
    const commands: string[] = [];
    const fake: Record<string, any> = {
      session: { hook: (name: string) => { hooks.push(name); } },
      tool: { register: (name: string) => { tools.push(name); } },
      command: { register: (name: string) => { commands.push(name); } },
      log: () => { /* degrade lines */ },
    };
    await mod.default.setup(fake);
    assert.deepEqual(hooks, [], "C03 must register NO ctx.session.hook (the prompt hook is C04's, same commit as the board-context deletion — a half-wired hook fires on hot reload into live sessions)");
    assert.deepEqual(tools, [], "C03 must register NO ctx.tool");
    assert.deepEqual(commands, [], "C03 must register NO ctx.command");
  });
});

// --- t3: the resolve-root chain (the D10 port) ------------------------------
describe("t3: resolveRoot — canonical -> worktree gitdir parse -> start-dir, never throws (C03 AC1)", () => {
  it("a canonical root short-circuits the chain", async () => {
    const out = await seam("resolveRoot")({ canonical: "/w/canonical", readFile: async () => { throw new Error("must not be read"); } }, "/w/start");
    assert.equal(out, "/w/canonical");
  });
  it("a worktree .git file's gitdir line resolves to the gitdir root (suffix stripped)", async () => {
    const out = await seam("resolveRoot")(
      { canonical: null, readFile: async (p: string) => { assert.equal(p, "/w/start/.git"); return "gitdir: /repo/.git/worktrees/card-runner\n"; } },
      "/w/start",
    );
    assert.equal(out, "/repo");
  });
  it("a missing .git file falls through to the start dir", async () => {
    const out = await seam("resolveRoot")({ canonical: undefined, readFile: async () => { throw new Error("ENOENT"); } }, "/w/start");
    assert.equal(out, "/w/start");
  });
  it("a rejecting readFile never throws — it falls to the start dir", async () => {
    const out = await seam("resolveRoot")({ canonical: null, readFile: async () => { throw new Error("EACCES"); } }, "/w/start");
    assert.equal(out, "/w/start");
  });
});

// --- t4: the once-mark write/read round-trip (two-process shape) ------------
describe("t4: once-mark write/read via tmp+rename (C03 AC4)", () => {
  it("a mark written through one env instance reads back through a fresh one (the file answers — AC4's two-process shape)", async () => {
    const a = await makeEnv();
    await seam("writeOnceMark")(a.env, "ses_write");
    // The FRESH reader: a new env object sharing the runtimeDir (empty
    // in-memory state — the file is the only shared state).
    const b = await makeEnv({ runtimeDir: a.env.runtimeDir });
    const got = await seam("readOnceMark")(b.env, "ses_write");
    assert.equal(typeof got, "number", "the fresh reader must get the mark from the FILE (its in-memory state is empty — the exact failure class the old in-memory guard had)");
    await a.cleanup();
  });
  it("an injected tmp-write failure leaves the pre-existing mark intact and no .tmp entry behind", async () => {
    const base = await makeEnv();
    await seam("writeOnceMark")(base.env, "ses_torn", 111);
    const env = {
      ...base.env,
      fs: {
        ...base.env.fs,
        writeFile: async (p: string, data: any) => {
          if (String(p).includes(".tmp")) throw new Error("injected write failure");
          return fs.writeFile(p, data);
        },
      },
    };
    try { await seam("writeOnceMark")(env, "ses_torn", 222); } catch { /* the honest reject is acceptable — the invariants below are the law */ }
    const files = await fs.readdir(path.join(base.env.runtimeDir, ".pipeline", "once"));
    assert.ok(!files.some((f) => f.includes(".tmp")), "no torn .tmp entry may remain after a failed write (a torn file is unreadable state, not free state)");
    const intact = JSON.parse(await fs.readFile(path.join(base.env.runtimeDir, ".pipeline", "once", "ses_torn.json"), "utf8"));
    assert.equal(intact.at, 111, "the pre-existing mark must survive a failed rewrite byte-intact");
    await base.cleanup();
  });
});

// --- t5: the tolerant decode -------------------------------------------------
describe("t5: readOnceMark tolerant decode (the claimOnce proven shape)", () => {
  it("a stringified at reads back as a number (NOT board-context's failed typeof === 'number')", async () => {
    const a = await makeEnv();
    await fs.mkdir(path.join(a.env.runtimeDir, ".pipeline", "once"), { recursive: true });
    await fs.writeFile(path.join(a.env.runtimeDir, ".pipeline", "once", "ses_str.json"), JSON.stringify({ at: "1732000000000" }));
    const got = await seam("readOnceMark")(a.env, "ses_str");
    assert.equal(got, 1732000000000, "the stringified value must decode to the number (the claimOnce proven shape)");
    await a.cleanup();
  });
  it("malformed JSON reads as no mark and never throws", async () => {
    const a = await makeEnv();
    await fs.mkdir(path.join(a.env.runtimeDir, ".pipeline", "once"), { recursive: true });
    await fs.writeFile(path.join(a.env.runtimeDir, ".pipeline", "once", "ses_bad.json"), "{not json");
    const got = await seam("readOnceMark")(a.env, "ses_bad");
    assert.equal(got, null);
    await a.cleanup();
  });
  it("a missing file reads as no mark and never throws", async () => {
    const a = await makeEnv();
    const got = await seam("readOnceMark")(a.env, "ses_absent");
    assert.equal(got, null);
    await a.cleanup();
  });
});

// --- t6: NO-TTL — age never suppresses ---------------------------------------
describe("t6: NO-TTL — a mark of any age still suppresses (C03: the 6 h TTL re-injection leg dies)", () => {
  it("a mark 7 h old still reads back (once per session, period — stale marks die by sweep, not by age)", async () => {
    const a = await makeEnv();
    const sevenHoursAgo = Date.now() - 7 * 60 * 60 * 1000;
    await seam("writeOnceMark")(a.env, "ses_old", sevenHoursAgo);
    const got = await seam("readOnceMark")(a.env, "ses_old");
    assert.equal(got, sevenHoursAgo, "a 7 h-old mark must still answer (the TTL re-injection leg is dead; bounded store life is the sweep's job)");
    await a.cleanup();
  });
});

// --- t7: the sweep — best-effort housekeeping --------------------------------
describe("t7: sweepOnceMarks — terminal/archived removed, live untouched, failure silent (C03: §2.2 timeouts-hoard lesson)", () => {
  it("terminal and archived session marks are removed, live marks untouched", async () => {
    const a = await makeEnv();
    await seam("writeOnceMark")(a.env, "ses_live");
    await seam("writeOnceMark")(a.env, "ses_term");
    await seam("writeOnceMark")(a.env, "ses_arch");
    await seam("sweepOnceMarks")(a.env, (id: string) => (id === "ses_term" ? "terminal" : id === "ses_arch" ? "archived" : "live"));
    const files = await fs.readdir(path.join(a.env.runtimeDir, ".pipeline", "once"));
    assert.ok(files.includes("ses_live.json"), "live marks must survive the sweep");
    assert.ok(!files.includes("ses_term.json"), "terminal marks must be swept");
    assert.ok(!files.includes("ses_arch.json"), "archived marks must be swept");
    await a.cleanup();
  });
  it("a failing sweep resolves silently (never throws — a broken .pipeline/ must not take the plugin down)", async () => {
    const a = await makeEnv();
    const failing = { ...a.env, fs: { ...a.env.fs, readdir: async () => { throw new Error("injected readdir failure"); } } };
    await seam("sweepOnceMarks")(failing, () => "terminal");
  });
});

// --- t8: the config reader ----------------------------------------------------
// The forge default is state-tolerant (the A22 pattern): the C03 tip ships
// the disabled-leg shape (enabled false, empty baseUrl), the C13+ tip the
// O5-RULED canonical surface (enabled true, the forge defaults). Both are
// the law at their tip — any other shape reddens either way. The board.*
// keys (the C15 config consolidation) are state-tolerant the same way:
// present at the C15+ tip, absent before.
const FORGE_C03 = { enabled: false, baseUrl: "", owner: "", repo: "" };
const FORGE_C13 = { enabled: true, baseUrl: "https://git.spencerslab.com", owner: "CuratedForest", repo: "SpencersLab" };
const BOARD_C15 = { boardTitle: "AI-Dev", swimlaneTitle: "In Process", timeoutListTitle: "Timeout" };

function assertForgeShape(forge: any): void {
  assert.ok(forge && typeof forge === "object", "the forge key is a shape (the C03 contract)");
  const c03 = JSON.stringify(forge) === JSON.stringify(FORGE_C03);
  const c13 = JSON.stringify(forge) === JSON.stringify(FORGE_C13);
  assert.ok(c03 || c13, `the forge default is neither the C03 disabled shape (${JSON.stringify(FORGE_C03)}) nor the C13 canonical shape (${JSON.stringify(FORGE_C13)}) — got ${JSON.stringify(forge)}`);
}

function assertCoreShape(cfg: any): void {
  assert.equal(cfg.forwardCap, 5);
  assert.equal(cfg.questionWindowMs, 900000);
  assert.equal(cfg.haNotify, true);
  assertForgeShape(cfg.forge);
  if ("board" in cfg) {
    assert.deepEqual(cfg.board, BOARD_C15, "a present board key carries the C15 defaults (the consolidation)");
  }
}

describe("t8: readConfig — per-key fallback without coercion, card-runner keys only (C03 AC1; C15 state-tolerant)", () => {
  it("a missing file answers every default", async () => {
    const a = await makeEnv();
    const cfg = await seam("readConfig")(a.env);
    assertCoreShape(cfg);
    await a.cleanup();
  });
  it("a wrong-typed value takes its default WITHOUT coercion (never Number()ed into shape; the board key too, once landed)", async () => {
    const a = await makeEnv();
    await fs.mkdir(path.join(a.env.runtimeDir, ".pipeline"), { recursive: true });
    await fs.writeFile(path.join(a.env.runtimeDir, ".pipeline", "config.json"), JSON.stringify({ forwardCap: "five", haNotify: "yes", board: "AI-Dev" }));
    const cfg = await seam("readConfig")(a.env);
    assert.equal(cfg.forwardCap, 5, "a string forwardCap must fall back to the 5 default, not be coerced");
    assert.equal(cfg.haNotify, true, "a string haNotify must fall back to the true default, not be coerced");
    if ("board" in cfg) {
      assert.deepEqual(cfg.board, BOARD_C15, "a string board must fall back to the default board per key, not be coerced into shape");
    }
    await a.cleanup();
  });
  it("a malformed file answers all defaults + EXACTLY one log line", async () => {
    const a = await makeEnv();
    await fs.mkdir(path.join(a.env.runtimeDir, ".pipeline"), { recursive: true });
    await fs.writeFile(path.join(a.env.runtimeDir, ".pipeline", "config.json"), "{not json");
    const cfg = await seam("readConfig")(a.env);
    assertCoreShape(cfg);
    assert.equal(a.logLines.length, 1, "a malformed file degrades with one line (more is noise, zero hides the degrade)");
    await a.cleanup();
  });
  it("foreign keys are dropped — the result carries the card-runner keys only", async () => {
    const a = await makeEnv();
    await fs.mkdir(path.join(a.env.runtimeDir, ".pipeline"), { recursive: true });
    await fs.writeFile(path.join(a.env.runtimeDir, ".pipeline", "config.json"), JSON.stringify({ forwardCap: 3, foreignKey: "drop me" }));
    const cfg = await seam("readConfig")(a.env);
    assert.equal(cfg.forwardCap, 3);
    assert.ok(!("foreignKey" in cfg), "foreign keys must not leak into the card-runner config shape (the C15 dead lease keys are the same law — the h4 arm pins them)");
    await a.cleanup();
  });
  it("a partial forge object fills its missing sub-keys with defaults (state-tolerant: the C03 disabled fill or the C13 canonical fill)", async () => {
    const a = await makeEnv();
    await fs.mkdir(path.join(a.env.runtimeDir, ".pipeline"), { recursive: true });
    await fs.writeFile(path.join(a.env.runtimeDir, ".pipeline", "config.json"), JSON.stringify({ forge: { enabled: true } }));
    const cfg = await seam("readConfig")(a.env);
    assert.equal(cfg.forge.enabled, true, "the set sub-key stands");
    assert.ok(
      JSON.stringify(cfg.forge) === JSON.stringify({ enabled: true, baseUrl: "", owner: "", repo: "" }) ||
        JSON.stringify(cfg.forge) === JSON.stringify({ enabled: true, baseUrl: "https://git.spencerslab.com", owner: "CuratedForest", repo: "SpencersLab" }),
      `the missing sub-keys fill with a tip's defaults, got ${JSON.stringify(cfg.forge)}`,
    );
    await a.cleanup();
  });
});

// --- h4: the C15 config consolidation (AC9 — the surviving keys, the dead keys) --
describe("h4: readConfig consolidation — the board keys land, the lease keys die quietly (C15 AC9)", () => {
  it("the board key lands with the C15 defaults (designed red before C15 dev absorbs the surviving keys)", async () => {
    const a = await makeEnv();
    const cfg = await seam("readConfig")(a.env);
    assert.ok("board" in cfg, "the board key is part of the consolidated card-runner config (C15: haNotify + board.{boardTitle,swimlaneTitle,timeoutListTitle} survive; the stale/timer/throttle/lock-loss keys die with their mechanisms)");
    assert.deepEqual(cfg.board, BOARD_C15, "the board defaults are the repo's board identity (AI-Dev / In Process / Timeout)");
    await a.cleanup();
  });
  it("legal overrides land key-by-key; the rest stays default", async () => {
    const a = await makeEnv();
    await fs.mkdir(path.join(a.env.runtimeDir, ".pipeline"), { recursive: true });
    await fs.writeFile(path.join(a.env.runtimeDir, ".pipeline", "config.json"), JSON.stringify({ haNotify: false, board: { timeoutListTitle: "Dead" } }));
    const cfg = await seam("readConfig")(a.env);
    assert.equal(cfg.haNotify, false, "the surviving key overrides");
    assert.deepEqual(cfg.board, { ...BOARD_C15, timeoutListTitle: "Dead" }, "the board override is per-sub-key (the other two sub-keys stay default)");
    assert.equal(cfg.forwardCap, 5);
    await a.cleanup();
  });
  it("the dead lease keys are ignored WITHOUT error (staleMs, timerMs, reapEveryMs, hookThrottleMs, maxWorkers, strictLockLoss, releaseOnFailure — the mechanisms are gone)", async () => {
    const a = await makeEnv();
    await fs.mkdir(path.join(a.env.runtimeDir, ".pipeline"), { recursive: true });
    await fs.writeFile(
      path.join(a.env.runtimeDir, ".pipeline", "config.json"),
      JSON.stringify({ staleMs: 60000, timerMs: 300000, reapEveryMs: 600000, hookThrottleMs: 30000, maxWorkers: 3, strictLockLoss: false, releaseOnFailure: true }),
    );
    const cfg = await seam("readConfig")(a.env);
    for (const dead of ["staleMs", "timerMs", "reapEveryMs", "hookThrottleMs", "maxWorkers", "strictLockLoss", "releaseOnFailure"]) {
      assert.ok(!(dead in cfg), `the dead lease key ${dead} must not leak into the card-runner config (it dies with its mechanism — not with an error)`);
    }
    assertCoreShape(cfg);
    await a.cleanup();
  });
});

// --- t9: the ZERO-ctx.storage law (grep arm) ---------------------------------
describe("t9: zero ctx.storage references (the M1 law, grep-pinned)", () => {
  it("the plugin source never references ctx.storage (filesystem + shared db only)", () => {
    const src = readFileSync(".opencode/plugin/card-runner/index.ts", "utf8");
    assert.ok(!src.includes("ctx.storage"), "ctx.storage must never appear — the once-mark + config ride the filesystem at the canonical root; a storage reference is the M1 violation the house greps for");
  });
});

// --- t10: the re-homed localIso (cf96-tz stays the shell home) ---------------
describe("t10: localIso parity — the instant-preserving stamp (cf-96 OQ4 law)", () => {
  it("Date.parse(localIso(x)) === x across the instant shapes", () => {
    const localIso = seam("localIso");
    for (const x of [0, 1732000000000, Date.now()]) {
      assert.equal(Date.parse(localIso(x)), x, `round-trip for ${x}`);
    }
  });
  it("the stamp carries an explicit timezone designator (workspace offset, or Z when $TZ is unresolvable — never a naive local stamp)", () => {
    const localIso = seam("localIso");
    const s = localIso(1732000000000);
    assert.ok(/Z$|[+-]\d{2}:?\d{2}$/.test(s), `expected a Z or an explicit trailing offset — got ${s}`);
  });
});
