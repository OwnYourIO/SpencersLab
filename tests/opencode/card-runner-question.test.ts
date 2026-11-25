// C08 acceptance checks (2026/2026-11-cf-140-feat-agent-card-reconcile): the
// card-runner QUESTION-DETECTION leg — the durable pending-question record.
// SUCCEEDS the detection half of the disabled question-notify plugin
// (O2 = ABSORB, ruled 2026-11-23: detection lives here, question-notify
// stays disabled and byte-untouched, T15's no-compaction-leg pin included;
// alerting rides the reconciler's C10 breach procedure, never this leg).
// The 15-minute CLOCK is enforced reconciler-side (C10) against askedAt
// with the R3 fallback chain (event `created` -> `time.busy`); this chunk
// only guarantees the stamp exists whenever the hook saw the ask — that
// split is the law, not an implementation detail.
//
// Run from the repo root: node --test tests/opencode/card-runner-question.test.ts
// (Node v26 type-strips the .ts directly; no build step, no npm deps, no
// external network — the fakes below are the only collaborators; the record
// legs run against real tmp dirs, the fan-out arm is the two-env shape).
//
// Red before C08: the card-runner question leg does not exist yet, so the
// import below fails the whole file with ERR_MODULE_NOT_FOUND — an honest
// structural red naming the missing implementation, never a broken harness.
// The hot-reload law (C08 Notes): this leg goes live the moment it lands —
// the record write is side-effect-free beyond .pipeline/questions/, so an
// early landing is safe by design.
//
// SEAM CONTRACT (what dev must export from .opencode/plugin/card-runner/
// index.ts — the C03 core + C04 hook surface is additive; C08 adds the
// question-detection leg):
//   default export { id, setup } — setup ADDITIONALLY registers EXACTLY
//     ONE ctx.tool.hook("execute.before", ...) when the host provides
//     ctx.tool (one degrade line when it does not; the C03/C04 legs
//     proceed). NO push, NO cooldown, NO ctx.storage (M1) — the leg only
//     RECORDS (alerting is the reconciler's C10 breach procedure).
//   recordQuestionAsk(env, event) -> Promise<void>  — the hook body.
//     env = the C03 makeEnv shape { runtimeDir, fs: {mkdir, writeFile,
//     rename, rm, readdir, stat, readFile, appendFile?}, now(), log?,
//     getSession?(sessionID) (throw-safe: a throwing lookup reads as
//     undefined — the question-notify session-record fallback) } plus
//     eventsPath + locksDir. Filter order (the question-notify proven
//     order, ported): tool === "question" FIRST; sessionID from
//     event.sessionID ?? event.context.sessionID; agent from event.agent
//     with the session-record fallback; the "agent-" prefix gate; then the
//     record. NO agent => no record, no log (the gate is silent).
//     The record: <runtimeDir>/.pipeline/questions/<sessionID>.json —
//     { sessionID, cardId: string|null (the interim lock-holder join,
//     below), askedAt: epoch-ms (env.now()), questionText (the first
//     question's question ?? header — the qn firstQuestion shape), callId
//     (event.id ?? event.messageID), at: localIso() }. Atomic tmp-sibling
//     + rename (a failed tmp write leaves ANY prior record intact and
//     leaves no .tmp behind); tolerant decode on read; a NEW ask from the
//     same session OVERWRITES (one pending question per session is the
//     tool's own shape — a batched round is ONE call, so the first
//     question's text is the record's).
//     cardId join (STAGED, the A22 pattern — C08-C13 interim / C14
//     registry): pre-C14 the join reads the .pipeline/locks/*.json holder
//     rows (cardId + sessionID); at the C14 tip it reads the RUN REGISTRY
//     (.pipeline/runs/<cardId>.json) and the lock file is frozen forensics
//     (the cutover seed's only sanctioned reader). Plugin-side reads of
//     plugin-owned files are sanctioned (the agent-never-read law binds
//     AGENTS, not plugins). No fixture for the session => cardId: null (the
//     reconciler joins via slug-stack/board instead — the degrade is
//     recorded in the row, never a failure). The named TODO lives in code
//     citing the chunk, not in this suite.
//     Consume-once fan-out guard (#56290/R-3): the hook may fire N× per
//     event (multi-instance setup() fan-out — every instance subscribes
//     the whole stream); dedupe on (sessionID, tool, callId) with the
//     call-id tolerance law — since 2.3.1 nested Code-Mode calls carry
//     their OWN call id, so the key accepts BOTH the outer-execute and the
//     nested per-call shapes: same-session + same-tool within a short
//     window is one ask (in-process globalThis map + the durable record
//     itself as the cross-process claim — write-before-return; a second
//     instance's read of an existing fresh record for the same session
//     skips the rewrite).
//     Audit: ONE `question_recorded` events.log line per recorded ask
//     {sessionID, cardId, askedAt, source: "hook"}.
//   handleFormCreated(env, event) -> Promise<void> — the `form.created`
//     accelerator (capability-gated; events are volatile-by-contract):
//     ONLY ENRICHES an existing record (the hook's askedAt is preferred —
//     the R3 fallback chain is the reconciler's READ side, not the hook's
//     write side) or creates a minimal one flagged source: "event"
//     (askedAt = the event `created` epoch-ms). Consume-once per event id,
//     same guard. A missed event is a designed state — the hook record
//     stands alone, never a crash. Audit line: source: "event".
//   readQuestionRecord(env, sessionID) -> Promise<object|null> — tolerant
//     decode (missing/malformed => null; NEVER throws). NO TTL: a stale
//     record (its session terminal, its Form answered) still READS —
//     staleness is tolerated on read exactly like the slug-stack's
//     frozen-history law; the sweep (terminal-outcome / answered-Form
//     removal) is the reconciler's/tick's leg (C10 doctrine), never the
//     reader's.
//   clearQuestionRecord(env, sessionID) -> Promise<void> — C10 (the C08
//     module API grows one verb for the breach procedure's step 5):
//     removes the record (<runtimeDir>/.pipeline/questions/<sessionID>.
//     json). Idempotent — a missing record is a no-op, never a throw
//     (the breach procedure is one pass, idempotent; a re-clear of an
//     already-cleared record is the retry path). A failed removal
//     degrades with a line, never throws (never-throw law: the tool
//     execution must not fail because of a clear).
//   DEFAULT_QUESTION_WINDOW_MS: 900000 — the CARD's 15-min window (config
//     key questionWindowMs, read here per the C03 readConfig seam),
//     enforced reconciler-side (C10).

