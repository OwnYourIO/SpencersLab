// C14 acceptance checks (2026/2026-11-cf-140-feat-agent-card-reconcile): the
// card-runner RUN REGISTRY + ZOMBIE FIREWALL + registration-verb tools
// (B2/B3). The registry is the durable, cross-process, restart-surviving
// answer to "which session runs which card" — visible to both server
// processes, consulted before ANY spawn. The firewall re-keyed on it designs
// OUT the LOCK_LOST false-positive storm class (RV §2b.5): the stop state is
// a registry-READ verdict, not an accumulated marker. The pipeline_* tool
// surface is redefined as registration verbs (names KEPT — the re-pin-
// minimizing ruling); pipeline_heartbeat is RETIRED (liveness is derived from
// session records now, never beaten — "idle = dead" is the doctrine the
// pivot exists to kill). ALL lease vocabulary is GONE from the tool contract
// (no pipeline-set derivation, no Pipeline: label reads, no shared input, no
// lock files — P1: NO kv migration; the disk seed covers the only state
// worth keeping).
//
// The verdict split (C14 Notes, documented in the header): agent decides
// board actions; plugin decides write-guards. The dead verdict arrives as the
// plugin's OWN tick-side session-record read — the leg that refreshes
// lastSeenAt also classifies terminal+idle+no-successor rows as dead; the
// reconciler's doctrine verdict and the plugin's registry verdict read the
// SAME signals.
//
// Run from the repo root: node --test tests/opencode/card-runner-registry.test.ts
// (Node v26 type-strips the .ts directly; no build step, no npm deps, no
// external network — the fakes below are the only collaborators; the store
// legs run against real tmp dirs, the two-instance arm is the two-env shape,
// the tool verbs are invoked through the captured registration exactly as on
// the live build).
//
// Red before C14: the card-runner registry leg does not exist yet, so the
// import below fails the whole file with ERR_MODULE_NOT_FOUND — an honest
// structural red naming the missing implementation, never a broken harness.
// The lease test families were retired with the plugin in cf-140 C15; this
// suite is the replacement coverage that landed FIRST, so the suite total
// never dipped between chunks (AC1).
//
// SEAM CONTRACT (what dev must export from .opencode/plugin/card-runner/
// index.ts — the C03 core + C04 hook surface + C08 question leg + C10
// clearQuestionRecord + C12 detection leg + C13 forge leg are additive; C14
// adds the registry + firewall + verb redefinition):
//   default export { id, setup } — setup ADDITIONALLY: scans
//     .pipeline/runs/*.json and rebuilds the in-process state (the
//     restart-resume property, B3); refreshes lastSeenAt from session
//     records where reachable (env.getSession, tick-refreshed from session-
//     record timestamps — NOT beats); runs the ONE-TIME cutover seed from
//     legacy .pipeline/locks/*.json holder rows (cardId+sessionID+setId+
//     stamps → registry rows flagged seeded:"locks"; idempotent — a row
//     already present wins; the lock files are left as FROZEN FORENSICS,
//     never deleted — the C15 deletion chunk doesn't touch them either).
//     setup registers EXACTLY THREE pipeline_* tools through
//     ctx.tool.transform(editor.add({name, description, inputSchema,
//     execute(args, context)})) — pipeline_claim, pipeline_release,
//     pipeline_status. pipeline_heartbeat is RETIRED (not registered).
//     context = { session: { id } } — the calling session's identity.
//   pipeline_claim(cardId, cardTitle?) — REGISTERS the run: writes/refreshes
//     the row for the calling session. already_held posture KEPT (one card
//     per session — checked against the registry AND the in-process map, the
//     restart-empties-cache lesson): a re-claim of the SAME card by the same
//     session refreshes (ok); a registration of a DIFFERENT card by a
//     session already holding one is refused (one card per session). A row
//     held by a DIFFERENT live session answers {ok:false,
//     reason:"already_registered", holder:{…}} — informative, NOT a refusal
//     class the doctrine escalates (the registry's only hard refusals are
//     one-card-per-session and a live foreign holder OF THE SAME CARD, which
//     is the Executing-membership doctrine's job). NO pipeline-set
//     derivation, NO Pipeline: label reads, NO shared input, NO lock files.
//   pipeline_release(outcome) — RETIRES the row (status ended, outcome
//     recorded — vocabulary done|abandoned|handoff kept, the engine never
//     branches on it) + runs the WAKE leg (WAKE_AGENTS, outcome-blind,
//     self-healing — the release-wake contract verbatim; every non-empty
//     release wakes the tracked session, a wake that cannot be addressed
//     costs only the wake).
//   pipeline_status — registry read (rows for this session + a named card;
//     the lastReap-era meta is replaced by the reconciler's dead-run
//     forensics stamps).
//   The row: .pipeline/runs/<cardId>.json — {cardId, cardNumber, slug,
//     sessionID, location (directory), setId (run identity, randomUUID per
//     registration), registeredAt, lastSeenAt, status: "live"|"ended"|"dead",
//     supersededSessionID?/supersededSetId?/supersededAt?, planFolder?
//     (resolved lazily by the join module), at} — tmp+rename atomic,
//     tolerant decode, ONE row per card (the current run; the repair round's
//     status machine (8a9ce8b10, MAJOR-1): the OCCUPANT is always "live" — a
//     claim that displaced a non-ended foreign holder carries the
//     superseded* lineage naming the displaced session, and "superseded"
//     survives only as an audit event name plus tolerant decode of legacy
//     rows; the self-referential successorOf/successorSessionID fields are
//     GONE by design — on a row that names its occupant they duplicated it —
//     forensics live in the lineage fields plus the audit rows; ended rows
//     retire on the card leaving the tracked set — bounded life). The forge slot cross-ref stays in
//     .pipeline/cards/ (C13) — the row cites cardId, never duplicates forge
//     data.
//   The zombie firewall (B2): an execute.before guard on GUARDED_TOOLS =
//     ["edit","write","bash"] (the proven set): a session whose registry row
//     for its card reads superseded/dead with a DIFFERENT setId than the
//     session's own → THROW the stop text (execute.after never fires for
//     before-blocked calls — the throw IS the signal). STOP-TEXT law: ONE
//     literal — a "RUN SUPERSEDED" header carrying the sanctioned-resume
//     posture verbatim (stop the step; exactly ONE question — "may I
//     continue anyway?"; a later user continuation prompt ANSWERS it; on
//     yes the run re-registers under its own card with a fresh setId + a
//     takeover note in the row; on no/silence the abandoned exit; NEVER a
//     silent resume, never a second question). STORM-CLASS DESIGN-OUT: the
//     guard is idempotent — the stop state is a registry-READ verdict, not
//     an accumulated marker; no per-beat-source re-fires (there are no
//     beats); a pin/instruction write happens at most ONCE per
//     supersession event (consume-once claim keyed (cardId,
//     supersededSetId)); read-side tools stay open.
//   Consume-once event legs (R-2): every event-driven registry touch (the
//     session.created child mapping — KEPT for the topology the reconciler
//     reads; the execution-terminal status candidate; the compaction.failed
//     record-only row KEPT verbatim) uses the globalThis map + the durable
//     filesystem claim pattern (NEVER ctx.storage). The child map is re-
//     homed: .pipeline/children/<sessionID>.json (the durable child/<id> kv
//     row's filesystem twin, restart-resume scanned).
//   handleEvent(env, event) — the event-pump seam (the W1/X5 migration
//     drives wake tracking through it, shape-agnostic): a session.updated
//     event with data.info = {sessionID, agent, metadata:
//     {pipelineDispatcher: true}} marks the session as a wake address —
//     the wake fires when agent ∈ WAKE_AGENTS (the reconciler alone post-
//     C17 Q-B — the dispatcher retired with its loop file) AND the marker
//     is set (both legs; a leg short wakes no one and
//     lands exactly one fail-loud note — the hourly tick self-heals).
//     Shapeless records track nothing and never throw. The
//     compaction.failed record-only wedge row (the C15 re-home lives in
//     card-runner-compaction.test.ts — not this file) and the
//     execution-terminal status candidate ride the same pump.
//   The release WAKE leg (the W1/X5 contract re-homed verbatim — the
//     h4' battery below is its behavior pin): a NON-EMPTY release wakes
//     the tracked session; the prompt text names the released cardId +
//     the outcome verbatim + the check-for-the-next-card instruction
//     (the boards Dispatcher section is the walk's authority).
//     Outcome-blind: done/abandoned/handoff all wake — the engine never
//     branches on the token. A release with no tracked address still
//     succeeds with exactly ONE fail-loud note (never a failure); an
//     EMPTY release (a session holding nothing) wakes nothing and notes
//     nothing (the designed state, not a miss). A failing prompt leg
//     degrades to a note — a wake that cannot be addressed costs only
//     the wake; the release and its retirement stay green.
//   Audit rows (events.log vocabulary continues): registered, retired
//     (outcome), superseded, firewall_stop {cardId, sessionID, blockedSetId},
//     seeded — the claim/release row names stay for forensic continuity.
//   Zero ctx.storage (M1); never-throw on every new arm.

import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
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
  const fn = typeof mod[name] === "function" ? mod[name] : mod.default?.[name];
  if (typeof fn !== "function") {
    throw new Error(
      `plugin seam "${name}" is not exported (see the SEAM CONTRACT header — dev must export it from .opencode/plugin/card-runner/index.ts)`,
    );
  }
  return fn;
}

