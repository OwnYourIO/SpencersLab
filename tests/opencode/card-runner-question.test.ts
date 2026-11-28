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
//     the whole stream). Dedupe on (sessionID, tool) with the ask-
//     IDENTITY ladder (the 2026-11-26 ruling, the F-4 window split):
//     same callId -> re-delivery, swallow; different callId carrying the
//     SAME first-question text within the DEDUPE window -> the R-3 mixed
//     outer/nested shapes of ONE ask, swallow with the first-arriving id
//     standing (since 2.3.1 nested Code-Mode calls carry their OWN call
//     id, so the key accepts BOTH the outer-execute and the nested
//     per-call shapes); different text, or any delivery OUTSIDE the
//     dedupe window -> a genuine new ask -> overwrite/re-stamp; no-call-
//     id degenerate deliveries stay loud with the window-only fallback.
//     The DEDUPE window is seconds-class (config key
//     questionDedupeWindowMs, default 30000 — #56290 re-deliveries
//     spread over seconds); the CARD's 15-minute BREACH window is a
//     separate quantity (questionWindowMs, 900000, enforced
//     reconciler-side C10) and no longer doubles as the dedupe window.
//     The rungs: in-process globalThis map first (the fast path — within
//     one process it always preempts the file), then the durable record
//     itself as the cross-process claim (write-before-return; a second
//     instance's read of an existing fresh record for the same session
//     skips the rewrite; across the process boundary the map cannot
//     reach, so the file is the whole claim).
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
//   DEFAULT_QUESTION_WINDOW_MS: 900000 — the CARD's 15-min BREACH window
//     (config key questionWindowMs, read here per the C03 readConfig
//     seam), enforced reconciler-side (C10). The fan-out DEDUPE window
//     is a SEPARATE seconds-class quantity (config key
//     questionDedupeWindowMs, default 30000 — the 2026-11-26 F-4 split;
//     one constant no longer serves both the re-delivery swallow and the
//     breach clock).

import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
import * as fs from "node:fs/promises";
import * as os from "node:os";
import * as path from "node:path";
import { execFile } from "node:child_process";
import { promisify } from "node:util";

const execFileP = promisify(execFile);

import * as plugin from "../../.opencode/plugin/card-runner/index.ts";

const mod = plugin as Record<string, any>;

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

// The single module co-residing both question-path seams — the q10-it2
// positional law's host. DESIGN CALL (deliberate, recorded here and in
// the hand-back): the ordering law (handleFormCreated follows
// recordQuestionAsk) is meaningful ONLY inside the module that owns both
// seams. A directory-concatenation scope would make i1/i2 a file-scan
// order, not a code order — the inert-pin class (the dev's warning is
// right). Pre-move the only co-residing file is index.ts — a
// byte-identical read to the old arm. Post-split the plan lands both
// seams in the question module; if the barrel also re-exports them, the
// NON-barrel file is the law's home (the barrel's export order is not the
// path's code order). If the seams are split across modules, no single
// file carries the law — the arm reds naming the drift instead of
// guessing an order across a concatenation. The region notify( scan stays
// on that same module.
function questionPathHost(): string {
  const dir = ".opencode/plugin/card-runner";
  const files = readdirSync(dir).filter((f: string) => f.endsWith(".ts")).sort();
  const both = files.filter((f: string) => {
    const s = readFileSync(path.join(dir, f), "utf8");
    return s.includes("recordQuestionAsk") && s.includes("handleFormCreated");
  });
  if (both.length === 0) {
    throw new Error(
      "q10 harness: no single module co-resides recordQuestionAsk + handleFormCreated — the ordering law has no host (a seams split across modules is a drift the arm must name, not smooth over with a concatenation order)",
    );
  }
  const nonBarrel = both.filter((f: string) => f !== "index.ts");
  if (nonBarrel.length > 1) {
    throw new Error(
      `q10 harness: ${nonBarrel.length} non-barrel modules co-reside both seams (${nonBarrel.join(", ")}) — the ordering law's host is ambiguous; the arm reds rather than pick a file-scan order`,
    );
  }
  return readFileSync(path.join(dir, nonBarrel.length === 1 ? nonBarrel[0] : both[0]), "utf8");
}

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