import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import * as fs from "node:fs/promises";
import * as os from "node:os";
import * as path from "node:path";

import * as plugin from "../../.opencode/plugin/card-runner/index.ts";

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

// The injected env (C03 makeEnv shape + the question leg's surfaces): a
// node:fs/promises subset backed by a real tmp dir, single fs members
// overridable for failure injection, an overridable now(), and the
// optional session-record fallback lookup. The runtimeDir override is the
// two-process shape: a FRESH env object sharing the directory is a reader
// with empty in-memory state (the fan-out arm's second instance).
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
  const runtimeDir = overrides.runtimeDir ?? (await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-question-")));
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

// A hostile ctx for the setup registration arms: captures every hook
// surface; a missing surface is the degrade arm's subject.
function fakeSetupCtx(extra: Record<string, any> = {}) {
  const hooks: Array<[string, any]> = [];
  const ctx: Record<string, any> = {
    ...extra,
    session: {
      hook: (name: string, fn: any) => {
        hooks.push([name, fn]);
      },
    },
    tool: {
      hook: (name: string, fn: any) => {
        hooks.push([name, fn]);
      },
    },
    log: (m: string) => {
      (ctx.__logs ??= []).push(String(m));
    },
  };
  return { ctx, hooks };
}

async function readRawRecord(env: any, sessionID: string): Promise<any> {
  const p = path.join(env.runtimeDir, ".pipeline", "questions", `${sessionID}.json`);
  try {
    return JSON.parse(await env.fs.readFile(p, "utf8"));
  } catch {
    return null;
  }
}

const askEvent = (over: Record<string, any> = {}) => ({
  tool: "question",
  sessionID: "ses_q",
  id: "call-1",
  agent: "agent-board-coord",
  input: { questions: [{ question: "Which variant for this chunk?", header: "variant" }] },
  ...over,
});

// --- q1: hook registration + the filter order (tool -> agent -> prefix) ----
describe("q1: setup registers the execute.before hook; the filter order is tool -> agent (event, session-record fallback) -> prefix (C08 task)", () => {
  it("setup registers exactly one ctx.tool.hook('execute.before') when the host provides ctx.tool", async () => {
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    const before = hooks.filter(([n]) => n === "execute.before");
    assert.equal(before.length, 1, "exactly ONE execute.before hook — a second one would double-record every ask (the fan-out guard is the dedupe surface, not a second hook)");
  });
  it("a ctx without ctx.tool degrades with a line and does not throw (the leg is capability-gated)", async () => {
    const { ctx, hooks } = fakeSetupCtx();
    delete (ctx as any).tool;
    await mod.default.setup(ctx);
    assert.equal(hooks.filter(([n]) => n === "execute.before").length, 0, "no hook surface, no hook");
    assert.ok(((ctx as any).__logs ?? []).length >= 1, "the missing tool surface degrades with a line");
  });
  it("the tool filter comes first: a non-question tool records nothing and logs nothing", async () => {
    const o = await makeEnv();
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    const handler = hooks.filter(([n]) => n === "execute.before")[0][1];
    await handler({ tool: "read", sessionID: "ses_q", input: {} });
    assert.equal(await readRawRecord(o.env, "ses_q"), null, "a non-question tool must not record");
    await o.cleanup();
  });
  it("the agent gate: an agent- PREFIXED agent records; an un-prefixed agent records nothing", async () => {
    const o1 = await makeEnv();
    const { ctx: c1, hooks: h1 } = fakeSetupCtx();
    await mod.default.setup(c1);
    await h1.filter(([n]) => n === "execute.before")[0][1](askEvent({ agent: "agent-board-coord" }));
    assert.ok(await readRawRecord(o1.env, "ses_q"), "an agent- prefixed agent passes the gate");
    await o1.cleanup();
    const o2 = await makeEnv();
    const { ctx: c2, hooks: h2 } = fakeSetupCtx();
    await mod.default.setup(c2);
    await h2.filter(([n]) => n === "execute.before")[0][1](askEvent({ agent: "code" }));
    assert.equal(await readRawRecord(o2.env, "ses_q"), null, "an un-prefixed agent (code) must not record — the gate is the agent- prefix, not the tool");
    await o2.cleanup();
  });
  it("the session-record fallback: no event.agent, but getSession answers an agent- name — records", async () => {
    const o = await makeEnv({ getSession: async (sid: string) => (sid === "ses_fb" ? { agent: "agent-board-coord" } : undefined) });
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent({ sessionID: "ses_fb", agent: undefined }));
    assert.ok(await readRawRecord(o.env, "ses_fb"), "the session-record fallback supplies the agent (the question-notify proven order)");
    await o.cleanup();
  });
  it("the fallback is throw-safe: a throwing getSession reads as undefined — no record, no throw", async () => {
    const o = await makeEnv({ getSession: async () => {
      throw new Error("session lookup failed");
    } });
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    const err = await (async () => {
      await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent({ agent: undefined }));
      return null;
    })();
    assert.equal(err, null, "a throwing session lookup must not escape the hook");
    assert.equal(await readRawRecord(o.env, "ses_q"), null, "an unknown agent records nothing (silent gate — no agent, no record, no log)");
    await o.cleanup();
  });
  it("no agent anywhere (no event.agent, the lookup answers nothing): no record, no log", async () => {
    const o = await makeEnv();
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent({ agent: undefined }));
    assert.equal(await readRawRecord(o.env, "ses_q"), null);
    assert.equal(o.logLines.length, 0, "the gate is silent — a non-record is not a degrade");
    await o.cleanup();
  });
});