async function makeEnv(overrides: Record<string, any> = {}) {
  const real = {
    mkdir: fs.mkdir,
    writeFile: fs.writeFile,
    rename: fs.rename,
    rm: fs.rm,
    readdir: fs.readdir,
    stat: fs.stat,
    readFile: fs.readFile,
    appendFile: fs.appendFile,
  };
  let now = Date.parse("2026-11-24T12:00:00Z");
  const logLines: string[] = [];
  const runtimeDir = overrides.runtimeDir ?? (await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-registry-")));
  const env: Record<string, any> = {
    runtimeDir,
    fs: { ...real, ...overrides.fs },
    now: () => now,
    log: (msg: string) => {
      logLines.push(String(msg));
    },
    eventsPath: path.join(runtimeDir, ".pipeline", "events.log"),
    locksDir: path.join(runtimeDir, ".pipeline", "locks"),
    getSession: overrides.getSession ?? (async () => undefined),
    mcp: overrides.mcp,
    config: overrides.config ?? {},
    fetch: overrides.fetch,
  };
  return {
    env,
    setNow: (n: number) => {
      now = n;
    },
    logLines,
    cleanup: () => fs.rm(runtimeDir, { recursive: true, force: true }),
  };
}

// The setup ctx: captures the tool registrations (the verb surface), the
// hooks (the firewall guard), the prompt calls (the WAKE leg), and a
// pushable event stream (the consume-once legs).
function fakeSetupCtx(opts: { runtimeDir?: string; events?: any; promptAbsent?: boolean; getSession?: (sessionID: string) => any; formList?: (sessionID: string) => any } = {}) {
  const seen: any = {
    toolSpecs: [] as any[],
    hookNames: [] as string[],
    hookFns: [] as any[],
    promptCalls: [] as any[],
  };
  const queue: any[] = [];
  const waiters: Array<(r: any) => void> = [];
  const events =
    opts.events ?? {
      push: (e: any) => {
        const w = waiters.shift();
        if (w) w({ value: e, done: false });
        else queue.push(e);
      },
      [Symbol.asyncIterator]: () => ({
        next: () =>
          new Promise((resolve) => {
            if (queue.length) resolve({ value: queue.shift(), done: false });
            else waiters.push(resolve);
          }),
      }),
    };
  // Location fixture (F-2): wires the previously-dead runtimeDir option
  // into the plugin's root resolution. Without it setup falls back to
  // process.cwd(), whose .git file (a worktree) resolves to the MAIN
  // checkout, and the setup audit line — and, at the C08+ tip, the
  // registered question hook's record + audit — land in the main
  // checkout's live .pipeline/. A test must not mutate the repository
  // it is testing, even a gitignored path.
  const ctx: Record<string, any> = {
    location: opts.runtimeDir
      ? { directory: opts.runtimeDir, project: { canonical: opts.runtimeDir } }
      : undefined,
    tool: {
      transform: async (fn: any) => {
        const editor = {
          namespace: "",
          add: (spec: any) => {
            seen.toolSpecs.push(spec);
          },
        };
        await fn(editor);
      },
      hook: async (name: string, fn: any) => {
        seen.hookNames.push(name);
        seen.hookFns.push(fn);
      },
    },
    session: {
      hook: (name: string, fn: any) => {
        seen.hookNames.push(name);
        seen.hookFns.push(fn);
      },
      // g12 fix: an arm-supplied session record lands HERE — the plugin's
      // setup-side tick reads ctx.session.get, not the test env's seam, so
      // an override passed only to makeEnv never reached the classifier
      // (the dev-reported harness gap). No override keeps the previous
      // unreachable-host shape (async () => undefined) untouched.
      get: async (arg: any = {}) => (opts.getSession ? await opts.getSession(arg?.sessionID) : undefined),
      // C15 repair (the mount blocker): the barrel mounts
      // ctx.session.form.list as env.sessionForms — AC4a's reader consumes
      // THAT name. g13 arms drive a mutable holder through this exact key so
      // a reader/mount split reddens them by name, never hides from them.
      ...(opts.formList
        ? {
            form: {
              list: async (arg: any = {}) => await opts.formList!(arg?.sessionID),
            },
          }
        : {}),
      prompt: opts.promptAbsent === true ? undefined : async (envelope: any, arg: any) => {
        seen.promptCalls.push({ envelope, arg });
      },
    },
    command: {
      register: (name: string, spec: any) => {
        (ctx.__commands ??= {})[name] = spec;
      },
    },
    event: {
      subscribe: (arg: any) => {
        seen.subscribeArgs = arg;
        return events;
      },
    },
    mcp: { list: async () => [] },
    log: (m: string) => {
      (ctx.__logs ??= []).push(String(m));
    },
  };
  return { ctx, seen, events };
}

async function setupBounded(ctx: any): Promise<unknown> {
  const settled = await Promise.race([
    mod.default.setup(ctx),
    new Promise((resolve) => setTimeout(() => resolve("pending"), 3000)),
  ]);
  assert.notEqual(settled, "pending", "setup must return while long-lived work runs in the background");
  return settled;
}

function callTool(seen: any, name: string, args: any, sessionID: string): Promise<any> {
  const spec = seen.toolSpecs.find((s: any) => s.name === name);
  if (!spec) throw new Error(`tool "${name}" was not registered (the visible names are the verb contract)`);
  return spec.execute(args, { session: { id: sessionID } });
}

// The wake call shape is dev's (single-object or two-arg prompt); the
// extractor normalizes both so the wake-law arms pin the observable, not
// the envelope plumbing.
function wakeOf(call: any): { id: string | undefined; text: string } {
  const o = call && typeof call === "object" && "envelope" in call ? (call.envelope ?? call) : call;
  return { id: o?.sessionID ?? o?.id, text: String(o?.text ?? "") };
}

async function auditRows(env: any): Promise<any[]> {
  const raw = await env.fs.readFile(env.eventsPath, "utf8").catch(() => "");
  return raw
    .split("\n")
    .filter((l: string) => l.trim())
    .map((l: string) => JSON.parse(l));
}

async function readRow(env: any, cardId: string): Promise<any> {
  const p = path.join(env.runtimeDir, ".pipeline", "runs", `${cardId}.json`);
  try {
    return JSON.parse(await env.fs.readFile(p, "utf8"));
  } catch {
    return null;
  }
}

// --- g1: the row shape + atomic write + bounded life ------------------------
describe("g1: the registry row — shape, atomic write, tolerant decode, bounded life (C14 task, AC2)", () => {
  it("claim lands the full row (the B3 shape); the forge data is never duplicated into it", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    const res = await callTool(seen, "pipeline_claim", { cardId: "AD-140", cardTitle: "Card" }, "ses_a");
    assert.ok(res?.ok !== false, "the first claim registers (ok)");
    const row = await readRow(o.env, "AD-140");
    assert.ok(row, "the row file exists at .pipeline/runs/<cardId>.json");
    for (const k of ["cardId", "cardNumber", "slug", "sessionID", "location", "setId", "registeredAt", "lastSeenAt", "status", "at"]) {
      assert.ok(k in row, `the row is missing ${k} (the B3 shape)`);
    }
    assert.equal(row.cardId, "AD-140");
    assert.equal(row.sessionID, "ses_a");
    assert.equal(row.status, "live");
    assert.match(row.setId, /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i, "setId is the run identity (randomUUID per registration)");
    for (const k of ["pr_number", "pr_url", "head_sha", "merged_sha", "forge"]) {
      assert.ok(!(k in row), `the row must not duplicate the forge data (${k}) — the forge slot stays in .pipeline/cards/ (C13, P7: two copies recreate drift); the row cites cardId, never duplicates`);
    }
    await o.cleanup();
  });
  it("torn write (injected rename failure) preserves the prior row, leaves no .tmp, degrades without throwing", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_a");
    const before = await readRow(o.env, "AD-140");
    o.env.fs.rename = async () => {
      throw new Error("rename boom");
    };
    await assert.doesNotReject(() => callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_a"), "a torn registration must not throw (never-throw law)");
    const after = await readRow(o.env, "AD-140");
    assert.equal(after?.setId, before?.setId, "the torn write leaves the prior row intact");
    const entries = await o.env.fs.readdir(path.join(o.env.runtimeDir, ".pipeline", "runs"));
    assert.ok(!entries.some((e: string) => e.includes(".tmp")), "no .tmp file survives a torn write");
    await o.cleanup();
  });
  it("tolerant decode: a corrupted row file reads as no-row, never throws (the scan survives)", async () => {
    const o = await makeEnv();
    const dir = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(dir, { recursive: true });
    await o.env.fs.writeFile(path.join(dir, "AD-140.json"), "{ corrupt");
    const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await assert.doesNotReject(() => setupBounded(ctx), "a corrupted row must not throw the scan");
    assert.equal(await readRow(o.env, "AD-140"), null, "corrupted => no-row (tolerant decode)");
    await o.cleanup();
  });
  it("bounded life: an OLD ended row retires on the scan; a live row stays", async () => {
    const o = await makeEnv();
    const dir = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(dir, { recursive: true });
    const old = Date.parse("2026-10-01T00:00:00Z");
    await o.env.fs.writeFile(path.join(dir, "AD-OLD.json"), JSON.stringify({
      cardId: "AD-OLD", cardNumber: 1, slug: "x", sessionID: "ses_old", location: "/tmp/wt",
      setId: "set-old", registeredAt: old, lastSeenAt: old, status: "ended", at: new Date(old).toISOString(),
    }));
    await o.env.fs.writeFile(path.join(dir, "AD-140.json"), JSON.stringify({
      cardId: "AD-140", cardNumber: 140, slug: "cf-140-x", sessionID: "ses_a", location: "/tmp/wt",
      setId: "set-a", registeredAt: o.env.now(), lastSeenAt: o.env.now(), status: "live", at: new Date(o.env.now()).toISOString(),
    }));
    const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    assert.equal(await readRow(o.env, "AD-OLD"), null, "an old ended row retires (bounded life — the store must not hoard)");
    assert.ok(await readRow(o.env, "AD-140"), "a live row stays");
    await o.cleanup();
  });
});

// --- g2: the restart-resume rebuild (B3's property) -------------------------
describe("g2: restart-resume — the row survives a simulated server restart (fresh instance + setup scan) (AC2)", () => {
  it("instance A registers; a FRESH instance B (same dir) sees the row through its scan, and lastSeenAt refreshes from the session record (not beats)", async () => {
    const o1 = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o1.env.runtimeDir });
    await setupBounded(ctx);
    await callTool(seen, "pipeline_claim", { cardId: "AD-140", cardTitle: "Card" }, "ses_a");
    const rowA = await readRow(o1.env, "AD-140");
    assert.ok(rowA, "harness: instance A registered");
    const t1 = Date.parse("2026-11-24T14:00:00Z");
    // Instance B: a fresh env sharing the directory + a session record.
    const o2 = await makeEnv({
      runtimeDir: o1.env.runtimeDir,
      getSession: async (id: string) => (id === "ses_a" ? { time: { updated: t1 }, status: "idle" } : undefined),
    });
    const { ctx: ctx2 } = fakeSetupCtx({ runtimeDir: o2.env.runtimeDir });
    await setupBounded(ctx2);
    const rowB = await readRow(o2.env, "AD-140");
    assert.ok(rowB, "the row is durable across the restart (the B3 property — visible to both server processes)");
    assert.equal(rowB.sessionID, rowA.sessionID, "instance B's scan reconstructs the same run");
    assert.ok(rowB.lastSeenAt >= t1 || rowB.lastSeenAt === rowA.lastSeenAt, "lastSeenAt is tick-refreshed from session-record timestamps (the record's time.updated is the source — NOT beats; an unreachable record leaves the prior value)");
    await o1.cleanup();
  });
});

// --- g3: the cutover seed — idempotent, frozen forensics -------------------
describe("g3: the one-time cutover seed — lock files convert to seeded rows, idempotently, and are NEVER deleted (AC2)", () => {
  async function withLegacyLock(o: Awaited<ReturnType<typeof makeEnv>>) {
    await o.env.fs.mkdir(o.env.locksDir, { recursive: true });
    const now = o.env.now();
    await o.env.fs.writeFile(
      path.join(o.env.locksDir, "default.json"),
      JSON.stringify({ cardId: "AD-140", holders: [{ cardId: "AD-140", sessionID: "ses_seed", setId: "set-seed", claimedAt: now, heartbeatAt: now }] }),
    );
  }
  it("the seed converts a fixture lock file into a seeded:\"locks\" registry row; the lock file is left as frozen forensics", async () => {
    const o = await makeEnv();
    await withLegacyLock(o);
    const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    const row = await readRow(o.env, "AD-140");
    assert.ok(row, "the seed landed a registry row from the legacy lock file");
    assert.equal(row.sessionID, "ses_seed", "the holder row's identity maps to the registry row");
    assert.equal(row.seeded, "locks", "the row is flagged seeded:\"locks\" (the cutover provenance)");
    const lockExists = await o.env.fs.stat(path.join(o.env.locksDir, "default.json")).then(() => true).catch(() => false);
    assert.ok(lockExists, "the lock file is FROZEN FORENSICS — the seed never deletes it (P1: no kv migration; the C15 deletion chunk doesn't touch them either)");
    await o.cleanup();
  });
  it("the seed is idempotent: a second instance's scan does not duplicate the row and a pre-existing row wins", async () => {
    const o1 = await makeEnv();
    await withLegacyLock(o1);
    const { ctx } = fakeSetupCtx({ runtimeDir: o1.env.runtimeDir });
    await setupBounded(ctx);
    const first = await readRow(o1.env, "AD-140");
    assert.ok(first, "harness: the first seed landed");
    await o1.env.fs.writeFile(path.join(o1.env.runtimeDir, ".pipeline", "runs", "AD-140.json"), JSON.stringify({ ...first, sessionID: "ses_wins" }));
    const o2 = await makeEnv({ runtimeDir: o1.env.runtimeDir });
    const { ctx: ctx2 } = fakeSetupCtx({ runtimeDir: o2.env.runtimeDir });
    await setupBounded(ctx2);
    const second = await readRow(o2.env, "AD-140");
    assert.equal(second?.sessionID, "ses_wins", "a row already present WINS — the seed does not clobber (idempotent)");
    const dir = path.join(o2.env.runtimeDir, ".pipeline", "runs");
    const entries = await o2.env.fs.readdir(dir);
    assert.equal(entries.filter((e: string) => e.startsWith("AD-140")).length, 1, "exactly ONE row per card — the second scan duplicates nothing");
    await o1.cleanup();
  });
});

