// C03/C04 acceptance checks (2026/2026-11-cf-140-feat-agent-card-reconcile):
// the card-runner plugin CORE — C04 lifts the inert first landing into the
// prompt-hook leg (C04), the question flow (C08), the detect leg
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
// (the question-notify.test.ts placement rule).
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
//     needs, and a ctx whose log itself throws still resolves. C04 lifts
//     the inert law: setup registers EXACTLY ONE prompt hook (the board-block
//     leg, agent-filtered on the exact-name BOARD_COORD_AGENTS quadruple) +
//     the /reload-board-context command, and NO claim-time tool hook — that
//     leg is retired, not migrated (same commit the board context plugin
//     dies; a second live prompt hook would double-inject).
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
//     TOLERANT decode (the claimOnce proven shape, NOT the board context plugin's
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
//     haNotify: boolean, forge: { enabled: boolean, baseUrl: string | null,
//     owner: string | null, repo: string | null } }>
//     env = { runtimeDir: string, fs?, log?: (msg)=>void } — reads
//     <runtimeDir>/.pipeline/config.json at setup through the seam; PER-KEY
//     wrong-type fallback WITHOUT coercion (a wrong-typed value takes its
//     default, it is never Number()'d/trimmed into shape); malformed file =
//     all defaults + EXACTLY one log line; the result carries the CARD-
//     RUNNER KEYS ONLY (foreign keys in the file are dropped). Defaults:
//     forwardCap 5, questionWindowMs 900000, haNotify true, forge
//     { enabled: true, baseUrl: null, owner: null, repo: null } and board
//     baseUrl null (AD-478 C09: host/owner/repo are site facts supplied by
//     config only — no compiled-in host). The lease-era plugin's loader
//     stayed untouched while it lived — disjoint keys, same file, both read
//     independently (cf-140 C15 retired it; card-runner is the sole reader
//     now).
//   localIso(ms: number) -> string   (RE-HOMED leaf — the single
//     implementation moved here from the lease-era plugin's L234-267
//     semantics (cf-140 C15), the cf-96 OQ4 law: workspace-offset
//     ISO-8601, UTC Z when $TZ is unresolvable;
//     Date.parse(localIso(x)) === x). The plugin became a leaf importer of
//     this home while it lived (`import { localIso } from "../card-runner/
//     index.ts"` — sanctioned, registers nothing twice) and re-exported it
//     for importers (the board context plugin's import leg died at C04 with
//     its file — pipeline-locks is the standing importer until C15).
//   ZERO-ctx.storage law: the whole file never references ctx.storage (the
//     filesystem + shared db only — the M1 law, grep-pinned in t9 below and
//     in C04's b10 arm across the whole file).

import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, readdirSync, mkdtempSync } from "node:fs";
import { execFileSync } from "node:child_process";
import * as fs from "node:fs/promises";
import * as os from "node:os";
import * as path from "node:path";

import * as plugin from "../../.opencode/plugin/card-runner/index.ts";