// --- q2: the record write shape (C08 task: all fields, atomic, overwrite) --
describe("q2: the durable record — field shape, localIso stamp, tmp+rename atomicity (C08 task)", () => {
  it("a recorded ask carries every field of the contract shape (askedAt epoch-ms, at = the instant-preserving localIso stamp, callId from event.id)", async () => {
    const o = await makeEnv();
    o.setNow(Date.parse("2026-11-24T13:30:00Z"));
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent());
    const rec = await readRawRecord(o.env, "ses_q");
    assert.ok(rec, "the record file must exist after a recorded ask");
    assert.equal(rec.sessionID, "ses_q");
    assert.equal(typeof rec.askedAt, "number", "askedAt is EPOCH-ms (an instant, not a stamp — the cf-96 instant law)");
    assert.equal(rec.askedAt, Date.parse("2026-11-24T13:30:00Z"), "askedAt is env.now() — the stamp exists whenever the hook saw the ask (the clock split: the 15-min CLOCK is C10's, this chunk guarantees the stamp)");
    assert.equal(rec.callId, "call-1", "callId is event.id");
    assert.equal(rec.questionText, "Which variant for this chunk?", "questionText is the first question's `question`");
    assert.ok(typeof rec.at === "string" && Number.isFinite(Date.parse(rec.at)), "at is an ISO-8601 string");
    assert.equal(Date.parse(rec.at), Date.parse("2026-11-24T13:30:00Z"), "at is the instant-preserving localIso stamp (cf-96 contract: Date.parse(at) === the instant)");
    assert.equal(rec.cardId, null, "no lock fixture => cardId null (the q6 arm pins the join)");
    await o.cleanup();
  });
  it("the header shape: a header-only first question falls back to the header (the qn firstQuestion shape); callId falls back to event.messageID", async () => {
    const o = await makeEnv();
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent({ id: undefined, messageID: "msg-9", input: { questions: [{ header: "the header only" }] } }));
    const rec = await readRawRecord(o.env, "ses_q");
    assert.equal(rec.questionText, "the header only", "question ?? header — the qn firstQuestion shape");
    assert.equal(rec.callId, "msg-9", "callId falls back to event.messageID");
    await o.cleanup();
  });
  it("tmp+rename atomicity: a failed rename leaves the PRIOR record intact and leaves no .tmp behind", async () => {
    const o = await makeEnv();
    o.setNow(Date.parse("2026-11-24T13:30:00Z"));
    const first = askEvent();
    const second = askEvent({ id: "call-2", input: { questions: [{ question: "second ask" }] } });
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    const h = hooks.filter(([n]) => n === "execute.before")[0][1];
    await h(first);
    const realRename = o.env.fs.rename;
    o.env.fs.rename = async () => {
      throw new Error("rename boom");
    };
    await h(second); // must not throw (the never-throw law, q9)
    o.env.fs.rename = realRename;
    const rec = await readRawRecord(o.env, "ses_q");
    assert.equal(rec.askedAt, Date.parse("2026-11-24T13:30:00Z"), "the failed second write left the first record intact (atomicity)");
    assert.equal(rec.callId, "call-1");
    const dir = path.join(o.env.runtimeDir, ".pipeline", "questions");
    const entries = await o.env.fs.readdir(dir).catch(() => [] as string[]);
    assert.deepEqual(entries.filter((n: string) => n.endsWith(".tmp")), [], "a failed write leaves no .tmp sibling behind");
    await o.cleanup();
  });
});