// --- g4: the registration verbs (names kept) -------------------------------
describe("g4: the registration verbs — claim/already_held/already_registered/release+wake/status (AC4-AC5)", () => {
  it("a re-claim of the SAME card by the same session refreshes (the already_held posture kept); a DIFFERENT card is refused (one card per session)", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_a");
    const again = await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_a");
    assert.ok(again?.ok !== false, "the same session's re-claim of its own card is the already_held refresh (posture KEPT)");
    const other = await callTool(seen, "pipeline_claim", { cardId: "AD-999" }, "ses_a");
    assert.ok(other?.ok === false, "a session that holds one card is refused a SECOND card (one card per session — checked against the registry AND the in-process map, the restart-empties-cache lesson)");
    assert.ok(!(await readRow(o.env, "AD-999")), "the refused registration writes no row");
    await o.cleanup();
  });
  it("a live foreign holder of the SAME card answers already_registered naming the holder — informative, never the old refusal classes", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_a");
    const res: any = await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_b");
    assert.equal(res.ok, false, "a foreign live holder blocks the claim");
    assert.equal(res.reason, "already_registered", "the reason is the NEW vocabulary (already_registered — informative, not a refusal class the doctrine escalates)");
    assert.ok(res.holder && (res.holder.sessionID === "ses_a" || JSON.stringify(res.holder).includes("ses_a")), "the answer NAMES the holder (informative)");
    const json = JSON.stringify(res);
    assert.ok(!json.includes("occupied") && !json.includes("shared"), "NO occupied/shared vocabulary — the lease verbs are gone from the tool contract");
    await o.cleanup();
  });
  it("release retires the row (status ended, outcome recorded) and wakes the tracked session outcome-blind (all three outcomes wake)", async () => {
    for (const outcome of ["done", "abandoned", "handoff"]) {
      const o = await makeEnv();
      const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
      await setupBounded(ctx);
      await seam("handleEvent")(o.env, { type: "session.updated", data: { info: { sessionID: "ses_wake", agent: "agent-card-reconcile", metadata: { pipelineDispatcher: true } } } });
      await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_a");
      await callTool(seen, "pipeline_release", { outcome }, "ses_a");
      const row = await readRow(o.env, "AD-140");
      assert.equal(row?.status, "ended", `release(${outcome}) retires the row (status ended)`);
      assert.equal(row?.outcome, outcome, "the outcome is recorded verbatim (vocabulary done|abandoned|handoff kept — the engine never branches on it)");
      assert.ok(seen.promptCalls.length >= 1, `release(${outcome}) runs the WAKE leg (WAKE_AGENTS — the release-wake contract verbatim)`);
      const w = wakeOf(seen.promptCalls[0]);
      assert.equal(w.id, "ses_wake", `the wake addresses the tracked session (the W1 address law — a release with no tracked session must NOT prompt, see h4')`);
      assert.ok(w.text.includes("AD-140"), "the wake text names the released cardId");
      assert.ok(w.text.includes(outcome), "and the outcome verbatim");
      await o.cleanup();
    }
  });
  it("status reads the registry (this session's row + a named card)", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_a");
    const res: any = await callTool(seen, "pipeline_status", { cardId: "AD-140" }, "ses_a");
    assert.ok(res, "status answers");
    const json = JSON.stringify(res);
    assert.ok(json.includes("AD-140") && json.includes("ses_a"), "the status read carries the named card's row (the registry is the read surface — the lastReap-era meta is dead)");
    await o.cleanup();
  });
  // REPAIR-ROUND EXTENSIONS (routed from C14 review MAJOR-2/MAJOR-1): the two
  // chains the status-machine fix makes meaningful and no prior arm pinned —
  // the pre-written suite was green WITH both majors live (code-behind-green,
  // the class this ticket keeps excavating).
  it("displace → release → claim-OTHER lands (MAJOR-2's loop closed: the displaced run's sanctioned release SUCCEEDS and NAMES the clear — ok + retired:[] + staleMappingCleared + one audit row + the fail-loud note — and its next card is no longer refused)", async () => {
    const tRec = Date.now() - 6 * 3600000; // ses_a's terminal-stale record — fixture-relative to the SAME wall the subject reads
    const o = await makeEnv({
      getSession: async (sid: string) => (sid === "ses_a" ? { status: "idle", time: { updated: tRec } } : undefined),
    });
    o.setNow(Date.now()); // the seam-driven tick reads env.now — re-anchor it to the wall the stamps use (the makeEnv fixture sits ~86h behind; leaving it inverted the staleness sign, the exact rot the g12 fix removed)
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_a");
    // Time-compress A's row (the claim stamped lastSeenAt=now; the tick's
    // max() kept it fresh, so age the file — the same single wall clock).
    const agedA = await readRow(o.env, "AD-140");
    await o.env.fs.writeFile(path.join(o.env.runtimeDir, ".pipeline", "runs", "AD-140.json"), JSON.stringify({ ...agedA, lastSeenAt: Date.now() - 14400000 })); // 4h past RUN_STALE_MS with margin (the 2h boundary is the doctrine's, not the fixture's to sit on)
    await seam("refreshAndClassify")(o.env); // the tick: terminal + stale + no successor => dead
    assert.equal((await readRow(o.env, "AD-140"))?.status, "dead", "harness: A's row classified dead (the record made it so — the takeover then displaces a dead holder)");
    const b = await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_b");
    assert.ok(b?.ok !== false, "harness: B takes the freed card (dead is not a live holder)");
    const rel = await callTool(seen, "pipeline_release", { outcome: "abandoned" }, "ses_a");
    assert.equal(rel?.ok, true, "the displaced run's release SUCCEEDS (the abandon exit is the sanctioned path a displaced run must complete — the tool may not order an operation it then refuses to satisfy)");
    assert.deepEqual(rel?.retired, [], "nothing was retired — A owns no non-ended row (the registry says so)");
    assert.equal(rel?.staleMappingCleared, true, "the release NAMES what it did: A's stale in-process mapping is cleared (pre-repair this was the silent no-op that left refused->released->refused forever: 'succeeds while changing nothing' IS the bug)");
    const cleared = (await auditRows(o.env)).filter((l: any) => l.ev === "stale_mapping_cleared");
    assert.equal(cleared.length, 1, "one stale_mapping_cleared audit row — a state change is auditable (the cardId names the card A no longer holds)");
    assert.equal(cleared[0].sessionID, "ses_a", "the row names the session whose mapping died");
    const notes = [...o.logLines, ...((ctx.__logs as string[]) ?? [])].filter((n: string) => /stale mapping/i.test(n));
    assert.ok(notes.length >= 1, "the clear is fail-loud in the notes (never a silent side effect — the repo's silent-drift law)");
    const next = await callTool(seen, "pipeline_claim", { cardId: "AD-141" }, "ses_a");
    assert.ok(next?.ok !== false, "A's NEXT claim of another card LANDS (the loop is closed: pre-repair this answered already_held AD-140 — a release that just claimed to have succeeded had cleared nothing)");
    assert.equal((await readRow(o.env, "AD-141"))?.sessionID, "ses_a", "the landing writes A's row for the new card");
    await o.cleanup();
  });
  it("ended → FOREIGN re-claim lands LIVE with NO lineage and the tick REFRESHES the re-picked row (MAJOR-1's blindness: pre-repair ownEnded only exempted the SAME session's ended row, so the ordinary Rework re-pick got the superseded label — refreshAndClassify skipped it: never refreshed, never dead-classified, invisible to its own liveness machinery)", async () => {
    const tRec = Date.now() - 1000; // fresh terminal record for the re-picked session
    const o = await makeEnv({
      getSession: async (sid: string) => (sid === "ses_r" ? { status: "idle", time: { updated: tRec } } : undefined),
    });
    o.setNow(Date.now()); // same seam-clock anchor as the MAJOR-2 arm (the freshness verdict must be measured against the wall, not the frozen fixture's negative age)
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_e");
    await callTool(seen, "pipeline_release", { outcome: "done" }, "ses_e"); // the prior holder RELEASED — nothing was superseded
    const re = await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_r"); // the Rework re-pick: a DIFFERENT session takes the ended card
    assert.ok(re?.ok !== false, "harness: the re-pick registers (an ended holder never blocks)");
    let row = await readRow(o.env, "AD-140");
    assert.equal(row?.status, "live", "the re-picked occupant is LIVE (pre-repair: 'superseded' — the truth surface lying from the second generation on; C15's dead-alerting and C17's unowned-test would both have read this running card as superseded/unowned)");
    assert.equal(row?.sessionID, "ses_r", "the row names the re-picked run");
    assert.ok(!("supersededSessionID" in row), "a RELEASED predecessor writes no displacement lineage — displacement is a fact about non-ended predecessors only (nothing was displaced here)");
    // Time-compress so the refresh leg is observable on one wall clock: age
    // the row file, then let the tick heal it from the fresh record.
    row = { ...row, lastSeenAt: Date.now() - 7200000 };
    await o.env.fs.writeFile(path.join(o.env.runtimeDir, ".pipeline", "runs", "AD-140.json"), JSON.stringify(row));
    await seam("refreshAndClassify")(o.env);
    const after = await readRow(o.env, "AD-140");
    assert.equal(after?.lastSeenAt, tRec, "the tick REFRESHES the re-picked row from the fresh session record (pre-repair the superseded label meant the refresh loop skipped this row forever)");
    assert.equal(after?.status, "live", "fresh + terminal is NOT dead — the triple still needs staleness; the refresh leg cannot smuggle a verdict");
    await o.cleanup();
  });
  it("a release with NEITHER a row NOR a mapping stays QUIET (the teardown contract: idle legs fire releases; the quiet success is NOT the cleared success — no staleMappingCleared, no audit row, no note, no wake)", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    const out = await callTool(seen, "pipeline_release", { outcome: "abandoned" }, "ses_ghost");
    assert.equal(out?.ok, true, "the idle release succeeds (teardown legs must never fail)");
    assert.deepEqual(out?.retired, [], "retired is empty");
    assert.ok(!out?.staleMappingCleared, "NO staleMappingCleared flag — the field marks a DISPLACED session's mapping clear; collapsing quiet and cleared would erase the MAJOR-2 signal (and 'succeeds while changing nothing' was the bug — here nothing exists to change, and the shape says so)");
    assert.equal((await auditRows(o.env)).filter((l: any) => l.ev === "stale_mapping_cleared").length, 0, "no audit row — the clear is a state change, and nothing changed");
    const notes = [...o.logLines, ...((ctx.__logs as string[]) ?? [])].filter((n: string) => /stale mapping/i.test(n));
    assert.equal(notes.length, 0, "no note (the quiet shape stays quiet — wake/note-free teardown)");
    assert.equal(seen.promptCalls.length, 0, "no wake (an empty release retires nothing to report)");
    await o.cleanup();
  });
  it("the own-dead re-claim IS the sanctioned takeover — fresh setId, takeover:true on the row AND the registered audit; a FOREIGN claim over the same dead row carries no tag (the resume posture is identity-bound — the lease's V4 takeover model, migrated, succession-table S1)", async () => {
    // Part A′ succession law in action: engine U3/V4 pinned the takeover-claim
    // model on the lease; the registry successor (registry.ts own-dead branch)
    // must keep it or the model vanishes. No card-runner arm pinned it — this
    // is that arm (planted-violation proof this round: suppressing the tag in
    // a mirror reddens it).
    const o = await makeEnv();
    const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(runs, { recursive: true });
    const tD = Date.now() - 6 * 3600000;
    await o.env.fs.writeFile(path.join(runs, "AD-140.json"), JSON.stringify({ cardId: "AD-140", cardNumber: 140, slug: "cf-140-x", sessionID: "ses_own", location: "/tmp/wt", setId: "set-old", registeredAt: tD, lastSeenAt: tD, status: "dead", deadAt: tD, at: new Date(tD).toISOString() }));
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    const first = await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_own");
    assert.equal(first?.ok, true, "the dead holder's OWN re-claim lands (the takeover path)");
    assert.equal(first?.takeover, true, "the answer carries takeover:true (the reaped-card signal, migrated from the lease's lock-lost pin)");
    const row = await readRow(o.env, "AD-140");
    assert.equal(row?.status, "live", "the healed row reads live again");
    assert.equal(row?.takeover, true, "the tag rides the ROW (durable forensics, not just the answer)");
    assert.equal(row?.deadAt, null, "deadAt is cleared — a healed row carries no stale death stamp");
    assert.notEqual(row?.setId, "set-old", "the setId is FRESH (the takeover-claim identity rule survives the lease: resume runs under a new identity, never the reaped one)");
    const reg = (await auditRows(o.env)).filter((l: any) => l.ev === "registered");
    assert.ok(reg.some((l: any) => l.takeover === true), "the registered audit carries the tag (the takeover is auditable, not just answered)");
    // The foreign side: a DIFFERENT session over a dead row is a plain
    // displacement (lineage), never a takeover — the tag is identity-bound.
    const o2 = await makeEnv();
    const runs2 = path.join(o2.env.runtimeDir, ".pipeline", "runs");
    await o2.env.fs.mkdir(runs2, { recursive: true });
    await o2.env.fs.writeFile(path.join(runs2, "AD-140.json"), JSON.stringify({ cardId: "AD-140", cardNumber: 140, slug: "cf-140-x", sessionID: "ses_own", location: "/tmp/wt", setId: "set-old", registeredAt: tD, lastSeenAt: tD, status: "dead", deadAt: tD, at: new Date(tD).toISOString() }));
    const { ctx: ctx2, seen: seen2 } = fakeSetupCtx({ runtimeDir: o2.env.runtimeDir });
    await setupBounded(ctx2);
    const f = await callTool(seen2, "pipeline_claim", { cardId: "AD-140" }, "ses_foreign");
    assert.ok(f?.ok !== false, "harness: the dead row frees the card for the foreign claim too");
    const row2 = await readRow(o2.env, "AD-140");
    assert.ok(!("takeover" in row2) || row2.takeover !== true, "the FOREIGN re-point carries NO takeover tag — takeover is the owner's sanctioned resume, displacement is lineage (superseded*), the two claims must not blur");
    await o.cleanup();
    await o2.cleanup();
  });
  it("collision, durable form: a live foreign holder answers already_registered AND the firewall decides the holder — exactly one identity passes guarded writes for a card at any time (the lease's K5 mutual-exclusion guarantee, re-pointed law, succession-table S2)", async () => {
    // Law #1 traced: the lease guaranteed mutual exclusion at CLAIM (loser
    // writes nothing). The registry's successor guarantee is composite and
    // must be pinned as one: the row re-points to the newest registration
    // (the re-point law, registry.ts:128-146 — refusing the WRITE was ruled
    // the stale-data class), the answer stays informative for every
    // generation (MAJOR-1), and the FIREWALL identity check is what actually
    // blocks the loser — the end state is never two runnable holders.
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_a");
    const res: any = await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_b");
    assert.equal(res?.ok, false, "the challenger is refused (informative)");
    assert.equal(res?.reason, "already_registered", "the collision vocabulary is the registry's own (never occupied/shared — g10)");
    assert.equal(res?.holder?.sessionID, "ses_a", "the answer NAMES the holder it collides with");
    const row = await readRow(o.env, "AD-140");
    assert.equal(row?.sessionID, "ses_b", "the ROW re-points to the newest registration (the re-point law: the registry's 'who runs this card' never reads stale — that is WHY the write lands while the answer informs)");
    assert.equal(row?.supersededSessionID, "ses_a", "the displaced holder is lineage on the row, not a lost fact");
    const guard = await locateGuard(seen, { tool: "edit", sessionID: "ses_a" });
    let threw = "";
    try {
      await guard({ tool: "edit", sessionID: "ses_a" });
    } catch (e: any) {
      threw = String(e?.message ?? e);
    }
    assert.ok(threw.includes("RUN SUPERSEDED"), "the GUARANTEE closes at the firewall: the old holder's writes now THROW — after a collision there is never two runnable identities for one card, only one row and one passing identity");
    await assert.doesNotReject(() => guard({ tool: "edit", sessionID: "ses_b" }), "the row's identity writes freely (the other half of exactly-one: the holder is not blocked by its own registry)");
    await o.cleanup();
  });
});

