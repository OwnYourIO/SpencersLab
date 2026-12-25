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
//     setup registers EXACTLY FOUR pipeline_* tools through
//     ctx.tool.transform(editor.add({name, description, inputSchema,
//     execute(args, context)})) — pipeline_claim, pipeline_reconcile_state,
//     pipeline_release, pipeline_status. pipeline_heartbeat is RETIRED (not
//     registered); the fourth verb is the cf-164 reconcile surface (the
//     session-state read + the reconciler write legs), its contract pinned
//     by the g16-g18 families below.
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
import { existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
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
function fakeSetupCtx(opts: { runtimeDir?: string; events?: any; promptAbsent?: boolean; getSession?: (sessionID: string) => any; formList?: (sessionID: string) => any; sessionList?: (input: any) => any; formCancel?: (input: any) => any; sessionUpdate?: (input: any) => any; mcpList?: () => any } = {}) {
  const seen: any = {
    toolSpecs: [] as any[],
    hookNames: [] as string[],
    hookFns: [] as any[],
    promptCalls: [] as any[],
    // cf-164 counters: the reconcile arms pin WHAT the verb called through
    // the mount (the g13 law — a reader that bypasses the mounted seam, or a
    // per-session GET behind session.list, reddens here by counter, not by
    // result content a mutant could fake).
    sessionGetCalls: 0,
    sessionListInputs: [] as any[],
    formListSessions: [] as string[],
    sessionUpdateCalls: [] as any[],
    formCancelCalls: [] as any[],
    mcpListCalls: 0,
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
    __seen: seen, // cf-164: g16–g18 drive verbs straight off the registered specs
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
      get: async (arg: any = {}) => {
        seen.sessionGetCalls += 1;
        return opts.getSession ? await opts.getSession(arg?.sessionID) : undefined;
      },
      // C15 repair (the mount blocker): the barrel mounts
      // ctx.session.form.list as env.sessionForms — AC4a's reader consumes
      // THAT name. g13 arms drive a mutable holder through this exact key so
      // a reader/mount split reddens them by name, never hides from them.
      ...(opts.formList || opts.formCancel
        ? {
            form: {
              ...(opts.formList
                ? {
                    list: async (arg: any = {}) => {
                      seen.formListSessions.push(String(arg?.sessionID ?? ""));
                      return await opts.formList!(arg?.sessionID);
                    },
                  }
                : {}),
              ...(opts.formCancel
                ? {
                    cancel: async (arg: any = {}) => {
                      seen.formCancelCalls.push(arg);
                      return await opts.formCancel!(arg);
                    },
                  }
                : {}),
            },
          }
        : {}),
      // cf-164 (the g13 pattern extended to the reconcile surfaces): the
      // mount reads ctx.session.list / ctx.session.update under THESE one
      // spellings — an arm that supplies the surface here while a reader
      // consumes another name reddens by name, never silently.
      ...(opts.sessionList
        ? {
            list: async (input: any = {}) => {
              seen.sessionListInputs.push(input ?? {});
              return await opts.sessionList!(input);
            },
          }
        : {}),
      ...(opts.sessionUpdate
        ? {
            update: async (input: any = {}) => {
              seen.sessionUpdateCalls.push(input ?? {});
              return await opts.sessionUpdate!(input);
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
    mcp: {
      list: async () => {
        seen.mcpListCalls += 1;
        return opts.mcpList ? await opts.mcpList() : [];
      },
    },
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
      getSession: async (id: string) => (id === "ses_a" ? { time: { updated: t1 }, status: "idle", outcome: "abandoned" } : undefined),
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
      getSession: async (sid: string) => (sid === "ses_a" ? { status: "idle", outcome: "abandoned", time: { updated: tRec } } : undefined),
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
      getSession: async (sid: string) => (sid === "ses_r" ? { status: "idle", outcome: "abandoned", time: { updated: tRec } } : undefined),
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

// --- g5: the tool inventory (cf-140's retirement, cf-164's fourth verb) -----
// The deepEqual is an exact-NAME inventory, not a count — this is the pin the
// 4th verb's landing moves deliberately (DECISIONS "tool name": the re-pin is
// the plan's event, not a weakening). pipeline_heartbeat stays absent: the
// fourth verb is the reconcile read/write surface, never a revived beat.
describe("g5: the pipeline_* inventory is EXACTLY FOUR tools — pipeline_heartbeat stays RETIRED (cf-140 AC5, cf-164 C01 AC1)", () => {
  it("setup registers exactly pipeline_claim / pipeline_reconcile_state / pipeline_release / pipeline_status — and NOT pipeline_heartbeat (liveness is derived from session records, never beaten)", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    const names = seen.toolSpecs.map((s: any) => s.name).sort();
    assert.deepEqual(names, ["pipeline_claim", "pipeline_reconcile_state", "pipeline_release", "pipeline_status"], `the verb surface is the FOUR pipeline_* verbs (the three registration verbs + the cf-164 reconcile verb) — got ${names} (the beat engine, throttles, 2h staleness doctrine and the pipeline_heartbeat tool all stay dead — "idle = dead" is the doctrine the pivot exists to kill)`);
    assert.ok(!names.includes("pipeline_heartbeat"), "pipeline_heartbeat is not registered (retired)");
    await o.cleanup();
  });
  it("the transport wrapper: EVERY registered verb's execute returns { ...payload, content } with content a string — no per-verb bare exception survives (C03 wrapper ruling)", async () => {
    // Live defect 2026-12-06: with the bare flag the host delivered the literal
    // string "undefined" for the reconcile read — the host ships ONLY the
    // content string to callers, so a bare verb ships nothing. The flag and its
    // branch are deleted entirely; this arm is the drift guard that keeps them
    // deleted: a future bare verb fails HERE, naming itself.
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    const specs = (seen.toolSpecs as any[]).filter((s: any) => String(s.name ?? "").startsWith("pipeline_"));
    // Safe operands per verb: the read answers; the write verbs' guards refuse
    // empty args — the wrapper law binds the ANSWER SHAPE whatever the payload says.
    const safeArgs: Record<string, any> = {
      pipeline_claim: {},
      pipeline_release: {},
      pipeline_reconcile_state: { action: "read", scope: "all" },
      pipeline_status: {},
    };
    const offenders: string[] = [];
    for (const spec of specs) {
      const res = await spec.execute(safeArgs[String(spec.name)] ?? {}, { session: { id: "ses_wrapper" } });
      if (typeof res?.content !== "string") offenders.push(`${spec.name}: content is ${typeof res?.content}, not the string the host delivers`);
      if ("bare" in spec) offenders.push(`${spec.name}: the spec still carries the deleted bare flag`);
    }
    assert.deepEqual(offenders, [], `pipeline_claim, pipeline_reconcile_state, pipeline_release and pipeline_status must ALL return { ...payload, content: JSON.stringify(payload) } — offenders: ${JSON.stringify(offenders)}`);
    await o.cleanup();
  });
});

// ============================================================================
// cf-164 g16–g18: the `pipeline_reconcile_state` verb (chunks C01/C02/C03)
// ============================================================================
//
// The verb lands INSIDE registry.ts, so every arm here is mount-driven by
// construction (the g13 law): the session/Form/rename surfaces ride
// fakeSetupCtx (ctx.session.list / ctx.session.form.list /
// ctx.session.form.cancel / ctx.session.update / mcp.list — the ONE names
// mountings mount.ts must read), and the transport is a globalThis.fetch
// stub (C01 mounts the global fetch with an AbortSignal budget — swapping
// the global BEFORE setup covers both the call-time-read and the
// setup-capture shapes). No test opens a socket; every stamp is
// Date.now()-anchored the way the g12/g13 re-pin established
// (fixture-relative to the wall the subject reads).
//
// Live-server caveat (per the plan's Commands + launch law): the sibling
// active-map PORT discovery (~/.local/state/opencode/service.json + the fixed
// 4096) is host-bound, so the arms pin the probe's OBSERVABLES
// (activeMapSource, activeHere, the never-gone floor) and never a host:port
// literal — the exact-target mutant proof is C01's live reachability duty and
// C03's rename probe, owner/dev legs recorded in the chunk notes.

type FetchStub = { calls: Array<{ url: string; method: string; body: string }>; restore: () => void };

function stubFetch(responder: (url: string, init: any) => any): FetchStub {
  const original = (globalThis as any).fetch;
  const calls: Array<{ url: string; method: string; body: string }> = [];
  (globalThis as any).fetch = async (url: any, init: any = {}) => {
    const record = {
      url: String(url),
      method: String(init?.method ?? "GET"),
      body: typeof init?.body === "string" ? init.body : "",
    };
    calls.push(record);
    const r = await responder(record.url, { ...init, method: record.method, body: record.body });
    return {
      ok: (r?.status ?? 200) < 400,
      status: r?.status ?? 200,
      headers: { get: (h: string) => (String(h).toLowerCase() === "mcp-session-id" ? "sess-stub" : null) },
      json: async () => (r?.json === undefined ? null : r.json),
      text: async () => (typeof r?.text === "string" ? r.text : JSON.stringify(r?.json ?? null)),
    };
  };
  return { calls, restore: () => { (globalThis as any).fetch = original; } };
}

// The MCP JSON-RPC responder for the board-id walk: the makeCallTool leg
// handshakes (initialize, notifications/initialized) then tools/call — the
// list_boards result carries the board, so the boardTitle match resolves
// env.boardId once per env (the client's cache). The same payload answers
// get_card-shaped reads.
function mcpBoardResponder(boardId: string) {
  return (_url: string, init: any) => {
    let method = "";
    try {
      method = JSON.parse(init.body ?? "{}")?.method ?? "";
    } catch {}
    if (method !== "tools/call") return { json: { jsonrpc: "2.0", id: 1, result: {} } };
    return {
      json: {
        jsonrpc: "2.0",
        id: 1,
        result: {
          structuredContent: { result: { boards: [{ _id: boardId, id: boardId, title: "AI-Dev" }], _id: "cardZ", boardId } },
        },
      },
    };
  };
}

// The active-map probe target as the SPEC pins it (service.json url + the
// fixed 4096 fallback; the GET path ends in /active — the substring guard
// never binds a host:port literal, per the caveat above).
function activeProbeResponder(
  entries: Record<string, { type: string }> | null,
  opts: { failActive?: boolean } = {},
) {
  return (url: string, _init: any) => {
    if (url.includes("service.json")) return { json: { port: 4096 } };
    if (url.includes("/active")) {
      if (opts.failActive) return { status: 500, json: null };
      return { json: { data: entries ?? {} } };
    }
    return { status: 404, json: null };
  };
}

const activeUrlOf = (c: { url: string }) => c.url.includes("/active");

// A git fixture for the branch/remote legs: a FILE .git/HEAD (not a dir —
// a directory fixture would collide with .git/config on the same path),
// plus an optional .git/config with one remote fetch line.
function writeGitFixture(runtimeDir: string, branch: string, remoteUrl?: string): void {
  mkdirSync(path.join(runtimeDir, ".git"), { recursive: true });
  writeFileSync(path.join(runtimeDir, ".git", "HEAD"), `ref: refs/heads/${branch}\n`);
  if (remoteUrl) {
    writeFileSync(
      path.join(runtimeDir, ".git", "config"),
      `[core]\n\trepositoryformatversion = 0\n[remote "origin"]\n\turl = ${remoteUrl}\n\tfetch = +refs/heads/*:refs/remotes/origin/*\n`,
    );
  }
}

// The transport wrapper (C03 wrapper ruling): buildVerbSpecs().execute returns
// { ...payload, content: JSON.stringify(payload) } for EVERY verb — the host
// delivers only the content string, so a bare verb arrives as nothing. The
// reconcileByteCap law and every payload-shape pin bind to the PAYLOAD (what the
// verb produced before the transport key is added); stripping the duplicate is
// byte-identical to the implementation's own pre-wrapper measurement.
function payloadOf(result: any): any {
  const { content: _transport, ...payload } = result ?? {};
  return payload;
}

// The drift guard's extractor: the quoted sanctioned stop message lifted from the
// boards skill's "Sanctioned stop (the reconciler's Form cancel)" paragraph (the
// question-cancel message quoted there — the ONE normative spelling; the plugin
// must match it byte-for-byte, so the guard reads the skill and never a copy).
// C04's split moved that paragraph one hop out of the always-loaded body into
// .rulesync/skills/boards/references/, so the read walks the BODY FIRST and then
// each references/*.md in sorted order — the same one-hop contract a loaded skill
// gives its reader — and demands the paragraph heading appear in EXACTLY ONE
// document. Two properties that keep this a drift guard and not a string hunt: the
// locator is the paragraph HEADING, so a copy of the message parked in unrelated
// prose cannot satisfy it, and a paragraph forked across two documents reddens
// here instead of silently resolving to whichever copy happens to match.
function sanctionedStopText(): string {
  const dir = path.join(".rulesync", "skills", "boards");
  // C05 split: the flat boards-* siblings are first-class homes too.
  const docs = [path.join(dir, "SKILL.md")];
  for (const name of readdirSync(path.join(".rulesync", "skills")).filter((n) => n.startsWith("boards-")).sort()) {
    docs.push(path.join(".rulesync", "skills", name, "SKILL.md"));
  }
  const refDir = path.join(dir, "references");
  if (existsSync(refDir)) {
    for (const name of readdirSync(refDir).filter((n) => n.endsWith(".md")).sort()) {
      docs.push(path.join(refDir, name));
    }
  }
  const heading = "Sanctioned stop (the reconciler's Form cancel)";
  const quoted = (file: string): string | undefined =>
    readFileSync(file, "utf8")
      .split("\n")
      .filter((l) => l.includes(heading))
      .map((l) => l.match(/"([^"]*question unanswered[^"]*)"/)?.[1])
      .find((m): m is string => m !== undefined);
  const carriers = docs.filter((d) => existsSync(d) && readFileSync(d, "utf8").includes(heading));
  assert.equal(
    carriers.length,
    1,
    `exactly one boards-skill document must carry the "${heading}" paragraph, found ${carriers.length}` +
      `${carriers.length ? ` (${carriers.join(", ")})` : ""} — the drift guard needs the single normative spelling to compare against`,
  );
  const stop = quoted(carriers[0]);
  assert.ok(stop, `the paragraph in ${carriers[0]} quotes the sanctioned stop message`);
  return stop;
}

const hasOwn = (obj: any, key: string): boolean => Object.prototype.hasOwnProperty.call(obj, key);

// Pull a registered verb spec out of a fake setup ctx (the verbs all ride the
// same editor.add loop; g16-g18 drive pipeline_reconcile_state through it).
const seen_spec = (ctx: any, name: string) => {
  const spec = ctx.__seen.toolSpecs.find((s: any) => s.name === name);
  assert.ok(spec, `setup registered ${name}`);
  return spec;
};

// --- g16: pipeline_reconcile_state — the read leg (C01) --------------------
describe("g16: pipeline_reconcile_state read leg — shape, cap, liveness, links (C01)", () => {
  it("the read answers the slim contract: registry rows + slim sessions counted not enumerated, and no tokens/cost/cache/openchamber surface (C01 AC2/AC3)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
      const now = Date.now();
      const mk = (cardId: string, sessionID: string) => ({
        cardId, slug: `cf-9-${cardId}-feat-x`, sessionID, variant: "agent-local-coord",
        modelTier: null, board: "AI-Dev", stage: "Build", stageStatus: "running", location: o.env.runtimeDir,
        lastEvent: "claim", lastHeartbeat: now - 1000, handoffAt: null, abandonedAt: null, releasedAt: null,
        startedAt: now - 60_000, sessionLink: null,
      });
      writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "card1.json"), JSON.stringify(mk("card1", "ses_p")));
      writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "card2.json"), JSON.stringify(mk("card2", "ses_q")));
      // The durable C08 question record: the chain's FIRST rung. Its stamp is
      // distinct from the Form's created and from time.busy, so a pendingForm
      // that comes back with this stamp proves the order, not just the fallback.
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "questions"), { recursive: true });
      writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "questions", "ses_p.json"), JSON.stringify({ askedAt: now - 8000, callId: "call-chain", questionText: "waiting on the human" }));
      const fetchStub = stubFetch(activeProbeResponder(null));
      try {
        const { ctx, seen } = fakeSetupCtx({
          runtimeDir: o.env.runtimeDir,
          // The ruled slim contract (C01 review M1, ruling (a)): ses_p and ses_rec
          // carry EVERY ruled source field with real values, so the closed key set
          // is pinned exact-set regardless of whether the projection pads absent
          // keys or omits them. Noise keys (tokens/cost/cache/openchamber) ride
          // the records — the serialized scan below reddens any leak.
          sessionList: () => ({
            data: [
              {
                id: "ses_p", title: "cf-9-card1 run", agent: "agent-local-coord",
                location: { directory: "/repo/cf-9-card1" },
                metadata: { card: "card1", cardNumber: 9, slug: "cf-9-card1-feat-x", variant: "coord-local", provider: "gpu-ai", pipelineDispatcher: false, pipelineNoop: false, tokens: { input: 9 }, cost: 1, cache: "/x", openchamber: { pinned: true } },
                outcome: "finished",
                time: { created: now - 5000, updated: now, busy: now - 1000, idle: now - 500 },
              },
              { id: "ses_k1", title: "worker one", parentID: "ses_p", time: { updated: now } },
              { id: "ses_k2", title: "worker two", parentID: "ses_p", time: { updated: now } },
              {
                id: "ses_rec", title: "agent-card-reconcile", agent: "agent-card-reconcile",
                location: { directory: "/repo" },
                metadata: { card: null, cardNumber: null, slug: null, variant: null, provider: "gpu-ai", pipelineDispatcher: true, pipelineNoop: false, tokens: { input: 0 }, openchamber: { pinned: false } },
                outcome: "finished",
                time: { created: now - 9000, updated: now, idle: now - 200 },
              },
            ],
          }),
          formList: (sessionID: string) => (sessionID === "ses_p" ? [{ id: "form1", metadata: { kind: "question" }, status: "pending", created: new Date(now - 4000).toISOString() }] : []),
        });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const r = await spec.execute({ action: "read", scope: "all" }, { session: { id: "ses_self" } });
        assert.deepEqual(
          Object.keys(payloadOf(r)).sort(),
          ["cards", "config", "scope", "server", "sessions"],
          `the result's payload keys are exactly the slim contract (the wrapper's content key is transport, not contract) — got ${JSON.stringify(Object.keys(payloadOf(r)).sort())}`,
        );
        assert.equal(r.scope, "all");
        const serial = JSON.stringify(r);
        for (const key of ["tokens", "cost", "cache", "openchamber"]) {
          assert.ok(!serial.toLowerCase().includes(key), `the result carries no ${key} surface (criterion 3)`);
        }
        assert.equal(r.cards.length, 2, "both registry rows are under cards");
        const card = r.cards.find((c: any) => c.cardId === "card1");
        // AD-296 C13: the row grows merge_state (the reconcile conflict
        // watch's read — values clean|conflict|unknown|null, forge test f12
        // grades the mapping) — the closed set moves with the description.
        assert.deepEqual(
          Object.keys(card).sort(),
          ["branch", "cardId", "cardLink", "location", "merge_state", "prUrl", "remote", "run"],
          `a card entry is exactly {cardId, run, cardLink, branch, remote, prUrl, merge_state, location} — got ${JSON.stringify(Object.keys(card).sort())}`,
        );
        // AC5: registry.ts's pipeline_reconcile_state description names the
        // new field — the description IS the tool contract the reconciler
        // reads, so a row field the description never names is drift.
        {
          const regSrc = readFileSync(".opencode/plugin/card-runner/registry.ts", "utf8");
          assert.ok(regSrc.includes("merge_state"), "registry.ts's description names merge_state (AC5 parity — the reconciler learns the shape from the tool contract)");
        }
        assert.equal(card.branch, "cf-9-card1-feat-x", "branch==slug (the DECISIONS precompute) until the git fixture proves another read");
        assert.equal(card.location, o.env.runtimeDir, "the row's location rides the entry");
        assert.equal(card.prUrl, null, "no open PR found (the forge leg answers none) — prUrl null, never a fabricated link");
        assert.equal(typeof card.run.alive, "boolean", "run carries the derived liveness");
        assert.equal(seen.sessionGetCalls, 0, "one session.list pass serves the read — no per-session GET (AC2)");
        // Slim session set: children COUNTED, forms resolved, no full records.
        const slim = Object.fromEntries(r.sessions.map((s: any) => [s.id, s]));
        assert.ok(slim.ses_p && slim.ses_k1 && slim.ses_k2 && slim.ses_rec, "the session.list pass lands in the slim sessions set");
        // The ruled closed key set (C01 review M1, ruling (a)). Exact-set equality
        // is the positive AND the negative at once: a renamed, added, or dropped
        // key reddens here. The fixture records carry every ruled field, so no
        // compliant projection can omit one as absent.
        const SLIM_KEYS = ["agent", "directory", "hasForm", "id", "metadata", "outcome", "parentID", "pendingForm", "subagentCount", "time", "title"];
        assert.deepEqual(Object.keys(slim.ses_p).sort(), SLIM_KEYS, `a slim session is exactly {id, title, agent, parentID, subagentCount, directory, metadata, time, outcome, hasForm, pendingForm} — got ${JSON.stringify(Object.keys(slim.ses_p).sort())}`);
        assert.deepEqual(Object.keys(slim.ses_rec).sort(), SLIM_KEYS, "the marked reconciler's entry carries the same closed key set");
        assert.ok(Object.keys(slim.ses_k1).every((k: string) => SLIM_KEYS.includes(k)), "a partial record stays inside the closed set too — the bound holds per record, not per full fixture");
        assert.equal(slim.ses_p.directory, "/repo/cf-9-card1", "directory is location.directory flattened — the reconciler joins runs by worktree directory");
        assert.equal(slim.ses_p.agent, "agent-local-coord", "agent rides the slim record");
        assert.deepEqual(
          Object.keys(slim.ses_p.metadata).sort(),
          ["card", "cardNumber", "pipelineDispatcher", "pipelineNoop", "provider", "slug", "variant"],
          `metadata is the card's own 7-key subset with noise stripped — got ${JSON.stringify(Object.keys(slim.ses_p.metadata).sort())}`,
        );
        assert.equal(slim.ses_rec.metadata.pipelineDispatcher, true, "the dispatcher mark survives the projection (the reconciler identification)");
        assert.equal(slim.ses_p.subagentCount, 2, "subagentCount is the COUNT for the parent (criterion 3)");
        assert.ok(!JSON.stringify(slim.ses_p).includes("ses_k1"), "children are never enumerated on the parent entry");
        assert.equal(slim.ses_k1.subagentCount, 0);
        assert.equal(slim.ses_p.hasForm, true, "the pending Form rides the slim entry (the env.sessionForms leg)");
        assert.equal(slim.ses_rec.hasForm, false);
        assert.deepEqual(slim.ses_p.pendingForm, { id: "form1", kind: "question", askedAt: now - 8000 }, "pendingForm is {id, kind, askedAt} and the durable C08 stamp beats the Form's created (now-4000) and time.busy (now-1000) — the three stamps are distinct so the chain's precedence is proven, not its last fallback");
        assert.equal(slim.ses_rec.pendingForm, null, "no Form answers pendingForm null inside the closed record");
        assert.ok("updated" in slim.ses_p.time, "time.updated is on the slim record");
        assert.deepEqual(Object.keys(slim.ses_p.time).sort(), ["busy", "created", "idle", "updated"], "time is exactly the ruled {created, updated, busy, idle} — idle is a timestamp, never terminal evidence (C10: the dead verdict needs POSITIVE evidence — a terminal outcome stamp or the record's time.archived, plus C17's ruled host-shape status tolerance that production hosts never emit; an observed terminal execution event is a bounded kick of the classification pass, never evidence the pass reads)");
        assert.ok(Object.keys(slim.ses_rec.time).every((k: string) => ["busy", "created", "idle", "updated"].includes(k)), "time stays inside the ruled closed set whatever the record carries");
        const once = new Set(seen.formListSessions);
        assert.equal(once.size, seen.formListSessions.length, "sessionForms is consulted at most once per session (the documented call budget)");
        assert.deepEqual(Object.keys(r.config).sort(), ["board", "clockJumpToleranceMs", "forge", "haNotify", "questionDedupeWindowMs", "questionWindowMs", "reconcileByteCap"], `config is the closed readConfig shape plus reconcileByteCap (C01) — got ${JSON.stringify(Object.keys(r.config).sort())}`);
        assert.equal(r.config.reconcileByteCap, (await seam("readConfig")(o.env)).reconcileByteCap, "the reported bound is the config module's own default — the value is pinned once, in the cap arm's literal");
        assert.equal(r.config.board.boardSlug, "ai-dev", "board.boardSlug joins the closed BoardConfig shape");
        assert.deepEqual(Object.keys(r.server).sort(), ["activeHere", "activeMapCount", "activeMapSource"], "server is {activeMapSource, activeMapCount, activeHere}");
        assert.ok(!hasOwn(r, "boardId"), "the board id is not a top-level field — it is derived per cardLink and degrades silently (plan Risks)");
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("the rendered result never exceeds reconcileByteCap (default 16384), and an overflow answer names the measured size, the cap, and the counts (C01 AC4)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
      const cap = (await seam("readConfig")(o.env)).reconcileByteCap;
      assert.equal(cap, 16384, "the config-defined default cap is what the guard enforces");
      // No .git fixture: location stays null, the branch/remote legs are
      // synchronous file reads — the overflow branch must not wait on any
      // network while composing its answer.
      const fetchStub = stubFetch(activeProbeResponder(null));
      try {
        const { ctx } = fakeSetupCtx({
          runtimeDir: o.env.runtimeDir,
          sessionList: () => ({ data: Array.from({ length: 260 }, (_, i) => ({ id: `ses_bulk${i}`, title: `bulk session ${i} with some padding text`, time: { updated: Date.now() } })) }),
        });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const now = Date.now();
        for (let i = 0; i < 25; i++) {
          const id = `card${String(i).padStart(2, "0")}`;
          writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", `${id}.json`), JSON.stringify({
            cardId: id, slug: `cf-${i}-feat-padding-padding-padding-${i}`, sessionID: `ses_r${i}`, variant: "agent-local-coord",
            modelTier: null, board: "AI-Dev", stage: "Build", stageStatus: "running", location: null,
            lastEvent: "claim", lastHeartbeat: now - 1000, handoffAt: null, abandonedAt: null, releasedAt: null,
            startedAt: now - 60_000, sessionLink: null,
          }));
        }
        const r = await spec.execute({ action: "read", scope: "all" }, { session: { id: "ses_self" } });
        const n = JSON.stringify(payloadOf(r)).length;
        assert.ok(n <= cap, `the payload is ${n} bytes, under the ${cap}-byte cap (content is transport: the bound measures the payload the verb produced)`);
        assert.equal(r.overflow, true, "a cap-overflow read answers as the overflow shape");
        for (const k of ["registryCount", "runningCount", "awaitingCount"]) {
          assert.ok(Number.isInteger(r[k]), `the overflow answer names ${k}`);
        }
        assert.ok(Array.isArray(r.notes), "the overflow answer carries note strings");
        assert.ok(
          r.notes.some((note: string) => note.includes(String(n)) && note.includes(String(cap))),
          `a note states the measured size (${n}) and the cap (${cap})`,
        );
        const slim = await spec.execute({ action: "read", scope: "running" }, { session: { id: "ses_self" } });
        const slimBytes = JSON.stringify(payloadOf(slim)).length;
        assert.ok(slimBytes <= cap, `the running-scope payload stays under the cap (${slimBytes} bytes)`);
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  // The ruled ladder (C01 review M2): the touched/default scope drops
  // full → parkedOnly → cardsOnly → counts, the all-scope full → cardsOnly →
  // counts, whole sections only. Rung identity rides the notes string; these
  // arms pin each rung's SURVIVORS, with the parked Form's settle operands as
  // the load-bearing assertion (C02's operand and the breach clock must not be
  // what a cap costs).
  it("the touched-scope ladder lands on parkedOnly before dropping sessions: only parked sessions survive, with their full pendingForm operands (C01 review m-a)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
      const cap = (await seam("readConfig")(o.env)).reconcileByteCap;
      const FORM_P1_AT = Date.now() - 60_000;
      const FORM_P2_AT = Date.now() - 90_000;
      const fetchStub = stubFetch(activeProbeResponder(null));
      try {
        const { ctx } = fakeSetupCtx({
          runtimeDir: o.env.runtimeDir,
          // 20 live rows + their holders: the full answer (20 cards + 20 slim
          // records, titles padded) overshoots the cap, cards+parked fits.
          sessionList: () => ({
            data: Array.from({ length: 20 }, (_, i) => ({ id: `ses_h${i}`, title: `holder ${i} ${"pad".repeat(130)}`, time: { updated: Date.now() - i * 1000 } })),
          }),
          formList: (sessionID: string) =>
            sessionID === "ses_h0" ? [{ id: "formP1", metadata: { kind: "question" }, status: "pending", created: new Date(FORM_P1_AT).toISOString() }]
              : sessionID === "ses_h1" ? [{ id: "formP2", metadata: { kind: "question" }, status: "pending", created: new Date(FORM_P2_AT).toISOString() }]
                : [],
        });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const now = Date.now();
        for (let i = 0; i < 20; i++) {
          const id = `card${String(i).padStart(2, "0")}`;
          writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", `${id}.json`), JSON.stringify({
            cardId: id, slug: `cf-9-pk${i}-feat-l`, sessionID: `ses_h${i}`, variant: "agent-local-coord",
            modelTier: null, board: "AI-Dev", stage: "Build", stageStatus: "running", location: null,
            lastEvent: "claim", lastHeartbeat: now - 1000, handoffAt: null, abandonedAt: null, releasedAt: null,
            startedAt: now - 60_000, sessionLink: null,
          }));
        }
        const r = await spec.execute({ action: "read" }, { session: { id: "ses_self" } });
        const n = JSON.stringify(payloadOf(r)).length;
        assert.ok(n <= cap, `the parkedOnly payload is ${n} bytes, under the ${cap}-byte cap`);
        assert.equal(r.overflow, true, "the answer is the overflow shape");
        assert.ok(r.notes.some((note: string) => /rung=parkedOnly\b/.test(note)), `the notes name the parkedOnly rung — got ${JSON.stringify(r.notes)}`);
        assert.ok(Array.isArray(r.sessions) && r.sessions.length === 2, `parkedOnly answers exactly the parked sessions — got ${r.sessions?.length}`);
        assert.ok(r.sessions.every((s: any) => s.hasForm === true), "no non-parked session survives the rung");
        assert.deepEqual(r.sessions.find((s: any) => s.id === "ses_h0").pendingForm, { id: "formP1", kind: "question", askedAt: FORM_P1_AT }, "the settle operand and the breach-clock stamp ride the rung — the operands, not just the boolean");
        assert.equal(r.cards.length, 20, "the cards section is untouched by this rung");
        for (const k of ["registryCount", "runningCount", "awaitingCount", "sessionsCount", "cardsCount"]) assert.ok(Number.isInteger(r[k]), `the overflow answer names ${k}`);
        assert.equal(r.awaitingCount, 2, "the parked rows are counted even though their session set shed");
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("the touched-scope ladder drops the session set whole at cardsOnly, with run.hasForm and the parked runs' operands surviving on the cards (C01 review m-a)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
      const cap = (await seam("readConfig")(o.env)).reconcileByteCap;
      const FORM_X1_AT = Date.now() - 60_000;
      const FORM_X2_AT = Date.now() - 70_000;
      const FORM_X3_AT = Date.now() - 80_000;
      const fetchStub = stubFetch(activeProbeResponder(null));
      try {
        // Sizing: cards alone fit the cap, cards + the three fat parked
        // records overshoot it — the answer must stand on the cardsOnly rung,
        // one below parkedOnly.
        const fat = (i: number) => `ses_f${i}`;
        const { ctx } = fakeSetupCtx({
          runtimeDir: o.env.runtimeDir,
          sessionList: () => ({
            data: Array.from({ length: 22 }, (_, i) => ({
              id: fat(i),
              title: i < 3 ? `parked ${i} ${"T".repeat(2500)}` : `holder ${i}`,
              time: { updated: Date.now() - i * 1000 },
            })),
          }),
          formList: (sessionID: string) =>
            sessionID === fat(0) ? [{ id: "formX1", metadata: { kind: "question" }, status: "pending", created: new Date(FORM_X1_AT).toISOString() }]
              : sessionID === fat(1) ? [{ id: "formX2", metadata: { kind: "question" }, status: "pending", created: new Date(FORM_X2_AT).toISOString() }]
                : sessionID === fat(2) ? [{ id: "formX3", metadata: { kind: "question" }, status: "pending", created: new Date(FORM_X3_AT).toISOString() }]
                  : [],
        });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const now = Date.now();
        for (let i = 0; i < 22; i++) {
          const id = `card${String(i).padStart(2, "0")}`;
          writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", `${id}.json`), JSON.stringify({
            cardId: id, slug: `cf-9-cd${i}-feat-c`, sessionID: fat(i), variant: "agent-local-coord",
            modelTier: null, board: "AI-Dev", stage: "Build", stageStatus: "running", location: null,
            lastEvent: "claim", lastHeartbeat: now - 1000, handoffAt: null, abandonedAt: null, releasedAt: null,
            startedAt: now - 60_000, sessionLink: null,
          }));
        }
        const r = await spec.execute({ action: "read" }, { session: { id: "ses_self" } });
        const n = JSON.stringify(payloadOf(r)).length;
        assert.ok(n <= cap, `the cardsOnly payload is ${n} bytes, under the ${cap}-byte cap`);
        assert.equal(r.overflow, true, "the answer is the overflow shape");
        assert.ok(r.notes.some((note: string) => /rung=cardsOnly\b/.test(note)), `the notes name the cardsOnly rung — got ${JSON.stringify(r.notes)}`);
        assert.ok(!("sessions" in r), "the session section dropped whole — the rung drops the KEY, and a partial record set is never shipped");
        assert.equal(r.cards.length, 22, "the cards section stands at its rung");
        assert.equal(r.cards[0].run.hasForm, true, "hasForm still answers per row on the cards themselves");
        assert.deepEqual(r.cards[0].run.pendingForm, { id: "formX1", kind: "question", askedAt: FORM_X1_AT }, "the parked row's settle operands ride the card even after the session section dropped");
        for (const k of ["registryCount", "runningCount", "awaitingCount", "sessionsCount", "cardsCount"]) assert.ok(Number.isInteger(r[k]), `the overflow answer names ${k}`);
        assert.equal(r.awaitingCount, 3, "the awaiting count answers without the session set");
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("forge.enabled=false answers prUrl null and issues ZERO PR lookups — the read never pays for a leg its own config refused (C01 review m-b)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
      writeGitFixture(o.env.runtimeDir, "cf-9-f0-feat-f", "https://git.spencerslab.com/CuratedForest/SpencersLab.git");
      writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "config.json"), JSON.stringify({ forge: { enabled: false } }));
      const prUrl = "https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/9";
      const fetchStub = stubFetch((url: string, init: any) => (url.includes("/pulls/") ? { json: { state: "open", url: prUrl } } : activeProbeResponder(null)(url, init)));
      try {
        const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const now = Date.now();
        writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "cardF0.json"), JSON.stringify({
          cardId: "cardF0", slug: "cf-9-f0-feat-f", sessionID: null, variant: null, modelTier: null,
          board: "AI-Dev", stage: null, stageStatus: null, location: o.env.runtimeDir, lastEvent: "claim",
          lastHeartbeat: null, handoffAt: null, abandonedAt: null, releasedAt: null, startedAt: now, sessionLink: null,
        }));
        const r = await spec.execute({ action: "read", scope: "all" }, { session: { id: "ses_self" } });
        const card = r.cards.find((c: any) => c.cardId === "cardF0");
        assert.equal(card.prUrl, null, "a disabled forge leg answers prUrl null even where an open PR would be found");
        assert.equal(fetchStub.calls.filter((c) => c.url.includes("/pulls/")).length, 0, "zero PR-leg fetches — the config refusal is honored before the transport, not after");
        assert.equal(card.branch, "cf-9-f0-feat-f", "the rest of the card entry is unaffected by the disabled leg");
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("one transport failure zeroes prBudget.left: exactly one lookup fetch is spent for two lookupable rows, the pass ends instead of burning the budget GET by GET (C01 review m-b)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
      // Two locations, two branches: without the zeroing both rows would each
      // spend a lookup (2 fetches); the budget law makes the first failure
      // the last fetch of the pass.
      writeGitFixture(path.join(o.env.runtimeDir, "wt-a"), "cf-9-xa-feat-x", "https://git.spencerslab.com/CuratedForest/SpencersLab.git");
      writeGitFixture(path.join(o.env.runtimeDir, "wt-b"), "cf-9-xb-feat-x", "https://git.spencerslab.com/CuratedForest/SpencersLab.git");
      // AD-478 C09: the lookup needs an explicit forge config to fetch at
      // all — the null defaults answer unknown without a transport call.
      writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "config.json"), JSON.stringify({ forge: { baseUrl: "https://git.spencerslab.com", owner: "CuratedForest", repo: "SpencersLab" } }));
      const fetchStub = stubFetch((url: string, init: any) => {
        if (url.includes("/pulls/")) throw new Error("blackholed forge");
        return activeProbeResponder(null)(url, init);
      });
      try {
        const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const now = Date.now();
        const mk = (id: string, location: string) => ({
          cardId: id, slug: id === "cardXA" ? "cf-9-xa-feat-x" : "cf-9-xb-feat-x", sessionID: null, variant: null, modelTier: null,
          board: "AI-Dev", stage: null, stageStatus: null, location, lastEvent: "claim",
          lastHeartbeat: null, handoffAt: null, abandonedAt: null, releasedAt: null, startedAt: now, sessionLink: null,
        });
        writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "cardXA.json"), JSON.stringify(mk("cardXA", path.join(o.env.runtimeDir, "wt-a"))));
        writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "cardXB.json"), JSON.stringify(mk("cardXB", path.join(o.env.runtimeDir, "wt-b"))));
        const r = await spec.execute({ action: "read", scope: "all" }, { session: { id: "ses_self" } });
        assert.equal(fetchStub.calls.filter((c) => c.url.includes("/pulls/")).length, 1, "exactly ONE lookup fetch for two lookupable rows — the fetch-failure zeroed prBudget.left and the second row skipped the leg");
        for (const id of ["cardXA", "cardXB"]) assert.equal(r.cards.find((c: any) => c.cardId === id).prUrl, null, `${id} prUrl stays null — never fabricated over a failed leg`);
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("scope all bounds its Form inventory at 40 reads: the touched rows keep unbounded reads, the aggregate tail is skipped and formsSkipped names the count (C01 review m-d)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
      const cap = (await seam("readConfig")(o.env)).reconcileByteCap;
      const fetchStub = stubFetch(activeProbeResponder(null));
      try {
        // 10 row-holders (touched — always read) listed FIRST, then 45 bare
        // inventory sessions: reads stop at the bound, the tail counts as
        // skipped, never as a silent "no Form".
        const { ctx, seen } = fakeSetupCtx({
          runtimeDir: o.env.runtimeDir,
          formList: () => [],
          sessionList: () => ({
            data: [
              ...Array.from({ length: 10 }, (_, i) => ({ id: `ses_h${i}`, title: `holder ${i}`, time: { updated: Date.now() } })),
              ...Array.from({ length: 45 }, (_, i) => ({ id: `ses_x${i}`, title: `inventory ${i} ${"x".repeat(120)}`, time: { updated: Date.now() } })),
            ],
          }),
        });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const now = Date.now();
        for (let i = 0; i < 10; i++) {
          const id = `card${String(i).padStart(2, "0")}`;
          writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", `${id}.json`), JSON.stringify({
            cardId: id, slug: `cf-9-fr${i}-feat-r`, sessionID: `ses_h${i}`, variant: "agent-local-coord",
            modelTier: null, board: "AI-Dev", stage: "Build", stageStatus: "running", location: null,
            lastEvent: "claim", lastHeartbeat: now - 1000, handoffAt: null, abandonedAt: null, releasedAt: null,
            startedAt: now - 60_000, sessionLink: null,
          }));
        }
        const r = await spec.execute({ action: "read", scope: "all" }, { session: { id: "ses_self" } });
        assert.equal(seen.formListSessions.length, 40, "Form reads stop at the bound — 10 touched + 30 inventory, the 15-session tail never read");
        assert.ok(!seen.formListSessions.includes("ses_x30"), "the skipped tail is not consulted at all");
        assert.equal(r.overflow, true, "the padded aggregate overshoots the cap and takes the all-scope ladder");
        assert.ok(JSON.stringify(payloadOf(r)).length <= cap, `the rung payload stays under the ${cap}-byte cap`);
        assert.ok(r.notes.some((note: string) => /rung=cardsOnly\b/.test(note)), "the all-scope ladder has no parkedOnly rung — full goes straight to cardsOnly");
        assert.ok(r.notes.some((note: string) => /formsSkipped=15\b/.test(note)), `the answer reports the skipped tail — got ${JSON.stringify(r.notes)}`);
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("a cap-fitting answer that skipped Form reads discloses them through the notes home: no overflow, no leaked counts, the closed key set plus notes, formsSkipped named (C01 review m-f)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
      // A cap that fits the whole disclosed answer isolates the m-f law from the
      // ladder: the full rung fits here, so the only question is whether the
      // skipped tail is disclosed on the answer that ships (pre-m-f it was not).
      await o.env.fs.writeFile(path.join(o.env.runtimeDir, ".pipeline", "config.json"), JSON.stringify({ reconcileByteCap: 65536 }));
      const fetchStub = stubFetch(activeProbeResponder(null));
      try {
        // The m-d fixture shape without the padding: 10 row-holders (touched,
        // unbounded) + 45 inventory sessions -> 40 reads, 15 skipped.
        const { ctx, seen } = fakeSetupCtx({
          runtimeDir: o.env.runtimeDir,
          formList: () => [],
          sessionList: () => ({
            data: [
              ...Array.from({ length: 10 }, (_, i) => ({ id: `ses_h${i}`, title: `holder ${i}`, time: { updated: Date.now() } })),
              ...Array.from({ length: 45 }, (_, i) => ({ id: `ses_x${i}`, title: `inventory ${i}`, time: { updated: Date.now() } })),
            ],
          }),
        });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const now = Date.now();
        for (let i = 0; i < 10; i++) {
          const id = `card${String(i).padStart(2, "0")}`;
          writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", `${id}.json`), JSON.stringify({
            cardId: id, slug: `cf-9-mf${i}-feat-r`, sessionID: `ses_h${i}`, variant: "agent-local-coord",
            modelTier: null, board: "AI-Dev", stage: "Build", stageStatus: "running", location: null,
            lastEvent: "claim", lastHeartbeat: now - 1000, handoffAt: null, abandonedAt: null, releasedAt: null,
            startedAt: now - 60_000, sessionLink: null,
          }));
        }
        const r = await spec.execute({ action: "read", scope: "all" }, { session: { id: "ses_self" } });
        assert.equal(seen.formListSessions.length, 40, "the same 40-read bound governs — the disclosure changes what a fitting answer SAYS, not what is read");
        const p = payloadOf(r);
        assert.notEqual(p.overflow, true, "an answer that fits under the cap never carries the overflow flag");
        assert.deepEqual(
          Object.keys(p).sort(),
          ["cards", "config", "notes", "scope", "server", "sessions"],
          `the fitting answer keeps the closed set plus the existing notes home — the disclosure introduces no new top-level key — got ${JSON.stringify(Object.keys(p).sort())}`,
        );
        for (const k of ["registryCount", "runningCount", "awaitingCount", "sessionsCount", "cardsCount"]) {
          assert.ok(!(k in p), `the five flat counts stay the overflow shape's property — ${k} must not ride a fitting answer`);
        }
        assert.ok(p.notes.some((note: string) => /formsSkipped=15\b/.test(note)), `the skipped tail is disclosed on the FITTING answer — got ${JSON.stringify(p.notes)}`);
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("the fit is measured on the DISCLOSED answer, not the bare body: a cap between body and body+note takes the ladder with overflow, a named rung and formsSkipped (C04 deviation 1)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
      await o.env.fs.writeFile(path.join(o.env.runtimeDir, ".pipeline", "config.json"), JSON.stringify({ reconcileByteCap: 65536 }));
      const fetchStub = stubFetch(activeProbeResponder(null));
      try {
        const { ctx } = fakeSetupCtx({
          runtimeDir: o.env.runtimeDir,
          formList: () => [],
          sessionList: () => ({
            data: [
              ...Array.from({ length: 10 }, (_, i) => ({ id: `ses_h${i}`, title: `holder ${i}`, time: { updated: Date.now() } })),
              ...Array.from({ length: 45 }, (_, i) => ({ id: `ses_x${i}`, title: `inventory ${i}`, time: { updated: Date.now() } })),
            ],
          }),
        });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const now = Date.now();
        for (let i = 0; i < 10; i++) {
          const id = `card${String(i).padStart(2, "0")}`;
          writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", `${id}.json`), JSON.stringify({
            cardId: id, slug: `cf-9-fl${i}-feat-r`, sessionID: `ses_h${i}`, variant: "agent-local-coord",
            modelTier: null, board: "AI-Dev", stage: "Build", stageStatus: "running", location: null,
            lastEvent: "claim", lastHeartbeat: now - 1000, handoffAt: null, abandonedAt: null, releasedAt: null,
            startedAt: now - 60_000, sessionLink: null,
          }));
        }
        const fit = await spec.execute({ action: "read", scope: "all" }, { session: { id: "ses_self" } });
        assert.notEqual(payloadOf(fit).overflow, true, "phase 1 control: the disclosed answer fits the wide cap and ships whole");
        const disclosed = JSON.stringify(payloadOf(fit)).length;
        assert.ok(disclosed > 4096, `phase 1 must measure a real disclosed payload to size the trap — got ${disclosed} bytes`);
        // The trap: the bare full-body is smaller than the disclosed answer by the
        // note's own bytes (>1), so a cap of disclosed-1 admits the body and refuses
        // the disclosed answer. Measuring the BARE body (the pre-C04 law) would ship
        // it whole here; overflow:true at this cap IS the pin.
        await o.env.fs.writeFile(path.join(o.env.runtimeDir, ".pipeline", "config.json"), JSON.stringify({ reconcileByteCap: disclosed - 1 }));
        const r = await spec.execute({ action: "read", scope: "all" }, { session: { id: "ses_self" } });
        const p = payloadOf(r);
        assert.equal(p.overflow, true, "the fit test measures the answer the caller receives — a body-sized fit would push a disclosed answer past the cap once the note lands");
        assert.ok(p.notes.some((note: string) => /rung=cardsOnly\b/.test(note)), `the trap cap falls to the all-scope ladder and the rung is named — got ${JSON.stringify(p.notes)}`);
        assert.ok(p.notes.some((note: string) => /formsSkipped=15\b/.test(note)), "the rung notes carry the same skipped count the disclosure carries");
        assert.ok(JSON.stringify(p).length <= disclosed - 1, `the rung answer honours the trap cap (${disclosed - 1} bytes)`);
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("a truncated answer that already fits at rung 0 still discloses skipped Form reads through notes: bound line plus formsSkipped token, closed overflow shape, nothing shed (C04 review m-a)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
      // The m-a path needs all three at once: truncated (the session list hits its
      // 300 cap), rung 0 fits (a cap wide enough that the ladder returns the full
      // body — sections unshed), and formsSkipped > 0 (scope:all with more than
      // the 40-read bound of inventory Forms). The cap is a fixture operand here;
      // the law under test is the DISCLOSURE, not the default bound.
      await o.env.fs.writeFile(path.join(o.env.runtimeDir, ".pipeline", "config.json"), JSON.stringify({ reconcileByteCap: 262144 }));
      const fetchStub = stubFetch(activeProbeResponder(null));
      try {
        const { ctx, seen } = fakeSetupCtx({
          runtimeDir: o.env.runtimeDir,
          formList: () => [],
          sessionList: () => ({
            data: [
              { id: "ses_h0", title: "holder 0", time: { updated: Date.now() } },
              ...Array.from({ length: 300 }, (_, i) => ({ id: `ses_y${i}`, title: `inv ${i}`, time: { updated: Date.now() } })),
            ],
          }),
        });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const now = Date.now();
        writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "card00.json"), JSON.stringify({
          cardId: "card00", slug: "cf-9-ma0-feat-r", sessionID: "ses_h0", variant: "agent-local-coord",
          modelTier: null, board: "AI-Dev", stage: "Build", stageStatus: "running", location: null,
          lastEvent: "claim", lastHeartbeat: now - 1000, handoffAt: null, abandonedAt: null, releasedAt: null,
          startedAt: now - 60_000, sessionLink: null,
        }));
        const r = await spec.execute({ action: "read", scope: "all" }, { session: { id: "ses_self" } });
        const p = payloadOf(r);
        assert.equal(p.overflow, true, "the truncated path ships the overflow shape whatever the size (the fit return is gated on !truncated)");
        assert.deepEqual(
          Object.keys(p).sort(),
          ["awaitingCount", "cards", "cardsCount", "config", "notes", "overflow", "registryCount", "runningCount", "scope", "server", "sessions", "sessionsCount"],
          `the closed overflow shape — disclosure rides the existing notes home, no new top-level key — got ${JSON.stringify(Object.keys(p).sort())}`,
        );
        assert.equal(seen.formListSessions.length, 40, "the same 40-read bound governs — 1 touched + 39 inventory, the tail skipped");
        assert.ok(p.notes.some((note: string) => /a list hit its bound/.test(note)), "the bound line stays named — this arm adds, never replaces");
        assert.ok(p.notes.some((note: string) => /formsSkipped=\d+/.test(note)), `a rung-0 truncated-but-fitting answer names the skipped Form reads — got ${JSON.stringify(p.notes)}`);
        assert.equal(p.cards.length, 1, "rung 0 stands: nothing shed even though the answer is truncated");
        assert.equal(p.sessions.length, 300, "the session set ships whole at the 300-record cap");
        for (const k of ["registryCount", "runningCount", "awaitingCount", "sessionsCount", "cardsCount"]) {
          assert.ok(Number.isInteger(p[k]), `the five flat counts keep the overflow contract — ${k}`);
        }
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("every cardLink is <configured board baseUrl>/b/<board_id>/ai-dev/<card_id> — branch==slug, remote from the .git fixture, prUrl from the forge leg, and no /cards/ URL ever appears (C01 AC6; AD-478 C09: the host comes from explicit config)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
      writeGitFixture(o.env.runtimeDir, "cf-9-z-feat-z", "https://git.spencerslab.com/CuratedForest/SpencersLab.git");
      const boardId = "TNQJ2BrXenZovngTS";
      const prUrl = "https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/7";
      // The m2 law: the read takes boardId from config and NEVER calls the board.
      // The transport stub answers only the PR leg and the active-map probes —
      // everything else is a 404, so a stray board call could not fake success;
      // the mcpListCalls guard below is AC2's zero-board-call pin.
      // AD-478 C09: boardId alone no longer links — the baseUrl and the
      // forge surface ride explicit config now (null defaults, config wins).
      writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "config.json"), JSON.stringify({ board: { boardId, baseUrl: "https://wekan.spencerslab.com" }, forge: { baseUrl: "https://git.spencerslab.com", owner: "CuratedForest", repo: "SpencersLab" } }));
      const fetchStub = stubFetch((url: string) => (url.includes("/pulls/main/") ? { json: { state: "open", url: prUrl } } : { status: 404, json: null }));
      try {
        const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir, mcpList: () => [{ name: "dev-boards", url: "http://boards.invalid/mcp" }] });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const now = Date.now();
        writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "cardZ.json"), JSON.stringify({
          cardId: "cardZ", slug: "cf-9-z-feat-z", sessionID: null, variant: null, modelTier: null,
          board: "AI-Dev", stage: null, stageStatus: null, location: o.env.runtimeDir, lastEvent: "claim",
          lastHeartbeat: null, handoffAt: null, abandonedAt: null, releasedAt: null, startedAt: now, sessionLink: null,
        }));
        const r = await spec.execute({ action: "read", scope: "all" }, { session: { id: "ses_self" } });
        const card = r.cards.find((c: any) => c.cardId === "cardZ");
        assert.equal(card.cardLink, `https://wekan.spencerslab.com/b/${boardId}/ai-dev/cardZ`);
        assert.equal(card.branch, "cf-9-z-feat-z", "branch==slug for the run's own branch");
        assert.equal(card.remote, "https://git.spencerslab.com/CuratedForest/SpencersLab.git", "remote is read from the .git/config fixture at the row location");
        assert.equal(card.prUrl, prUrl, "an open Forgejo PR on the slug branch rides prUrl (lookupForgePr through the mounted fetch)");
        assert.equal(seen.mcpListCalls, 0, "the read leg makes ZERO board calls — boardId rides the config seed and mcp.list is never touched (the m2 ruling, AC2's zero-board-call guard)");
        assert.ok(!JSON.stringify(r).includes("/cards/"), "no /cards/ substring anywhere in the result (the boards skill's Link shape rule)");
        const r2 = await spec.execute({ action: "read", scope: "cards", cards: ["cardZ"] }, { session: { id: "ses_self" } });
        assert.equal(r2.cards.length, 1, "the cards:[id] read narrows the answer");
        assert.equal(r2.cards[0].cardLink, `https://wekan.spencerslab.com/b/${boardId}/ai-dev/cardZ`, "the per-card read links identically");
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("the slug arm overrides the board slug, and an absent board id degrades cardLink to null with one log note and the rest of the read intact (C01 AC6)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
      // boardId rides the config seed: the read derives the link from config and
      // never reaches the board (the m2 ruling), so the slug-override half seeds
      // an id and the degrade half removes it — reachability plays no role here,
      // board-reachability behaviour belongs to the write-leg suites.
      writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "config.json"), JSON.stringify({ board: { boardSlug: "custom-board", boardId: "BOARDID", baseUrl: "https://wekan.spencerslab.com" } }));
      const mcpList = () => [{ name: "dev-boards", url: "http://boards.invalid/mcp" }];
      const fetchStub = stubFetch(activeProbeResponder(null));
      try {
        const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir, mcpList });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const now = Date.now();
        writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "cardZ.json"), JSON.stringify({
          cardId: "cardZ", slug: "cf-9-feat-z", sessionID: null, variant: null, modelTier: null,
          board: "AI-Dev", stage: null, stageStatus: null, location: null, lastEvent: "claim",
          lastHeartbeat: null, handoffAt: null, abandonedAt: null, releasedAt: null, startedAt: now, sessionLink: null,
        }));
        const r = await spec.execute({ action: "read", scope: "all" }, { session: { id: "ses_self" } });
        assert.equal(r.cards[0].cardLink, "https://wekan.spencerslab.com/b/BOARDID/custom-board/cardZ", "the configured boardSlug rides the link");
        assert.equal(seen.mcpListCalls, 0, "zero board calls on the link leg too (the m2 ruling, AC2's zero-board-call guard)");
      } finally {
        fetchStub.restore();
      }
      // The degrade half: the SAME reachable transport, only the id gone. If the
      // null came from anything but the absent id, a reachable probe would change it.
      writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "config.json"), JSON.stringify({ board: { boardSlug: "custom-board" } }));
      const reachStub = stubFetch(activeProbeResponder(null));
      try {
        const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir, mcpList });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const r = await spec.execute({ action: "read", scope: "all" }, { session: { id: "ses_self" } });
        assert.equal(r.cards[0].cardLink, null, "an absent board id answers cardLink null — never a minted link (nothing else about the read changes)");
        assert.equal(r.cards[0].cardId, "cardZ", "the row still answers");
        assert.equal(typeof r.cards[0].run.alive, "boolean", "the rest of the payload rides intact");
        assert.ok(Array.isArray(r.sessions) && r.server, "sessions and server blocks stay intact under the degrade");
        assert.equal(((ctx.__logs ?? []) as string[]).filter((n: string) => /no board id/.test(n)).length, 1, "the degrade announces itself with exactly one logNote");
      } finally {
        reachStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("an absent board.baseUrl (board id present) degrades cardLink to null with one log note and the rest of the read intact (AD-478 C09)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
      // The id alone must not mint a link against an unconfigured host:
      // with board.baseUrl unset the read answers cardLink null and says
      // so, while the row and the rest of the read stand (fail-open).
      writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "config.json"), JSON.stringify({ board: { boardSlug: "custom-board", boardId: "BOARDID" } }));
      const mcpList = () => [{ name: "dev-boards", url: "http://boards.invalid/mcp" }];
      const fetchStub = stubFetch(activeProbeResponder(null));
      try {
        const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir, mcpList });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const now = Date.now();
        writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "cardZ.json"), JSON.stringify({
          cardId: "cardZ", slug: "cf-9-feat-z", sessionID: null, variant: null, modelTier: null,
          board: "AI-Dev", stage: null, stageStatus: null, location: null, lastEvent: "claim",
          lastHeartbeat: null, handoffAt: null, abandonedAt: null, releasedAt: null, startedAt: now, sessionLink: null,
        }));
        const r = await spec.execute({ action: "read", scope: "all" }, { session: { id: "ses_self" } });
        assert.equal(r.cards[0].cardLink, null, "an absent board.baseUrl answers cardLink null — never a link minted against an unconfigured host");
        assert.equal(r.cards[0].cardId, "cardZ", "the row still answers");
        assert.equal(seen.mcpListCalls, 0, "zero board calls on the link leg (the m2 ruling)");
        assert.equal(((ctx.__logs ?? []) as string[]).filter((n: string) => /no board baseUrl/.test(n)).length, 1, "the baseUrl degrade announces itself with exactly one logNote");
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("the read leg is pure: an all-scope read changes no .pipeline file and writes no audit event (C01)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
      const fetchStub = stubFetch(activeProbeResponder(null));
      try {
        const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const snap = () => JSON.stringify({ rows: auditRows(o.env), files: readdirSync(path.join(o.env.runtimeDir, ".pipeline")).sort() });
        const before = snap();
        await spec.execute({ action: "read", scope: "all" }, { session: { id: "ses_self" } });
        await spec.execute({ action: "read", scope: "running" }, { session: { id: "ses_self" } });
        assert.equal(snap(), before, "the read leg touches nothing — no audit line, no new .pipeline file");
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("the liveness floor fails toward ALIVE: absent from every active map alone is NEVER gone — gone needs terminal ∧ registry-terminal ∧ no-fresher-generation (C01 AC5)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
      const now = Date.now();
      const mk = (cardId: string, sessionID: string) => ({
        cardId, slug: `cf-${cardId}-feat-l`, sessionID, variant: "agent-local-coord", modelTier: null,
        board: "AI-Dev", stage: "Build", stageStatus: "running", location: null, lastEvent: "claim",
        lastHeartbeat: now - 1000, handoffAt: null, abandonedAt: null, releasedAt: null, startedAt: now - 60_000,
        sessionLink: null,
      });
      writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "cA.json"), JSON.stringify(mk("cA", "ses_a")));
      writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "cB.json"), JSON.stringify(mk("cB", "ses_b")));
      writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "cC.json"), JSON.stringify(mk("cC", "ses_c")));
      writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "cD.json"), JSON.stringify(mk("cD", "ses_d")));
      const fetchStub = stubFetch(activeProbeResponder(null)); // active maps unreachable
      try {
        const { ctx, seen } = fakeSetupCtx({
          runtimeDir: o.env.runtimeDir,
          sessionList: (input: any) => {
            const entries: Record<string, any> = {
              // a: session absent entirely — NOT gone (registry says alive).
              // b: terminal fields set but the registry says alive — not gone.
              ses_b: { id: "ses_b", title: "b", time: { archived: now - 1000 } },
              // c: terminal in both — gone.
              ses_c: { id: "ses_c", title: "c", time: { archived: now - 1000 } },
              // d: both terminal, but a live fresher-generation row on the
              // same card — gone anyway (the resume case is the third leg).
              ses_d: { id: "ses_d", title: "d", time: { archived: now - 1000 } },
            };
            if (input?.directory === "/repo/fresh") entries.ses_fresh = { id: "ses_fresh", title: "fresh", time: { updated: now } };
            entries.ses_f = { id: "ses_f", title: "f", time: { updated: now - 5 * 3600_000 } };
            return { data: Object.values(entries) };
          },
          formList: (sessionID: string) => (sessionID === "ses_f" ? [{ id: "form1", question: "waiting on the human" }] : []),
        });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "cC.json"), JSON.stringify({
          ...mk("cC", "ses_c"), lastEvent: "abandoned", abandonedAt: now - 500,
        }));
        writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "cD.json"), JSON.stringify({
          ...mk("cD", "ses_d"), lastEvent: "abandoned", abandonedAt: now - 500,
        }));
        writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "cE.json"), JSON.stringify({
          ...mk("cE", "ses_fresh"), cardId: "cD", lastEvent: "claim", lastHeartbeat: now, abandonedAt: null,
        }));
        // AC5(c): idle-and-stale session BUT a pending Form reads alive — the
        // Form is the non-timestamp corroboration the floor demands.
        writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "cF.json"), JSON.stringify({
          ...mk("cF", "ses_f"), lastHeartbeat: now - 5 * 3600_000, startedAt: now - 6 * 3600_000,
        }));
        const byId = Object.fromEntries((await spec.execute({ action: "read", scope: "all" }, {})).cards.map((c: any) => [c.cardId, c]));
        assert.equal(byId.cA.run.alive, true, "arm (a): absent from all active maps alone is NOT gone");
        assert.equal(byId.cA.run.gone, false, "arm (a): gone false while the registry row is alive — absence alone never reddens");
        assert.ok(byId.cA.run.serverUnreachable === true || byId.cA.run.stale === true, `arm (a): unreachable maps are reported (serverUnreachable) or the run reads stale — got ${JSON.stringify({ stale: byId.cA.run.stale, serverUnreachable: byId.cA.run.serverUnreachable })}`);
        assert.equal(byId.cB.run.alive, true, "arm (b): terminal session fields alone are not gone while the registry says alive");
        assert.equal(byId.cC.run.gone, true, "arm (c): terminal session + registry-terminal + no fresher generation = gone");
        assert.equal(byId.cC.run.alive, false);
        assert.ok(byId.cD.run.gone === false || byId.cD.run.supersededBy, `arm (d): a live fresher-generation row on the card keeps the predecessor not-gone (supersededBy names it) — got ${JSON.stringify({ gone: byId.cD.run.gone, supersededBy: byId.cD.run.supersededBy })}`);
        assert.ok(["corroborated-list", "inferred-unavailable"].includes(byId.cD.run.activeMapSource), `activeMapSource is corroborated-list / inferred-unavailable, never a silent alive (got ${byId.cD.run.activeMapSource})`);
        assert.equal(byId.cF.run.alive, true, "arm (c/AC5): a pending Form keeps an idle-and-stale session ALIVE whatever the staleness says");
        assert.equal(byId.cF.run.gone, false, "a pending Form forbids the gone verdict");
        assert.equal(seen.sessionGetCalls, 0, "one session.list pass serves every row — no per-session GET behind it (the g13 list-conformance law)");
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("the conjunction: a live session in the active map reads activeHere/running; a dead-both read is the only gone; an absent-from-list row keeps its registry liveness (C01 AC5)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
      const now = Date.now();
      writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "cR.json"), JSON.stringify({
        cardId: "cR", slug: "cf-r-feat-r", sessionID: "ses_self", variant: "agent-local-coord", modelTier: null,
        board: "AI-Dev", stage: "Build", stageStatus: "running", location: null, lastEvent: "claim",
        lastHeartbeat: now - 1000, handoffAt: null, abandonedAt: null, releasedAt: null, startedAt: now - 60_000,
        sessionLink: null, sessionExists: true, sessionTimeUpdated: now - 1000,
      }));
      const fetchStub = stubFetch(activeProbeResponder({ ses_self: { type: "running" } }));
      try {
        const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const r = await spec.execute({ action: "read", scope: "all" }, { session: { id: "ses_self" } });
        assert.equal(r.server.activeMapSource, "corroborated-list");
        assert.equal(r.server.activeHere, true, "self.sessionID is in the active map");
        assert.equal(r.cards[0].run.alive, true);
        assert.equal(seen.sessionListInputs.length, 0, "the corroborated map replaces the session.list pass entirely — no list call on this arm");
        assert.equal(seen.sessionGetCalls, 0);
      } finally {
        fetchStub.restore();
      }
      const failStub = stubFetch(activeProbeResponder(null, { failActive: true }));
      try {
        const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir, sessionList: () => ({ data: [{ id: "ses_self", title: "me", time: { updated: Date.now() } }] }) });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const r = await spec.execute({ action: "read", scope: "all" }, { session: { id: "ses_self" } });
        assert.equal(r.server.activeMapSource, "unreachable", "the fixed-target GET failing answers unreachable — never a silent alive");
        assert.ok(failStub.calls.some(activeUrlOf), "guard: the probe path ends in /active");
        const active = failStub.calls.filter(activeUrlOf);
        assert.ok(active.length > 0 && active.every((c) => c.method === "GET"), "the probe is GET-only — the shape never issues a POST");
        assert.equal(r.server.activeHere, true, "the list pass still corroborates self");
      } finally {
        failStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("staleness rides elapsedJumpChecked alone: a future jump WITHHOLDS the expired verdict (never true on the seam clock), and elapsed reads are reported (C01 AC5)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
      const now = Date.now();
      // An OLD archived session whose registry row also stopped long ago:
      // gone reads on the honest wall, but never on a jumped timeline.
      writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "cJ.json"), JSON.stringify({
        cardId: "cJ", slug: "cf-j-feat-j", sessionID: "ses_j", variant: "agent-local-coord", modelTier: null,
        board: "AI-Dev", stage: "Build", stageStatus: "running", location: null, lastEvent: "abandoned",
        lastHeartbeat: now - 3 * 3600_000, handoffAt: null, abandonedAt: now - 3 * 3600_000, releasedAt: null,
        startedAt: now - 4 * 3600_000, sessionLink: null, sessionExists: true, sessionTimeUpdated: now - 3 * 3600_000 - 60_000,
      }));
      const fetchStub = stubFetch(activeProbeResponder(null));
      try {
        const { ctx } = fakeSetupCtx({
          runtimeDir: o.env.runtimeDir,
          sessionList: () => ({ data: [{ id: "ses_j", title: "j", time: { archived: now - 3 * 3600_000 } }] }),
        });
        // The seam-pair clock mode (the g15 pattern): wall advances an hour
        // per read while the monotonic advances a second, so the subject's
        // jump check fires INSIDE the read — elapsed must then WITHHOLD the
        // gone verdict, not fake it.
        let ticks = 0;
        (ctx as any).clock = { wallNow: () => now + ticks++ * 3600_000, monotonicMs: () => ticks * 1000 };
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const r = await spec.execute({ action: "read", scope: "cards", cards: ["cJ"] }, { session: { id: "ses_self" } });
        const run = r.cards[0].run;
        assert.ok(!hasOwn(run, "gone") || run.gone !== true, `a clock jump WITHHOLDS the gone verdict — got gone=${run.gone} with clockVerdict ${JSON.stringify(run.clockVerdict)}`);
        assert.ok(Number.isFinite(run.secondsSinceLastHeartbeat), "elapsed reads are reported alongside the verdict");
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("an absent session.list mount degrades to a record-only read: registry rows answer, sessions stay empty, prUrl absent, one log line, never a throw (C01 AC7)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
      const now = Date.now();
      writeFileSync(path.join(o.env.runtimeDir, ".pipeline", "runs", "cP.json"), JSON.stringify({
        cardId: "cP", slug: "cf-p-feat-p", sessionID: "ses_p", variant: null, modelTier: null, board: "AI-Dev",
        stage: null, stageStatus: null, location: null, lastEvent: "claim", lastHeartbeat: now - 1000,
        handoffAt: null, abandonedAt: null, releasedAt: null, startedAt: now - 60_000, sessionLink: null,
      }));
      const fetchStub = stubFetch(activeProbeResponder({ ses_p: { type: "running" } }));
      try {
        // No sessionList option at all: the host lacks ctx.session.list, so
        // mount.ts must not mount env.sessionList — the read falls to its
        // record-only floor with one honest log line.
        const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const r = await spec.execute({ action: "read", scope: "all" }, { session: { id: "ses_self" } });
        assert.equal(r.cards.length, 1, "the registry rows still answer on a record-only read");
        assert.deepEqual(r.sessions, [], "no session source — the slim session set is empty, never a guess");
        assert.equal(r.cards[0].run.alive, true, "the never-gone floor holds on the degraded path");
        assert.equal(r.cards[0].prUrl, null, "the record-only floor answers without the forge leg too");
        assert.notEqual(r.server.activeMapSource, "corroborated-list", "the active map is NOT claimed on a record-only read");
        assert.ok((ctx.__logs ?? []).length >= 1, "the degrade announces itself with one log line — never silent");
        assert.equal(seen.sessionListInputs.length, 0, "nothing tried the unmounted list surface");
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });
});

