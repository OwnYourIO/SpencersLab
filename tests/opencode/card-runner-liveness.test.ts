// cf-194 C10 — D3: a coordinator waiting on a background child is a LIVE run.
//
// The defect (FRICTION F2, DECISIONS D8/D26): `recordTerminal()` answered true
// for a merely PRESENT `time.idle`, and `refreshAndClassify()` reclaimed a
// `live` row on terminal ∧ stampOk ∧ elapsed > RUN_STALE_MS. Both legs are
// satisfiable for a session that answered every turn while a subagent ran, and
// `firewall.ts` then inherits that verdict onto the mapped child
// (`readChildTwin`, `zombie = row.status === "dead"`), refusing the child's only
// guarded write. The repo's own doctrine says liveness derives from session
// records, absence is unknown and never death, and nothing extends a
// registration by pulse — so the fix is in the plugin, not in a keepalive.
//
// Faces pinned here, all at the production seams (the mounted setup for the
// firewall leg, `refreshAndClassify` for the verdict, the exported `recordTerminal`
// for the predicate itself):
//   - positive terminal evidence replaces field presence (idle alone is not
//     evidence, and the archived stamp and a terminal outcome are);
//   - a live mapped child keeps its parent alive and its own writes lawful;
//   - a genuinely terminated run still dies, once, and its children still stop;
//   - absence of a record is unknown, never death;
//   - the staleness leg, RUN_STALE_MS and the alert's once-per-card claim hold
//     (this fix may only ever make a verdict LESS eager);
//   - `pipeline_reconcile_state`'s write legs stay callable through the verbs.
//
// Red posture: the arms marked RED-BEFORE-C10 fail on the pre-change plugin —
// that is the red-before-green pair C10's AC 1 asks for. The others hold.
//
// Run from the repo root: node --test tests/opencode/card-runner-liveness.test.ts
// (Node v26 type-strips the .ts imports; no build step, no network, every
// fixture under a mkdtemp runtimeDir — a test never mutates the repository.)
import { describe, it } from "node:test";
import assert from "node:assert/strict";
import * as fs from "node:fs/promises";
import * as os from "node:os";
import * as path from "node:path";

import * as plugin from "../../.opencode/plugin/card-runner/index.ts";

const mod = plugin as Record<string, any>;

const STALE_MS = 6 * 3600000; // well past RUN_STALE_MS: the 2 h boundary is the doctrine's, not the fixture's
const HOUR = 3600000;

function makeEnv(overrides: Record<string, any> = {}) {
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
  const now = Date.now();
  const runtimeDir = overrides.runtimeDir ?? "";
  const logLines: string[] = [];
  const env: Record<string, any> = {
    runtimeDir,
    fs: { ...real, ...(overrides.fs ?? {}) },
    now: () => now,
    log: (msg: string) => {
      logLines.push(String(msg));
    },
    eventsPath: path.join(runtimeDir, ".pipeline", "events.log"),
    getSession: overrides.getSession ?? (async () => undefined),
    sessionForms: overrides.sessionForms,
    callHA: overrides.callHA,
    client: overrides.client,
    config: overrides.config ?? {},
  };
  return { env, logLines, now };
}

async function mkRuntime(prefix = "card-runner-liveness-"): Promise<string> {
  return fs.mkdtemp(path.join(os.tmpdir(), prefix));
}

async function seedRow(dir: string, row: Record<string, any>): Promise<void> {
  await fs.mkdir(path.join(dir, ".pipeline", "runs"), { recursive: true });
  await fs.writeFile(path.join(dir, ".pipeline", "runs", `${row.cardId}.json`), JSON.stringify(row));
}

async function seedTwin(dir: string, childID: string, twin: Record<string, any>): Promise<void> {
  await fs.mkdir(path.join(dir, ".pipeline", "children"), { recursive: true });
  await fs.writeFile(path.join(dir, ".pipeline", "children", `${childID}.json`), JSON.stringify(twin));
}