// --- g5: the heartbeat retirement (the tool inventory) ----------------------
describe("g5: pipeline_heartbeat is RETIRED — exactly THREE pipeline_* tools (AC5)", () => {
  it("setup registers exactly pipeline_claim / pipeline_release / pipeline_status — and NOT pipeline_heartbeat (liveness is derived from session records, never beaten)", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    const names = seen.toolSpecs.map((s: any) => s.name).sort();
    assert.deepEqual(names, ["pipeline_claim", "pipeline_release", "pipeline_status"], `the verb surface is the THREE registration verbs — got ${names} (the beat engine, throttles, 2h staleness doctrine and the pipeline_heartbeat tool all die — "idle = dead" is the doctrine the pivot exists to kill)`);
    assert.ok(!names.includes("pipeline_heartbeat"), "pipeline_heartbeat is not registered (retired)");
    await o.cleanup();
  });
});

// --- g6: the zombie firewall (B2 — the storm class is designed out) --------
// BEHAVIOUR LOCATOR (C14 AC9, owner ruling Decision 1 2026-11-26 — replaces
// the shipped `.find` first-match locator, the FRICTION-2026-11-26 defect):
// the guard is identified by WHAT IT DOES, never by registration position.
// Every registered execute.before hook is probed with a superseded guarded
// call; the hook that THROWS THE PINNED STOP LITERAL is the firewall, and
// EXACTLY ONE must. Zero = loud "firewall does not fire" red (the B2 breach
// this suite exists to catch — the probe is the direct behavioural check the
// review's discrimination demands, so locator-class and firewall-class
// attribution collapse into one honest signal). Two-or-more = loud
// "duplicated guard" red — a condition no order-pin can ever see, which is
// what makes this locator strictly stronger than first-match. Reorder-safe
// by construction: the two families' tool filters are DISJOINT (question
// hook: tool==="question"; guard: edit/write/bash), so registration order
// changes no observable behaviour — proven by the swap mutant, not claimed.
// The probe IS a real guarded fire: worlds that count firewall_stop rows
// see consume-once across probe + subsequent fires, exactly the claim the
// row-counting arm pins (first fire writes the ONE row; later fires only
// re-throw).
async function locateGuard(seen: any, probe: Record<string, any>): Promise<any> {
  const throwers: any[] = [];
  for (let i = 0; i < seen.hookFns.length; i += 1) {
    if (seen.hookNames[i] !== "execute.before") continue;
    let msg = "";
    try {
      await seen.hookFns[i]({ ...probe });
    } catch (e: any) {
      msg = String(e?.message ?? e);
    }
    if (msg.includes("RUN SUPERSEDED")) throwers.push(seen.hookFns[i]);
  }
  assert.equal(
    throwers.length,
    1,
    throwers.length === 0
      ? "the firewall does not fire: NO execute.before registrant threw the pinned stop literal on a superseded guarded call (behaviour-probed across every registrant — this is the B2 breach, not a locator miss)"
      : `duplicated guard: ${throwers.length} execute.before registrants threw the pinned stop literal — exactly ONE hook may own the supersession verdict (an order-pin would take the first silently and read green)`,
  );
  return throwers[0];
}
describe("g6: the zombie firewall — the registry-read verdict, the pinned stop literal, the storm class dead (AC3)", () => {
  async function supersession() {
    const o = await makeEnv();
    const { ctx, seen, events } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_old");
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_new"); // the successor registers
    const guard = await locateGuard(seen, { tool: "edit", sessionID: "ses_old" });
    return { o, seen, events, guard };
  }
  it("a superseded row + a guarded-tool call from the OLD setId THROWS the pinned stop literal (RUN SUPERSEDED + the sanctioned-resume question verbatim)", async () => {
    const { o, guard } = await supersession();
    const row = await readRow(o.env, "AD-140");
    assert.equal(row?.sessionID, "ses_new", "harness: the successor registered (the old row must be superseded)");
    let threw = "";
    try {
      await guard({ tool: "edit", sessionID: "ses_old" });
    } catch (e: any) {
      threw = String(e?.message ?? e);
    }
    assert.ok(threw.length > 0, "a guarded write from a superseded session must THROW (execute.after never fires for before-blocked calls — the throw IS the signal)");
    assert.ok(threw.includes("RUN SUPERSEDED"), `the stop literal carries the registry-vocabulary header — got: ${threw}`);
    assert.ok(threw.includes("may I continue anyway?"), "the sanctioned-resume posture is KEPT verbatim (exactly ONE question — the stop text is the signal, never a silent block)");
    await o.cleanup();
  });
  it("a fresh setId on the same card is NOT blocked (the successor writes freely); read-side tools are never blocked", async () => {
    const { o, guard } = await supersession();
    await assert.doesNotReject(() => guard({ tool: "edit", sessionID: "ses_new" }), "the successor's writes are free (the guard discriminates on setId)");
    await assert.doesNotReject(() => guard({ tool: "read", sessionID: "ses_old" }), "read-side tools stay open (GUARDED_TOOLS is edit/write/bash — the proven set)");
    await o.cleanup();
  });
  it("the stop fires ONCE per supersession event — a second guarded call re-throws the same literal but writes NO second storm row (the m2 class is dead)", async () => {
    const { o, guard } = await supersession();
    let first = "";
    try {
      await guard({ tool: "write", sessionID: "ses_old" });
    } catch (e: any) {
      first = String(e?.message ?? e);
    }
    let second = "";
    try {
      await guard({ tool: "write", sessionID: "ses_old" });
    } catch (e: any) {
      second = String(e?.message ?? e);
    }
    assert.ok(first.length > 0 && second.length > 0, "both guarded calls throw (the verdict is a registry READ — idempotent, not an accumulated marker)");
    assert.equal(second, first, "ONE literal — the stop text is identical across fires (no per-beat-source re-fire text)");
    const stops = (await auditRows(o.env)).filter((l: any) => l.ev === "firewall_stop");
    assert.equal(stops.length, 1, "exactly ONE firewall_stop audit row per supersession event (consume-once claim keyed (cardId, supersededSetId) — the storm class is designed out)");
    assert.ok(stops[0].cardId === "AD-140" && stops[0].sessionID === "ses_old", "the row names cardId + the blocked session");
    assert.ok("blockedSetId" in stops[0], "the row carries blockedSetId (the old setId the write was blocked under)");
    await o.cleanup();
  });
  it("a dead row (the plugin's own tick-side verdict) blocks the same way", async () => {
    const o = await makeEnv();
    const dir = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(dir, { recursive: true });
    const now = o.env.now();
    await o.env.fs.writeFile(path.join(dir, "AD-140.json"), JSON.stringify({
      cardId: "AD-140", cardNumber: 140, slug: "cf-140-x", sessionID: "ses_dead", location: "/tmp/wt",
      setId: "set-dead", registeredAt: now, lastSeenAt: now, status: "dead", at: new Date(now).toISOString(),
    }));
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    const guard = await locateGuard(seen, { tool: "bash", sessionID: "ses_dead" });
    let threw = "";
    try {
      await guard({ tool: "bash", sessionID: "ses_dead" });
    } catch (e: any) {
      threw = String(e?.message ?? e);
    }
    assert.ok(threw.includes("RUN SUPERSEDED"), `a dead row with a different setId blocks the guarded write with the ONE stop literal (the dead verdict is the firewall's local truth — agent decides board actions, plugin decides write-guards) — got: ${threw}`);
    await o.cleanup();
  });
});