// The handler-driven arms' location fixture (zero plugin change): without
// ctx.location the plugin's setup resolves its root to this checkout
// (absent location -> process.cwd() -> the worktree's .git file) and the
// handler-driven record lands in the checkout's real .pipeline/. A test
// must not mutate the repository it is testing, even a gitignored path —
// the same law holds for any other suite that drives the plugin's setup.
// The fixture's directory is shared with makeEnv's runtimeDir, so the
// handler's record and the arm's readRawRecord look at the same file.
// ctx.session.get mirrors the arm's env getSession: the plugin's internal
// env reads the session-record fallback off the host ctx, never off an
// injected env.
//
// Two record-leg facts the fixture does NOT bridge (the plugin builds its
// internal env with the host's real clock and the real fs): an arm's
// setNow / injected fs failures reach the record leg only through the
// exported seams (the 12-green-arm pattern), and the globalThis askClaims
// map makes every arm that writes a record need a unique sessionID — a
// reused id dedupes against the earlier arm's claim (the 30-second
// seconds-class DEDUPE window (questionDedupeWindowMs) spans the whole
// file run, and the same-callId rung is any-age; the 15-minute BREACH
// window (questionWindowMs, enforced reconciler-side C10) is a separate
// quantity and no longer spans this file).
async function harness(overrides: Record<string, any> = {}) {
  const directory =
    overrides.runtimeDir ??
    (await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-question-")));
  const o = await makeEnv({ runtimeDir: directory, ...overrides });
  const { ctx, hooks } = fakeSetupCtx();
  ctx.location = { directory, project: { canonical: directory } };
  if (overrides.getSession) {
    const g = overrides.getSession;
    ctx.session.get = (arg: any) =>
      g(typeof arg === "string" ? arg : arg?.sessionID);
  }
  if (overrides.event) ctx.event = overrides.event;
  const cleanup = await mod.default.setup(ctx);
  return { o, ctx, hooks, directory, cleanup };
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
  it("exactly one execute.before hook RECORDS a question ask (the behaviour pin — a second non-recording registrant is legitimate, so the pin is order- and registrant-count-insensitive: green at the C08 tip and at the C14 tip with the zombie firewall, any registration order)", async () => {
    const { o, hooks } = await harness();
    const before = hooks.filter(([n]) => n === "execute.before");
    let recording = 0;
    for (let i = 0; i < before.length; i++) {
      const sid = `ses_q1b${i}`;
      try {
        await before[i][1](askEvent({ sessionID: sid }));
      } catch {
        // a guard registrant (the C14 zombie firewall) may reject a call —
        // a rejection is a non-recording, not a failure of this pin
      }
      if (await readRawRecord(o.env, sid)) recording += 1;
    }
    assert.equal(recording, 1, "exactly ONE execute.before whose BEHAVIOUR records a question ask — a second RECORDING registrant would double-record every ask (the fan-out guard is the dedupe surface, not a second recoder); a non-recording registrant (a guard) is legitimate and does not count");
    await o.cleanup();
  });
  it("a ctx without ctx.tool degrades with a line and does not throw (the leg is capability-gated)", async () => {
    const dir = await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-question-ctx-"));
    const { ctx, hooks } = fakeSetupCtx({ location: { directory: dir, project: { canonical: dir } } });
    delete (ctx as any).tool;
    await mod.default.setup(ctx);
    assert.equal(hooks.filter(([n]) => n === "execute.before").length, 0, "no hook surface, no hook");
    assert.ok(((ctx as any).__logs ?? []).length >= 1, "the missing tool surface degrades with a line");
    await fs.rm(dir, { recursive: true, force: true });
  });
  it("the tool filter comes first: a non-question tool records nothing and logs nothing", async () => {
    const { o, hooks } = await harness();
    const handler = hooks.filter(([n]) => n === "execute.before")[0][1];
    await handler({ tool: "read", sessionID: "ses_q3", input: {} });
    assert.equal(await readRawRecord(o.env, "ses_q3"), null, "a non-question tool must not record");
    await o.cleanup();
  });
  it("the agent gate: an agent- PREFIXED agent records; an un-prefixed agent records nothing", async () => {
    const { o: o1, hooks: h1 } = await harness();
    await h1.filter(([n]) => n === "execute.before")[0][1](askEvent({ sessionID: "ses_q4a", agent: "agent-board-coord" }));
    assert.ok(await readRawRecord(o1.env, "ses_q4a"), "an agent- prefixed agent passes the gate");
    await o1.cleanup();
    const { o: o2, hooks: h2 } = await harness();
    await h2.filter(([n]) => n === "execute.before")[0][1](askEvent({ sessionID: "ses_q4b", agent: "code" }));
    assert.equal(await readRawRecord(o2.env, "ses_q4b"), null, "an un-prefixed agent (code) must not record — the gate is the agent- prefix, not the tool");
    await o2.cleanup();
  });
  it("the session-record fallback: no event.agent, but getSession answers an agent- name — records", async () => {
    const { o, hooks } = await harness({ getSession: async (sid: string) => (sid === "ses_fb" ? { agent: "agent-board-coord" } : undefined) });
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent({ sessionID: "ses_fb", agent: undefined }));
    assert.ok(await readRawRecord(o.env, "ses_fb"), "the session-record fallback supplies the agent (the question-notify proven order)");
    await o.cleanup();
  });
  it("the fallback is throw-safe: a throwing getSession reads as undefined — no record, no throw", async () => {
    const { o, hooks } = await harness({ getSession: async () => {
      throw new Error("session lookup failed");
    } });
    const err = await (async () => {
      await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent({ sessionID: "ses_q6", agent: undefined }));
      return null;
    })();
    assert.equal(err, null, "a throwing session lookup must not escape the hook");
    assert.equal(await readRawRecord(o.env, "ses_q6"), null, "an unknown agent records nothing (silent gate — no agent, no record, no log)");
    await o.cleanup();
  });
  it("no agent anywhere (no event.agent, the lookup answers nothing): no record, no log", async () => {
    const o = await makeEnv();
    // Seam-driven for the silence leg (F-3): only through the seam is the
    // arm's log channel live — the handler's internal env logs to the ctx
    // logger, never the arm env, so the handler-path log assert could
    // never fail. The hook is a pass-through to this seam, so the seam
    // IS the gate's path.
    await seam("recordQuestionAsk")(o.env, askEvent({ sessionID: "ses_q7", agent: undefined }));
    assert.equal(await readRawRecord(o.env, "ses_q7"), null);
    assert.equal(o.logLines.length, 0, "the gate is silent — a non-record is not a degrade");
    await o.cleanup();
  });
});