// --- q3: the cross-instance read (AC2 — the class that killed the board-
// context in-memory guard) -----------------------------------------------
describe("q3: the record is durable + cross-process — a fresh instance reads the file (AC2)", () => {
  it("a FRESH env (empty in-memory state, shared runtimeDir) reads the first instance's ask", async () => {
    const shared = await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-q3-"));
    const a = await makeEnv({ runtimeDir: shared });
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent());
    const b = await makeEnv({ runtimeDir: shared }); // the second process
    const rec = await seam("readQuestionRecord")(b.env, "ses_q");
    assert.ok(rec, "the fresh instance must see the ask — the FILE answers, not a per-process map (the exact failure class the board context plugin's in-memory guard had)");
    assert.equal(rec.askedAt, a.env.now());
    await fs.rm(shared, { recursive: true, force: true });
  });
});

// --- q4: the consume-once fan-out guard (AC3 — #56290 + the R-3 id shapes)
describe("q4: fan-out dedupe — the same ask N× writes ONE record; both call-id shapes dedupe (AC3, R-3)", () => {
  it("the same event delivered to two instances (the #56290 fan-out) writes ONE record", async () => {
    const shared = await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-q4-"));
    let writes = 0;
    const counting = {
      writeFile: async (p: any, ...rest: [data: any, options?: any]) => {
        if (String(p).includes(".pipeline/questions/") && !String(p).endsWith(".tmp")) writes += 1;
        else if (String(p).endsWith(".tmp")) writes += 1;
        return fs.writeFile(p, ...rest);
      },
    };
    const a = await makeEnv({ runtimeDir: shared, fs: counting });
    const b = await makeEnv({ runtimeDir: shared, fs: counting });
    const ca = fakeSetupCtx();
    const cb = fakeSetupCtx();
    await mod.default.setup(ca.ctx);
    await mod.default.setup(cb.ctx);
    const ha = ca.hooks.filter(([n]) => n === "execute.before")[0][1];
    const hb = cb.hooks.filter(([n]) => n === "execute.before")[0][1];
    const ev = askEvent();
    await ha(ev);
    await hb(ev); // the second instance: same session + tool + callId
    const rec = await readRawRecord(a.env, "ses_q");
    assert.ok(rec, "the record exists");
    assert.equal(writes, 1, `the fan-out guard must collapse N deliveries into ONE record write (counted ${writes}) — the durable record is the cross-process claim (write-before-return, fresh-record read skips the rewrite)`);
    assert.equal(rec.callId, "call-1");
    await fs.rm(shared, { recursive: true, force: true });
  });
  it("the R-3 call-id tolerance: the outer-execute id and the nested per-call id (since 2.3.1) dedupe to ONE ask within the window", async () => {
    const shared = await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-q4b-"));
    let writes = 0;
    const counting = {
      writeFile: async (p: any, ...rest: [data: any, options?: any]) => {
        if (String(p).includes(".pipeline/questions/")) writes += 1;
        return fs.writeFile(p, ...rest);
      },
    };
    const a = await makeEnv({ runtimeDir: shared, fs: counting });
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    const h = hooks.filter(([n]) => n === "execute.before")[0][1];
    const t1 = Date.parse("2026-11-24T14:00:00Z");
    a.setNow(t1);
    await h(askEvent({ id: "outer-123" }));
    await h(askEvent({ id: "nested-456", input: { questions: [{ question: "nested second delivery" }] } })); // same session + tool, the nested shape, same window
    const rec = await readRawRecord(a.env, "ses_q");
    assert.equal(rec.callId, "outer-123", "the first-arriving id stands — the nested id within the window is the SAME ask (R-3: normalize by storing whichever id arrives)");
    assert.equal(rec.askedAt, t1, "the original askedAt stands — the second delivery did not re-stamp");
    assert.equal(writes, 1, "ONE write for both id shapes (the dedupe key tolerates both)");
    await fs.rm(shared, { recursive: true, force: true });
  });
});