// --- g17: pipeline_reconcile_state write legs — record/clear/settle (C02) ---
describe("g17: pipeline_reconcile_state write legs — record-awaiting, clear-question, settle-form (C02)", () => {
  it("record-awaiting appends exactly one awaiting-answers.jsonl row with the alerts.ts shape, echoing the args (C02 AC1)", async () => {
    const o = await makeEnv();
    try {
      const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
      await setupBounded(ctx);
      const spec = seen_spec(ctx, "pipeline_reconcile_state");
      const r = await spec.execute(
        { action: "record-awaiting", cardId: "card1", sessionID: "ses_self", questionExcerpt: "Which provider applies?", reason: "unanswered past the window" },
        { session: { id: "ses_self" } },
      );
      const file = path.join(o.env.runtimeDir, ".pipeline", "awaiting-answers.jsonl");
      const rows = readFileSync(file, "utf8").trim().split("\n").map((l) => JSON.parse(l));
      assert.equal(rows.length, 1, "exactly one awaiting-answers row appended");
      assert.deepEqual(Object.keys(rows[0]).sort(), ["at", "cardId", "questionExcerpt", "reason", "sessionID"], "the row is the alerts.ts recordAwaitingAnswer shape");
      assert.equal(rows[0].cardId, "card1");
      assert.equal(rows[0].sessionID, "ses_self");
      assert.equal(rows[0].questionExcerpt, "Which provider applies?");
      assert.equal(rows[0].reason, "unanswered past the window");
      assert.ok(r.ok !== false, "the action reports success");
      // The action reuses the barrel writer — a second call appends a second
      // row (the writer owns the append discipline, the verb owns nothing).
      await spec.execute({ action: "record-awaiting", cardId: "card1", sessionID: "ses_self", questionExcerpt: "again", reason: "again" }, { session: { id: "ses_self" } });
      assert.equal(readFileSync(file, "utf8").trim().split("\n").length, 2, "appends, never rewrites");
    } finally {
      await o.cleanup();
    }
  });

  it("clear-question removes the C08 question record and is idempotent — a second call is a no-op success (C02 AC2)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "questions"), { recursive: true });
      writeFileSync(
        path.join(o.env.runtimeDir, ".pipeline", "questions", "ses_self.json"),
        JSON.stringify({ sessionID: "ses_self", askedAt: new Date().toISOString(), question: "q" }),
      );
      const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
      await setupBounded(ctx);
      const spec = seen_spec(ctx, "pipeline_reconcile_state");
      const r1 = await spec.execute({ action: "clear-question", sessionID: "ses_self" }, { session: { id: "ses_self" } });
      assert.ok(!existsSync(path.join(o.env.runtimeDir, ".pipeline", "questions", "ses_self.json")), "the record file is gone");
      assert.ok(r1.ok !== false, "the clear reports success");
      const r2 = await spec.execute({ action: "clear-question", sessionID: "ses_self" }, { session: { id: "ses_self" } });
      assert.equal(r2.ok ?? true, true, "a re-clear of an already-cleared record is a no-op success, not an error");
    } finally {
      await o.cleanup();
    }
  });

  it("no write action touches a run row: the registry file is byte-stable across all three actions (C02 AC5)", async () => {
    const o = await makeEnv();
    try {
      mkdirSync(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
      const rowPath = path.join(o.env.runtimeDir, ".pipeline", "runs", "card1.json");
      const now = Date.now();
      const row = {
        cardId: "card1", slug: "cf-1-feat-a", sessionID: "ses_self", variant: null, modelTier: null,
        board: "AI-Dev", stage: null, stageStatus: null, location: null, lastEvent: "claim",
        lastHeartbeat: now, handoffAt: null, abandonedAt: null, releasedAt: null, startedAt: now, sessionLink: null,
      };
      writeFileSync(rowPath, JSON.stringify(row));
      const fetchStub = stubFetch(mcpBoardResponder("B1"));
      try {
        const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        await spec.execute({ action: "record-awaiting", cardId: "card1", sessionID: "ses_self", questionExcerpt: "q", reason: "r" }, { session: { id: "ses_self" } });
        await spec.execute({ action: "clear-question", sessionID: "ses_self" }, { session: { id: "ses_self" } });
        assert.equal(readFileSync(rowPath, "utf8"), JSON.stringify(row), "the run row is byte-stable — writes go to plugin-owned files only, never a row repair");
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("settle-form branch (a): with the Form cancel surface mounted, it is called once with the sanctioned stop message byte-equal to the boards skill (C02 AC3/AC4)", async () => {
    const o = await makeEnv();
    try {
      const stop = sanctionedStopText();
      const { ctx, seen } = fakeSetupCtx({
        runtimeDir: o.env.runtimeDir,
        formCancel: () => ({}),
      });
      await setupBounded(ctx);
      const spec = seen_spec(ctx, "pipeline_reconcile_state");
      const r = await spec.execute({ action: "settle-form", sessionID: "ses_other", formId: "form1" }, { session: { id: "ses_self" } });
      assert.equal(seen.formCancelCalls.length, 1, "the mounted ctx.session.form.cancel is the ONE call surface");
      const call = seen.formCancelCalls[0];
      assert.equal(call.sessionID, "ses_other");
      assert.equal(call.formId ?? call.id, "form1");
      assert.equal(call.message, stop, "the default message is byte-equal to the ONE spelling in the boards skill (drift guard — the test reads the skill document, never a copy)");
      assert.equal(r.settled, true);
      assert.equal(r.interrupted, false, "the mounted-cancel success answers interrupted:false — this route never issues an interrupt POST (the HTTP branch owns interrupt behaviour)");
    } finally {
      await o.cleanup();
    }
  });

  it("settle-form branch (b): with no Form surface, the HTTP fallback is a DELETE on the OpenChamber-bound target carrying the stop text, and POSTs interrupt only when asked (C02 AC3)", async () => {
    const o = await makeEnv();
    try {
      const stop = sanctionedStopText();
      const responder = (url: string, init: any) => {
        if (url.includes("service.json")) return { json: { port: 4096 } };
        return { json: {} };
      };
      const fetchStub = stubFetch(responder);
      try {
        const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const r = await spec.execute({ action: "settle-form", sessionID: "ses_other", formId: "form1" }, { session: { id: "ses_self" } });
        assert.equal(seen.formCancelCalls.length, 0, "no Form surface mounted — nothing to call");
        const del = fetchStub.calls.find((c) => c.method === "DELETE");
        assert.ok(del, "the fallback issues a DELETE");
        assert.ok(del.url.includes("/api/session/ses_other/form/form1"), `the DELETE targets the form path — got ${del.url}`);
        assert.ok(del.url.includes("4096"), "the DELETE rides the OpenChamber-bound fixed target (the resolved 4096), never a silent localhost guess");
        assert.ok(decodeURIComponent(del.url).includes(stop), "the DELETE message query carries the sanctioned stop text byte-for-byte");
        assert.ok(!fetchStub.calls.some((c) => c.method === "POST"), "no interrupt POST fires when args.interrupt is not true");
        assert.equal(r.settled, true);
        const r2 = await spec.execute({ action: "settle-form", sessionID: "ses_other", formId: "form2", interrupt: true }, { session: { id: "ses_self" } });
        const post = fetchStub.calls.find((c) => c.method === "POST");
        assert.ok(post && post.url.includes("/interrupt"), "interrupt:true adds the POST .../interrupt leg");
        assert.ok(post.url.includes("resume=false") || post.body.includes("resume"), "the interrupt leg carries resume=false");
        assert.equal(r2.settled, true);
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("settle-form branch (c) and the never-fake-success law: unreachable settles report {settled:false, reason}, never a false true (C02 AC3)", async () => {
    const o = await makeEnv();
    try {
      const fetchStub = stubFetch((url: string) => (url.includes("service.json") ? { json: { port: 4096 } } : { status: 500, json: null }));
      try {
        const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const r = await spec.execute({ action: "settle-form", sessionID: "ses_other", formId: "form1" }, { session: { id: "ses_self" } });
        assert.equal(r.settled, false, "a failing HTTP settle reports settled:false");
        assert.equal(typeof r.reason, "string");
      } finally {
        fetchStub.restore();
      }
      // Branch (c): no mounted surface AND no reachable transport at all.
      const deadStub = stubFetch(() => { throw new Error("no transport"); });
      try {
        const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const r = await spec.execute({ action: "settle-form", sessionID: "ses_other", formId: "form1" }, { session: { id: "ses_self" } });
        assert.equal(r.settled, false);
        assert.ok(typeof r.reason === "string" && r.reason.length > 0, "the degrade names a reason (the boards Awaiting Answers section keeps the documented shell leg)");
      } finally {
        deadStub.restore();
      }
      // A mounted cancel that THROWS is still not a fake success.
      const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir, formCancel: () => { throw new Error("form surface down"); } });
      await setupBounded(ctx);
      const spec = seen_spec(ctx, "pipeline_reconcile_state");
      const r = await spec.execute({ action: "settle-form", sessionID: "ses_other", formId: "form1" }, { session: { id: "ses_self" } });
      assert.equal(r.settled, false, "a throwing Form cancel degrades honestly — never-throw law, no fabricated settled:true");
    } finally {
      await o.cleanup();
    }
  });
});

// --- g18: pipeline_reconcile_state rename action (C03) ----------------------
describe("g18: pipeline_reconcile_state rename — mounted session.update first, truthful degrade (C03)", () => {
  it("with the mounted session update capability, rename drives it with {sessionID, title} and reports {renamed:true, stores}", async () => {
    const o = await makeEnv();
    try {
      const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir, sessionUpdate: () => ({ id: "ses_x", title: "cf-164 renamed" }) });
      await setupBounded(ctx);
      const spec = seen_spec(ctx, "pipeline_reconcile_state");
      const r = await spec.execute({ action: "rename", sessionID: "ses_x", title: "cf-164 renamed" }, { session: { id: "ses_self" } });
      assert.equal(r.renamed, true);
      assert.ok(Array.isArray(r.stores) && r.stores.length >= 1, "the truth-teller names what it touched in stores");
      assert.equal(seen.sessionUpdateCalls.length, 1, "the mounted ctx.session.update is the preferred route (one call)");
      assert.equal(seen.sessionUpdateCalls[0].sessionID, "ses_x");
      assert.equal(seen.sessionUpdateCalls[0].title, "cf-164 renamed");
    } finally {
      await o.cleanup();
    }
  });

  it("with no mounted capability, the HTTP rename leg targets the OpenChamber-bound 4096 target with the title — the same session_rename route OpenChamber itself uses", async () => {
    const o = await makeEnv();
    try {
      const fetchStub = stubFetch((url: string) => (url.includes("service.json") ? { json: { port: 4096 } } : { json: { id: "ses_x", title: "renamed via http" } }));
      try {
        const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const r = await spec.execute({ action: "rename", sessionID: "ses_x", title: "renamed via http" }, { session: { id: "ses_self" } });
        assert.equal(seen.sessionUpdateCalls.length, 0);
        const patch = fetchStub.calls.find((c) => c.method === "PATCH" || c.method === "POST");
        assert.ok(patch, "the rename issues the HTTP title route");
        assert.ok(patch.url.includes("/api/session/ses_x"), `the route targets the session record — got ${patch.url}`);
        assert.ok(patch.url.includes("4096"), "the leg rides the OpenChamber-bound fixed target, not the CLI-service port (that PATCH is the ineffective one)");
        assert.ok(patch.body.includes("renamed via http"), "the title is in the body");
        assert.equal(r.renamed, true);
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("rename never fakes success: an unreachable route or a throwing update answers {renamed:false, reason} and never throws", async () => {
    const o = await makeEnv();
    try {
      const deadStub = stubFetch(() => { throw new Error("no server"); });
      try {
        const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const r = await spec.execute({ action: "rename", sessionID: "ses_x", title: "t" }, { session: { id: "ses_self" } });
        assert.equal(r.renamed, false, "no reachable store — renamed:false, never a false success (C03 AC3)");
        assert.equal(typeof r.reason, "string");
      } finally {
        deadStub.restore();
      }
      const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir, sessionUpdate: () => { throw new Error("update refused"); } });
      await setupBounded(ctx);
      const spec = seen_spec(ctx, "pipeline_reconcile_state");
      const r = await spec.execute({ action: "rename", sessionID: "ses_x", title: "t" }, { session: { id: "ses_self" } });
      assert.equal(seen.sessionUpdateCalls.length, 1);
      assert.notEqual(r.renamed, true, "a throwing mounted update reports the failure honestly");
    } finally {
      await o.cleanup();
    }
  });

  it("second store: a resolvable session directory fires the PUT /api/git/worktrees/title leg with the title and by:'agent', and stores gains branch.description (C03 m1, AC2)", async () => {
    const o = await makeEnv();
    try {
      const fetchStub = stubFetch((url: string) => (url.includes("/api/git/worktrees/title") ? { json: { applied: true } } : { json: {} }));
      try {
        const { ctx, seen } = fakeSetupCtx({
          runtimeDir: o.env.runtimeDir,
          sessionUpdate: () => ({ id: "ses_x", title: "cf-164 renamed" }),
          getSession: async () => ({ location: { directory: "/tmp/wt-cf164" } }),
        });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const r = await spec.execute({ action: "rename", sessionID: "ses_x", title: "cf-164 renamed" }, { session: { id: "ses_self" } });
        const put = fetchStub.calls.find((c) => c.method === "PUT" && c.url.includes("/api/git/worktrees/title"));
        assert.ok(put, `the sanctioned second-store PUT fires when the session's directory resolves — got: ${JSON.stringify(fetchStub.calls.map((c) => `${c.method} ${c.url}`))}`);
        assert.ok(put.url.startsWith("http://127.0.0.1:3000/api/git/worktrees/title"), `the PUT rides the OpenChamber server's git leg — got ${put.url}`);
        assert.ok(put.url.includes(`directory=${encodeURIComponent("/tmp/wt-cf164")}`), "the PUT is aimed at the directory of the session being renamed — the caller passes no operand to aim a git write at another checkout (deviation 4)");
        assert.ok(put.body.includes("cf-164 renamed") && put.body.includes('"by":"agent"'), `the body carries the title and the agent-shadow by (a later user rename may replace an agent shadow) — got ${put.body}`);
        assert.equal(r.renamed, true);
        assert.equal(r.via, "session.update", "the mounted seam stays the store-1 route while the HTTP leg writes only the second store");
        assert.deepEqual(r.stores, ["session.title", "branch.description"], "an applied:true answer names the second store in stores");
        assert.ok(!r.notes.some((n: string) => n.includes("not attempted")), "the leg ran, so no not-attempted note rides the answer");
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("second store short-circuit: a user-authored branch description (applied:false) is never overwritten — one PUT, a named user-description note, and stores omits branch.description (C03 m1, AC2)", async () => {
    const o = await makeEnv();
    try {
      const fetchStub = stubFetch((url: string) => (url.includes("/api/git/worktrees/title") ? { json: { applied: false, by: "user" } } : { json: {} }));
      try {
        const { ctx } = fakeSetupCtx({
          runtimeDir: o.env.runtimeDir,
          sessionUpdate: () => ({ id: "ses_x", title: "t" }),
          getSession: async () => ({ location: { directory: "/tmp/wt-userdesc" } }),
        });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const r = await spec.execute({ action: "rename", sessionID: "ses_x", title: "t" }, { session: { id: "ses_self" } });
        assert.equal(fetchStub.calls.filter((c) => c.method === "PUT").length, 1, "no retry-overwrite against the refusing server — exactly one PUT");
        assert.equal(r.renamed, true, "the record rename landed — a store-2 refusal is a note, not a verdict change (a caller that saw renamed:false would re-rename an already-renamed session)");
        assert.deepEqual(r.stores, ["session.title"], "the untouched second store is absent — stores names only what moved");
        assert.ok(r.notes.some((n: string) => n === "worktree task title left as-is: the branch carries a user-authored description"), `the answer says so — got ${JSON.stringify(r.notes)}`);
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("an unresolvable session directory is named in notes, never silently dropped: renamed stays true, stores stays session.title, no worktree PUT is issued (C03 m1)", async () => {
    const o = await makeEnv();
    try {
      const fetchStub = stubFetch(() => ({ json: {} }));
      try {
        const { ctx } = fakeSetupCtx({
          runtimeDir: o.env.runtimeDir,
          sessionUpdate: () => ({ id: "ses_x", title: "t" }),
          // A real record carrying no location.directory: the join key store 2 needs is absent,
          // so the honest answer is a named note — silence would read as "no worktree exists".
          getSession: async () => ({ id: "ses_x" }),
        });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const r = await spec.execute({ action: "rename", sessionID: "ses_x", title: "t" }, { session: { id: "ses_self" } });
        assert.equal(r.renamed, true, "the record rename already happened; an unresolvable store is a note, not a false renamed:false");
        assert.deepEqual(r.stores, ["session.title"]);
        assert.ok(r.notes.some((n: string) => n === "worktree task title not attempted (no directory on the session record)"), `the miss is named — got ${JSON.stringify(r.notes)}`);
        assert.equal(fetchStub.calls.filter((c) => c.method === "PUT").length, 0, "no directory means no git write");
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });

  it("a mounted session.update that THROWS is the verdict: renamed:false with one mounted call and zero HTTP rename calls — no fall-through past the seam (C03 deviation 5, review m2)", async () => {
    const o = await makeEnv();
    try {
      // The transport SUCCEEDS here on purpose. With a dead transport (the truthful-degrade arm above)
      // a fall-through implementation would ALSO answer renamed:false, so that arm cannot distinguish
      // the rule; here a fall-through would reach renamed:true through the port — only this shape pins it.
      const fetchStub = stubFetch(() => ({ json: {} }));
      try {
        const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir, sessionUpdate: () => { throw new Error("seam refused"); } });
        await setupBounded(ctx);
        const spec = seen_spec(ctx, "pipeline_reconcile_state");
        const r = await spec.execute({ action: "rename", sessionID: "ses_x", title: "t" }, { session: { id: "ses_self" } });
        assert.equal(r.ok, false);
        assert.equal(r.renamed, false, "the seam's throw is the verdict — a fall-through could write through a stream that never fans out to the UI and still report success (the AC3 false positive)");
        assert.match(String(r.reason), /session\.update failed/, "the reason names the seam's own failure, not a transport status");
        assert.equal(seen.sessionUpdateCalls.length, 1, "exactly one mounted call decides the verdict");
        assert.equal(fetchStub.calls.filter((c) => c.method === "PATCH" || c.method === "PUT").length, 0, "zero HTTP rename calls: no title-route PATCH fall-through, and no store-2 PUT after a record rename that never happened");
      } finally {
        fetchStub.restore();
      }
    } finally {
      await o.cleanup();
    }
  });
});

// --- g20: pipeline_reconcile_state re-point — the AD-351 session-override leg (C01) ---
// The ruled mechanism (batched round 2026-12-18, Q1 = (a)): a new ACTION of the
// existing reconcile verb re-points a card's tracked session row with supersession
// forensics through buildNextRow's lineage fields — never a fifth pipeline_* tool
// (g5's inventory holds) and never a status word. DESIGNED RED until C01 dev
// lands: the dispatch refuses "re-point" as an unknown action today.
describe("g20: pipeline_reconcile_state re-point — the AD-351 session-override leg (C01)", () => {
  it("the verb schema carries re-point as a sixth action alongside the five shipped ones, and the tool inventory stays FOUR (C01 AC1)", async () => {
    const o = await makeEnv();
    try {
      const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
      await setupBounded(ctx);
      const spec = seen_spec(ctx, "pipeline_reconcile_state");
      const actions: string[] = spec.inputSchema?.properties?.action?.enum ?? [];
      for (const a of ["read", "record-awaiting", "clear-question", "settle-form", "rename", "re-point"]) {
        assert.ok(actions.includes(a), `the action enum carries ${a} — got ${JSON.stringify(actions)}`);
      }
      const pipelineTools = ctx.__seen.toolSpecs.filter((s: any) => /^pipeline_/.test(String(s.name))).map((s: any) => s.name);
      assert.equal(pipelineTools.length, 4, `the re-point leg is an ACTION of the existing verb, never a fifth pipeline_* tool — got ${JSON.stringify(pipelineTools)}`);
    } finally {
      await o.cleanup();
    }
  });

  it("re-point over a foreign LIVE row re-points the tracked session with supersession forensics and names the displaced holder (C01 AC1/AC2)", async () => {
    const o = await makeEnv();
    try {
      const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
      await setupBounded(ctx);
      await callTool(ctx.__seen, "pipeline_claim", { cardId: "AD-351" }, "ses_old");
      const before = await readRow(o.env, "AD-351");
      const spec = seen_spec(ctx, "pipeline_reconcile_state");
      const r = payloadOf(await spec.execute({ action: "re-point", cardId: "AD-351", sessionID: "ses_new" }, { session: { id: "ses_rec" } }));
      assert.ok(r.ok !== false, `the re-point reports success — got ${JSON.stringify(r)}`);
      const row = await readRow(o.env, "AD-351");
      assert.equal(row.sessionID, "ses_new", "the row states the NEW occupant — the re-point re-points, never informs-only");
      assert.equal(row.status, "live", "supersession is never a status word — the occupant carries the running generation's label");
      assert.equal(row.supersededSessionID, "ses_old", "the lineage names the displaced session");
      assert.equal(row.supersededSetId, String(before.setId), "the lineage carries the displaced row's setId");
      assert.equal(typeof row.supersededAt, "number", "the lineage stamps the displacement");
      assert.notEqual(row.setId, before.setId, "the new occupant gets a fresh run identity");
      for (const k of ["cardId", "sessionID", "setId", "registeredAt", "lastSeenAt", "status", "at"]) {
        assert.ok(hasOwn(row, k), `the re-pointed row keeps the g1 row shape (missing ${k})`);
      }
      assert.ok(JSON.stringify(r).includes("ses_old"), `the answer NAMES the displaced holder — got ${JSON.stringify(r)}`);
    } finally {
      await o.cleanup();
    }
  });

  it("re-point on own and dead rows produces the shapes claimRun already sanctions — refresh on an own live row, takeover on a dead row (C01 AC2)", async () => {
    const o = await makeEnv();
    try {
      const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
      await setupBounded(ctx);
      await callTool(ctx.__seen, "pipeline_claim", { cardId: "AD-351" }, "ses_self");
      const spec = seen_spec(ctx, "pipeline_reconcile_state");
      const rLive = payloadOf(await spec.execute({ action: "re-point", cardId: "AD-351", sessionID: "ses_self" }, { session: { id: "ses_self" } }));
      assert.ok(rLive.ok !== false, `an own-row re-point succeeds — got ${JSON.stringify(rLive)}`);
      const rowLive = await readRow(o.env, "AD-351");
      assert.equal(rowLive.sessionID, "ses_self", "the own refresh keeps the occupant");
      assert.equal(rowLive.status, "live");
      assert.equal(rowLive.supersededSessionID, undefined, "an own refresh displaces nothing — no lineage rides it");
      // The dead-row path: claimRun's sanctioned takeover shape — live again, the
      // takeover recorded on the row (the stop text's resume posture lands here).
      const rowPath = path.join(o.env.runtimeDir, ".pipeline", "runs", "AD-351.json");
      const dead = { ...(await readRow(o.env, "AD-351")), status: "dead", deadAt: Date.now() };
      writeFileSync(rowPath, JSON.stringify(dead));
      const rDead = payloadOf(await spec.execute({ action: "re-point", cardId: "AD-351", sessionID: "ses_self" }, { session: { id: "ses_self" } }));
      assert.ok(rDead.ok !== false, `a dead-row re-point succeeds — got ${JSON.stringify(rDead)}`);
      const rowDead = await readRow(o.env, "AD-351");
      assert.equal(rowDead.status, "live", "the takeover re-lives the row");
      assert.equal(rowDead.sessionID, "ses_self");
      assert.equal(rowDead.takeover, true, "the takeover is recorded on the row — claimRun's dead-path shape");
    } finally {
      await o.cleanup();
    }
  });

  it("an unknown action is still refused BY NAME after the dispatch gains re-point (regression on the dispatch arm)", async () => {
    const o = await makeEnv();
    try {
      const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
      await setupBounded(ctx);
      const spec = seen_spec(ctx, "pipeline_reconcile_state");
      const r = payloadOf(await spec.execute({ action: "bogus-action" }, { session: { id: "ses_rec" } }));
      assert.equal(r.ok, false, "a write request never receives the read payload as a fake success");
      assert.equal(r.reason, "unsupported_action");
      assert.ok(String(r.error ?? "").includes("bogus-action"), `the refusal names the bogus action — got ${JSON.stringify(r)}`);
    } finally {
      await o.cleanup();
    }
  });
});

// --- g19: the doctrine sync — FOUR verbs, canonical link, /cards/ banned (C04) ---
describe("g19: doctrine sync — the THREE→FOUR flip and the canonical card-link form (C04)", () => {
  it("no literal \"THREE pipeline_* tools\"/\"three tools\" survives in the .rulesync sources or the regenerated surfaces, and the boards skill names the new verb", () => {
    const files = [
      ".rulesync/skills/boards-reconcile/SKILL.md",
      ".rulesync/rules/overview.md",
      ".rulesync/subagents/agent-card-reconcile.md",
      "AGENTS.md",
      ".opencode/skills/boards-reconcile/SKILL.md",
    ];
    for (const f of files) {
      const text = readFileSync(f, "utf8");
      assert.ok(
        !/THREE\s+`?pipeline_\*|three tools/i.test(text),
        `${f}: the literal THREE-verb doctrine must read FOUR after C04 (grep law: no "THREE pipeline_* tools"/"three tools" survives)`,
      );
    }
    assert.ok(
      readFileSync(".rulesync/skills/boards-reconcile/SKILL.md", "utf8").includes("pipeline_reconcile_state"),
      "the boards Reconcile section names pipeline_reconcile_state as the per-tick read and write-leg home",
    );
    assert.ok(
      readFileSync(".rulesync/rules/overview.md", "utf8").includes("pipeline_reconcile_state"),
      "the overview (→ AGENTS.md) Code-Mode-only bullet names the fourth verb",
    );
  });

  it("the boards skill carries the canonical /b/<board_id>/ai-dev/<card_id> form and bans the short /cards/ form", () => {
    const text = readFileSync(".rulesync/skills/boards-reconcile/SKILL.md", "utf8");
    assert.ok(text.includes("/b/<board_id>/ai-dev/"), "the canonical WeKan card-link form is written into the single authority");
    assert.ok(
      /\/cards\/.*(wrong|banned|never|not\b)/i.test(text),
      "the short /cards/<number> form is called out as wrong in the same section (the always-link rule)",
    );
    assert.ok(/always.?link/i.test(text) || text.includes("cardLink"), "the always-link rule (every comment/report carries the link, branch, PR) is stated");
  });

  it("the AD-351 re-point mechanism is named in every doctrine text the ruling moved (C01 AC3)", () => {
    // The four doctrine texts the C01 chunk moves together with the mechanism —
    // boards skill (source + mirror), the rules source + its AGENTS.md twin, the
    // reconciler source + mirror, and the permissions matrix log — must name the
    // re-point leg so the shipped verb and the doctrine agree (AC3's mutual
    // consistency; the never-claims wording survives beside it, not against it).
    const files = [
      ".rulesync/skills/boards-reconcile/SKILL.md",
      ".opencode/skills/boards-reconcile/SKILL.md",
      ".rulesync/rules/overview.md",
      "AGENTS.md",
      ".rulesync/subagents/agent-card-reconcile.md",
      ".opencode/agents/agent-card-reconcile.md",
      ".rulesync/skills/agents-sync/references/permissions.md",
    ];
    for (const f of files) {
      const text = readFileSync(f, "utf8");
      assert.ok(/re-?point/i.test(text), `${f}: the moved doctrine text must name the re-point mechanism (C01 AC3)`);
    }
    assert.ok(
      readFileSync(".rulesync/skills/agents-sync/references/permissions.md", "utf8").includes("AD-351"),
      "the permissions.md dated-append log entry names the AD-351 ruling (the :119 precedent's shape)",
    );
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
      getSession: async () => ({ status: "idle", outcome: "abandoned", time: { updated: Date.now() - 6 * 3600000 } }),
    });
    await liveRow(o, "ses_d", 6 * 3600000);
    const { ctx } = fakeSetupCtx({
      runtimeDir: o.env.runtimeDir,
      getSession: async () => ({ status: "idle", outcome: "abandoned", time: { updated: Date.now() - 6 * 3600000 } }),
    });
    await setupBounded(ctx);
    await new Promise((r) => setTimeout(r, 80));
    const row = await readRow(o.env, "AD-140");
    assert.equal(row?.status, "dead", "terminal session record + stale lastSeen + no successor = dead (the triple is the verdict — the 2 h idle-age DOCTRINE is dead, the record-derived verdict stands)");
    await o.cleanup();
  });

  it("a FRESH lastSeen keeps the row live (the staleness half of the triple is load-bearing)", async () => {
    const o = await makeEnv({
      getSession: async () => ({ status: "idle", outcome: "abandoned", time: { updated: Date.now() - 1000 } }),
    });
    await liveRow(o, "ses_f", 1000);
    const { ctx } = fakeSetupCtx({
      runtimeDir: o.env.runtimeDir,
      getSession: async () => ({ status: "idle", outcome: "abandoned", time: { updated: Date.now() - 1000 } }),
    });
    await setupBounded(ctx);
    await new Promise((r) => setTimeout(r, 80));
    const row = await readRow(o.env, "AD-140");
    assert.equal(row?.status, "live", "a recent session record is not dead — an idle session that was seen a moment ago keeps running its card");
    await o.cleanup();
  });

  it("a dead row's successor claim lands the LIVE occupant with the displaced lineage (the no-successor half: a taken card stops being dead — the repair's status machine: supersession is LINEAGE, never the occupant's label)", async () => {
    const o = await makeEnv({
      getSession: async () => ({ status: "idle", outcome: "abandoned", time: { updated: Date.now() - 6 * 3600000 } }),
    });
    await liveRow(o, "ses_old", 6 * 3600000);
    const { ctx, seen } = fakeSetupCtx({
      runtimeDir: o.env.runtimeDir,
      getSession: async () => ({ status: "idle", outcome: "abandoned", time: { updated: Date.now() - 6 * 3600000 } }),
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
  const rec = () => ({ status: "idle", outcome: "abandoned", time: { updated: Date.now() - 6 * 3600000 } }); // terminal+stale: the reclamation path IS reached, the Form is the only remaining gate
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
      getSession: async () => ({ sessionID: "ses_gk", status: "idle", outcome: "abandoned", time: { updated: Date.now() - 6 * 3600000, idle: Date.now() - 6 * 3600000 } }),
    });
    const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(runs, { recursive: true });
    const tS = Date.now() - 6 * 3600000;
    await o.env.fs.writeFile(path.join(runs, "AD-140.json"), JSON.stringify({ cardId: "AD-140", cardNumber: 140, slug: "cf-140-k", sessionID: "ses_gk", location: "/tmp/wt", setId: "set-gk", registeredAt: tS, lastSeenAt: tS, status: "live", at: new Date(tS).toISOString() }));
    const forms = { pending: true };
    const { ctx, events } = fakeSetupCtx({
      runtimeDir: o.env.runtimeDir,
      getSession: async () => ({ sessionID: "ses_gk", status: "idle", outcome: "abandoned", time: { updated: Date.now() - 6 * 3600000, idle: Date.now() - 6 * 3600000 } }),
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
        ? { sessionID: "ses_t2", status: "idle", outcome: "abandoned", time: { updated: cell.wall - 30000, idle: cell.wall - 30000 } }
        : { sessionID: "ses_t2", status: "busy", time: { updated: cell.wall - 1000 } },
    });
    const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(runs, { recursive: true });
    await o.env.fs.writeFile(path.join(runs, "AD-140.json"), JSON.stringify({ cardId: "AD-140", cardNumber: 140, slug: "cf-140-k", sessionID: "ses_t2", location: "/tmp/wt", setId: "set-t2", registeredAt: wFix - 1000, lastSeenAt: wFix - 1000, status: "live", at: new Date(wFix - 1000).toISOString() }));
    const { ctx, events } = fakeSetupCtx({
      runtimeDir: o.env.runtimeDir,
      getSession: async () => (rec.terminal
        ? { sessionID: "ses_t2", status: "idle", outcome: "abandoned", time: { updated: cell.wall - 30000, idle: cell.wall - 30000 } }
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