// --- q2: the record write shape (C08 task: all fields, atomic, overwrite) --
describe("q2: the durable record — field shape, localIso stamp, tmp+rename atomicity (C08 task)", () => {
  it("a recorded ask carries every field of the contract shape (askedAt epoch-ms, at = the instant-preserving localIso stamp, callId from event.id)", async () => {
    const o = await makeEnv();
    o.setNow(Date.parse("2026-11-24T13:30:00Z"));
    // Seam-driven: the seam IS the hook body, and only through it does the
    // arm's setNow reach the record leg (the handler's internal env stamps
    // with the host's real clock — no clock channel; the 12-green pattern).
    await seam("recordQuestionAsk")(o.env, askEvent({ sessionID: "ses_q8" }));
    const rec = await readRawRecord(o.env, "ses_q8");
    assert.ok(rec, "the record file must exist after a recorded ask");
    assert.equal(rec.sessionID, "ses_q8");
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
    const { o, hooks } = await harness();
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent({ sessionID: "ses_q9", id: undefined, messageID: "msg-9", input: { questions: [{ header: "the header only" }] } }));
    const rec = await readRawRecord(o.env, "ses_q9");
    assert.equal(rec.questionText, "the header only", "question ?? header — the qn firstQuestion shape");
    assert.equal(rec.callId, "msg-9", "callId falls back to event.messageID");
    await o.cleanup();
  });
  it("tmp+rename atomicity: a failed rename leaves the PRIOR record intact and leaves no .tmp behind", async () => {
    const o = await makeEnv();
    // Seam-driven (the injected rename failure is observable only through
    // the arm's env — the handler's internal env writes through the real
    // fs). The second delivery sits just OUTSIDE the 30-second dedupe
    // window (the seconds-class constant after the F-4 split): inside it
    // the fan-out guard preempts the write and the failure leg never runs.
    const t1 = Date.parse("2026-11-24T13:30:00Z");
    o.setNow(t1);
    const first = askEvent({ sessionID: "ses_q10" });
    const second = askEvent({ sessionID: "ses_q10", id: "call-2", input: { questions: [{ question: "second ask" }] } });
    await seam("recordQuestionAsk")(o.env, first);
    // Re-pointed to the SPLIT constant (the 2026-11-26 ruling): just
    // outside the 30-second DEDUPE window (+1ms past it). The 15-minute
    // breach window is a separate quantity (questionWindowMs, 900000) and
    // no longer doubles as the dedupe window.
    o.setNow(t1 + 30_001);
    const realRename = o.env.fs.rename;
    o.env.fs.rename = async () => {
      throw new Error("rename boom");
    };
    await seam("recordQuestionAsk")(o.env, second); // must not throw (the never-throw law, q9)
    o.env.fs.rename = realRename;
    // Clause-(iii) proof that the failure leg RAN (not just that the
    // arithmetic moved): a preempted (deduped) delivery attempts no write
    // and logs nothing; a degraded write names the injected failure.
    assert.ok(
      o.logLines.some((l: string) => l.includes("rename boom")),
      "the injected rename failure degrades with a named line — the second write was ATTEMPTED (outside the dedupe window), not deduped away",
    );
    const rec = await readRawRecord(o.env, "ses_q10");
    assert.equal(rec.askedAt, t1, "the failed second write left the first record intact (atomicity)");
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
    const { o: a, hooks, directory } = await harness();
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent({ sessionID: "ses_q11" }));
    const b = await makeEnv({ runtimeDir: directory }); // the second process
    const rec = await seam("readQuestionRecord")(b.env, "ses_q11");
    assert.ok(rec, "the fresh instance must see the ask — the FILE answers, not a per-process map (the exact failure class the board context plugin's in-memory guard had)");
    // The handler stamps with the host's real clock (no clock channel into
    // the internal env) — the injected-clock shape is pinned by the seam
    // arms (q2); here the claim is that the stamp exists, is a finite
    // epoch-ms, and is fresh at the moment the hook ran.
    assert.equal(typeof rec.askedAt, "number", "askedAt is a finite epoch-ms");
    assert.ok(Math.abs(rec.askedAt - Date.now()) < 300_000, "the stamp is fresh — set whenever the hook saw the ask");
    await a.cleanup();
  });
});