// --- q5: overwrite-on-new-ask (one pending question per session) -----------
describe("q5: a NEW ask from the same session overwrites (one pending per session — a batched round is ONE call)", () => {
  it("a different callId OUTSIDE the dedupe window overwrites the record", async () => {
    const o = await makeEnv();
    const t1 = Date.parse("2026-11-24T15:00:00Z");
    const t2 = t1 + 3600000; // well outside any "short" dedupe window
    o.setNow(t1);
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    const h = hooks.filter(([n]) => n === "execute.before")[0][1];
    await h(askEvent({ id: "ask-one" }));
    o.setNow(t2);
    await h(askEvent({ id: "ask-two", input: { questions: [{ question: "the new ask", header: "h" }] } }));
    const rec = await readRawRecord(o.env, "ses_q");
    assert.equal(rec.callId, "ask-two", "the new ask (outside the window) overwrote the record");
    assert.equal(rec.askedAt, t2);
    assert.equal(rec.questionText, "the new ask");
    await o.cleanup();
  });
  it("a batched round (multiple questions in ONE call) is ONE record with the first question's text", async () => {
    const o = await makeEnv();
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent({ input: { questions: [{ question: "first of the batch" }, { question: "second of the batch" }] } }));
    const rec = await readRawRecord(o.env, "ses_q");
    assert.equal(rec.questionText, "first of the batch", "one pending question per session is the tool's own shape — the batched round is ONE call, the first question's text is the record's");
    await o.cleanup();
  });
});