// cf-140 C21 re-scope (2026-11-26, pre-move): the plugin is being split
// into a module set under .opencode/plugin/card-runner/ (the C21 probe
// proved plugin discovery is dir-index-only — a nested .ts is never a
// plugin entry, so the split is safe). The claims below are about the
// plugin as a whole, so the read is the concatenation of every .ts in
// the directory (sorted, newline-joined). Pre-move the set is {index.ts}
// — byte-identical to the old single-file read; post-move it covers every
// leg module without a re-pin. Only the read's scope changed; every
// assertion is verbatim (change SCOPE, never the CLAIM).
function pluginSource(): string {
  const dir = ".opencode/plugin/card-runner";
  return readdirSync(dir)
    .filter((f: string) => f.endsWith(".ts"))
    .sort()
    .map((f: string) => readFileSync(path.join(dir, f), "utf8"))
    .join("\n");
}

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
  it("a ctx with every surface missing but the location fixture resolves and degrades with lines", async () => {
    const lines: string[] = [];
    // Location fixture (C15 AC11, registry F-2 shape): without it setup's
    // audit write resolves the root through process.cwd()'s .git file
    // (worktree -> MAIN checkout) — the fixture keeps the degrade test's
    // writes in a temp root (verified by per-arm state diff, never local
    // observation). Every other surface stays missing — that is the hostile.
    const runtimeDir = mkdtempSync(path.join(os.tmpdir(), "card-runner-core-"));
    const hostile: Record<string, any> = {
      location: { directory: runtimeDir, project: { canonical: runtimeDir } },
      log: (m: string) => lines.push(String(m)),
    };
    await mod.default.setup(hostile);
    assert.ok(lines.length >= 1, "the degrade must speak at least one line (a silent degrade hides the failure class)");
  });
  it("a ctx whose log itself throws still resolves (the throw cannot escape)", async () => {
    // Location fixture (C15 AC11, registry F-2 shape) — same rationale as the
    // hostile-above test: the setup audit write stays in a temp root.
    const runtimeDir = mkdtempSync(path.join(os.tmpdir(), "card-runner-core-"));
    const hostile: Record<string, any> = {
      location: { directory: runtimeDir, project: { canonical: runtimeDir } },
      log: () => { throw new Error("log boom"); },
    };
    await mod.default.setup(hostile);
  });
  it("C04 lifts the inert law: EXACTLY ONE prompt hook + the /reload-board-context command (the board context plugin dies in the same commit — a second live prompt hook would double-inject)", async () => {
    const hooks: Array<[string, any]> = [];
    const commands: Record<string, any> = {};
    const specs: any[] = [];
    // Location fixture (C15 AC11, registry F-2 shape) — same rationale as the
    // t2 hostile tests: keeps this registration test's setup writes in a temp
    // root instead of the main checkout's live .pipeline/.
    const runtimeDir = mkdtempSync(path.join(os.tmpdir(), "card-runner-core-"));
    const fake: Record<string, any> = {
      location: { directory: runtimeDir, project: { canonical: runtimeDir } },
      session: {
        hook: (name: string, fn: any) => { hooks.push([name, fn]); },
        prompt: async () => { /* the reload command posts through it at invocation */ },
      },
      command: {
        register: (name: string, spec: any) => { commands[name] = spec; specs.push(spec); },
        transform: async (fn: (c: any) => void) => { await fn({ add: (s: any) => { commands[s.name] = s; specs.push(s); } }); },
      },
      log: () => { /* degrade lines */ },
    };
    await mod.default.setup(fake);
    // PART-B RE-PIN: setup now also registers the compaction hook (the
    // lease's last live law migrated in the same commit that retired it) —
    // the array grew, but the LAWS this arm guards did not change: exactly
    // one prompt hook (double-injection rule) AND exactly one compaction
    // hook (single-owner rule, repo-wide — h5 pins it at the file level).
    // Counts per name, plus a closed SET of hook types: membership alone
    // would let a second prompt (or compaction) slip through the combined
    // array, which is precisely the planted-duplicate case this arm must
    // redden (proven in the part-B mirror).
    const promptHooks = hooks.filter(([n]) => n === "prompt");
    const compactionHooks = hooks.filter(([n]) => n === "compaction");
    assert.equal(promptHooks.length, 1, "EXACTLY ONE ctx.session.hook('prompt') — a second live prompt hook double-injects (the board context plugin deletion landed in the same commit on purpose)");
    assert.equal(compactionHooks.length, 1, "EXACTLY ONE ctx.session.hook('compaction') — the repo-wide single-owner rule (h5 scans the files; this scans the registrations; a planted second one reddens HERE)");
    assert.deepEqual([...new Set(hooks.map(([n]) => n))].sort(), ["compaction", "prompt"], "no hook type beyond the two owners is registered (the closed-set law the old exact-array pin carried, kept as a set now that the roster legitimately grew)");
    assert.ok(typeof promptHooks[0][1] === "function" && typeof compactionHooks[0][1] === "function", "both hooks carry handler functions, not bare names");
    assert.ok(commands["reload-board-context"], "the /reload-board-context command is registered when the host provides ctx.command (the migrated manual refresh surface — its name legitimately contains the substring)");
  });
  it("the agent filter is exact-name on the AD-386 C04 roster — a prefix match would admit the -extended class, and the retired names must REJECT", () => {
    const is = seam("isBoardCoordAgent");
    for (const agent of ["agent-board-coord", "agent-variant-coord", "agent-dep-coord", "agent-card-reconcile"]) {
      assert.equal(is(agent), true, `${agent} must pass the filter (the AD-386 C04 + AD-379 C04 roster: the two coord survivors + dep-coord + the reconciler — the four former coord sources retired in one roster collapse)`);
    }
    for (const agent of ["agent-board-coord-extended", "agent-coord", "agent-board", "agent-board-dispatch", "agent-coord-local", "agent-coord-pr", "agent-board-coord-local", "agent-board-coord-pr", "agent-local-coord", "code", ""]) {
      assert.equal(is(agent as any), false, `${String(agent)} must not pass (EXACT name — a prefix match catches unrelated agents and re-injects broadly; a retired name passing again would mean a deleted agent's name stayed in or rejoined the injection roster)`);
    }
  });
  it("the retired claim-time leg is ABSENT from the source (no execute.after / amendAnswer / CLAIM_TOOLS anywhere)", () => {
    const src = pluginSource();
    assert.ok(!/CLAIM_TOOLS|amendAnswer|execute\.after/.test(src), "the claim-time card-details hook family (CLAIM_TOOLS / execute.after / amendAnswer) must be RETIRED, not migrated — the interim law is the coord calling get_card_details itself once (C05 lands the CARD.yaml dump contract)");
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
  it("a stringified at reads back as a number (NOT the board context plugin's failed typeof === 'number')", async () => {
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
// The forge default is the AD-478 C09 null shape: enabled keeps its
// default, but baseUrl/owner/repo are site facts that only `forge.*`
// config supplies (an unset forge answers unknown, never a guessed host).
// The board.* keys (the C15 config consolidation) carry the same law:
// identifiers default, baseUrl is null until configured.
const FORGE_C13 = { enabled: true, baseUrl: null, owner: null, repo: null };
const BOARD_C15 = { boardTitle: "AI-Dev", boardSlug: "ai-dev", boardId: null, swimlaneTitle: "In Process", timeoutListTitle: "Timeout", baseUrl: null };

function assertForgeShape(forge: any): void {
  assert.ok(forge && typeof forge === "object", "the forge key is a shape (the C03 contract)");
  assert.ok(JSON.stringify(forge) === JSON.stringify(FORGE_C13), `the forge default must be the AD-478 C09 null shape (${JSON.stringify(FORGE_C13)}) — got ${JSON.stringify(forge)}`);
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
    assert.deepEqual(cfg.forge, { enabled: true, baseUrl: null, owner: null, repo: null }, "the missing sub-keys fill with null defaults (AD-478 C09), got " + JSON.stringify(cfg.forge));
    await a.cleanup();
  });
});

// --- h4: the C15 config consolidation (AC9 — the surviving keys, the dead keys) --
describe("h4: readConfig consolidation — the board keys land, the lease keys die quietly (C15 AC9)", () => {
  it("the board key lands with the C15 defaults (designed red before C15 dev absorbs the surviving keys)", async () => {
    const a = await makeEnv();
    const cfg = await seam("readConfig")(a.env);
    assert.ok("board" in cfg, "the board key is part of the consolidated card-runner config (C15: haNotify + board.{boardTitle,swimlaneTitle,timeoutListTitle} survive; the stale/timer/throttle/lock-loss keys die with their mechanisms)");
    assert.deepEqual(cfg.board, BOARD_C15, "the board defaults are the repo's board identity (AI-Dev / ai-dev / null boardId / In Process / Timeout / null baseUrl — AD-478 C09: no compiled-in host)");
    await a.cleanup();
  });
  it("legal overrides land key-by-key; the rest stays default", async () => {
    const a = await makeEnv();
    await fs.mkdir(path.join(a.env.runtimeDir, ".pipeline"), { recursive: true });
    await fs.writeFile(path.join(a.env.runtimeDir, ".pipeline", "config.json"), JSON.stringify({ haNotify: false, board: { timeoutListTitle: "Dead" } }));
    const cfg = await seam("readConfig")(a.env);
    assert.equal(cfg.haNotify, false, "the surviving key overrides");
    assert.deepEqual(cfg.board, { ...BOARD_C15, timeoutListTitle: "Dead" }, "the board override is per-sub-key (the other sub-keys stay default)");
    assert.equal(cfg.forwardCap, 5);
    await a.cleanup();
  });
  // AD-478 C09 (supersedes the AD-296 C06 Q14 fallback): the host is a CONFIG
  // VALUE only — the default is null, and an explicit board.baseUrl wins
  // over the empty default per-sub-key. A re-point is config-only.
  it("an explicit board.baseUrl config value wins over the null default, per-sub-key (AD-478 C09)", async () => {
    const a = await makeEnv();
    await fs.mkdir(path.join(a.env.runtimeDir, ".pipeline"), { recursive: true });
    await fs.writeFile(path.join(a.env.runtimeDir, ".pipeline", "config.json"), JSON.stringify({ board: { baseUrl: "https://boards.spencerslab.com" } }));
    const cfg = await seam("readConfig")(a.env);
    assert.equal(cfg.board.baseUrl, "https://boards.spencerslab.com", "the config value wins over the null default (the human host arrives ONLY through config or a handed value)");
    assert.deepEqual(cfg.board, { ...BOARD_C15, baseUrl: "https://boards.spencerslab.com" }, "the override is per-sub-key — the rest of the board defaults stand");
    await a.cleanup();
  });
  // AD-478 C09: the forge half of the same law — an explicit forge.* config
  // wins over the null defaults per-sub-key, and an unset forge stays null
  // (the f4 arm pins the leg-level unknown answer on those nulls).
  it("an explicit forge config wins over the null defaults, per-sub-key (AD-478 C09)", async () => {
    const a = await makeEnv();
    await fs.mkdir(path.join(a.env.runtimeDir, ".pipeline"), { recursive: true });
    await fs.writeFile(path.join(a.env.runtimeDir, ".pipeline", "config.json"), JSON.stringify({ forge: { baseUrl: "https://forge.example.org", owner: "Other", repo: "Repo" } }));
    const cfg = await seam("readConfig")(a.env);
    assert.deepEqual(cfg.forge, { enabled: true, baseUrl: "https://forge.example.org", owner: "Other", repo: "Repo" }, "the explicit forge config wins over the null defaults; enabled keeps its own default");
    await a.cleanup();
  });
  it("an unset forge degrades to null — no silent host substitution (AD-478 C09)", async () => {
    const a = await makeEnv();
    await fs.mkdir(path.join(a.env.runtimeDir, ".pipeline"), { recursive: true });
    await fs.writeFile(path.join(a.env.runtimeDir, ".pipeline", "config.json"), JSON.stringify({ forge: { enabled: true } }));
    const cfg = await seam("readConfig")(a.env);
    assert.deepEqual(cfg.forge, { enabled: true, baseUrl: null, owner: null, repo: null }, "nothing configured ⇒ null (the host comes only from config)");
    await a.cleanup();
  });
  it("an unset board.baseUrl degrades to null — no silent host substitution (AD-478 C09)", async () => {
    const a = await makeEnv();
    await fs.mkdir(path.join(a.env.runtimeDir, ".pipeline"), { recursive: true });
    await fs.writeFile(path.join(a.env.runtimeDir, ".pipeline", "config.json"), JSON.stringify({ board: { boardId: "TNQJ2BrXenZovngTS" } }));
    const cfg = await seam("readConfig")(a.env);
    assert.equal(cfg.board.baseUrl, null, "nothing configured ⇒ null (missing config degrades to null + report; the host comes only from config)");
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
    const src = pluginSource();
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

// --- t11: the runtime directory stays ignored (lease K1 successor) ----------
describe("t11: .pipeline/ remains gitignored with the plugin-owned stores (the lease's K1 gitignore leg, succession-table S5)", () => {
  it("the repo's .gitignore carries the .pipeline/ entry, and git-check-ignore confirms it governs the card-runner stores", () => {
    // K1-4 successor: the lease plugin pinned its lock dir out of git; the
    // successor stores (runs rows, children twins, timeouts + awaiting-answers
    // jsonl, events.log) live under the SAME .pipeline/ root and must stay
    // untracked when part B deletes the lease plugin — the ignore entry
    // OUTLIVES the plugin, this arm is what keeps that from silently
    // reversing.
    const ignore = readFileSync(".gitignore", "utf8").split("\n").map((l: string) => l.trim());
    assert.ok(ignore.includes(".pipeline/"), "the .pipeline/ ignore line stands (it was the lease plugin's law; the registry inherits the root)");
    for (const probe of [".pipeline/runs/AD-140.json", ".pipeline/children/x.json", ".pipeline/timeouts.jsonl", ".pipeline/events.log"]) {
      let ignored = false;
      try {
        execFileSync("git", ["check-ignore", "-q", probe], { stdio: "ignore" });
        ignored = true;
      } catch {
        ignored = false;
      }
      assert.ok(ignored, `git itself treats ${probe} as ignored (the entry governs, not just exists)`);
    }
  });
});