// --- q4: the consume-once fan-out guard (AC3 — #56290 + the R-3 id shapes)
describe("q4: fan-out dedupe — the same ask N× writes ONE record; both call-id shapes dedupe (AC3, R-3)", () => {
  it("the same event delivered to two instances (the #56290 fan-out) writes ONE record", async () => {
    const shared = await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-q4-"));
    const a = await harness({ runtimeDir: shared });
    const b = await harness({ runtimeDir: shared });
    const ha = a.hooks.filter(([n]) => n === "execute.before")[0][1];
    const hb = b.hooks.filter(([n]) => n === "execute.before")[0][1];
    const ev = askEvent({ sessionID: "ses_q12" });
    await ha(ev);
    await hb(ev); // the second instance: same session + tool + callId
    const rec = await readRawRecord(a.o.env, "ses_q12");
    assert.ok(rec, "the record exists");
    // The write itself is unobservable from the arm (the handler's
    // internal env writes through the real fs, past any injected counting
    // wrapper) — the observable claim is the audit line: one
    // question_recorded line per record write (q11 pins the 1:1).
    const raw = await a.o.env.fs.readFile(a.o.env.eventsPath, "utf8").catch(() => "");
    const audit = raw
      .split("\n")
      .filter((l: string) => l.trim())
      .map((l: string) => JSON.parse(l))
      .filter((l: any) => l.ev === "question_recorded" && l.sessionID === "ses_q12");
    assert.equal(audit.length, 1, "the fan-out guard must collapse N deliveries into ONE record write (one question_recorded line) — within ONE process the globalThis claim map is the operative rung (it preempts the file); the durable FILE rung the cross-process claim names is exercised by the dedicated child-process arm below, where the map cannot span the process boundary (write-before-return, fresh-record read skips the rewrite)");
    assert.equal(rec.callId, "call-1");
    await a.o.cleanup();
  });
  it("cross-PROCESS: a FRESH process's read of the first process's record is the FILE alone (F-5) — and its same-callId RE-DELIVERY before the read is swallowed by the file's SKIP branch (R-3): the durable rung in both directions", async () => {
    const shared = await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-q4c-"));
    const sid = "ses_q12c";
    const pluginPath = path.resolve(".opencode/plugin/card-runner/index.ts");
    const childA = `
import * as plugin from ${JSON.stringify(pluginPath)};
import * as fsx from "node:fs/promises";
import * as pathx from "node:path";
const [shared, sid] = process.argv.slice(2);
const ctx = {
  location: { directory: shared, project: { canonical: shared } },
  log: () => {},
  session: { hook: () => {} },
  // C14 q4 fix: COLLECT every registrant (the last-wins single-slot capture
  // grabbed the zombie firewall once a legitimate SECOND execute.before
  // registrant existed — no registration order satisfies both that capture
  // and the in-suite [0] arms; positional identification dies here). The
  // recorder is identified BY BEHAVIOUR: distinct probe sessionIDs, the
  // registrant whose question ask lands a record file is the question leg.
  tool: { hook: (name, fn) => { (globalThis.__hooks ??= []).push([name, fn]); } },
};
await plugin.default.setup(ctx);
const cands = (globalThis.__hooks ?? []).filter(([n]) => n === "execute.before");
let recorder = null;
for (let i = 0; i < cands.length; i++) {
  const probe = sid + "-probe-" + i;
  try {
    await cands[i][1]({ tool: "question", sessionID: probe, id: "probe-" + i, agent: "agent-board-coord", input: { questions: [{ question: "locator probe" }] } });
  } catch {
    // a guard registrant passes a question call through (or rejects it) —
    // non-recording either way; q1-1's try/catch property
  }
  try {
    await fsx.readFile(pathx.join(shared, ".pipeline", "questions", probe + ".json"), "utf8");
    if (recorder) { console.error("duplicated recorder: two execute.before registrants record a question ask"); process.exit(2); }
    recorder = cands[i][1];
  } catch {}
}
if (!recorder) { console.error("no execute.before registrant records a question ask — the question leg is absent"); process.exit(2); }
// Probe residue NEVER reaches the parent's baseline: sweep the probe records
// and their audit rows so the file holds exactly the real ask when it lands.
for (let i = 0; i < cands.length; i++) {
  const probe = sid + "-probe-" + i;
  try { await fsx.rm(pathx.join(shared, ".pipeline", "questions", probe + ".json"), { force: true }); } catch {}
}
try {
  const ap = pathx.join(shared, ".pipeline", "events.log");
  const keep = (await fsx.readFile(ap, "utf8")).split("\\n").filter((l) => l.trim() && !l.includes("-probe-"));
  await fsx.writeFile(ap, keep.length ? keep.join("\\n") + "\\n" : "");
} catch {}
await recorder({ tool: "question", sessionID: sid, id: "cross-1", agent: "agent-board-coord", input: { questions: [{ question: "cross-process" }] } });
`;
    const childB = `
import * as plugin from ${JSON.stringify(pluginPath)};
import * as fsx from "node:fs/promises";
import * as pathx from "node:path";
const [shared, sid] = process.argv.slice(2);
const env = {
  runtimeDir: shared,
  fs: { readFile: (p) => fsx.readFile(p, "utf8"), readdir: fsx.readdir, stat: fsx.stat, writeFile: fsx.writeFile, rename: fsx.rename, rm: fsx.rm, mkdir: fsx.mkdir, appendFile: fsx.appendFile },
  now: () => Date.now(),
  log: () => {},
};
const auditPath = pathx.join(shared, ".pipeline", "events.log");
const countQ = async () => {
  try {
    const lines = (await fsx.readFile(auditPath, "utf8")).split("\\n").filter(Boolean);
    return lines.filter((l) => l.includes("question_recorded")).length;
  } catch { return 0; }
};
const rec0 = await plugin.readQuestionRecord(env, sid);
const before = await countQ();
// Re-deliver BEFORE reading (the R-3 skip branch): this process's
// globalThis map is EMPTY, so the file rung is the only rung. SAME
// callId, DIFFERENT first-question text: the spawn gap is seconds
// (inside the 30-second dedupe window), so the same-text window rung
// is disabled by the text — ONLY the callId-identity rung (the rung
// that swallows at any age, lab L1 in-process) can swallow this
// delivery. A working skip leaves the record byte-for-byte: no
// rewrite, no re-stamp (a re-stamp strictly advances the wall-clock
// stamp), no second audit row.
await plugin.recordQuestionAsk(env, { tool: "question", sessionID: sid, id: "cross-1", agent: "agent-board-coord", input: { questions: [{ question: "cross-process re-delivery" }] } });
const after = await countQ();
const rec = await plugin.readQuestionRecord(env, sid);
console.log(JSON.stringify({ ok: !!rec, callId: rec?.callId ?? null, source: rec?.source ?? null, askedAt: rec?.askedAt ?? null, askedAtBefore: rec0?.askedAt ?? null, auditBefore: before, auditAfter: after }));
`;
    const pA = path.join(shared, "childA.mjs");
    const pB = path.join(shared, "childB.mjs");
    await fs.writeFile(pA, childA);
    await fs.writeFile(pB, childB);
    // Sequential spawn IS the happens-before: child A's exit (the record
    // is written and fs-synchronous before exit) precedes child B's
    // start — no timer, no race. The two processes share NOTHING but the
    // directory: the globalThis claim map cannot span the boundary, so a
    // read that succeeds here is the file, full stop.
    await execFileP("node", [pA, shared, sid]);
    const runB = await execFileP("node", [pB, shared, sid]);
    const verdict = JSON.parse(runB.stdout);
    assert.equal(verdict.ok, true, "a FRESH process reads the first process's record through the FILE — the in-process globalThis claim map cannot span the process boundary, so this rung (the write-before-return file) is the durable cross-process claim");
    assert.equal(verdict.callId, "cross-1", "the file is the record — the callId stands across the boundary");
    assert.equal(verdict.source, "hook");
    assert.equal(verdict.auditBefore, 1, "the first process's single record write is the baseline audit state (child A wrote exactly one question_recorded row)");
    assert.equal(
      verdict.askedAt,
      verdict.askedAtBefore,
      "the FRESH process's same-callId re-delivery (run BEFORE the read, different first-question text so only the callId-identity rung — the any-age rung — can swallow it) left the stamp byte-for-byte untouched — the skip branch fired through the FILE (the process map is empty); a missed skip re-stamps to the second process's wall clock, which strictly advances the stamp",
    );
    assert.equal(
      verdict.auditAfter,
      1,
      "the re-delivery appended NO second question_recorded row — the skip branch ran and the re-delivery was swallowed (clause iii: the injection's own observable effect, not 'it did not crash')",
    );
    await fs.rm(shared, { recursive: true, force: true });
  });
  it("the R-3 call-id tolerance: the outer-execute id and the nested per-call id (since 2.3.1) dedupe to ONE ask within the window", async () => {
    const o = await makeEnv();
    const t1 = Date.parse("2026-11-24T14:00:00Z");
    o.setNow(t1);
    await seam("recordQuestionAsk")(o.env, askEvent({ sessionID: "ses_q13", id: "outer-123" }));
    // Same first-question TEXT on both deliveries (the re-pin to the
    // ruling's identity ladder): the R-3 tolerance survives by
    // first-question-text equality within the dedupe window, not by
    // window conflation (the F-4 split). Same t1 = within the window.
    await seam("recordQuestionAsk")(o.env, askEvent({ sessionID: "ses_q13", id: "nested-456" })); // same session + tool, the nested id shape, the SAME first-question text, within the dedupe window
    const rec = await readRawRecord(o.env, "ses_q13");
    assert.equal(rec.callId, "outer-123", "the first-arriving id stands — different callId + same first-question text within the dedupe window is the SAME ask (R-3 identity: normalize by storing whichever id arrives)");
    assert.equal(rec.askedAt, t1, "the original askedAt stands — the second delivery did not re-stamp");
    const raw = await o.env.fs.readFile(o.env.eventsPath, "utf8").catch(() => "");
    const audit = raw
      .split("\n")
      .filter((l: string) => l.trim())
      .map((l: string) => JSON.parse(l))
      .filter((l: any) => l.ev === "question_recorded" && l.sessionID === "ses_q13");
    assert.equal(audit.length, 1, "ONE write for both id shapes (one question_recorded line — the dedupe key tolerates both)");
    await o.cleanup();
  });
});