// --- q6: the cardId join (AC4 — staged: the C08-C13 interim / the C14 registry) --
describe("q6: the cardId join — STAGED (C08-C13 lock-file join / C14 registry join, the A22 pattern)", () => {
  async function withLock(o: Awaited<ReturnType<typeof makeEnv>>, cardId: string, sessionID: string) {
    await o.env.fs.mkdir(o.env.locksDir, { recursive: true });
    const holder = { cardId, sessionID, setId: "set-1", claimedAt: o.env.now(), heartbeatAt: o.env.now() };
    await o.env.fs.writeFile(path.join(o.env.locksDir, "default.json"), JSON.stringify({ cardId, holders: [holder] }));
  }
  async function withRegistryRow(o: Awaited<ReturnType<typeof makeEnv>>, cardId: string, sessionID: string) {
    const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(runs, { recursive: true });
    const now = o.env.now();
    await o.env.fs.writeFile(path.join(runs, `${cardId}.json`), JSON.stringify({
      cardId, cardNumber: 140, slug: "cf-140-x", sessionID, location: "/tmp/wt",
      setId: "set-1", registeredAt: now, lastSeenAt: now, status: "live", at: new Date(now).toISOString(),
    }));
  }
  // The join-state probe: a registry-row-only fixture joins => the C14 registry
  // join is live; it does not => the C08-C13 lock-file join is the live one.
  async function joinState(): Promise<"registry" | "locks"> {
    const o = await makeEnv();
    await withRegistryRow(o, "AD-140", "ses_q");
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent());
    const rec = await readRawRecord(o.env, "ses_q");
    const state = rec?.cardId === "AD-140" ? "registry" : "locks";
    await o.cleanup();
    return state;
  }
  it("with a lock file AND a registry row (both present) the row carries the cardId at EITHER tip (the staged fixture is tip-independent)", async () => {
    const o = await makeEnv();
    await withLock(o, "AD-140", "ses_q");
    await withRegistryRow(o, "AD-140", "ses_q");
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent());
    const rec = await readRawRecord(o.env, "ses_q");
    assert.equal(rec.cardId, "AD-140", "the join (lock file pre-C14, registry at the C14 tip) yields the cardId — plugin-side read of plugin-owned files, sanctioned");
    await o.cleanup();
  });
  it("without any fixture the row carries cardId: null and never throws (both tips — the degrade is recorded in the row, never a failure)", async () => {
    const o = await makeEnv();
    const err = await (async () => {
      const { ctx, hooks } = fakeSetupCtx();
      await mod.default.setup(ctx);
      await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent());
      return null;
    })();
    assert.equal(err, null, "the join degrades, never throws");
    const rec = await readRawRecord(o.env, "ses_q");
    assert.equal(rec.cardId, null);
    await o.cleanup();
  });
  it("a fixture for ANOTHER session does not join (the join is on sessionID — both tips)", async () => {
    const o = await makeEnv();
    await withLock(o, "AD-999", "ses_other");
    await withRegistryRow(o, "AD-999", "ses_other");
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent());
    const rec = await readRawRecord(o.env, "ses_q");
    assert.equal(rec.cardId, null, "a foreign session's row must not join this session's record");
    await o.cleanup();
  });
  it("C14 contract: a registry row ALONE joins (the lock file is no longer the join's source) and the locks-dir read survives only in the seed (negative grep, 200-line seeded window)", async () => {
    const o = await makeEnv();
    await withRegistryRow(o, "AD-140", "ses_q");
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent());
    const rec = await readRawRecord(o.env, "ses_q");
    assert.equal(rec?.cardId, "AD-140", "the registry row joins the record (designed red before C14 dev re-points the join from the lock files to the registry)");
    const src = readFileSync(".opencode/plugin/card-runner/index.ts", "utf8");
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
      "the interim lock-file join path is RETIRED at the C14 tip — the only sanctioned locks-dir reader is the cutover seed (the 200-line seeded window); the TODO-cited join reads the registry, not the locks",
    );
    await o.cleanup();
  });
  it("state-aware: the LOCK-ONLY fixture joins pre-C14 and is RETIRED at the C14 tip (the interim path dies with the re-point)", async () => {
    const state = await joinState();
    const o = await makeEnv();
    await withLock(o, "AD-140", "ses_q");
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent());
    const rec = await readRawRecord(o.env, "ses_q");
    if (state === "registry") {
      assert.equal(rec?.cardId, null, "C14 tip: the lock file is frozen forensics — a lock-only fixture no longer joins (the registry is the join's sole source)");
    } else {
      assert.equal(rec?.cardId, "AD-140", "pre-C14 tip: the lock file is the join's source (the interim)");
    }
    await o.cleanup();
  });
});

// --- q7: the form.created accelerator (capability-gated, volatile stream) --
describe("q7: form.created — enriches without re-stamping, creates minimal source:event rows, misses are designed (C08 task)", () => {
  it("an existing hook record keeps its hook askedAt when the event arrives (the hook stamp is preferred — the R3 chain is the reconciler's read side)", async () => {
    const o = await makeEnv();
    const t1 = Date.parse("2026-11-24T16:00:00Z");
    o.setNow(t1);
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent());
    await seam("handleFormCreated")(o.env, { id: "form-1", sessionID: "ses_q", created: t1 + 30000 });
    const rec = await readRawRecord(o.env, "ses_q");
    assert.equal(rec.askedAt, t1, "the hook's askedAt stands — the event only enriches, never re-stamps");
    await o.cleanup();
  });
  it("an event-only ask (no hook record) creates a minimal row flagged source: 'event' with the event created epoch-ms", async () => {
    const o = await makeEnv();
    const created = Date.parse("2026-11-24T17:00:00Z");
    await seam("handleFormCreated")(o.env, { id: "form-2", sessionID: "ses_ev", created });
    const rec = await readRawRecord(o.env, "ses_ev");
    assert.ok(rec, "the event-only ask creates a record (the accelerator's minimal row)");
    assert.equal(rec.askedAt, created, "askedAt = the event created epoch-ms (the R3 fallback chain's first rung)");
    assert.equal(rec.source, "event", "the row is flagged source: event (the hook's rows are source: hook)");
    await o.cleanup();
  });
  it("a volatile-stream miss is a designed state: a malformed event never crashes, the hook record stands alone", async () => {
    const o = await makeEnv();
    o.setNow(Date.parse("2026-11-24T18:00:00Z"));
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent());
    const before = await readRawRecord(o.env, "ses_q");
    await assert.doesNotReject(seam("handleFormCreated")(o.env, { id: "form-3", sessionID: "ses_q" }), "a created-less event must not throw (events are volatile-by-contract)");
    await assert.doesNotReject(seam("handleFormCreated")(o.env, null as any), "a shapeless event must not throw");
    const after = await readRawRecord(o.env, "ses_q");
    assert.equal(after.askedAt, before.askedAt, "the hook record stands untouched when the event leg misses");
    await o.cleanup();
  });
  it("consume-once per event id: the same form.created event delivered twice applies once (no double audit)", async () => {
    const o = await makeEnv();
    const created = Date.parse("2026-11-24T19:00:00Z");
    const ev = { id: "form-4", sessionID: "ses_ev2", created };
    await seam("handleFormCreated")(o.env, ev);
    await seam("handleFormCreated")(o.env, ev); // the fan-out second delivery
    const raw = await o.env.fs.readFile(o.env.eventsPath, "utf8").catch(() => "");
    const audit = raw.split("\n").filter((l: string) => l.includes('"question_recorded"') && l.includes('"ses_ev2"'));
    assert.equal(audit.length, 1, "one event id = one audit line (the consume-once guard, same as the hook leg)");
    await o.cleanup();
  });
});