// --- g7: the child map — the filesystem twin + restart scan -----------------
describe("g7: the session.created child mapping — the .pipeline/children/ filesystem twin, restart-resume scanned (R-2)", () => {
  it("a session.created event writes the child map file (the kv row's filesystem twin); a second instance's processing dedupes (consume-once)", async () => {
    const o = await makeEnv();
    const { ctx, seen, events } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    events.push({ type: "session.created", properties: { info: { id: "ses_child", parentID: "ses_parent" } } });
    await new Promise((r) => setTimeout(r, 50));
    const dir = path.join(o.env.runtimeDir, ".pipeline", "children");
    const entries = await o.env.fs.readdir(dir).catch(() => [] as string[]);
    const childFiles = entries.filter((e: string) => e.endsWith(".json"));
    assert.ok(childFiles.length >= 1, "the session.created event lands a child-map file under .pipeline/children/ (the durable kv row's filesystem twin)");
    const content = JSON.parse(await o.env.fs.readFile(path.join(dir, childFiles[0]), "utf8"));
    const json = JSON.stringify(content);
    assert.ok(json.includes("ses_child") && json.includes("ses_parent"), "the map carries the child mapping (the topology the reconciler reads)");
    // The second instance (same dir) sees the existing claim — no duplicate, no throw.
    const o2 = await makeEnv({ runtimeDir: o.env.runtimeDir });
    const { ctx: ctx2 } = fakeSetupCtx({ runtimeDir: o2.env.runtimeDir });
    await assert.doesNotReject(() => setupBounded(ctx2), "a second instance's scan of the existing claim never throws (the durable claim is the cross-process dedupe)");
    const entries2 = await o2.env.fs.readdir(dir);
    assert.ok(!entries2.some((e: string) => e.includes(".tmp")), "no .tmp survivor (the claim write is atomic)");
    await o.cleanup();
  });
  it("session.updated maps the child twin IDENTICALLY to session.created, and a same-child RE-DELIVERY claims once — one file, one child_mapped audit (the lease E3 dual-event + re-delivery legs, succession-table S3)", async () => {
    // E3-2/E3-3 successor: firewall.ts CREATED_EVENTS carries BOTH names;
    // the twin records the topology whatever the parent's registry state
    // (card join is best-effort: unmapped parents land cardId:null — the
    // successor shape deliberately maps topology over the lease's
    // location-isolation, because the reconciler reads the parentID chain).
    const o = await makeEnv();
    const { ctx, seen, events } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    events.push({ type: "session.updated", properties: { info: { id: "ses_child_u", parentID: "ses_parent_u" } } });
    await new Promise((r) => setTimeout(r, 80));
    const dir = path.join(o.env.runtimeDir, ".pipeline", "children");
    const raw = await o.env.fs.readFile(path.join(dir, "ses_child_u.json"), "utf8").catch(() => "");
    assert.ok(raw.includes("ses_child_u") && raw.includes("ses_parent_u"), "the UPDATED event lands the twin (dual-event parity — CREATED_EVENTS is the pair, not the single name)");
    // Re-delivery of the same child (fan-out #56290 class): the existing file IS the claim — no rewrite, no second audit row.
    const before = (await auditRows(o.env)).filter((l: any) => l.ev === "child_mapped" && l.sessionID === "ses_child_u").length;
    events.push({ type: "session.created", properties: { info: { id: "ses_child_u", parentID: "ses_parent_u" } } });
    events.push({ type: "session.updated", properties: { info: { id: "ses_child_u", parentID: "ses_parent_u" } } });
    await new Promise((r) => setTimeout(r, 80));
    const after = (await auditRows(o.env)).filter((l: any) => l.ev === "child_mapped" && l.sessionID === "ses_child_u").length;
    assert.equal(after, before, "re-deliveries of an already-claimed child land NO second audit row (the durable file is the claim — consume-once migrated to the child twin)");
    // Unmapped parent: topology still lands, join stays null (best-effort, informative).
    events.push({ type: "session.created", properties: { info: { id: "ses_child_ghost", parentID: "ses_ghost" } } });
    await new Promise((r) => setTimeout(r, 80));
    const ghost = JSON.parse(await o.env.fs.readFile(path.join(dir, "ses_child_ghost.json"), "utf8"));
    assert.equal(ghost.cardId, null, "a parent no row names still gets its topology twin, cardId:null (the successor records the FACT, the join resolves when the parent registers)");
    await o.cleanup();
  });
});

// --- g8: the consume-once fan-out (two instances, one row write) -----------
describe("g8: consume-once fan-out — the same event N× across instances lands ONE durable claim (R-2, #56290 pattern)", () => {
  it("two instances both process the event; the filesystem claim is written once (no .tmp, one file, consistent content)", async () => {
    const o1 = await makeEnv();
    const a = fakeSetupCtx({ runtimeDir: o1.env.runtimeDir });
    const b = fakeSetupCtx({ runtimeDir: o1.env.runtimeDir });
    await setupBounded(a.ctx);
    await setupBounded(b.ctx);
    a.events.push({ type: "session.created", properties: { info: { id: "ses_child", parentID: "ses_parent" } } });
    b.events.push({ type: "session.created", properties: { info: { id: "ses_child", parentID: "ses_parent" } } });
    await new Promise((r) => setTimeout(r, 80));
    const dir = path.join(o1.env.runtimeDir, ".pipeline", "children");
    const entries = await o1.env.fs.readdir(dir).catch(() => [] as string[]);
    const files = entries.filter((e: string) => e.endsWith(".json"));
    assert.ok(files.length >= 1, "the claim landed");
    assert.ok(!entries.some((e: string) => e.includes(".tmp")), "no .tmp survivor — the claim write is tmp+rename atomic");
    const raw = await o1.env.fs.readFile(path.join(dir, files[0]), "utf8");
    assert.ok(raw.includes("ses_child"), "the claim content is consistent (one row write, read-back stable)");
    await o1.cleanup();
  });
});