// --- q5: overwrite-on-new-ask (one pending question per session) -----------
describe("q5: a NEW ask from the same session overwrites (one pending per session — a batched round is ONE call)", () => {
  it("a different callId OUTSIDE the dedupe window overwrites the record", async () => {
    const o = await makeEnv();
    // Seam-driven: the two deliveries must straddle the dedupe window on
    // the arm's clock — through the handler the internal env's real clock
    // would put them milliseconds apart, inside any window.
    // Re-pointed to the SPLIT constant (the 2026-11-26 ruling): t2 is
    // just OUTSIDE the 30-second dedupe window (+1ms past it) — the
    // minimal outside-window case, pinning the boundary itself. The
    // 15-minute breach window (questionWindowMs, 900000) is a separate
    // quantity and no longer doubles as the dedupe window. Same
    // first-question TEXT on both deliveries: this arm isolates the
    // WINDOW rung of the identity ladder (the different-text rung is
    // separate — C10's AC8 pins it end-to-end). Overwrite vs swallow is
    // still distinguished at the shorter window: a swallowed delivery
    // leaves callId "ask-one" and askedAt t1; the asserts demand the
    // flip.
    const t1 = Date.parse("2026-11-24T15:00:00Z");
    const t2 = t1 + 30_001; // just outside the 30-second dedupe window
    o.setNow(t1);
    await seam("recordQuestionAsk")(o.env, askEvent({ sessionID: "ses_q14", id: "ask-one" }));
    o.setNow(t2);
    await seam("recordQuestionAsk")(o.env, askEvent({ sessionID: "ses_q14", id: "ask-two" })); // same first-question text, different callId, outside the window
    const rec = await readRawRecord(o.env, "ses_q14");
    assert.equal(rec.callId, "ask-two", "the new ask (outside the window) overwrote the record — a swallow would leave 'ask-one'");
    assert.equal(rec.askedAt, t2, "the overwrite re-stamped to the new delivery's instant — a swallow would leave t1");
    assert.equal(rec.questionText, "Which variant for this chunk?", "the record carries the (same) first question's text");
    await o.cleanup();
  });
  it("a batched round (multiple questions in ONE call) is ONE record with the first question's text", async () => {
    const { o, hooks } = await harness();
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent({ sessionID: "ses_q15", input: { questions: [{ question: "first of the batch" }, { question: "second of the batch" }] } }));
    const rec = await readRawRecord(o.env, "ses_q15");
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
    const { o, hooks } = await harness();
    await withRegistryRow(o, "AD-140", "ses_q20p");
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent({ sessionID: "ses_q20p" }));
    const rec = await readRawRecord(o.env, "ses_q20p");
    const state = rec?.cardId === "AD-140" ? "registry" : "locks";
    await o.cleanup();
    return state;
  }
  it("with a lock file AND a registry row (both present) the row carries the cardId at EITHER tip (the staged fixture is tip-independent)", async () => {
    const { o, hooks } = await harness();
    await withLock(o, "AD-140", "ses_q16");
    await withRegistryRow(o, "AD-140", "ses_q16");
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent({ sessionID: "ses_q16" }));
    const rec = await readRawRecord(o.env, "ses_q16");
    assert.equal(rec.cardId, "AD-140", "the join (lock file pre-C14, registry at the C14 tip) yields the cardId — plugin-side read of plugin-owned files, sanctioned");
    await o.cleanup();
  });
  it("without any fixture the row carries cardId: null and never throws (both tips — the degrade is recorded in the row, never a failure)", async () => {
    const { o, hooks } = await harness();
    const err = await (async () => {
      await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent({ sessionID: "ses_q17" }));
      return null;
    })();
    assert.equal(err, null, "the join degrades, never throws");
    const rec = await readRawRecord(o.env, "ses_q17");
    assert.equal(rec.cardId, null);
    await o.cleanup();
  });
  it("a fixture for ANOTHER session does not join (the join is on sessionID — both tips)", async () => {
    const { o, hooks } = await harness();
    await withLock(o, "AD-999", "ses_other");
    await withRegistryRow(o, "AD-999", "ses_other");
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent({ sessionID: "ses_q18" }));
    const rec = await readRawRecord(o.env, "ses_q18");
    assert.equal(rec.cardId, null, "a foreign session's row must not join this session's record");
    await o.cleanup();
  });
  it("C14 contract: a registry row ALONE joins (the lock file is no longer the join's source) and the locks-dir read survives only in the seed (negative grep, 200-line seeded window)", async () => {
    const { o, hooks } = await harness();
    await withRegistryRow(o, "AD-140", "ses_q19");
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent({ sessionID: "ses_q19" }));
    const rec = await readRawRecord(o.env, "ses_q19");
    assert.equal(rec?.cardId, "AD-140", "the registry row joins the record (designed red before C14 dev re-points the join from the lock files to the registry)");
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
      "the interim lock-file join path is RETIRED at the C14 tip — the only sanctioned locks-dir reader is the cutover seed (the 200-line seeded window); the TODO-cited join reads the registry, not the locks",
    );
    await o.cleanup();
  });
  it("state-aware: the LOCK-ONLY fixture joins pre-C14 and is RETIRED at the C14 tip (the interim path dies with the re-point)", async () => {
    const state = await joinState();
    const { o, hooks } = await harness();
    await withLock(o, "AD-140", "ses_q20");
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent({ sessionID: "ses_q20" }));
    const rec = await readRawRecord(o.env, "ses_q20");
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
    // The hook record is written through the seam: only there does the
    // arm's clock stamp it (the handler's internal env uses the host's
    // real clock).
    await seam("recordQuestionAsk")(o.env, askEvent({ sessionID: "ses_q21" }));
    await seam("handleFormCreated")(o.env, { id: "form-1", sessionID: "ses_q21", created: t1 + 30000 });
    const rec = await readRawRecord(o.env, "ses_q21");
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
    const { o, hooks } = await harness();
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent({ sessionID: "ses_q23" }));
    const before = await readRawRecord(o.env, "ses_q23");
    await assert.doesNotReject(seam("handleFormCreated")(o.env, { id: "form-3", sessionID: "ses_q23" }), "a created-less event must not throw (events are volatile-by-contract)");
    await assert.doesNotReject(seam("handleFormCreated")(o.env, null as any), "a shapeless event must not throw");
    const after = await readRawRecord(o.env, "ses_q23");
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
    // the location fixture is host identity, not a capability surface — it
    // keeps the setup audit line out of the checkout's real .pipeline/
    const dir = await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-question-ctx-"));
    await mod.default.setup({ log: (m: string) => lines.push(String(m)), location: { directory: dir, project: { canonical: dir } } });
    assert.ok(lines.length >= 1, "the degrade must speak");
    await fs.rm(dir, { recursive: true, force: true });
  });
  it("an fs.writeFile failure on a NEW record: no throw, no record, a degrade line", async () => {
    const o = await makeEnv({ fs: { writeFile: async () => {
      throw new Error("write boom");
    } } });
    // Seam-driven: the injected fs failure is observable only through the
    // arm's env (the handler's internal env writes through the real fs,
    // and its degrade lines go to the ctx logger, not the arm's).
    const err = await (async () => {
      await seam("recordQuestionAsk")(o.env, askEvent({ sessionID: "ses_q28" }));
      return null;
    })();
    assert.equal(err, null, "an fs failure must not escape the record leg (the never-throw law — the tool execution must not fail because of a record)");
    assert.equal(await readRawRecord(o.env, "ses_q28"), null, "no record on a failed write");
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
    const dir = await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-question-ctx-"));
    await assert.doesNotReject(mod.default.setup({ tool: { hook: () => {
      throw new Error("hook boom");
    } }, log: () => {
      /* ok */
    }, location: { directory: dir, project: { canonical: dir } } }));
    await fs.rm(dir, { recursive: true, force: true });
  });
});