// --- q8: stale-record tolerance on read (the sweep is the tick's leg) -----
describe("q8: a stale record reads — no TTL on the read, never throws (the slug-stack frozen-history law)", () => {
  it("a record with an ancient askedAt (its session long terminal) still reads — the sweep is the reconciler's/tick's leg (C10), never the reader's", async () => {
    const o = await makeEnv();
    await o.env.fs.mkdir(path.join(o.env.runtimeDir, ".pipeline", "questions"), { recursive: true });
    const stale = {
      sessionID: "ses_stale",
      cardId: null,
      askedAt: Date.parse("2026-11-01T00:00:00Z"), // three weeks old
      questionText: "the stale ask",
      callId: "call-stale",
      at: "2026-11-01T02:00:00.000Z",
      source: "hook",
    };
    await o.env.fs.writeFile(path.join(o.env.runtimeDir, ".pipeline", "questions", "ses_stale.json"), JSON.stringify(stale));
    const rec = await seam("readQuestionRecord")(o.env, "ses_stale");
    assert.ok(rec, "a stale record READS — staleness is tolerated on read exactly like the slug-stack's frozen-history law");
    assert.equal(rec.askedAt, Date.parse("2026-11-01T00:00:00Z"));
    await o.cleanup();
  });
  it("a malformed record file decodes as null and never throws", async () => {
    const o = await makeEnv();
    await o.env.fs.mkdir(path.join(o.env.runtimeDir, ".pipeline", "questions"), { recursive: true });
    await o.env.fs.writeFile(path.join(o.env.runtimeDir, ".pipeline", "questions", "ses_bad.json"), "not json at all {");
    const rec = await seam("readQuestionRecord")(o.env, "ses_bad");
    assert.equal(rec, null, "tolerant decode: malformed => null, never a throw (a reader that throws would kill the tick leg)");
    await o.cleanup();
  });
});

// --- q9: the never-throw battery (AC5 — extends C03's) --------------------
describe("q9: never-throw battery — hostile ctx, missing surfaces, fs failures degrade (AC5)", () => {
  it("a ctx with every surface missing resolves setup and degrades with lines (no throw)", async () => {
    const lines: string[] = [];
    await mod.default.setup({ log: (m: string) => lines.push(String(m)) });
    assert.ok(lines.length >= 1, "the degrade must speak");
  });
  it("an fs.writeFile failure on a NEW record: no throw, no record, a degrade line", async () => {
    const o = await makeEnv({ fs: { writeFile: async () => {
      throw new Error("write boom");
    } } });
    const err = await (async () => {
      const { ctx, hooks } = fakeSetupCtx();
      await mod.default.setup(ctx);
      await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent());
      return null;
    })();
    assert.equal(err, null, "an fs failure must not escape the hook (the tool execution must not fail because of a record)");
    assert.equal(await readRawRecord(o.env, "ses_q"), null, "no record on a failed write");
    assert.ok(o.logLines.length >= 1, "a degrade line names the failure");
    await o.cleanup();
  });
  it("a ctx whose log itself throws still degrades without throwing", async () => {
    const o = await makeEnv({ fs: { writeFile: async () => {
      throw new Error("write boom");
    } } });
    o.env.log = () => {
      throw new Error("log boom");
    };
    await assert.doesNotReject(seam("recordQuestionAsk")(o.env, askEvent()), "the throw cannot escape recordQuestionAsk");
    await o.cleanup();
  });
  it("a throwing ctx surface in setup does not escape (the D31 degrade law, C03, extended to the tool surface)", async () => {
    await assert.doesNotReject(mod.default.setup({ tool: { hook: () => {
      throw new Error("hook boom");
    } }, log: () => {
      /* ok */ } }));
  });
});