// --- g9: the join re-point — the question leg reads the REGISTRY -----------
describe("g9: the join re-point — the C08 cardId join reads the registry (the interim lock-file path retires) (AC7)", () => {
  async function registryRowOnly(o: Awaited<ReturnType<typeof makeEnv>>) {
    const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(runs, { recursive: true });
    const now = o.env.now();
    await o.env.fs.writeFile(path.join(runs, "AD-140.json"), JSON.stringify({
      cardId: "AD-140", cardNumber: 140, slug: "cf-140-x", sessionID: "ses_q", location: "/tmp/wt",
      setId: "set-q", registeredAt: now, lastSeenAt: now, status: "live", at: new Date(now).toISOString(),
    }));
  }
  // RECORDER LOCATOR (same AC9 behaviour-identification ruling as
  // locateGuard — the shipped first-match `.find` was order-bearing here
  // too, and worse: at the C14 tip it can return the FIREWALL for a
  // question-join arm, testing the wrong hook under an honest-looking
  // needle). Each execute.before registrant gets a question event with a
  // DISTINCT sessionID; exactly one must LAND A RECORD. A throwing
  // non-recording registrant counts as non-recording (q1-1's try/catch
  // property — the firewall passes a question call legitimately and must
  // not confuse this locator any more than it confuses q1-1).
  async function locateRecorder(o: Awaited<ReturnType<typeof makeEnv>>, seen: any): Promise<any> {
    const recorders: any[] = [];
    for (let i = 0; i < seen.hookFns.length; i += 1) {
      if (seen.hookNames[i] !== "execute.before") continue;
      const sid = `ses_g9loc${i}`;
      try {
        await seen.hookFns[i]({ tool: "question", sessionID: sid, id: `call-loc-${i}`, agent: "agent-board-coord", input: { questions: [{ question: "locator probe", header: "v" }] } });
      } catch {
        // a guard registrant may reject — a rejection is non-recording, not a locator failure
      }
      try {
        await o.env.fs.readFile(path.join(o.env.runtimeDir, ".pipeline", "questions", `${sid}.json`), "utf8");
        recorders.push(seen.hookFns[i]);
      } catch {
        // no record file — non-recording
      }
    }
    assert.equal(recorders.length, 1, `exactly ONE execute.before registrant records a question ask — got ${recorders.length} (the fan-out guard is the dedupe surface, not a second recorder; zero means the question leg is absent, two means every ask double-records)`);
    return recorders[0];
  }
  it("a registry row ALONE joins the question record's cardId (designed red before C14 dev re-points the join)", async () => {
    const o = await makeEnv();
    await registryRowOnly(o);
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    const before = await locateRecorder(o, seen);
    await before({ tool: "question", sessionID: "ses_q", id: "call-1", agent: "agent-board-coord", input: { questions: [{ question: "which variant?", header: "v" }] } });
    const p = path.join(o.env.runtimeDir, ".pipeline", "questions", "ses_q.json");
    const rec = JSON.parse(await o.env.fs.readFile(p, "utf8"));
    assert.equal(rec.cardId, "AD-140", "the registry row joins (the C14 contract; the interim lock-file path retires — negative grep below)");
    const src = pluginSource();
    const lines = src.split("\n");
    const seededIdx: number[] = [];
    lines.forEach((l, i) => {
      if (/seeded/i.test(l)) seededIdx.push(i);
    });
    const bad = lines
      .map((l, i) => ({ l, i }))
      .filter(({ l, i }) =>
        /locksDir|\.pipeline\/locks|locks["']\s*\)/.test(l) &&
        !/^\s*(\/\/|\*|\/\*)/.test(l) &&
        !seededIdx.some((s) => Math.abs(s - i) <= 200),
      );
    assert.deepEqual(
      bad.map((b) => b.l.trim()),
      [],
      "the locks-dir read survives ONLY in the cutover seed (the 200-line seeded window) — the join is re-pointed at the registry, the TODO retires",
    );
    await o.cleanup();
  });
});

// --- g10: the negative vocabulary greps (the lease verbs are gone) ---------
describe("g10: no lease vocabulary in card-runner — occupied/shared/Pipeline:/heartbeat (AC7)", () => {
  it("the source carries none of the retired lease vocabulary", () => {
    const src = pluginSource();
    assert.ok(!/\boccupied\b/.test(src), "no 'occupied' — the old refusal class is dead (a foreign same-card holder answers already_registered, informative)");
    assert.ok(!/\bshared\b/.test(src), "no 'shared' — the per-claim sharing override is dead (one card per session is the whole posture)");
    assert.ok(!/Pipeline:/.test(src), "no 'Pipeline:' label read — the set derivation is dead code here (the label surface is C15/C17's to retire)");
    // TIGHTENED (repair round, routed): the old form was an OR of two
    // INDEPENDENTLY-failing legs — and pipeline_heartbeat can never contain a
    // \bheartbeat\b WORD (underscore is a word char, so no boundary exists
    // before the 'h'). A revived verb token therefore kept the WORD leg true,
    // the OR true, and the arm green on partial truth: exactly what it was
    // actually accepting before this line. Both legs now must hold: no
    // standalone heartbeat word (the concept is dead prose and code), no
    // pipeline_heartbeat token (the retired verb must not reappear in code,
    // registration, or comment). The seeded legacy decode's heartbeatAt is a
    // different token — forensics on frozen holder rows, not a beat — and
    // survives both legs (measured: neither pattern hits the current set).
    assert.ok(!/\bheartbeat\b/i.test(src), "no standalone 'heartbeat' word anywhere in the module set — liveness is derived from session records, never beaten");
    assert.ok(!/pipeline_heartbeat/.test(src), "no 'pipeline_heartbeat' token anywhere in the module set — the retired verb is dead vocabulary textually, not just unregistered (g5 pins the surface; this pins the name; the OR let a revived token hide behind the word leg)");
  });
});

// --- g11: never-throw + zero ctx.storage ------------------------------------
describe("g11: never-throw battery + the M1 law (AC7)", () => {
  it("an fs failure mid-claim degrades without throwing; a throwing getSession degrades the lastSeenAt refresh", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    o.env.fs.rename = async () => {
      throw new Error("rename boom");
    };
    await assert.doesNotReject(() => callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_a"), "an fs failure must not escape the claim (never-throw law)");
    const o2 = await makeEnv({
      getSession: async () => {
        throw new Error("session lookup boom");
      },
    });
    const { ctx: ctx2 } = fakeSetupCtx({ runtimeDir: o2.env.runtimeDir });
    await assert.doesNotReject(() => setupBounded(ctx2), "a throwing session lookup must not escape the scan (the refresh degrades, the scan survives)");
    await o.cleanup();
    await o2.cleanup();
  });
  it("zero ctx.storage in the plugin (the M1 law holds with the registry legs)", () => {
    const src = pluginSource();
    assert.ok(!src.includes("ctx.storage"), "ctx.storage must never appear anywhere in the plugin — the registry, the child map and the claims ride the filesystem (M1; the globalThis map is in-process only)");
  });
});

// --- g12: the dead classification (C14 verdict leg — C15's legs hang off it) --
describe("g12: the plugin-side dead verdict — terminal + idle + no-successor rows classify dead (C14 contract, C15 trigger)", () => {
  // FIXTURE-RELATIVE STAMPS (the ~85.9h drift measurement): the setup-internal
  // env reads now: () => Date.now(), so a row stamped against the suite's
  // frozen 2026-11-24 makeEnv clock carried ~86h of accidental staleness —
  // g12-1's verdict was wall-clock-rotten and g12-2's "fresh" row was already
  // past RUN_STALE_MS (its green was bought by the same gap that made g12-1
  // red). Fixture-relative means anchored to THE CLOCK THE SUBJECT READS:
  // Date.now() ± the arm's own offset, so the staleness half of the triple is
  // load-bearing at every tip, on every host, and the 2h threshold is what
  // decides — not history.
  async function liveRow(o: Awaited<ReturnType<typeof makeEnv>>, sessionID: string, staleMs: number) {
    const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(runs, { recursive: true });
    const t = Date.now() - staleMs;
    await o.env.fs.writeFile(
      path.join(runs, "AD-140.json"),
      JSON.stringify({ cardId: "AD-140", cardNumber: 140, slug: "cf-140-x", sessionID, location: "/tmp/wt", setId: `set-${sessionID}`, registeredAt: t, lastSeenAt: t, status: "live", at: new Date(t).toISOString() }),
    );
  }

  it("a stale row with a terminal-idle session record and no successor classifies dead", async () => {
    const o = await makeEnv({
      getSession: async () => ({ status: "idle", time: { updated: Date.now() - 6 * 3600000 } }),
    });
    await liveRow(o, "ses_d", 6 * 3600000);
    const { ctx } = fakeSetupCtx({
      runtimeDir: o.env.runtimeDir,
      getSession: async () => ({ status: "idle", time: { updated: Date.now() - 6 * 3600000 } }),
    });
    await setupBounded(ctx);
    await new Promise((r) => setTimeout(r, 80));
    const row = await readRow(o.env, "AD-140");
    assert.equal(row?.status, "dead", "terminal session record + stale lastSeen + no successor = dead (the triple is the verdict — the 2 h idle-age DOCTRINE is dead, the record-derived verdict stands)");
    await o.cleanup();
  });

  it("a FRESH lastSeen keeps the row live (the staleness half of the triple is load-bearing)", async () => {
    const o = await makeEnv({
      getSession: async () => ({ status: "idle", time: { updated: Date.now() - 1000 } }),
    });
    await liveRow(o, "ses_f", 1000);
    const { ctx } = fakeSetupCtx({
      runtimeDir: o.env.runtimeDir,
      getSession: async () => ({ status: "idle", time: { updated: Date.now() - 1000 } }),
    });
    await setupBounded(ctx);
    await new Promise((r) => setTimeout(r, 80));
    const row = await readRow(o.env, "AD-140");
    assert.equal(row?.status, "live", "a recent session record is not dead — an idle session that was seen a moment ago keeps running its card");
    await o.cleanup();
  });

  it("a dead row's successor claim lands the LIVE occupant with the displaced lineage (the no-successor half: a taken card stops being dead — the repair's status machine: supersession is LINEAGE, never the occupant's label)", async () => {
    const o = await makeEnv({
      getSession: async () => ({ status: "idle", time: { updated: Date.now() - 6 * 3600000 } }),
    });
    await liveRow(o, "ses_old", 6 * 3600000);
    const { ctx, seen } = fakeSetupCtx({
      runtimeDir: o.env.runtimeDir,
      getSession: async () => ({ status: "idle", time: { updated: Date.now() - 6 * 3600000 } }),
    });
    await setupBounded(ctx);
    await new Promise((r) => setTimeout(r, 80));
    assert.equal((await readRow(o.env, "AD-140"))?.status, "dead", "harness: the verdict classified the stale row dead first");
    const claim = await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_new");
    assert.ok(claim?.ok !== false, "a dead holder frees the card — the successor registers (the dead row is not a live holder)");
    const row = await readRow(o.env, "AD-140");
    // RE-PIN (repair round 8a9ce8b10, MAJOR-1 — routed): the pre-repair code
    // stamped the NEW occupant "superseded" and carried a self-referential
    // successorSessionID. That label made the tick blind to every displaced-
    // then-re-picked row (refreshAndClassify skipped non-live rows: the row
    // never refreshed AND never dead-classified) and the pointer duplicated
    // the occupant field. The truthful shape: occupant live, displacement
    // lineage on the row. This arm REDDENED against edf3a2670 on the first
    // assertion below — green against the repair — both halves are the point.
    assert.equal(row?.status, "live", "the new occupant is LIVE (a taken card stops being dead — and stays visible to the tick that classifies it; pre-repair the row read 'superseded': the mislabel this repair removed)");
    assert.equal(row?.sessionID, "ses_new", "the row names the new holder (newest registration wins, ruling A)");
    assert.equal(row?.supersededSessionID, "ses_old", "the displaced session is carried as LINEAGE on the occupant row — supersession is 'who was displaced', not 'what label the current run wears'");
    assert.equal(row?.supersededSetId, "set-ses_old", "the lineage carries the displaced run's setId (the identity the firewall keys on — identity, not label)");
    assert.ok(typeof row?.supersededAt === "number", "the displacement is timestamped (same wall the claim stamped)");
    assert.ok(!("successorSessionID" in row) && !("successorOf" in row), "the self-referential successor fields are GONE by design (a row naming its occupant cannot also need a pointer to it) — forensics survive via superseded* + the audit row");
    await o.cleanup();
  });
});

// --- g13: AC4a faces — the pending-Form hold through the MOUNT (C15 repair) --
// The repair's blocker was a reader/mount name split (the reader asked for a
// seam key the mount never wrote): every dead verdict silently took the
// absent-degrade branch, and 639 greens hid it BECAUSE the arms built their
// own envs. These arms are mount-driven by construction — stale row seeded,
// ctx.session.form.list held by a mutable holder, setupBounded kicks the
// production classification pass, the assertions read the disk + notes.
describe("g13: AC4a the pending-Form hold and the formProbe faces — driven through the setup-mounted channel, non-sticky (the C15 repair)", () => {
  const FORM_PENDING = [{ id: "form-1", metadata: { kind: "question" }, state: { status: "pending" } }];
  const FORM_ANSWERED = [{ id: "form-1", metadata: { kind: "question" }, state: { status: "answered" } }];
  const FORM_CANCELLED = [{ id: "form-1", metadata: { kind: "question" }, state: { status: "cancelled" } }]; // C10's breach-cancel shape
  async function staleRow(o: Awaited<ReturnType<typeof makeEnv>>, sessionID: string) {
    const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(runs, { recursive: true });
    const t = Date.now() - 6 * 3600000; // subject-clock anchored (one wall, as g12's re-pin established)
    await o.env.fs.writeFile(path.join(runs, "AD-140.json"), JSON.stringify({ cardId: "AD-140", cardNumber: 140, slug: "cf-140-x", sessionID, location: "/tmp/wt", setId: `set-${sessionID}`, registeredAt: t, lastSeenAt: t, status: "live", at: new Date(t).toISOString() }));
  }
  const rec = () => ({ status: "idle", time: { updated: Date.now() - 6 * 3600000 } }); // terminal+stale: the reclamation path IS reached, the Form is the only remaining gate
  function noteTexts(o: any, ctx: any): string[] {
    return [...o.logLines, ...((ctx.__logs as string[]) ?? [])];
  }

  it("P: a pending question Form holds the verdict — row stays live, NO run_dead row, the withhold note names the Form corroboration, and the firewall does not block the parked run", async () => {
    const o = await makeEnv({ getSession: async () => rec() });
    await staleRow(o, "ses_p");
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir, getSession: () => rec(), formList: () => FORM_PENDING });
    await setupBounded(ctx);
    await new Promise((r) => setTimeout(r, 80));
    const row = await readRow(o.env, "AD-140");
    assert.equal(row?.status, "live", "the pending Form outranks the timestamps (row 1 precedes every dead verdict — C14's falsification face, now wired for real)");
    const deads = (await auditRows(o.env)).filter((l: any) => l.ev === "run_dead");
    assert.equal(deads.length, 0, "no run_dead row while the Form is pending (the hold is a real stop, not a note beside the write)");
    const notes = noteTexts(o, ctx).filter((n: string) => /withheld.*pending question Form/i.test(n));
    assert.ok(notes.length >= 1, `the withhold note names the Form corroboration (owner-visible, not silent), saw ${JSON.stringify(noteTexts(o, ctx))}`);
    // the firewall does not block a parked run: NO execute.before registrant
    // throws for the pending session (its row reads live — identity verdict
    // never fires; the question hook passes edit through by filter).
    for (let i = 0; i < seen.hookFns.length; i += 1) {
      if (seen.hookNames[i] !== "execute.before") continue;
      await assert.doesNotReject(() => seen.hookFns[i]({ tool: "edit", sessionID: "ses_p" }), "a parked run keeps its writes (the hold protects the run, it does not freeze it)");
    }
    await o.cleanup();
  });

  it("A: an answered Form proceeds with formProbe \"clear\" (the hold releases when the answer lands — the read is fresh every pass)", async () => {
    const o = await makeEnv({ getSession: async () => rec() });
    await staleRow(o, "ses_a2");
    const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir, getSession: () => rec(), formList: () => FORM_ANSWERED });
    await setupBounded(ctx);
    await new Promise((r) => setTimeout(r, 80));
    assert.equal((await readRow(o.env, "AD-140"))?.status, "dead", "answered + terminal + stale => dead proceeds (the Form read is the truth, and it says not-pending)");
    const deads = (await auditRows(o.env)).filter((l: any) => l.ev === "run_dead");
    assert.equal(deads.length, 1, "exactly one run_dead row for the one reclamation");
    assert.equal(deads[0].formProbe, "clear", "the verdict records the CORROBORATION IT CONSUMED: the Form surface was read and answered — probe clear (a silent 'was it consulted?' guess is the disconnected-wire class)");
    await o.cleanup();
  });

  it("N: an absent Form surface proceeds with formProbe \"absent\" AND the R-8 flag note (the degrade is recorded, never silent — and never rests on freshness alone: the terminal conjunction carries it)", async () => {
    const o = await makeEnv({ getSession: async () => rec() });
    await staleRow(o, "ses_n");
    const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir, getSession: () => rec() }); // NO formList: ctx.session.form absent — the mount answers undefined exactly as an un-wired host would
    await setupBounded(ctx);
    await new Promise((r) => setTimeout(r, 80));
    assert.equal((await readRow(o.env, "AD-140"))?.status, "dead", "surface absent + terminal conjunction => reclamation proceeds (the R-8 conservative degrade still carries evidence-backed deads)");
    const deads = (await auditRows(o.env)).filter((l: any) => l.ev === "run_dead");
    assert.equal(deads[0]?.formProbe, "absent", "the probe class names WHY: absent (never a silent fallback to 'clear' — the distinction is the whole point of the repair)");
    const notes = noteTexts(o, ctx).filter((n: string) => /Form surface is absent/i.test(n));
    assert.ok(notes.length >= 1, "the flag note lands (unknown-Form deads are owner-visible, the degrade must not read as a corroborated verdict)");
    await o.cleanup();
  });

  it("BC: pending holds, C10's form.cancelled releases on the NEXT pass — the hold is non-sticky (a permanently-pending Form cannot outlive the breach-cancel)", async () => {
    const o = await makeEnv({ getSession: async () => rec() });
    await staleRow(o, "ses_bc");
    const forms = { current: FORM_PENDING };
    const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir, getSession: () => rec(), formList: () => forms.current });
    await setupBounded(ctx);
    await new Promise((r) => setTimeout(r, 80));
    assert.equal((await readRow(o.env, "AD-140"))?.status, "live", "pass 1: pending holds");
    forms.current = FORM_CANCELLED; // C10's breach procedure settles the Form (>15 min unanswered)
    const { ctx: ctx2 } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir, getSession: () => rec(), formList: () => forms.current });
    await setupBounded(ctx2); // the second instance's pass reads the SAME mutable holder — a per-env frozen copy would hide a sticky hold
    await new Promise((r) => setTimeout(r, 80));
    const row = await readRow(o.env, "AD-140");
    assert.equal(row?.status, "dead", "pass 2 after the cancel: dead proceeds — the hold ends the moment the Form leaves pending (this read runs fresh every classification pass; stickiness would be the never-answered zombie-lock the law forbids)");
    const deads = (await auditRows(o.env)).filter((l: any) => l.ev === "run_dead");
    assert.equal(deads.length, 1, "exactly one run_dead row across both passes (pass 1 held, pass 2 acted — no half-verdict residue)");
    assert.equal(deads[0].formProbe, "clear", "the cancelled Form reads not-pending: probe clear");
    await o.cleanup();
  });
});