async function readRow(dir: string, cardId: string): Promise<any> {
  try {
    return JSON.parse(await fs.readFile(path.join(dir, ".pipeline", "runs", `${cardId}.json`), "utf8"));
  } catch {
    return null;
  }
}

async function auditRows(dir: string): Promise<any[]> {
  const raw = await fs.readFile(path.join(dir, ".pipeline", "events.log"), "utf8").catch(() => "");
  return raw.split("\n").filter((l: string) => l.trim()).map((l: string) => JSON.parse(l));
}

function rowFor(cardId: string, sessionID: string, ageMs: number): Record<string, any> {
  const at = Date.now() - ageMs;
  return {
    cardId,
    cardNumber: 194,
    slug: "cf-194-bug-card-runner-tools-registration",
    sessionID,
    location: "/tmp/wt",
    setId: `set-${cardId}`,
    registeredAt: at,
    lastSeenAt: at,
    status: "live",
    at: new Date(at).toISOString(),
  };
}

// The mounted-ctx harness (the firewall suite's F-2 shape, kept local so the
// two suites drift loudly instead of importing each other).
function fakeSetupCtx(opts: { runtimeDir: string; getSession?: (sessionID: string) => any } = { runtimeDir: "" }) {
  const seen: any = { toolSpecs: [] as any[], hookNames: [] as string[], hookFns: [] as any[], promptCalls: [] as any[] };
  const queue: any[] = [];
  const waiters: Array<(r: any) => void> = [];
  const events = {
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
  const ctx: Record<string, any> = {
    location: { directory: opts.runtimeDir, project: { canonical: opts.runtimeDir } },
    tool: {
      transform: async (fn: any) => {
        const editor = { namespace: "", add: (spec: any) => { seen.toolSpecs.push(spec); } };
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
      get: async (arg: any = {}) => (opts.getSession ? await opts.getSession(arg?.sessionID) : undefined),
      prompt: async (envelope: any, arg: any) => { seen.promptCalls.push({ envelope, arg }); },
    },
    command: { register: (name: string, spec: any) => { (ctx.__commands ??= {})[name] = spec; } },
    event: { subscribe: (arg: any) => { seen.subscribeArgs = arg; return events; } },
    mcp: { list: async () => [] },
    log: (m: string) => { (ctx.__logs ??= []).push(String(m)); },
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
  assert.equal(throwers.length, 1, "exactly ONE execute.before registrant may own the supersession verdict");
  return throwers[0];
}

const block = (guard: any, event: any): Promise<string> =>
  guard(event).then(() => "").catch((e: any) => String(e?.message ?? e));

describe("C10: the terminal predicate needs positive evidence, not the absence of activity", () => {
  it("a PRESENT time.idle is not terminal evidence (RED-BEFORE-C10 — this is the disjunction leg that cost this run its exploration deliverable)", () => {
    assert.equal(mod.recordTerminal({ time: { idle: Date.now() - STALE_MS, updated: Date.now() - STALE_MS } }), false,
      "idle-presence alone must not read terminal: a session waiting on a background child is idle by definition");
  });

  it("an explicit terminal outcome stamp and an absent/unreadable record keep their polarity", () => {
    assert.equal(mod.recordTerminal({ outcome: "abandoned" }), true, "a terminal outcome stamp is positive evidence");
    assert.equal(mod.recordTerminal(null), false, "an unreadable record reads NOT terminal — the verdict fails safe toward alive");
    assert.equal(mod.recordTerminal({}), false, "no evidence is no verdict");
  });

  it("the staleness bound is untouched: RUN_STALE_MS still measures 2 h", () => {
    assert.equal(mod.RUN_STALE_MS, 2 * HOUR, "C10 must not change RUN_STALE_MS's value (the chunk bans it, the clock law rides it)");
  });
});

describe("C10: the classification pass only ever becomes LESS eager", () => {
  it("idle + stale with no positive terminal evidence stays LIVE and pages nothing (RED-BEFORE-C10)", async () => {
    const dir = await mkRuntime();
    await seedRow(dir, rowFor("AD-194", "ses_parent", 4 * HOUR));
    const calls: any[] = [];
    const { env } = makeEnv({
      runtimeDir: dir,
      getSession: async () => ({ id: "ses_parent", time: { updated: Date.now() - STALE_MS, idle: Date.now() - STALE_MS } }),
      callHA: async (...a: any[]) => { calls.push(a); },
    });
    await mod.refreshAndClassify(env);
    const row = await readRow(dir, "AD-194");
    assert.equal(row?.status, "live", "a waiting coordinator must not be reclaimed on staleness alone");
    const rows = await auditRows(dir);
    assert.equal(rows.filter((l: any) => l.ev === "run_dead").length, 0, "no dead verdict, so no run_dead audit row");
    assert.equal(calls.length, 0, "no Home Assistant page for a run the plugin has not positively terminated");
    assert.ok(!row?.alertedAt, "no alertedAt stamp on a live row");
    await fs.rm(dir, { recursive: true, force: true });
  });

  it("the archived stamp is positive terminal evidence: an archived stale row dies once (RED-BEFORE-C10)", async () => {
    const dir = await mkRuntime();
    await seedRow(dir, rowFor("AD-195", "ses_arch", 4 * HOUR));
    const calls: any[] = [];
    const { env } = makeEnv({
      runtimeDir: dir,
      getSession: async () => ({ id: "ses_arch", time: { updated: Date.now() - STALE_MS, archived: Date.now() - STALE_MS } }),
      callHA: async (...a: any[]) => { calls.push(a); },
    });
    await mod.refreshAndClassify(env);
    const dead = await readRow(dir, "AD-195");
    assert.equal(dead?.status, "dead", "an archived record is terminal, whatever the staleness of its idle field");
    assert.equal((await auditRows(dir)).filter((l: any) => l.ev === "run_dead").length, 1, "the archived verdict lands exactly one run_dead row");
    assert.ok(dead?.alertedAt, "the once-per-card alert claim lands on the positively terminated row");
    assert.equal(calls.length, 1, "exactly one page for the archived verdict");
    await mod.refreshAndClassify(env);
    const again = await readRow(dir, "AD-195");
    assert.equal(again?.status, "dead", "the archived verdict is idempotent on the second pass");
    assert.equal((await auditRows(dir)).filter((l: any) => l.ev === "run_dead").length, 1, "the second pass writes no second run_dead row");
    assert.equal(calls.length, 1, "the second pass pages nobody (the alertedAt claim holds the alert once-per-card)");
    await fs.rm(dir, { recursive: true, force: true });
  });

  it("a detected clock jump withholds the arithmetic: an idle-stale row with no positive evidence stays LIVE and the jump is reported (RED-BEFORE-C10 — today present-idle corroborates and the withhold PROCEEDS on it, condemning the row on a clock the plugin just declared untrustworthy)", async () => {
    // The D8 coordinator shape under a dirty clock. The seams are the CLOCK
    // LAW's own pair (env.wallNow/env.monotonicMs — the clock suite's shape):
    // pass one establishes the baseline with a trustworthy pair, then the
    // wall leaps ahead while the monotonic stays near-frozen, which is a
    // forward jump past the 60 s tolerance. Under the pre-C10 predicate the
    // record's PRESENT idle corroborates the reclaim and the withhold PROCEEDS
    // on it (evidence-backed reclamation) — the row dies on a clock the plugin
    // just declared untrustworthy. Under C10's positive-evidence predicate the
    // same record is NOT evidence, the withheld arithmetic cannot condemn the
    // row, and the row stays live with the jump visible. This arm pins the
    // withheld leg of the liveness matrix; it holds the clock law's promise
    // ("a detected jump WITHHOLDS the verdict and reports") against any C10
    // rewrite that tempts a silent fallback to the other clock.
    const dir = await mkRuntime();
    // The wall seam starts already 4 h behind the real clock (a seam-pair,
    // not the process wall — the clock suite's mount), and the row's stamp is
    // 5 h behind THAT, so the staleness half of the reclaim conjunction reads
    // satisfied on both passes. Pass one carries no terminal evidence at all
    // (and the fresh env cannot corroborate a 5 h stamp — the restart-gap
    // floor), so the row stays live and the clock pair records its baseline.
    // Pass two adds the shape that kills this run today — a PRESENT idle —
    // and leaps the wall +3 h while the monotonic advances 50 ms: a forward
    // jump far past the 60 s tolerance. Pre-C10, present-idle corroborates
    // and the withhold PROCEEDS on it (evidence-backed reclamation), so the
    // row dies on a clock the plugin just declared untrustworthy. Under the
    // C10 predicate the same record is not evidence, the withheld arithmetic
    // cannot condemn the row, and the jump stays reported.
    const wall0 = Date.now() - 4 * HOUR;
    let wall = wall0;
    const monoStart = 1000;
    let mono = monoStart;
    let secondPass = false;
    await seedRow(dir, { ...rowFor("AD-204", "ses_jump", 0), registeredAt: wall0 - 5 * HOUR, lastSeenAt: wall0 - 5 * HOUR });
    const calls: any[] = [];
    const { env } = makeEnv({
      runtimeDir: dir,
      getSession: async () => (secondPass
        ? { id: "ses_jump", time: { updated: wall0 - HOUR, idle: wall0 - HOUR } }
        : { id: "ses_jump", time: { updated: wall0 - 5 * HOUR } }),
      callHA: async (...a: any[]) => { calls.push(a); },
    });
    env.wallNow = () => wall;
    env.monotonicMs = () => mono;
    await mod.refreshAndClassify(env); // baseline pass: no terminal evidence, live row, pair baselined
    assert.equal((await readRow(dir, "AD-204"))?.status, "live", "harness: the baseline pass leaves the row live");
    assert.equal((await auditRows(dir)).filter((l: any) => l.ev === "run_dead").length, 0, "harness: the baseline pass writes no dead row");
    // The leap: the wall moves +3 h while the monotonic advances 50 ms.
    wall = wall0 + 3 * HOUR;
    mono = monoStart + 50;
    secondPass = true;
    await mod.refreshAndClassify(env);
    const row = await readRow(dir, "AD-204");
    assert.equal(row?.status, "live", "a jump-detected clock must not condemn a row that carries no positive terminal evidence");
    assert.equal((await auditRows(dir)).filter((l: any) => l.ev === "run_dead").length, 0, "the withheld verdict writes no run_dead row");
    assert.equal(calls.length, 0, "and pages nobody");
    assert.ok(!row?.alertedAt, "no alertedAt on a live row");
    assert.ok((await auditRows(dir)).some((l: any) => l.ev === "clock_jump_detected"), "the withhold reports itself (the law's other half: a withheld action with no record is a silent withhold)");
    await fs.rm(dir, { recursive: true, force: true });
  });

  it("a positively terminated stale row still dies, still writes one run_dead row, and a second pass adds nothing (the must-still-die control)", async () => {
    const dir = await mkRuntime();
    await seedRow(dir, rowFor("AD-196", "ses_done", 4 * HOUR));
    const calls: any[] = [];
    const { env } = makeEnv({
      runtimeDir: dir,
      getSession: async () => ({ id: "ses_done", outcome: "abandoned", time: { updated: Date.now() - STALE_MS } }),
      callHA: async (...a: any[]) => { calls.push(a); },
    });
    await mod.refreshAndClassify(env);
    const dead = await readRow(dir, "AD-196");
    assert.equal(dead?.status, "dead", "terminal evidence + staleness is still the conjunction that reclaims");
    assert.equal((await auditRows(dir)).filter((l: any) => l.ev === "run_dead").length, 1, "exactly one run_dead row for the verdict");
    assert.ok(dead?.alertedAt, "the alert claim stamped the row (once-per-card law)");
    await mod.refreshAndClassify(env);
    const again = await readRow(dir, "AD-196");
    assert.equal(again?.status, "dead", "the verdict is idempotent");
    assert.equal((await auditRows(dir)).filter((l: any) => l.ev === "run_dead").length, 1, "the second pass writes no second run_dead row");
    const timeouts = await fs.readFile(path.join(dir, ".pipeline", "timeouts.jsonl"), "utf8").catch(() => "");
    assert.equal(timeouts.split("\n").filter((l: string) => l.trim()).length, 1, "the Timeout degrade row lands once with no board client");
    await fs.rm(dir, { recursive: true, force: true });
  });

  it("a TERMINAL child with a fresh stamp still holds its parent, and the lift lands in lastSeenAt (the fresh rung of liveChildEvidence — firewall.ts's terminal-child ∧ stamp-fresh arm; RED-BEFORE-C10 — pre-C10 there is no child leg and the parent dies on its own stale evidence)", async () => {
    // The parent here is positively terminated (outcome stamp) and stale —
    // the must-still-die control kills this exact shape when no child is
    // mapped. A mapped child whose record is TERMINAL but freshly stamped
    // (well under RUN_STALE_MS) is a working child whose end-of-run bookkeep-
    // ing has not caught up: the fresh rung holds the parent alive. The lift
    // rides the row: lastSeenAt moves to the CHILD's stamp (max of parent
    // prior and child record), so a later pass measures staleness against
    // live activity — no pulse involved.
    const dir = await mkRuntime();
    await seedRow(dir, rowFor("AD-205", "ses_tk", 4 * HOUR));
    await seedTwin(dir, "ses_kid_fresh", { sessionID: "ses_kid_fresh", parentID: "ses_tk", cardId: "AD-205", setId: "set-AD-205" });
    const kidFresh = Date.now() - 60000; // 1 minute: far inside RUN_STALE_MS
    const calls: any[] = [];
    const { env } = makeEnv({
      runtimeDir: dir,
      getSession: async (sid: string) => (sid === "ses_tk"
        ? { id: "ses_tk", outcome: "abandoned", time: { updated: Date.now() - 4 * HOUR } }
        : { id: sid, outcome: "abandoned", time: { updated: kidFresh } }),
      callHA: async (...a: any[]) => { calls.push(a); },
    });
    await mod.refreshAndClassify(env);
    const row = await readRow(dir, "AD-205");
    assert.equal(row?.status, "live", "a terminal-yet-fresh child holds its parent: the reclaim abstains whatever the parent's own evidence reads");
    assert.equal(Number(row?.lastSeenAt), kidFresh, "lastSeenAt is LIFTED to the child's fresh stamp (max of parent prior and child record) — the row now ages from the child's activity");
    assert.equal((await auditRows(dir)).filter((l: any) => l.ev === "run_dead").length, 0, "no run_dead row for a held reclaim");
    assert.equal(calls.length, 0, "and nothing pages");
    assert.ok(!row?.alertedAt, "no alert claim on a held row");
    await fs.rm(dir, { recursive: true, force: true });
  });

  it("a TERMINAL child with a stale stamp does NOT hold its parent — the parent's own evidence decides (the stale half of the freshness rung)", async () => {
    // The same parent as the fresh-rung arm, but the mapped child's record is
    // terminal AND its stamp sits beyond RUN_STALE_MS: a child that ended a
    // long time ago is not a reason to keep the row alive. The parent carries
    // positive terminal evidence and staleness, so it dies exactly as the
    // must-still-die control does — one run_dead row, one page, the alert
    // claim. If this arm ever goes live while its fresh twin holds, the
    // freshness comparison stopped comparing.
    const dir = await mkRuntime();
    await seedRow(dir, rowFor("AD-206", "ses_tk2", 4 * HOUR));
    await seedTwin(dir, "ses_kid_stale", { sessionID: "ses_kid_stale", parentID: "ses_tk2", cardId: "AD-206", setId: "set-AD-206" });
    const calls: any[] = [];
    const { env } = makeEnv({
      runtimeDir: dir,
      getSession: async (sid: string) => (sid === "ses_tk2"
        ? { id: "ses_tk2", outcome: "abandoned", time: { updated: Date.now() - 4 * HOUR } }
        : { id: sid, outcome: "abandoned", time: { updated: Date.now() - 5 * HOUR } }), // terminal AND beyond RUN_STALE_MS
      callHA: async (...a: any[]) => { calls.push(a); },
    });
    await mod.refreshAndClassify(env);
    const row = await readRow(dir, "AD-206");
    assert.equal(row?.status, "dead", "a terminal, stale child abstains the hold: the parent's own positive evidence + staleness reclaims");
    assert.ok(row?.alertedAt, "and it pages once, like any positively terminated run");
    assert.equal((await auditRows(dir)).filter((l: any) => l.ev === "run_dead").length, 1, "one run_dead row");
    assert.ok(Number(row?.lastSeenAt) < Date.now() - 3 * HOUR, "no stale child lifts the row — lastSeenAt stays the parent's own stamp");
    assert.equal(calls.length, 1, "one page");
    await fs.rm(dir, { recursive: true, force: true });
  });

  it("absence of a session record is unknown, never death (the doctrine line the reclaimer must keep)", async () => {
    const dir = await mkRuntime();
    await seedRow(dir, rowFor("AD-197", "ses_gone", 4 * HOUR));
    const { env } = makeEnv({ runtimeDir: dir, getSession: async () => undefined });
    await mod.refreshAndClassify(env);
    assert.equal((await readRow(dir, "AD-197"))?.status, "live", "an unreachable record is not evidence of death");
    await fs.rm(dir, { recursive: true, force: true });
  });

  it("a pending question Form still precedes the dead verdict (row 1 stays first)", async () => {
    const dir = await mkRuntime();
    await seedRow(dir, rowFor("AD-198", "ses_ask", 4 * HOUR));
    const { env } = makeEnv({
      runtimeDir: dir,
      getSession: async () => ({ id: "ses_ask", outcome: "abandoned", time: { updated: Date.now() - STALE_MS } }),
      sessionForms: async () => [{ metadata: { kind: "question" }, state: { status: "pending" } }],
    });
    await mod.refreshAndClassify(env);
    assert.equal((await readRow(dir, "AD-198"))?.status, "live", "a pending ask keeps the run alive whatever the timestamps read");
    await fs.rm(dir, { recursive: true, force: true });
  });

  it("a mapped child whose own record is fresh keeps its parent alive and refreshes its lastSeenAt (RED-BEFORE-C10 — the enforceable reading of 'a waiting coordinator is a live run')", async () => {
    const dir = await mkRuntime();
    await seedRow(dir, rowFor("AD-199", "ses_wait", 4 * HOUR));
    await seedTwin(dir, "ses_child", { sessionID: "ses_child", parentID: "ses_wait", cardId: "AD-199", setId: "set-AD-199" });
    const fresh = Date.now() - 60000;
    const calls: any[] = [];
    const { env } = makeEnv({
      runtimeDir: dir,
      getSession: async (sid: string) => (sid === "ses_wait"
        ? { id: "ses_wait", time: { updated: Date.now() - STALE_MS, idle: Date.now() - STALE_MS } }
        : { id: sid, time: { updated: fresh } }),
      callHA: async (...a: any[]) => { calls.push(a); },
    });
    await mod.refreshAndClassify(env);
    const row = await readRow(dir, "AD-199");
    assert.equal(row?.status, "live", "the live-children leg must hold the reclaim: a background child outliving its parent's turn is the pipeline's normal shape");
    assert.ok(Number(row?.lastSeenAt) >= fresh, "the child evidence refreshes lastSeenAt (no pulse, no keepalive, no new verb)");
    assert.equal(calls.length, 0, "and it pages nothing");
    await fs.rm(dir, { recursive: true, force: true });
  });
});

describe("C10: the firewall stops the right things through the mounted seam", () => {
  it("a mapped child of a waiting (idle, stale, not positively terminated) parent writes freely (RED-BEFORE-C10 — this refusal destroyed the exploration deliverable)", async () => {
    const dir = await mkRuntime("card-runner-liveness-fw-");
    await seedRow(dir, rowFor("AD-200", "ses_wait", 4 * HOUR));
    const { ctx, seen, events } = fakeSetupCtx({
      runtimeDir: dir,
      getSession: async () => ({ time: { updated: Date.now() - STALE_MS, idle: Date.now() - STALE_MS } }),
    });
    await setupBounded(ctx);
    await callTool(seen, "pipeline_claim", { cardId: "AD-LOC" }, "ses_probe_old");
    await callTool(seen, "pipeline_claim", { cardId: "AD-LOC" }, "ses_probe_new");
    const guard = await locateGuard(seen, { tool: "edit", sessionID: "ses_probe_old" });
    events.push({ type: "session.created", properties: { info: { id: "ses_child", parentID: "ses_wait" } } });
    await new Promise((r) => setTimeout(r, 120));
    const threw = await block(guard, { tool: "write", sessionID: "ses_child" });
    assert.ok(!threw.includes("RUN SUPERSEDED"), `the child of a live-but-idle parent must not inherit a death that never happened: got ${JSON.stringify(threw)}`);
    assert.equal((await readRow(dir, "AD-200"))?.status, "live", "and the parent row is still the registry's truth: live");
    await fs.rm(dir, { recursive: true, force: true });
  });

  it("a mapped child of a positively terminated root is still stopped (the firewall keeps its real protection)", async () => {
    const dir = await mkRuntime("card-runner-liveness-fw-");
    await seedRow(dir, rowFor("AD-201", "ses_deadroot", 4 * HOUR));
    const { ctx, seen, events } = fakeSetupCtx({
      runtimeDir: dir,
      getSession: async () => ({ outcome: "abandoned", time: { updated: Date.now() - STALE_MS } }),
    });
    await setupBounded(ctx);
    await callTool(seen, "pipeline_claim", { cardId: "AD-LOC" }, "ses_probe_old");
    await callTool(seen, "pipeline_claim", { cardId: "AD-LOC" }, "ses_probe_new");
    const guard = await locateGuard(seen, { tool: "edit", sessionID: "ses_probe_old" });
    events.push({ type: "session.created", properties: { info: { id: "ses_child2", parentID: "ses_deadroot" } } });
    await new Promise((r) => setTimeout(r, 120));
    assert.equal((await readRow(dir, "AD-201"))?.status, "dead", "harness: the pass classified the terminated root dead — the block below is a dead verdict, not a lineage accident");
    const threw = await block(guard, { tool: "edit", sessionID: "ses_child2" });
    assert.ok(threw.includes("RUN SUPERSEDED"), `a dead root's child stays blocked: got ${JSON.stringify(threw)}`);
    const again = await block(guard, { tool: "write", sessionID: "ses_child2" });
    assert.equal(again, threw, "the literal is ONE across re-fires (idempotent verdict, no accumulated marker)");
    const stops = (await auditRows(dir)).filter((l: any) => l.ev === "firewall_stop" && l.cardId === "AD-201");
    assert.equal(stops.length, 1, "two blocked calls, ONE stop record — the once-per-(cardId, blockedSetId) key holds on the terminated shape too");
    assert.equal(stops[0].boundRoot, "ses_deadroot", "the audit names the root the verdict was inherited through");
    const row = await readRow(dir, "AD-201");
    assert.ok(Array.isArray(row.stoppedSets) && row.stoppedSets.includes(stops[0].blockedSetId), "the durable row still carries the stopped set (C10 must not move the bookkeeping)");
    assert.ok(Number.isFinite(row.firewallStopAt), "and the firewallStopAt marker as today");
    await fs.rm(dir, { recursive: true, force: true });
  });

  it("the identity branch is untouched: a displaced generation of a LIVE row is still blocked, and its child too", async () => {
    const dir = await mkRuntime("card-runner-liveness-fw-");
    const { ctx, seen, events } = fakeSetupCtx({ runtimeDir: dir });
    await setupBounded(ctx);
    await callTool(seen, "pipeline_claim", { cardId: "AD-202" }, "ses_old");
    await callTool(seen, "pipeline_claim", { cardId: "AD-202" }, "ses_new"); // displaces ses_old, row stays live
    const guard = await locateGuard(seen, { tool: "edit", sessionID: "ses_old" });
    const threw = await block(guard, { tool: "edit", sessionID: "ses_old" });
    assert.ok(threw.includes("RUN SUPERSEDED"), "the row is live, the session is not its occupant — the superseded generation stops");
    events.push({ type: "session.created", properties: { info: { id: "ses_sub", parentID: "ses_old" } } });
    await new Promise((r) => setTimeout(r, 120));
    assert.ok((await block(guard, { tool: "edit", sessionID: "ses_sub" })).includes("RUN SUPERSEDED"), "the displaced generation's children stop with it");
    await assert.doesNotReject(() => guard({ tool: "edit", sessionID: "ses_new" }), "the live occupant writes freely");
    await fs.rm(dir, { recursive: true, force: true });
  });
});

describe("C10: the doctrine and the verbs keep their contract", () => {
  it("pipeline_reconcile_state's write legs are callable while a run is live (no liveness change may strand them)", async () => {
    const dir = await mkRuntime("card-runner-liveness-verbs-");
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: dir });
    await setupBounded(ctx);
    await callTool(seen, "pipeline_claim", { cardId: "AD-203" }, "ses_hold");
    const rec = await callTool(seen, "pipeline_reconcile_state",
      { action: "record-awaiting", cardId: "AD-203", sessionID: "ses_hold", questionExcerpt: "may I continue?" }, "ses_recon");
    assert.equal(rec?.ok, true, `record-awaiting must still land (got ${JSON.stringify(rec)})`);
    const awaiting = await fs.readFile(path.join(dir, ".pipeline", "awaiting-answers.jsonl"), "utf8").catch(() => "");
    assert.ok(awaiting.includes("AD-203"), "the stop record carries the card");
    const clr = await callTool(seen, "pipeline_reconcile_state", { action: "clear-question", sessionID: "ses_hold" }, "ses_recon");
    assert.equal(clr?.ok, true, "clear-question still answers ok (a re-clear is the designed no-op success)");
    assert.equal((await readRow(dir, "AD-203"))?.status, "live", "none of this touched the row's liveness");
    await fs.rm(dir, { recursive: true, force: true });
  });

  it("the boards verdict paragraph describes the implemented derivation, not the retired field-presence disjunction (docs-parity: the failure class this ticket is about)", async () => {
    const text = await fs.readFile(".rulesync/skills/boards-reconcile/SKILL.md", "utf8");
    const m = /\*\*The verdict rule, stated whole\.\*\*.*?\n\n/s.exec(text);
    assert.ok(m, "the verdict-rule paragraph is gone from the boards skill (C10 edits it in place, it does not move it)");
    const para = m[0];
    assert.ok(!/field-presence\s+DISJUNCTION/i.test(para), "the paragraph still calls the classification test a field-presence disjunction (that wording is the pre-C10 shape)");
    assert.ok(/positive/i.test(para), "the paragraph never says the dead verdict rests on POSITIVE terminal evidence");
    assert.ok(/child/i.test(para), "the live-children leg — the enforceable reading of a waiting coordinator — is undocumented");
    assert.ok(para.includes("Absence is unknown, never death."), "the doctrine sentence must survive the rewrite");
    assert.ok(para.includes("jump-checked"), "the clock-law route must survive the rewrite");
    assert.equal((text.match(/pipelineNoop/g) ?? []).length, 1, "the marker key stays a single home per copy (N3's law, C10 AC7)");
  });
});