// --- q10: zero ctx.storage + zero notify in the question path (AC6-AC7) ---
describe("q10: M1 + the O2 separation — no ctx.storage anywhere, no HA/MCP notify in the question path (AC6, AC7)", () => {
  it("the source never references ctx.storage (the M1 law holds with the new legs)", () => {
    const src = readFileSync(".opencode/plugin/card-runner/index.ts", "utf8");
    assert.ok(!src.includes("ctx.storage"), "ctx.storage must never appear anywhere in the plugin — the record rides the filesystem at the canonical root");
  });
  it("the question path reaches no notify surface (alerting is the reconciler's C10 breach procedure — the O2 separation)", () => {
    const src = readFileSync(".opencode/plugin/card-runner/index.ts", "utf8");
    const i1 = src.indexOf("recordQuestionAsk");
    const i2 = src.indexOf("handleFormCreated");
    assert.ok(i1 >= 0 && i2 > i1, "harness: both question-path seams must be locatable in the source (red before C08 dev — the leg is not written yet)");
    const region = src.slice(i1, i2 + 3000);
    assert.ok(!/notify\s*\(/i.test(region), "no notify(...) call in the question path — NO push in this leg (the question-notify push/cooldown/claim legs were DROPPED on purpose)");
  });
});

// --- q11: the audit row (C08 task) ----------------------------------------
describe("q11: the question_recorded audit row lands in events.log with its contract fields", () => {
  it("a recorded ask emits exactly one question_recorded line carrying sessionID + cardId + askedAt + source", async () => {
    const o = await makeEnv();
    await o.env.fs.mkdir(o.env.locksDir, { recursive: true });
    await o.env.fs.writeFile(path.join(o.env.locksDir, "default.json"), JSON.stringify({ cardId: "AD-140", holders: [{ cardId: "AD-140", sessionID: "ses_q" }] }));
    const t1 = Date.parse("2026-11-24T20:00:00Z");
    o.setNow(t1);
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent());
    const raw = await o.env.fs.readFile(o.env.eventsPath, "utf8").catch(() => "");
    const lines = raw.split("\n").filter((l: string) => l.trim()).map((l: string) => JSON.parse(l));
    const audit = lines.filter((l: any) => l.ev === "question_recorded");
    assert.equal(audit.length, 1, "exactly one audit line per recorded ask");
    const a = audit[0];
    assert.equal(a.sessionID, "ses_q");
    assert.equal(a.cardId, "AD-140");
    assert.equal(a.askedAt, t1);
    assert.equal(a.source, "hook", "the hook's rows are source: hook (the event accelerator's are source: event)");
    await o.cleanup();
  });
});

// --- q12: the C10 breach clear — the record module exposes a remove verb ---
describe("q12: clearQuestionRecord — the C10 breach step (5) is a reconciler-side file op on the C08 module API", () => {
  it("clears a recorded ask: the record reads null afterwards; a second clear is a no-op (one pass, idempotent — the re-clear is the retry path)", async () => {
    const o = await makeEnv();
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent());
    assert.ok(await readRawRecord(o.env, "ses_q"), "harness: the record exists before the clear");
    await seam("clearQuestionRecord")(o.env, "ses_q");
    assert.equal(await seam("readQuestionRecord")(o.env, "ses_q"), null, "the cleared record reads as null — the breach procedure's step (5) clears the C08 record");
    await assert.doesNotReject(seam("clearQuestionRecord")(o.env, "ses_q"), "a second clear must be a no-op, never a throw (idempotent one-pass breach)");
    await o.cleanup();
  });
  it("clearing a never-recorded session is a no-op, never a throw", async () => {
    const o = await makeEnv();
    await assert.doesNotReject(seam("clearQuestionRecord")(o.env, "ses_never"), "no record, no throw");
    await o.cleanup();
  });
  it("a failed removal degrades with a line and never throws (mechanism-agnostic: rm and writeFile both fail-injected)", async () => {
    const o = await makeEnv();
    const { ctx, hooks } = fakeSetupCtx();
    await mod.default.setup(ctx);
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent());
    o.env.fs.rm = async () => {
      throw new Error("rm boom");
    };
    o.env.fs.writeFile = async () => {
      throw new Error("write boom");
    };
    await assert.doesNotReject(seam("clearQuestionRecord")(o.env, "ses_q"), "a failing removal must not escape the clear (the tool execution must not fail because of a clear)");
    assert.ok(o.logLines.length >= 1, "a degrade line names the failure");
    await o.cleanup();
  });
});