// --- q10: zero ctx.storage + zero notify in the question path (AC6-AC7) ---
describe("q10: M1 + the O2 separation — no ctx.storage anywhere, no HA/MCP notify in the question path (AC6, AC7)", () => {
  it("the source never references ctx.storage (the M1 law holds with the new legs)", () => {
    const src = pluginSource();
    assert.ok(!src.includes("ctx.storage"), "ctx.storage must never appear anywhere in the plugin — the record rides the filesystem at the canonical root");
  });
  it("the question path reaches no notify surface (alerting is the reconciler's C10 breach procedure — the O2 separation)", () => {
    const src = questionPathHost();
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
    const t1 = Date.parse("2026-11-24T20:00:00Z");
    o.setNow(t1);
    // C14 re-anchor: the join fixture is a REGISTRY row (the q6 withRegistryRow
    // shape), not a lock file — the interim lock-file path retired with the
    // join re-point, and a lock-only feed here pinned a dead path (mutually
    // unsatisfiable with q6's green lock-only-yields-null arm). The audit-row
    // contract this arm actually pins is unchanged, verbatim.
    await o.env.fs.mkdir(path.join(o.env.runtimeDir, ".pipeline", "runs"), { recursive: true });
    await o.env.fs.writeFile(
      path.join(o.env.runtimeDir, ".pipeline", "runs", "AD-140.json"),
      JSON.stringify({ cardId: "AD-140", cardNumber: 140, slug: "cf-140-x", sessionID: "ses_q33", location: "/tmp/wt", setId: "set-1", registeredAt: t1, lastSeenAt: t1, status: "live", at: new Date(t1).toISOString() }),
    );
    // Seam-driven: the arm's clock and the registry join are observable
    // only through the arm's env (the handler's internal env reads its
    // own runtimeDir and stamps with the host's real clock).
    await seam("recordQuestionAsk")(o.env, askEvent({ sessionID: "ses_q33" }));
    const raw = await o.env.fs.readFile(o.env.eventsPath, "utf8").catch(() => "");
    const lines = raw.split("\n").filter((l: string) => l.trim()).map((l: string) => JSON.parse(l));
    const audit = lines.filter((l: any) => l.ev === "question_recorded");
    assert.equal(audit.length, 1, "exactly one audit line per recorded ask");
    const a = audit[0];
    assert.equal(a.sessionID, "ses_q33");
    assert.equal(a.cardId, "AD-140");
    assert.equal(a.askedAt, t1);
    assert.equal(a.source, "hook", "the hook's rows are source: hook (the event accelerator's are source: event)");
    await o.cleanup();
  });
});