// --- g14: exec-lifecycle status candidates — record-only, never releases (lease E4 successor) --
describe("g14: the execution-terminal legs — exec_terminal audits the join, a turn end NEVER releases or kills the run (lease E4 B.9 law, succession-table S4)", () => {
  it("succeeded/failed/interrupted each land an exec_terminal row naming the row's join; the row stays LIVE whatever the terminal kind (turn end != iteration end — the release belongs to the verb, the verdict to the triple); a sessionID-less event degrades silently", async () => {
    const o = await makeEnv();
    const { ctx, seen, events } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_ex");
    for (const kind of ["session.execution.succeeded", "session.execution.failed", "session.execution.interrupted"]) {
      events.push({ type: kind, data: { sessionID: "ses_ex" } });
    }
    await new Promise((r) => setTimeout(r, 120));
    const rows = (await auditRows(o.env)).filter((l: any) => l.ev === "exec_terminal");
    assert.equal(rows.length, 3, "one status-candidate row per terminal event (record-only, no dedupe across DIFFERENT events — the wedge discipline, same family)");
    // SET, never sequence: the pump dispatches its legs fire-and-forget (the
    // #55318 law part B keeps), so completion ORDER is timing BY DESIGN —
    // sorting both sides keeps the exactly-once-per-kind law (three distinct
    // kinds in three rows: a duplicate or a missing kind cannot survive the
    // comparison) while removing the order the arm was never entitled to pin
    // (part-B review: the ordered deepEqual made this arm flaky, 51→50/1).
    assert.deepEqual(
      rows.map((r: any) => r.kind).sort(),
      ["session.execution.failed", "session.execution.interrupted", "session.execution.succeeded"],
      "exactly one exec_terminal row per terminal kind, asserted as a SET (the count above locks the size; this locks the membership)",
    );
    assert.ok(rows.every((r: any) => r.cardId === "AD-140"), "each row names the join from the registry (informative, never guessed)");
    const row = await readRow(o.env, "AD-140");
    assert.equal(row?.status, "live", "B.9 SURVIVES AS LAW: no terminal event releases, ends, or kills the row — release is a verb the run chooses, death is the classification triple. (Lease E4-3 'succeeded clears executing but NEVER releases' + E4-4/5's failed-stamps/releaseOnFailure machinery retire WITH THE LEASE: no beats to stop, no per-member files to stamp, and the owner's stop doctrine now rides the stop text + the dead triple, not the event.)");
    events.push({ type: "session.execution.failed", data: {} });
    await new Promise((r) => setTimeout(r, 60));
    assert.equal((await auditRows(o.env)).filter((l: any) => l.ev === "exec_terminal" && l.sessionID === "").length, 0, "a shapeless terminal event records nothing and never throws (degrade leg)");
    await o.cleanup();
  });
});

// --- g15: the MAJOR-C trigger — terminal events re-kick the pass, bounded, clock-bound --
describe("g15: the live re-trigger — exec-terminal kicks classification through the pump, coalesced, and the clock law binds the triggered path too (C15 part A, succession trigger legs pinned)", () => {
  // The jump-family reader (the clock suite's clockJumpRows shape, local to
  // this suite): token-filtered rows as strings so the direction regexes
  // read exactly like the c-suite arms they mirror.
  async function clockRowsOf(o: Awaited<ReturnType<typeof makeEnv>>): Promise<string[]> {
    return (await auditRows(o.env)).filter((l: any) => l.ev === "clock_jump_detected").map((l: any) => JSON.stringify(l));
  }
  it("END-TO-END: pending Form held the row at the setup pass; the breach-cancel settles and ONE pump event re-classifies to dead — no reload — exactly one run_dead row, one timeouts.jsonl line", async () => {
    // The K4 "claim-time reap" successor's other half: verdicts used to wait
    // for the next load; the trigger makes the hold END without one. The
    // path is async behind the pump — awaiting right after the push races
    // it (the fixture trap the probe named), so every observation waits.
    const o = await makeEnv({
      getSession: async () => ({ sessionID: "ses_gk", status: "idle", time: { updated: Date.now() - 6 * 3600000, idle: Date.now() - 6 * 3600000 } }),
    });
    const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(runs, { recursive: true });
    const tS = Date.now() - 6 * 3600000;
    await o.env.fs.writeFile(path.join(runs, "AD-140.json"), JSON.stringify({ cardId: "AD-140", cardNumber: 140, slug: "cf-140-k", sessionID: "ses_gk", location: "/tmp/wt", setId: "set-gk", registeredAt: tS, lastSeenAt: tS, status: "live", at: new Date(tS).toISOString() }));
    const forms = { pending: true };
    const { ctx, events } = fakeSetupCtx({
      runtimeDir: o.env.runtimeDir,
      getSession: async () => ({ sessionID: "ses_gk", status: "idle", time: { updated: Date.now() - 6 * 3600000, idle: Date.now() - 6 * 3600000 } }),
      formList: () => (forms.pending ? [{ id: "f-1", metadata: { kind: "question" }, state: { status: "pending" } }] : []),
    });
    await setupBounded(ctx);
    await new Promise((r) => setTimeout(r, 250)); // the setup pass runs in the background
    assert.equal((await readRow(o.env, "AD-140"))?.status, "live", "the form-corroborated hold kept the row live at the setup pass");
    forms.pending = false; // C10's breach procedure settles the Form
    events.push({ type: "session.execution.succeeded", data: { sessionID: "ses_gk", id: "evt-g15-a" } });
    await new Promise((r) => setTimeout(r, 350)); // pump consume + kicked pass, both async
    const after = await readRow(o.env, "AD-140");
    assert.equal(after?.status, "dead", "ONE pump-delivered terminal event re-kicked the classification WITHOUT a reload — the hold is non-sticky and the trigger is live (the D16 claim-time-reap model's successor)");
    const deads = (await auditRows(o.env)).filter((l: any) => l.ev === "run_dead");
    assert.equal(deads.length, 1, "exactly one run_dead row across both passes (the setup pass held, the kicked pass acted — no half-verdict residue)");
    const tl = (await o.env.fs.readFile(path.join(o.env.runtimeDir, ".pipeline", "timeouts.jsonl"), "utf8").catch(() => "")).split("\n").filter((l: string) => l.trim());
    assert.equal(tl.length, 1, "one timeouts.jsonl line — the alert legs fired on the triggered pass, once (no board mounted: the queue is the triage surface)");
    await o.cleanup();
  });
  it("BOUNDED both ways: a same-id re-delivery never re-kicks (consume-once survives the pass end), a distinct-id burst coalesces to running+1, and a NEW id after quiesce still runs a pass (bound ≠ mute)", async () => {
    // Pass counting via runs-dir scans: listRunRows walks the runs directory
    // THREE times per classification pass (the classification loop, the
    // alert-argument re-read, the folder-resolution leg) — the divisor THREE
    // is that, not magic; a fourth caller would break the identity loudly
    // rather than silently skew the count.
    const o = await makeEnv();
    const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(runs, { recursive: true });
    await o.env.fs.writeFile(path.join(runs, "AD-140.json"), JSON.stringify({ cardId: "AD-140", cardNumber: 140, slug: "cf-140-k", sessionID: "ses_kq", location: "/tmp/wt", setId: "set-kq", registeredAt: 1, lastSeenAt: 1, status: "dead", alertedAt: 1, at: new Date(1).toISOString() }));
    const realReaddir = o.env.fs.readdir;
    let scans = 0;
    let gate: Promise<void> | null = Promise.resolve();
    let release: (() => void) | null = null;
    o.env.fs.readdir = async (p: any, ...rest: any[]) => {
      if (String(p).endsWith(path.join(".pipeline", "runs"))) {
        scans += 1;
        if (scans === 1 && gate) await gate; // hold the FIRST pass mid-flight
      }
      return (realReaddir as any)(p, ...rest);
    };
    const PASSES = 3; // scans per pass — the listRunRows trio above
    const kick = seam("kickClassifyPass");
    gate = new Promise<void>((r) => { release = r; });
    kick(o.env, "x1"); // starts the held pass
    kick(o.env, "x2"); // coalesced into the trailing re-run
    kick(o.env, "x3"); // coalesced too — one trailing pass covers the burst
    kick(o.env, "x1"); // SAME id (#56290 fan-out re-delivery) — must not even mark
    release!();
    await new Promise((r) => setTimeout(r, 300));
    assert.ok(scans % PASSES === 0, `scans walk in pass-sized groups of ${PASSES} (got ${scans})`);
    assert.equal(scans / PASSES, 2, `a burst of 3 distinct ids + 1 re-delivery costs running+1 passes (2, not 4) — coalesce, never queue (got ${scans / PASSES})`);
    const settled = scans;
    kick(o.env, "x1"); // the old id, after quiesce
    await new Promise((r) => setTimeout(r, 150));
    assert.equal(scans, settled, "the same event id never re-kicks, even after the pass ended (the claim is durable per env, consume-once migrated from the lease fan-out discipline)");
    kick(o.env, "x9"); // a NEW id must still work
    await new Promise((r) => setTimeout(r, 150));
    assert.equal(scans, settled + PASSES, "a fresh id after quiesce runs a pass — the bound is coalescing, not a mute (a guard that silences everything would pass b1 and fail HERE)");
    await o.cleanup();
  });
  it("CLOCK LAW binds the TRIGGER path (c1): a BUSY run under a +7 h wall jump on a ctx.clock seam-pair env STAYS LIVE through the kicked pass — a forward detection row lands, zero run_dead rows", async () => {
    const wFix = Date.now();
    const cell = { wall: wFix };
    const o = await makeEnv({
      getSession: async () => ({ sessionID: "ses_t1", status: "busy", time: { updated: cell.wall - 5000 } }),
    });
    const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(runs, { recursive: true });
    await o.env.fs.writeFile(path.join(runs, "AD-140.json"), JSON.stringify({ cardId: "AD-140", cardNumber: 140, slug: "cf-140-k", sessionID: "ses_t1", location: "/tmp/wt", setId: "set-t1", registeredAt: wFix - 1000, lastSeenAt: wFix - 1000, status: "live", at: new Date(wFix - 1000).toISOString() }));
    const { ctx, events } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir, getSession: async () => ({ sessionID: "ses_t1", status: "busy", time: { updated: cell.wall - 5000 } }) });
    (ctx as any).clock = { wallNow: () => cell.wall, monotonicMs: () => 10000 };
    await setupBounded(ctx);
    await new Promise((r) => setTimeout(r, 250)); // setup pass freezes the pair baselines
    cell.wall += 7 * 3600000; // the host wall moves; the monotonic cell does not
    events.push({ type: "session.execution.failed", data: { sessionID: "ses_t1", id: "evt-g15-c1" } });
    await new Promise((r) => setTimeout(r, 350));
    assert.equal((await readRow(o.env, "AD-140"))?.status, "live", "the trigger path does NOT bypass the withhold: a busy run under a dirty clock stays alive whatever the wall reads (the same MAJOR-A law as the setup pass, now pinned on the second door)");
    const jumpRows = (await clockRowsOf(o)).filter((l: string) => /"direction":"forward"/.test(l));
    assert.ok(jumpRows.length >= 1, "the forward jump is reported on the triggered pass too (the report leg is half the law)");
    assert.equal((await auditRows(o.env)).filter((l: any) => l.ev === "run_dead").length, 0, "zero run_dead rows — the withheld arithmetic may not reclaim an active run through the pump path either");
    await o.cleanup();
  });
  it("CLOCK LAW binds the TRIGGER path (c2): a FRESH-TERMINAL record under the same jump reclaims on the EVIDENCE CONJUNCTION — dead with the forward row — AND this arm reddens under the delete-the-withhold mutant (the trigger must not become a door around the guard)", async () => {
    const wFix = Date.now();
    const cell = { wall: wFix };
    const rec = { terminal: false };
    const o = await makeEnv({
      getSession: async () => rec.terminal
        ? { sessionID: "ses_t2", status: "idle", time: { updated: cell.wall - 30000, idle: cell.wall - 30000 } }
        : { sessionID: "ses_t2", status: "busy", time: { updated: cell.wall - 1000 } },
    });
    const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(runs, { recursive: true });
    await o.env.fs.writeFile(path.join(runs, "AD-140.json"), JSON.stringify({ cardId: "AD-140", cardNumber: 140, slug: "cf-140-k", sessionID: "ses_t2", location: "/tmp/wt", setId: "set-t2", registeredAt: wFix - 1000, lastSeenAt: wFix - 1000, status: "live", at: new Date(wFix - 1000).toISOString() }));
    const { ctx, events } = fakeSetupCtx({
      runtimeDir: o.env.runtimeDir,
      getSession: async () => (rec.terminal
        ? { sessionID: "ses_t2", status: "idle", time: { updated: cell.wall - 30000, idle: cell.wall - 30000 } }
        : { sessionID: "ses_t2", status: "busy", time: { updated: cell.wall - 1000 } }),
      formList: () => [],
    });
    (ctx as any).clock = { wallNow: () => cell.wall, monotonicMs: () => 10000 };
    await setupBounded(ctx);
    await new Promise((r) => setTimeout(r, 250));
    assert.equal((await readRow(o.env, "AD-140"))?.status, "live", "pre-jump busy pass: held live (the baseline froze against an active run)");
    rec.terminal = true; // the run ENDED (terminal idle record, FRESH 30 s stamp)
    cell.wall += 7 * 3600000; // the jump accrues AFTER the freeze
    events.push({ type: "session.execution.interrupted", data: { sessionID: "ses_t2", id: "evt-g15-c2" } });
    await new Promise((r) => setTimeout(r, 350));
    assert.equal((await readRow(o.env, "AD-140"))?.status, "dead", "the triggered pass reclaims on the EVIDENCE CONJUNCTION under the withheld arithmetic — exactly what ca63b0157 pinned for the setup path, now pinned for the trigger path. This leg REDDENS when the `withHeld ? terminal :` consumption is deleted (the naive consumer sees elapsed ~30 s and would keep it live): the second door cannot be cut around the guard (re-proved this round)");
    assert.ok((await clockRowsOf(o)).some((l: string) => /"direction":"forward"/.test(l)), "the forward jump row stands on this path too (evidence acted; the arithmetic was withheld and REPORTED)");
    await o.cleanup();
  });
});