// --- q12: the C10 breach clear — the record module exposes a remove verb ---
describe("q12: clearQuestionRecord — the C10 breach step (5) is a reconciler-side file op on the C08 module API", () => {
  it("clears a recorded ask: the record reads null afterwards; a second clear is a no-op (one pass, idempotent — the re-clear is the retry path)", async () => {
    const { o, hooks } = await harness();
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent({ sessionID: "ses_q34" }));
    assert.ok(await readRawRecord(o.env, "ses_q34"), "the record exists before the clear");
    await seam("clearQuestionRecord")(o.env, "ses_q34");
    assert.equal(await seam("readQuestionRecord")(o.env, "ses_q34"), null, "the cleared record reads as null — the breach procedure's step (5) clears the C08 record");
    await assert.doesNotReject(seam("clearQuestionRecord")(o.env, "ses_q34"), "a second clear must be a no-op, never a throw (idempotent one-pass breach)");
    await o.cleanup();
  });
  it("clearing a never-recorded session is a no-op, never a throw", async () => {
    const o = await makeEnv();
    await assert.doesNotReject(seam("clearQuestionRecord")(o.env, "ses_never"), "no record, no throw");
    await o.cleanup();
  });
  it("a failed removal degrades with a line and never throws (mechanism-agnostic: rm and writeFile both fail-injected)", async () => {
    const { o, hooks } = await harness();
    await hooks.filter(([n]) => n === "execute.before")[0][1](askEvent({ sessionID: "ses_q36" }));
    o.env.fs.rm = async () => {
      throw new Error("rm boom");
    };
    o.env.fs.writeFile = async () => {
      throw new Error("write boom");
    };
    await assert.doesNotReject(seam("clearQuestionRecord")(o.env, "ses_q36"), "a failing removal must not escape the clear (the tool execution must not fail because of a clear)");
    assert.ok(o.logLines.length >= 1, "a degrade line names the failure");
    await o.cleanup();
  });
});

// --- q13: the setup event pump — the form.created leg end-to-end at the
// LIVE bus shape (F-1: the R3 envelope {id, created, type, data,
// location}; the flat twin is part of the dual-read contract, not a
// leftover) -------------------------------------------------------------
describe("q13: the setup event pump — filter -> pump -> record end-to-end at the live shape (F-1 dual-read: the envelope + the flat twin)", () => {
  // The pump is fire-and-forget inside setup (a void async loop over the
  // subscribed stream). The fake stream yields the events; the arm polls
  // the record file with a bounded wait — a bypassed pump (no ctx.event
  // surface) or a broken type filter leaves no record and the wait
  // expires RED, so the arm executes the mechanism it claims to test.
  async function pumpHarness(events: any[]) {
    return await harness({
      event: {
        subscribe: async (_arg: any) =>
          (async function* () {
            for (const e of events) yield e;
          })(),
      },
    });
  }
  async function waitForRecord(env: any, sessionID: string, attempts = 200): Promise<any> {
    for (let i = 0; i < attempts; i++) {
      const rec = await readRawRecord(env, sessionID);
      if (rec) return rec;
      await new Promise((r) => setTimeout(r, 10));
    }
    return null;
  }
  it("the ENVELOPE-shaped form.created (the R3 live bus shape) is filtered, pumped, and records end-to-end", async () => {
    const t = Date.parse("2026-11-24T22:00:00Z");
    // The noise event is FLAT-shaped on purpose: if the type filter
    // breaks, the flat read would record it — the filter leg is
    // observable. (A flat-shaped non-form.created event is what a
    // mis-filtered stream would expose to the handler.)
    const noise = { id: "noise-1", created: t, type: "session.created", sessionID: "ses_q41n" };
    const envelope = { id: "form-env-1", created: t, type: "form.created", data: { sessionID: "ses_q41" }, location: "/tmp/wt" };
    const { o } = await pumpHarness([noise, envelope]);
    const rec = await waitForRecord(o.env, "ses_q41");
    assert.ok(
      rec,
      "the pump must have delivered the ENVELOPE to handleFormCreated — a bypassed pump or a broken type filter leaves no record (the F-1 dead-on-arrival class: the live bus shape is the envelope, and the pre-fix FLAT read sees nothing in it — the F-1 dual-read fix is in flight; this arm is authored to the live shape, per the R3 SSE capture and the pipeline-locks dual-read law its 84/84 engine suite pins feeding {type, data:{sessionID}})",
    );
    assert.equal(rec.source, "event", "the event-accelerated rows are flagged source: event");
    assert.equal(rec.askedAt, t, "askedAt = the event created epoch-ms (the R3 fallback chain's first rung)");
    assert.equal(
      await readRawRecord(o.env, "ses_q41n"),
      null,
      "the type filter: the non-form.created event (a flat shape that WOULD record if the filter broke) records nothing",
    );
    await o.cleanup();
  });
  it("the FLAT-shaped form.created twin delivers too (the dual-read law: both shapes are the contract, not one or the other)", async () => {
    const t = Date.parse("2026-11-24T23:00:00Z");
    const flat = { id: "form-flat-1", created: t, type: "form.created", sessionID: "ses_q42" };
    const { o } = await pumpHarness([flat]);
    const rec = await waitForRecord(o.env, "ses_q42");
    assert.ok(
      rec,
      "the flat shape must deliver through the pump too — the dual-read law pins BOTH shapes (the pre-fix tree reads only flat; the post-fix tree reads flat + envelope); a flat-only read would orphan this twin the moment the dual-read lands",
    );
    assert.equal(rec.source, "event");
    assert.equal(rec.askedAt, t);
    await o.cleanup();
  });
  it("setup returns the cleanup, and calling it aborts a still-open pump stream — no further rows (R-2: the teardown leg is armed, not just asserted in a comment)", async () => {
    // The host's lifecycle contract (OpenCode V2 plugin docs, Lifecycle
    // section, fetched 2026-11-26): "setup … may return a cleanup
    // function that runs when the plugin unloads." The plugin's D31
    // body never lets setup throw to the host (internal try/catch +
    // logger wrapper), so that documented invocation covers the
    // plugin's internal degrade path; what this arm proves is the
    // mechanism the comment describes: the returned function exists,
    // is callable, and its abort stops the pump (the N-2 leak class —
    // one surviving stream consumer per hot reload).
    const events: any[] = [];
    let release: () => void = () => {};
    const gate = () => new Promise<void>((r) => (release = r));
    const stream = (async function* () {
      while (true) {
        if (events.length) yield events.shift();
        else await gate();
      }
    })();
    const { o, cleanup } = await harness({
      event: { subscribe: async () => stream },
    });
    assert.equal(
      typeof cleanup,
      "function",
      "setup returns the cleanup function (the host's documented lifecycle contract — the returned cleanup runs when the plugin unloads)",
    );
    const auditCount = async () => {
      try {
        const lines = (
          await fs.readFile(path.join(o.env.runtimeDir, ".pipeline", "events.log"), "utf8")
        )
          .split("\n")
          .filter(Boolean);
        return lines.filter((l) => l.includes("question_recorded")).length;
      } catch {
        return 0;
      }
    };
    const t = Date.parse("2026-11-24T23:30:00Z");
    events.push({ id: "r2-1", created: t, type: "form.created", sessionID: "ses_r2" });
    release();
    const first = await waitForRecord(o.env, "ses_r2");
    assert.ok(first, "the still-open stream pumped the first event before the cleanup — the pump is LIVE (a vacuous arm would never get here)");
    assert.equal(await auditCount(), 1, "the live pump's one record write is the baseline audit state");
    await cleanup();
    // The second event would record only if the pump SURVIVED the
    // cleanup: the fake stream ignores the signal, so the operative
    // cancellation path is the loop's post-yield abort check — release
    // resumes the generator, the pull delivers the event, and the check
    // must break the loop before the handler runs.
    events.push({ id: "r2-2", created: t + 31_000, type: "form.created", sessionID: "ses_r2b" });
    release();
    await new Promise((r) => setTimeout(r, 200));
    assert.equal(
      await readRawRecord(o.env, "ses_r2b"),
      null,
      "after the cleanup, the still-open stream's next event must NOT record — the abort broke the loop before the handler (a surviving consumer is the N-2 leak class, one per hot reload)",
    );
    assert.equal(await auditCount(), 1, "the aborted pump appended NO second question_recorded row — the injection's own observable effect (clause iii)");
    await o.cleanup();
  });
});