// --- h4': the release WAKE battery (the W1/X5 re-home — C15 AC4) ------------
describe("h4': the release wake battery — outcome-blind, tracked-address law, the degrade legs (C15 AC4, W1/X5 re-home)", () => {
  async function track(o: Awaited<ReturnType<typeof makeEnv>>, sessionID: string, agent: string, marker = true) {
    const meta = marker ? { metadata: { pipelineDispatcher: true } } : {};
    await seam("handleEvent")(o.env, { type: "session.updated", data: { info: { sessionID, agent, ...meta } } });
  }
  function notesOf(o: Awaited<ReturnType<typeof makeEnv>>, ctx: any): string[] {
    return [...o.logLines, ...((ctx.__logs as string[]) ?? [])];
  }

  it("a tracked reconciler-marked session is woken by a non-empty release (the wake post; the walk instruction)", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await track(o, "ses_rec", "agent-card-reconcile");
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_a");
    await callTool(seen, "pipeline_release", { outcome: "done" }, "ses_a");
    assert.equal(seen.promptCalls.length, 1, "exactly one wake for the reconciler leg (the retired-dispatcher arm below proves the zombie wake does not fire)");
    const w = wakeOf(seen.promptCalls[0]);
    assert.equal(w.id, "ses_rec", "the wake addresses the tracked reconciler session");
    assert.ok(w.text.includes("AD-140"), "the text names the released cardId");
    assert.ok(w.text.includes("done"), "and the outcome verbatim");
    assert.match(w.text, /next pickable card/i, "and the check-for-the-next-card instruction (the boards Dispatcher section is the walk's authority — the W1 text law, re-homed verbatim)");
    await o.cleanup();
  });

  it("a tracked RETIRED dispatcher-marked session wakes NOBODY (C17 Q-B: WAKE_AGENTS collapsed to the reconciler — a zombie wake is the drift this arm catches)", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await track(o, "ses_disp", "agent-board-dispatch");
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_a");
    await callTool(seen, "pipeline_release", { outcome: "done" }, "ses_a");
    assert.equal(seen.promptCalls.length, 0, "the retired dispatcher is no longer a wake address (a wake to a retired agent would be the Q-B regression)");
    const notes = notesOf(o, ctx).filter((n: string) => /wake/i.test(n));
    assert.equal(notes.length, 1, `the miss note lands (the self-heal signal), saw ${JSON.stringify(notesOf(o, ctx))}`);
    await o.cleanup();
  });

  it("a WAKE_AGENTS agent WITHOUT the marker wakes no one — exactly one fail-loud note (one leg short)", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await track(o, "s2", "agent-card-reconcile", false);
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_a");
    const out = await callTool(seen, "pipeline_release", { outcome: "abandoned" }, "ses_a");
    assert.equal(out?.ok, true, "the release NEVER fails because of the wake leg");
    assert.equal(seen.promptCalls.length, 0, "agent without the marker is not a wake address (agent ∈ WAKE_AGENTS AND the marker — both legs)");
    const notes = notesOf(o, ctx).filter((n: string) => /wake/i.test(n));
    assert.equal(notes.length, 1, `exactly one fail-loud note naming the miss (the hourly tick self-heals), saw ${JSON.stringify(notesOf(o, ctx))}`);
    await o.cleanup();
  });

  it("a NON-wake agent with the marker wakes no one either (the membership leg)", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await track(o, "s3", "agent-board-coord");
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_a");
    const out = await callTool(seen, "pipeline_release", { outcome: "done" }, "ses_a");
    assert.equal(out?.ok, true);
    assert.equal(seen.promptCalls.length, 0, "a marker on a non-WAKE_AGENTS agent is not a wake address (the membership leg is as binding as the marker)");
    const notes = notesOf(o, ctx).filter((n: string) => /wake/i.test(n));
    assert.equal(notes.length, 1, "the miss note lands (the self-heal signal)");
    await o.cleanup();
  });

  it("shapeless records track nothing and never throw (the event pump stays alive)", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    for (const junk of [null, {}, { type: "session.updated", data: { info: { agent: "agent-card-reconcile", metadata: "not-an-object" } } }]) {
      await assert.doesNotReject(() => seam("handleEvent")(o.env, junk as any));
    }
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_a");
    await callTool(seen, "pipeline_release", { outcome: "done" }, "ses_a");
    assert.equal(seen.promptCalls.length, 0, "junk tracked nothing it can name");
    await o.cleanup();
  });

  it("a release with NO tracked session still succeeds — one fail-loud note, no prompt (the W1 negative)", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_a");
    const out = await callTool(seen, "pipeline_release", { outcome: "done" }, "ses_a");
    assert.equal(out?.ok, true, "a release NEVER fails because of the wake leg");
    assert.equal(seen.promptCalls.length, 0, "nothing to prompt");
    const notes = notesOf(o, ctx).filter((n: string) => /wake/i.test(n));
    assert.equal(notes.length, 1, `exactly one logNote naming the miss (the hourly tick self-heals), saw ${JSON.stringify(notesOf(o, ctx))}`);
    await o.cleanup();
  });

  it("an empty release (a session holding nothing) wakes nothing and notes nothing (the designed state)", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    const out = await callTool(seen, "pipeline_release", { outcome: "done" }, "s-quiet");
    assert.equal(out?.ok, true, "the idempotent quiet-success posture is unchanged");
    assert.equal(seen.promptCalls.length, 0, "a wake per empty release would spam the dispatcher — the teardown legs fire idle releases");
    const notes = notesOf(o, ctx);
    assert.equal(notes.length, 0, "an empty release is the designed state, not a miss (no note)");
    await o.cleanup();
  });

  it("a failing prompt leg degrades to a note — the release and its retirement stay green (a wake that cannot be addressed costs only the wake)", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    ctx.session.prompt = async () => {
      throw new Error("prompt leg failed");
    };
    await setupBounded(ctx);
    await track(o, "ses_w", "agent-card-reconcile");
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_a");
    const out = await callTool(seen, "pipeline_release", { outcome: "abandoned" }, "ses_a");
    assert.equal(out?.ok, true, "the wake failure must cost nothing but the wake");
    const row = await readRow(o.env, "AD-140");
    assert.equal(row?.status, "ended", "the retirement still landed");
    const notes = notesOf(o, ctx).filter((n: string) => /wake/i.test(n));
    assert.ok(notes.length >= 1, `a failed prompt lands a logNote, saw ${JSON.stringify(notesOf(o, ctx))}`);
    await o.cleanup();
  });

  it("an ABSENT prompt collaborator degrades to a fail-loud note (the un-wired host)", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir, promptAbsent: true });
    await setupBounded(ctx);
    await track(o, "ses_rec", "agent-card-reconcile");
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_a");
    const out = await callTool(seen, "pipeline_release", { outcome: "done" }, "ses_a");
    assert.equal(out?.ok, true, "an un-wired host (the offline setup degrade) still releases");
    const notes = notesOf(o, ctx).filter((n: string) => /wake/i.test(n));
    assert.ok(notes.length >= 1, `fail-loud on the absent prompt seam, saw ${JSON.stringify(notesOf(o, ctx))}`);
    await o.cleanup();
  });

  it("two releases queue two wakes — each names ITS outcome (the dedupe lives on the registry, not here)", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await track(o, "ses_w", "agent-card-reconcile");
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "s1");
    await callTool(seen, "pipeline_claim", { cardId: "AD-141" }, "s2");
    await callTool(seen, "pipeline_release", { outcome: "done" }, "s1");
    await callTool(seen, "pipeline_release", { outcome: "abandoned" }, "s2");
    assert.equal(seen.promptCalls.length, 2, "the accepted double walk: the second finds nothing or another card");
    assert.ok(wakeOf(seen.promptCalls[1]).text.includes("abandoned"), "each wake names ITS outcome");
    await o.cleanup();
  });

  it("the handoff outcome: the wake fires, the audit records the token verbatim, no branch (the W2 re-home)", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await track(o, "ses_w", "agent-card-reconcile");
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "s1");
    const out = await callTool(seen, "pipeline_release", { outcome: "handoff" }, "s1");
    assert.equal(out?.ok, true, JSON.stringify(out));
    const row = await readRow(o.env, "AD-140");
    assert.equal(row?.status, "ended", "a handoff release behaves exactly like a release (the walk never branches on the token)");
    assert.equal(row?.outcome, "handoff", "the row records the token verbatim (the successor's re-claim reads as continuation, not give-up)");
    assert.equal(seen.promptCalls.length, 1, "the release-wake leg fires on handoff too (the reconciler checks for other cards)");
    await o.cleanup();
  });
});
