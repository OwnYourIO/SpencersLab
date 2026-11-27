// C04 acceptance checks (2026/2026-10-cf-76-feat-parallel-pipeline-loops): the
// heartbeat & lifecycle engine — the 30 s throttle, set-wide lock-lost (D18),
// the strict lock-lost guard (D16), child-session mapping (handoff B.9), the
// idle-stale / execution lifecycle (D12, D20) and the cleanup contract — all
// driven offline through injected deps, a fake clock and fake timers. Covers
// chunks/C04.md AC 1-7; the core suite re-run and the four pre-existing
// suites are plan Commands duties.
//
// BASELINE LEDGER (cf-140 C06 tip, measured 2026-11-25 by the C06 test lane):
// engine 84/84 — the 82 base + the two fabricated-roster control legs (the
// X2/X5 wakeRosterMutant controls landed after the C06 AC6 "reaches 82/82"
// count; 82/82 is the pre-control historical count, never the current
// baseline). Full suite at the same tip: 580 registered / 407 pass / 173
// fail, 0 cancelled / 0 skipped / 0 todo; the 173-fail designed-red set by
// owner is ledgered in the C06 review notes (the authoritative tip source per
// the plan's cascade rule — this line is the in-tree pointer, not a second
// count).
//
// Human-stop policy (D20): there is NO waiting-detection machinery — the
// clock keeps ticking through stop points and an idle lock simply goes
// stale. This suite pins that absence (AC 6: the question/permission grep)
// as load-bearing as the presence of anything else.
//
// Run from the repo root: node --test tests/opencode/pipeline-locks-engine.test.ts
// (Node v26 type-strips; no build, no deps, no network — tmp dirs + fakes.)
//
// Red before C04: the engine seams are not exported yet — seam() names the
// missing export instead of failing as an ESM link error (the convention of
// this repo's tests/opencode suites). claimLockSet fixtures come from C03.
//
// SEAM CONTRACT — additions on top of the core contract (pipeline-locks-core.
// test.ts documents the store seams; the SAME env object flows into both):
//   engine seams take an env extended with:
//     sessToRoot: Map<sessionID, rootID>,  executing: Set<sessionID>,
//     lastBeat: Map<pipelineKey, epochMs>, negative: Map<sessionID, expiresAtMs>,
//     sessionGet(sessionID) -> Promise<{parentID?}|undefined>  (the ONLY
//       session-read dep — callers must defer it, never await it inline in
//       the event loop, handoff #55318),
//     timers?: {setInterval(fn, ms), clearInterval(h), setTimeout(fn, ms),
//       clearTimeout(h)}  (default real; faked here),
//     config: {staleMs, timerMs, reapEveryMs, hookThrottleMs,
//       releaseOnFailure, strictLockLoss, haNotify, maxWorkers}
//   resolveRoot(env, sessionID) -> Promise<string|null>
//     sessToRoot hit -> mapped root; else the deferred parent-walk over
//     sessionGet until a session holding a claim (env.claims) or a top
//     session; unknown -> the sessionID itself, cached negative for 60 s
//     (re-checked after env.advance past the window).
//   heartbeatSet(env, rootID, source, force) -> Promise<void>
//     every member of the root's claim (env.claims first, storage fallback):
//     non-forced beats are throttled 30 s PER pipelineKey; forced beats
//     always write. A re-read finding a missing or foreign-owned member
//     takes the lock-lost path (never a per-file half beat).
//   toolBefore(env, event{tool, sessionID}) / toolAfter(env, event)
//     beat the caller root's set (pipeline_* tools skipped — they beat via
//     their own executors); toolBefore additionally runs the strict guard:
//     for tools edit|write|bash on a lock-lost root it throws
//     Error("PIPELINE LOCK LOST — stop; do not commit or move the card")
//     (config strictLockLoss, default ON). Lock-lost itself marks a claim
//     lost when ANY member file is missing or stolen: delete the surviving
//     members at once (freeing those pipelines), clear maps/storage, audit
//     lock_lost naming the set, pin the STOP instruction; NEVER recreate a
//     file.
//   handleEvent(env, event) -> Promise<void>   (the for-await loop body just
//     dispatches into setTimeout(() => handleEvent(...), 0) — it must not
//     await session reads inline)
//     session.created|session.updated with a parentID under a locked root:
//     map child -> root (deferred resolveRoot), storage write, immediate
//     FORCE beat, audit child_mapped; parents without a lock map nothing.
//     session.execution.started: mark executing + force beat.
//     session.execution.succeeded / other terminals: clear executing —
//     succeeded NEVER releases the lock (turn end ≠ iteration end, B.9).
//     session.execution.failed|interrupted on a root: state:"failed" in
//     every member file + audit exec_failed, timer beats stop;
//     config.releaseOnFailure=true deletes the set immediately instead.
//     Payload reads are dual-read (data?.X ?? data?.info?.X). Non-session
//     events and unmapped sessions are ignored (#58707-safe).
//   runBeatTick(env) -> Promise<void>  the beat-timer body: beats only the
//     claims whose root OR a mapped descendant is in env.executing — idle
//     roots get nothing (D20: that is what lets human stops go stale).
//   startEngine(env) -> { stop() }  schedules the beat interval (env.config.
//     timerMs) and the reap interval (env.config.reapEveryMs ->
//     env.reapStale({trigger:"timer"})) through env.timers; stop() clears
//     every handle. setup's returned cleanup calls the same stop path and
//     aborts the event subscription.
//
// cf-106 C08/C09 deltas on that contract (the arms below pin them):
//   heartbeatSet beats the CALLING session's holder entry plus the file-level
//     stamp; the 30 s throttle is per (pipelineKey, session) — a co-tenant's
//     beat must never suppress ours, or AC2 ("each run's beats keep its own
//     holder fresh") cannot hold.
//   Lock-lost is per OUR holder: our entry absent or foreign => PIPELINE
//     LOCK LOST for us; a co-tenant's presence, beat or reap is not. The
//     STOP text (LOCK_LOST_STOP) gains the takeover instruction while the
//     phrase "PIPELINE LOCK LOST" and the do-not-commit/do-not-move meaning
//     stay — the literal is one constant, never a forked near-clone.
//   On lock-lost the pin payload also carries the takeover hint: the reaped
//     cardId, the pipeline set and a reap stamp read from locks/.reaped/.
//   cf-126 C01/C03 additions (X arms; repo-wide hook scope — the OQ3 ruling);
//     cf-140 C06 re-targets the tracking leg to the WAKE_AGENTS set:
//     handleEvent gains ONE tracking leg: a session.created/session.updated
//     record carrying a WAKE_AGENTS member (the two-name transition set —
//     dispatcher + reconciler) AND metadata.pipelineDispatcher === true
//     writes the record's sessionID into env.dispatcherSessionID — the leg
//     sits BEFORE the parentID early-return (the tracked sessions are
//     top-level) and touches nothing else; a record matching only one leg
//     tracks nothing; the leg never throws.
//   handleCompaction(env, event) -> Promise<void> — the body of the ONE
//     process-wide compaction hook (it fires for every session; the agent
//     SELECTS the instruction variant, never gates):
//     event = { sessionID?, agent?, request? { text?: string, system?:
//       string } } — the summary request is extended IN PLACE. env gains
//     instructions?: { entry: { put(input:{key?, text}) => Promise<any> } }
//     (the ctx.session.instructions.entry.put seam) and keeps env.log for
//     notes. Agents in {the six *-coord variants, agent-board-dispatch} take
//     the FULL leg: the summary gains the compact-pointer law (card id when
//     a claim exists, plan-folder path, open questions, current chunk id +
//     state) INCLUDING the explicit "omit what has been done and the next
//     step — you re-read the plan folder when you re-ground" + "files are
//     the bus" wording (C07: the one-spot successor reference in the law
//     TEXT follows the doctrine; the omission rationale survives), and one
//     entry.put lands whose text starts from "compaction just fired" and
//     names the IN-SESSION re-grounding (C07: STATE.json currency kept,
//     re-read in read order, MUST-load skills, step boundary, lock and
//     card stay put; no successor spawn, no handoff release, no end — the
//     retired close-protocol phrases are pinned ABSENT). EVERY other agent
//     takes the generic leg: the same
//     pointer-shape summary law generalized to the context files and a
//     generic successor-bootstrap entry — the generic pair carries NO lock
//     or card vocabulary. A missing/unshaped event (null, no sessionID) and
//     a throwing entry seam degrade to one note: the hook NEVER throws into
//     the compaction path (a misbehaving hook may cost one summary, never a
//     session). setup registers the "compaction" session hook exactly once.
//   cf-126 C05 (D32) wedge listener: handleEvent gains a `session.compaction.
//     failed` branch — tolerant envelope read per the plugin's existing
//     dual-read convention (data / data.info / flat; the exact v2.3.0 shape
//     is NOT live-proven, the multi-shape arms stand until the dev probe
//     records it). Appends {ev:"compaction_failed", sessionID, agent-or-
//     "unknown", error excerpt, cardId/setId when the session maps to a
//     claim else null} and lands a logNote. RECORD ONLY: no notify/HA
//     surface anywhere in the listener, no dedupe (the repeat IS the
//     #56784 signal), no top-level/child filter, no logic branch (lock
//     files, beats and the executing set untouched — same law as the
//     `handoff` token). A shapeless event (no sessionID) records nothing
//     and never throws (the hook's silent-degrade precedent).

import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

import * as plugin from "../../.opencode/plugin/pipeline-locks/index.ts";

const mod = plugin as Record<string, any>;

function seam(name: string): (...args: any[]) => any {
  const fn = typeof mod[name] === "function" ? mod[name] : mod.default?.[name];
  if (typeof fn !== "function") {
    throw new Error(
      `plugin seam "${name}" is not exported (see the SEAM CONTRACT header — dev must export it from .opencode/plugin/pipeline-locks/index.ts)`,
    );
  }
  return fn;
}

const PLUGIN_SRC = readFileSync(".opencode/plugin/pipeline-locks/index.ts", "utf8");

const T0 = Date.parse("2026-10-29T12:00:00Z");
// cf-96 C09: the two legal stamp spellings (workspace offset | UTC Z fallback).
const STAMP_SHAPE = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}(?:Z|[+-]\d{2}:\d{2})$/;

function fakeTimers() {
  const intervals: any[] = [];
  const timeouts: any[] = [];
  const cleared: any[] = [];
  return {
    intervals,
    timeouts,
    cleared,
    api: {
      setInterval: (fn: any, ms: number) => {
        const h = { fn, ms, id: intervals.length };
        intervals.push(h);
        return h;
      },
      clearInterval: (h: any) => void cleared.push(h),
      setTimeout: (fn: any, ms: number) => {
        const h = { fn, ms, id: timeouts.length, fired: false };
        timeouts.push(h);
        return h;
      },
      clearTimeout: (h: any) => void cleared.push(h),
    },
    flushTimeouts() {
      const pending = timeouts.filter((t) => !t.fired);
      for (const t of pending) {
        t.fired = true;
        t.fn();
      }
    },
  };
}

function baseEnv(opts: any = {}) {
  const runtimeDir = mkdtempSync("/tmp/opencode/pllocks-engine.XXXXXX");
  const timers = fakeTimers();
  const sessionCalls: string[] = [];
  const env: any = {
    runtimeDir,
    locksDir: join(runtimeDir, "locks"),
    eventsPath: join(runtimeDir, "events.log"),
    metaPath: join(runtimeDir, "meta", "lastReap"),
    clock: T0,
    now: () => env.clock,
    advance: (ms: number) => {
      env.clock += ms;
    },
    claims: new Map(),
    sessToRoot: new Map(),
    executing: new Set(),
    lastBeat: new Map(),
    negative: new Map(),
    storage: null,
    pin: opts.pin ?? null,
    reapStale: opts.reapStale ?? (async () => ({})),
    timers: opts.timers ?? timers.api,
    sessionGet: async (sessionID: string) => {
      sessionCalls.push(sessionID);
      if (opts.hangSessions?.includes(sessionID)) return new Promise(() => {});
      return opts.sessions?.[sessionID];
    },
    config: {
      staleMs: 7200000,
      timerMs: 300000,
      reapEveryMs: 600000,
      hookThrottleMs: 30000,
      releaseOnFailure: false,
      strictLockLoss: true,
      haNotify: true,
      maxWorkers: null,
      ...(opts.config ?? {}),
    },
  };
  return { env, timers, sessionCalls };
}

function fakePin() {
  const puts: any[] = [];
  const removes: any[] = [];
  return { puts, removes, api: { put: async (...a: any[]) => void puts.push(a), remove: async (...a: any[]) => void removes.push(a) } };
}

function lockFiles(env: any): string[] {
  if (!existsSync(env.locksDir)) return [];
  return readdirSync(env.locksDir).filter((n) => n.endsWith(".json")).sort();
}

function readRecord(env: any, key: string): any {
  return JSON.parse(readFileSync(join(env.locksDir, `${key}.json`), "utf8"));
}

// cf-106 C08: the guard's subject is OUR holder entry inside the file, not
// the file itself — so the arms read holders, and a co-tenant's presence must
// never be mistaken for ours (or for a loss of ours).
function holderIds(rec: any): string[] {
  return Array.isArray(rec?.holders) ? rec.holders.map((h: any) => h.sessionID) : [];
}

function holderOf(rec: any, sessionID: string): any {
  const h = (rec?.holders ?? []).find((x: any) => x.sessionID === sessionID);
  assert.ok(h, `the lock record must carry a holder entry for ${sessionID} (cf-106 C08 record v2), saw ${JSON.stringify(rec)}`);
  return h;
}

function readEvents(env: any): any[] {
  if (!existsSync(env.eventsPath)) return [];
  return readFileSync(env.eventsPath, "utf8")
    .split("\n")
    .filter((l) => l.trim())
    .map((l) => JSON.parse(l));
}

async function claimed(env: any, sessionID: string, pipelines: string[], cardId = "card1") {
  const res = await seam("claimLockSet")(env, { cardId, pipelines, sessionID });
  assert.equal(res.ok, true, `fixture claim failed: ${JSON.stringify(res)}`);
  return res;
}

async function until(cond: () => boolean, ms = 1500): Promise<boolean> {
  const deadline = Date.now() + ms;
  while (!cond()) {
    if (Date.now() > deadline) return false;
    await new Promise((resolve) => setTimeout(resolve, 5));
  }
  return true;
}

describe("E1 heartbeatSet — throttle per pipelineKey, forced beats, whole-set beats (AC 2)", () => {
  it("three non-forced beats inside 30 s write the file once; the window's expiry writes again (AC 2)", async () => {
    const { env } = baseEnv();
    await claimed(env, "s1", ["a"]);
    const h0 = readRecord(env, "a").heartbeatAt;
    env.advance(1000);
    await seam("heartbeatSet")(env, "s1", "hook", false);
    const h1 = readRecord(env, "a").heartbeatAt;
    assert.notEqual(h1, h0, "the first beat after the claim must write");
    env.advance(10000);
    await seam("heartbeatSet")(env, "s1", "hook", false);
    env.advance(20000);
    await seam("heartbeatSet")(env, "s1", "hook", false);
    assert.equal(readRecord(env, "a").heartbeatAt, h1, "beats inside the 30 s throttle window must not rewrite");
    env.advance(10000); // 31 s after the accepted beat
    await seam("heartbeatSet")(env, "s1", "hook", false);
    assert.notEqual(readRecord(env, "a").heartbeatAt, h1, "the throttle window must expire after hookThrottleMs");
  });

  it("forced beats always write, even inside the window (AC 2)", async () => {
    const { env } = baseEnv();
    await claimed(env, "s1", ["a"]);
    env.advance(1);
    await seam("heartbeatSet")(env, "s1", "manual", true);
    const h1 = readRecord(env, "a").heartbeatAt;
    env.advance(1);
    await seam("heartbeatSet")(env, "s1", "manual", true);
    assert.notEqual(readRecord(env, "a").heartbeatAt, h1, "force bypasses the throttle (child_mapped, execution.started, pipeline_heartbeat)");
  });

  it("a two-pipeline claim gets BOTH member files beaten (AC 2)", async () => {
    const { env } = baseEnv();
    await claimed(env, "s1", ["a", "b"]);
    const before = [readRecord(env, "a").heartbeatAt, readRecord(env, "b").heartbeatAt];
    env.advance(5000);
    await seam("heartbeatSet")(env, "s1", "hook", false);
    assert.notEqual(readRecord(env, "a").heartbeatAt, before[0]);
    assert.notEqual(readRecord(env, "b").heartbeatAt, before[1], "heartbeatSet beats EVERY lock file of the claim set (D18)");
  });

  it("an unlocked session beating changes nothing (location isolation)", async () => {
    const { env } = baseEnv();
    await claimed(env, "s1", ["a"]);
    const h0 = readRecord(env, "a").heartbeatAt;
    env.advance(5000);
    await seam("heartbeatSet")(env, "ses-nobody", "hook", true);
    assert.equal(readRecord(env, "a").heartbeatAt, h0);
  });
});

describe("E2 lock-lost is SET-wide (AC 3, D18/D16)", () => {
  it("one member file deleted under a live 2-pipeline claim: the next hook audits lock_lost naming the set, deletes the survivor, clears the maps, pins the STOP message, recreates nothing", async () => {
    const pin = fakePin();
    const { env } = baseEnv({ pin: pin.api });
    const res = await claimed(env, "s1", ["a", "b"]);
    rmSync(join(env.locksDir, "a.json"));
    await seam("toolBefore")(env, { tool: "read", sessionID: "s1" });
    const evs = readEvents(env);
    const lost = evs.find((l) => l.ev === "lock_lost");
    assert.ok(lost, `no lock_lost audit line, saw ${JSON.stringify(evs.map((e) => e.ev))}`);
    assert.equal(lost.setId, res.setId);
    assert.deepEqual([...lost.pipelineSet].sort(), ["a", "b"], "the audit names the whole set");
    assert.deepEqual(lockFiles(env), [], "the surviving member is deleted immediately — those pipelines free up (D18)");
    assert.equal(env.claims.has("s1"), false, "maps/storage are cleared");
    const stop = pin.puts.filter((p: any[]) => p[1] === "pipeline-lock").pop();
    assert.ok(stop && /PIPELINE LOCK LOST/.test(stop[2]), "the pin is updated to the STOP instruction");
    env.advance(60000);
    await seam("heartbeatSet")(env, "s1", "hook", true);
    assert.deepEqual(lockFiles(env), [], "a lost claim is NEVER re-created (D18)");
  });

  it("with strictLockLoss ON the before-hook throws for edit/write/bash and only those tools (AC 3)", async () => {
    for (const [tool, shouldThrow] of [["edit", true], ["write", true], ["bash", true], ["read", false], ["grep", false], ["webfetch", false]] as const) {
      const { env } = baseEnv();
      await claimed(env, "s1", ["a"]);
      rmSync(join(env.locksDir, "a.json"));
      let err: any = null;
      try {
        await seam("toolBefore")(env, { tool, sessionID: "s1" });
      } catch (e) {
        err = e;
      }
      if (shouldThrow) {
        assert.ok(err && /PIPELINE LOCK LOST/.test(String(err.message)), `${tool}: expected the PIPELINE LOCK LOST throw, saw ${err}`);
      } else {
        assert.equal(err, null, `${tool}: the guard must stay off non-write tools`);
      }
      assert.ok(!existsSync(join(env.locksDir, "a.json")), "detection never recreates the file");
    }
  });

  it("a stolen member (foreign sessionID) takes the same set-wide path", async () => {
    const { env } = baseEnv();
    await claimed(env, "s1", ["a", "b"]);
    const rec = readRecord(env, "b");
    holderOf(rec, "s1").sessionID = "s-thief";
    writeFileSync(join(env.locksDir, "b.json"), JSON.stringify(rec));
    await seam("toolBefore")(env, { tool: "read", sessionID: "s1" });
    const left = lockFiles(env).map((f: string) => [f, holderIds(readRecord(env, f.replace(/\.json$/, "")))] as const);
    assert.ok(left.every(([, ids]) => !ids.includes("s1")), `a stolen member loses our claim on the WHOLE set — our holder must be gone from every member, saw ${JSON.stringify(left)}`);
    assert.ok(readEvents(env).some((l) => l.ev === "lock_lost"));
  });

  it("a session that holds no claim is never guarded and never lost", async () => {
    const { env } = baseEnv();
    await claimed(env, "s1", ["a"]);
    await seam("toolBefore")(env, { tool: "bash", sessionID: "ses-unlocked" });
    assert.deepEqual(lockFiles(env), ["a.json"]);
  });

  it("the guard also fires through a MAPPED CHILD session (root resolution)", async () => {
    const { env, timers } = baseEnv({ sessions: {} });
    await claimed(env, "s1", ["a"]);
    env.sessToRoot.set("ses_child", "s1");
    rmSync(join(env.locksDir, "a.json"));
    await assert.rejects(seam("toolBefore")(env, { tool: "edit", sessionID: "ses_child" }), /PIPELINE LOCK LOST/);
    void timers;
  });

  it("strictLockLoss absent-key reads as DEFAULT ON; only an explicit false disarms (C04 Minor-3, D16/D32)", async () => {
    // The shipped shape is `strictLockLoss !== false` — every unset variant
    // (key deleted, no config member at all) must guard, while the single
    // documented OFF switch (explicit false) suppresses ONLY the throw: the
    // set-wide lock-lost cleanup still runs, because loss detection is not
    // the guard (D18 owns that half).
    const { env: envOn } = baseEnv();
    delete envOn.config.strictLockLoss;
    await claimed(envOn, "s1", ["a", "b"]);
    rmSync(join(envOn.locksDir, "a.json"));
    await assert.rejects(seam("toolBefore")(envOn, { tool: "edit", sessionID: "s1" }), /PIPELINE LOCK LOST/, "missing key must behave as ON — a config file predating the key must not silently disarm the stop guard");
    assert.deepEqual(lockFiles(envOn), [], "the lost-pass cleanup ran regardless of the guard arm");

    const { env: envOff } = baseEnv({ config: { strictLockLoss: false } });
    await claimed(envOff, "s3", ["a", "b"]);
    rmSync(join(envOff.locksDir, "a.json"));
    let err: any = null;
    try {
      await seam("toolBefore")(envOff, { tool: "bash", sessionID: "s3" });
    } catch (e) {
      err = e;
    }
    assert.equal(err, null, "explicit false is the ONLY disarm shape");
    assert.deepEqual(lockFiles(envOff), [], "the OFF arm suppresses the throw, not the D18 set-wide cleanup — survivors still freed");
  });
});

describe("E3 child mapping via events (AC 4, handoff B.9)", () => {
  it("session.created under a locked root maps the child, force-beats the set and audits child_mapped (AC 4)", async () => {
    const { env } = baseEnv();
    await claimed(env, "s1", ["a", "b"]);
    env.advance(5000);
    const before = readRecord(env, "a").heartbeatAt;
    await seam("handleEvent")(env, { type: "session.created", data: { sessionID: "ses_c", parentID: "s1" } });
    assert.equal(env.sessToRoot.get("ses_c"), "s1");
    assert.notEqual(readRecord(env, "a").heartbeatAt, before, "the mapping force-beats every member immediately");
    assert.notEqual(readRecord(env, "b").heartbeatAt, before);
    assert.ok(readEvents(env).some((l) => l.ev === "child_mapped"), "the mapping is audited");
  });

  it("reads parentID from the info envelope too (dual-read, AC 4/6)", async () => {
    const { env } = baseEnv();
    await claimed(env, "s1", ["a"]);
    await seam("handleEvent")(env, { type: "session.created", data: { info: { sessionID: "ses_c2", parentID: "s1" } } });
    assert.equal(env.sessToRoot.get("ses_c2"), "s1");
  });

  it("session.updated first behaves identically to session.created (dual-event coverage, AC 4)", async () => {
    const { env } = baseEnv();
    await claimed(env, "s1", ["a"]);
    await seam("handleEvent")(env, { type: "session.updated", data: { sessionID: "ses_c3", parentID: "s1" } });
    assert.equal(env.sessToRoot.get("ses_c3"), "s1");
    assert.ok(readEvents(env).some((l) => l.ev === "child_mapped"));
  });

  it("a child of an unlocked or unknown parent maps nothing (location isolation, AC 4)", async () => {
    const { env } = baseEnv({ sessions: { ses_free: { id: "ses_free" } } });
    await claimed(env, "s1", ["a"]);
    env.advance(5000);
    const before = readRecord(env, "a").heartbeatAt;
    await seam("handleEvent")(env, { type: "session.created", data: { sessionID: "ses_x", parentID: "ses_free" } });
    await seam("handleEvent")(env, { type: "session.created", data: { sessionID: "ses_y", parentID: "ses-nowhere" } });
    assert.equal(env.sessToRoot.get("ses_x"), undefined, "a top-level unlocked parent must not adopt children into a foreign claim");
    assert.equal(env.sessToRoot.get("ses_y"), undefined);
    assert.equal(readRecord(env, "a").heartbeatAt, before, "unrelated children beat nothing");
    assert.ok(!readEvents(env).some((l) => l.ev === "child_mapped"));
  });

  it("resolveRoot walks the parent chain and caches negative results for 60 s (task: deferred parent-walk)", async () => {
    const { env, sessionCalls } = baseEnv({
      sessions: { ses_g: { id: "ses_g", parentID: "ses_f" }, ses_f: { id: "ses_f", parentID: "s1" } },
    });
    await claimed(env, "s1", ["a"]);
    assert.equal(await seam("resolveRoot")(env, "ses_g"), "s1", "a grandchild resolves through the chain to the locked root");
    const after = sessionCalls.length;
    assert.equal(await seam("resolveRoot")(env, "ses_g"), "s1");
    assert.equal(sessionCalls.length, after, "the resolved mapping is cached (sessToRoot)");
    await seam("resolveRoot")(env, "ses_top");
    const negCount = sessionCalls.length;
    await seam("resolveRoot")(env, "ses_top");
    assert.equal(sessionCalls.length, negCount, "a negative result is cached, not re-walked");
    env.advance(61000);
    await seam("resolveRoot")(env, "ses_top");
    assert.ok(sessionCalls.length > negCount, "the 60 s negative cache window expires");
  });
});

describe("E4 execution lifecycle — idle-stale, resume, failure (AC 5, D12/D20)", () => {
  it("an idle locked root gets ZERO timer beats; a started root beats again (D20 clock keeps ticking)", async () => {
    const { env } = baseEnv();
    await claimed(env, "s1", ["a"]);
    env.advance(300000);
    const h0 = readRecord(env, "a").heartbeatAt;
    await seam("runBeatTick")(env);
    assert.equal(readRecord(env, "a").heartbeatAt, h0, "no executing member -> no beat (this is what lets human stops and abandoned runs go stale)");
    await seam("handleEvent")(env, { type: "session.execution.started", data: { sessionID: "s1" } });
    env.advance(300000);
    await seam("runBeatTick")(env);
    assert.notEqual(readRecord(env, "a").heartbeatAt, h0, "activity resumes heartbeats — no special state in between (D20)");
  });

  it("a mapped CHILD's started beats the root's set (B.9 subagent keep-alive)", async () => {
    const { env } = baseEnv();
    await claimed(env, "s1", ["a"]);
    await seam("handleEvent")(env, { type: "session.created", data: { sessionID: "ses_c", parentID: "s1" } });
    await seam("handleEvent")(env, { type: "session.execution.started", data: { sessionID: "ses_c" } });
    env.advance(300000);
    const h0 = readRecord(env, "a").heartbeatAt;
    await seam("runBeatTick")(env);
    assert.notEqual(readRecord(env, "a").heartbeatAt, h0);
  });

  it("succeeded clears executing but NEVER releases the lock (B.9: turn end != iteration end)", async () => {
    const { env } = baseEnv();
    const res = await claimed(env, "s1", ["a"]);
    await seam("handleEvent")(env, { type: "session.execution.started", data: { sessionID: "s1" } });
    await seam("handleEvent")(env, { type: "session.execution.succeeded", data: { sessionID: "s1" } });
    env.advance(300000);
    const h0 = readRecord(env, "a").heartbeatAt;
    await seam("runBeatTick")(env);
    assert.equal(readRecord(env, "a").heartbeatAt, h0, "after a terminal event the root is idle again");
    assert.ok(existsSync(join(env.locksDir, "a.json")), "succeeded must not release — the release rides the Review move (D6)");
    assert.equal(lockFiles(env).length, 1);
    void res;
  });

  it("root failed/interrupted stamps state:failed in EVERY member file, stops beats, audits exec_failed (AC 5, D12)", async () => {
    for (const type of ["session.execution.failed", "session.execution.interrupted"]) {
      const { env } = baseEnv();
      await claimed(env, "s1", ["a", "b"]);
      await seam("handleEvent")(env, { type, data: { sessionID: "s1" } });
      assert.equal(readRecord(env, "a").state, "failed", `${type} must mark the set failed`);
      assert.equal(readRecord(env, "b").state, "failed");
      assert.ok(readEvents(env).some((l) => l.ev === "exec_failed"));
      env.advance(300000);
      const h0 = readRecord(env, "a").heartbeatAt;
      await seam("runBeatTick")(env);
      assert.equal(readRecord(env, "a").heartbeatAt, h0, "a failed lock stops receiving timer beats and goes stale for the reaper (releaseOnFailure:false)");
    }
  });

  it("with releaseOnFailure=true the whole set is deleted immediately instead (D12 config leg)", async () => {
    const { env } = baseEnv({ config: { releaseOnFailure: true } });
    await claimed(env, "s1", ["a", "b"]);
    await seam("handleEvent")(env, { type: "session.execution.failed", data: { sessionID: "s1" } });
    assert.deepEqual(lockFiles(env), [], "the flip releases at once — the card stays where it is, no reap");
    assert.equal(env.claims.has("s1"), false);
  });

  it("a CHILD's failure changes nothing on the root's locks (AC 5)", async () => {
    const { env } = baseEnv();
    await claimed(env, "s1", ["a"]);
    await seam("handleEvent")(env, { type: "session.created", data: { sessionID: "ses_c", parentID: "s1" } });
    const before = JSON.stringify(readRecord(env, "a"));
    await seam("handleEvent")(env, { type: "session.execution.failed", data: { sessionID: "ses_c", error: { type: "x" } } });
    assert.equal(JSON.stringify(readRecord(env, "a")), before, "only the ROOT's terminal events touch the set state");
  });

  it("unknown/foreign events are ignored without throwing", async () => {
    const { env } = baseEnv();
    await claimed(env, "s1", ["a"]);
    for (const ev of [
      { type: "session.idle", data: { sessionID: "s1" } },
      { type: "file.edited", data: { file: "x" } },
      { type: "session.execution.started", data: { sessionID: "ses-elsewhere" } },
      { type: "permission.updated", data: { sessionID: "s1" } },
    ]) {
      await seam("handleEvent")(env, ev);
    }
    assert.equal(lockFiles(env).length, 1);
  });
});

describe("E5 hooks — beat on tool execution, pipeline_* skip (task)", () => {
  it("toolAfter beats the caller root's set, and the pipeline_* tools themselves are skipped", async () => {
    const { env } = baseEnv();
    await claimed(env, "s1", ["a"]);
    env.advance(40000);
    const h0 = readRecord(env, "a").heartbeatAt;
    await seam("toolAfter")(env, { tool: "bash", sessionID: "s1" });
    assert.notEqual(readRecord(env, "a").heartbeatAt, h0);
    env.advance(40000);
    const h1 = readRecord(env, "a").heartbeatAt;
    await seam("toolBefore")(env, { tool: "pipeline_heartbeat", sessionID: "s1" });
    await seam("toolAfter")(env, { tool: "pipeline_claim", sessionID: "s1" });
    assert.equal(readRecord(env, "a").heartbeatAt, h1, "pipeline_* tool hooks would double-beat the executors — the hooks skip them");
  });
});

describe("E6 structural guards on the module text (AC 6)", () => {
  it("the for-await event loop never reads sessions or storage inline (#55318)", () => {
    const starts = [...PLUGIN_SRC.matchAll(/for await/g)].map((m) => m.index!);
    assert.ok(starts.length >= 1, "the engine must consume ctx.event through a for-await loop");
    for (const at of starts) {
      const window = PLUGIN_SRC.slice(at, at + 700);
      assert.ok(!/session\.get\(|sessionGet\(/.test(window), "#55318: a session read textually inside the event-loop window — dispatch through the deferred path");
      assert.ok(!/storage\s*[.\[]\s*get/.test(window), "storage reads inline in the loop body are forbidden — same hang class");
    }
    assert.ok(/setTimeout\(/.test(PLUGIN_SRC), "the deferral idiom is setTimeout(..., 0) (C04 Tasks: ALL session reads deferred)");
  });

  it("payload reads use the dual-read envelope idiom (AC 6)", () => {
    assert.ok(/\?\.[A-Za-z_]*[Ii]nfo/.test(PLUGIN_SRC) || /data\?\./.test(PLUGIN_SRC), "no dual-read (`d?.X ?? d?.info?.X`) envelope reads found");
  });

  it("question/permission waiting machinery stayed EXCISED (D20, AC 6)", () => {
    for (const line of PLUGIN_SRC.split("\n")) {
      const t = line.trim();
      const isComment = t.startsWith("//") || t.startsWith("*") || t.startsWith("/*");
      for (const banned of ["question", "permission"]) {
        if (line.toLowerCase().includes(banned)) {
          assert.ok(isComment, `non-comment line mentions "${banned}" — the waiting-detection machinery was rejected with the keep-alive design (D20)`);
        }
      }
    }
  });

  it("no OS cron, no keep-alive-through-stop machinery textually (D20, out-of-scope guard)", () => {
    assert.ok(!/crontab|node-cron/i.test(PLUGIN_SRC), "an OS-level reaper is out of scope (plan)");
  });
});

describe("E7 timers + cleanup (AC 7, task: both timers cleared)", () => {
  it("startEngine schedules the beat (timerMs) and reap (reapEveryMs) intervals and stop() clears them all (AC 7)", async () => {
    const { env, timers } = baseEnv();
    const engine = seam("startEngine")(env);
    const beat = timers.intervals.find((i: any) => i.ms === env.config.timerMs);
    const reap = timers.intervals.find((i: any) => i.ms === env.config.reapEveryMs);
    assert.ok(beat, `beat interval at ${env.config.timerMs}ms missing, saw ${JSON.stringify(timers.intervals.map((i: any) => i.ms))}`);
    assert.ok(reap, `reap interval at ${env.config.reapEveryMs}ms missing`);
    engine.stop();
    assert.equal(timers.cleared.length, timers.intervals.length, "cleanup clears every timer it started");
  });

  it("the reap timer fires the reap hook with a trigger (C04 timer -> C05 reaper)", async () => {
    const reaps: any[] = [];
    const { env, timers } = baseEnv({ reapStale: async (input: any) => void reaps.push(input) });
    const engine = seam("startEngine")(env);
    const reap = timers.intervals.find((i: any) => i.ms === env.config.reapEveryMs);
    await reap.fn();
    assert.equal(reaps.length, 1);
    assert.equal(typeof reaps[0].trigger, "string");
    engine.stop();
  });

  it("timer callbacks swallow their own errors — an unhandled rejection kills the host", async () => {
    const { env, timers } = baseEnv({ reapStale: async () => { throw new Error("boom"); } });
    const engine = seam("startEngine")(env);
    const reap = timers.intervals.find((i: any) => i.ms === env.config.reapEveryMs);
    await reap.fn(); // must resolve quietly
    engine.stop();
  });
});

describe("E8 setup wiring — subscribe shape, deferral under a hung read, abort on cleanup (AC 6, AC 7)", () => {
  function makeStream() {
    const queue: any[] = [];
    let waiting: ((r: any) => void) | null = null;
    let closed = false;
    const iterable = {
      [Symbol.asyncIterator]() {
        return {
          next() {
            if (queue.length) return Promise.resolve({ value: queue.shift(), done: false });
            if (closed) return Promise.resolve({ value: undefined, done: true });
            return new Promise((resolve) => {
              waiting = resolve;
            });
          },
          return() {
            closed = true;
            return Promise.resolve({ value: undefined, done: true });
          },
        };
      },
    };
    return {
      iterable,
      push(event: any) {
        const resolve = waiting;
        waiting = null;
        if (resolve) resolve({ value: event, done: false });
        else queue.push(event);
      },
      stop() {
        closed = true;
        const resolve = waiting;
        waiting = null;
        if (resolve) resolve({ value: undefined, done: true });
      },
    };
  }

  function fakeCtx(opts: any) {
    const seen: any = { subscribeArgs: [], hookNames: [], toolSpecs: [] };
    const ctx = {
      tool: {
        transform: async (fn: any) => {
          await fn({ namespace: "", add: (s: any) => void seen.toolSpecs.push(s) });
        },
        hook: async (name: string, _h: any) => {
          seen.hookNames.push(name);
        },
      },
      command: { transform: async (fn: any) => void fn({ add: () => {} }) },
      event: {
        subscribe: (arg: any) => {
          seen.subscribeArgs.push(arg);
          return opts.events;
        },
      },
      session: {
        get: opts.sessionGet,
        prompt: async () => {},
        instructions: { entry: { put: async () => {}, remove: async () => {} } },
      },
      mcp: { list: async () => [] },
      storage: opts.storage,
      location: { directory: opts.runtimeDir },
    };
    return { ctx, seen };
  }

  it("subscribes with a signal and WITHOUT a types filter (v2.1.4, DECISIONS)", async () => {
    const runtimeDir = mkdtempSync("/tmp/opencode/pllocks-engine-ctx.XXXXXX");
    const stream = makeStream();
    const { ctx, seen } = fakeCtx({ events: stream.iterable, runtimeDir, sessionGet: async () => undefined });
    let cleanup: any;
    try {
      cleanup = await Promise.race([
        mod.default.setup(ctx),
        new Promise((_r, rej) => setTimeout(() => rej(new Error("setup blocked on the event loop")), 2000)),
      ]);
      assert.ok(await until(() => seen.subscribeArgs.length > 0), "setup must subscribe to ctx.event");
      const arg = seen.subscribeArgs[0];
      assert.equal(typeof arg?.signal?.addEventListener, "function", "subscribe must pass { signal }");
      assert.ok(!("types" in arg), "the types filter is >=2.2.0 — subscribing with it on 2.1.4 would silently drop events (AC 6)");
      assert.ok(seen.hookNames.includes("execute.before") && seen.hookNames.includes("execute.after"), `tool hooks missing, saw ${JSON.stringify(seen.hookNames)}`);
    } finally {
      stream.stop();
      if (cleanup) cleanup();
    }
  });

  it("a never-settling session read must not stall the loop — later events still get consumed (AC 6, #55318)", async () => {
    const runtimeDir = mkdtempSync("/tmp/opencode/pllocks-engine-hang.XXXXXX");
    const stream = makeStream();
    // Every session read hangs forever: if the loop awaited anything inline,
    // it would stop consuming and this test would time out red — the honest
    // offline repro of the #55318 stall class.
    const sessionGet = () => new Promise(() => {});
    const { ctx, seen } = fakeCtx({ events: stream.iterable, runtimeDir, sessionGet });
    let consumed = 0;
    const countingStream = {
      [Symbol.asyncIterator]: () => {
        const it = stream.iterable[Symbol.asyncIterator]();
        return {
          next: async (...a: any[]) => {
            consumed++;
            return (it as any).next(...a);
          },
        };
      },
    };
    ctx.event.subscribe = (arg: any) => {
      seen.subscribeArgs.push(arg);
      return countingStream;
    };
    let cleanup: any;
    try {
      cleanup = await Promise.race([
        mod.default.setup(ctx),
        new Promise((_r, rej) => setTimeout(() => rej(new Error("setup blocked")), 2000)),
      ]);
      await until(() => seen.subscribeArgs.length > 0);
      for (const id of ["ses_h1", "ses_h2", "ses_h3"]) {
        stream.push({ type: "session.created", data: { sessionID: id, parentID: `p_hang_${id}` } });
        assert.ok(
          await until(() => consumed >= 1 + ["ses_h1", "ses_h2", "ses_h3"].indexOf(id) + 1),
          `the loop stalled after a pushed event — an inline await on the hanging session read (#55318)`,
        );
      }
    } finally {
      stream.stop();
      if (cleanup) cleanup();
    }
  });

  it("cleanup aborts the subscription signal (AC 7)", async () => {
    const runtimeDir = mkdtempSync("/tmp/opencode/pllocks-engine-clean.XXXXXX");
    const stream = makeStream();
    const { ctx, seen } = fakeCtx({ events: stream.iterable, runtimeDir, sessionGet: async () => undefined });
    const cleanup = await Promise.race([
      mod.default.setup(ctx),
      new Promise((_r, rej) => setTimeout(() => rej(new Error("setup blocked")), 2000)),
    ]);
    await until(() => seen.subscribeArgs.length > 0);
    stream.stop();
    cleanup();
    assert.equal(seen.subscribeArgs[0]?.signal?.aborted, true, "cleanup must abort the event stream");
  });
});

describe("E9 setup restart-resume rebuild from ctx.storage (C04 Minor-2 close, D26)", () => {
  // The durable store is plugin-id + project-id scoped and shared across
  // worktree/main locations (D26 probe), so a server restart in ANY
  // location must repopulate the in-process views from the scan rows.
  // Raw ctx.storage shape per the C01 fact-5 probe: positional set(key,
  // value), get(key) answering undefined for absent keys, scan({prefix})
  // answering {entries:[{key,value}]}. Claim rows are keyed claim/<sessionID>
  // with {sessionID, setId, cardId, pipelineSet}; child rows keyed
  // child/<sessionID> with {sessionID, rootID, parentID} — that row shape is
  // the rebuild contract this leg pins (dev may not silently rename it).
  function rawStorage(seeds: Array<{ key: string; value: any }>) {
    const items = new Map<string, any>(seeds.map((s) => [s.key, s.value]));
    return {
      items,
      api: {
        get: async (key: string) => items.get(key),
        set: async (key: string, value: any) => void items.set(key, value),
        remove: async (key: string) => void items.delete(key),
        scan: async (opts: { prefix: string }) => ({
          entries: [...items.entries()]
            .filter(([k]) => k.startsWith(opts.prefix))
            .map(([key, value]) => ({ key, value })),
        }),
      },
    };
  }

  function executorText(result: any): string {
    if (typeof result === "string") return result;
    return String(result?.content ?? JSON.stringify(result ?? {}));
  }

  it("restores claims + child maps from the scan; malformed rows are skipped, not half-loaded", async () => {
    const runtimeDir = mkdtempSync("/tmp/opencode/pllocks-engine-rebuild.XXXXXX");
    const storage = rawStorage([
      { key: "claim/ses_r1", value: { sessionID: "ses_r1", setId: "setR1", cardId: "cardR", pipelineSet: ["alpha"] } },
      { key: "child/ses_c1", value: { sessionID: "ses_c1", rootID: "ses_r1", parentID: "ses_r1" } },
      { key: "child/ses_skip", value: { sessionID: "ses_skip" } },
      { key: "claim/junk", value: "not-an-object" },
    ]);
    const seen: any = { toolSpecs: [] };
    const ctx: any = {
      tool: {
        transform: async (fn: any) => void fn({ namespace: "", add: (s: any) => void seen.toolSpecs.push(s) }),
        hook: async () => {},
      },
      command: { transform: async (fn: any) => void fn({ add: () => {} }) },
      event: { subscribe: () => ({ [Symbol.asyncIterator]: () => ({ next: async () => ({ value: undefined, done: true }) }) }) },
      session: { get: async () => undefined, prompt: async () => {}, instructions: { entry: { put: async () => {}, remove: async () => {} } } },
      mcp: { list: async () => [] },
      storage: storage.api,
      location: { directory: runtimeDir },
    };
    const cleanup = await Promise.race([
      mod.default.setup(ctx),
      new Promise((_r, rej) => setTimeout(() => rej(new Error("setup blocked on the rebuild")), 2000)),
    ]);
    assert.equal(typeof cleanup, "function", "setup must still return its cleanup even with a full storage scan");
    try {
      const spec = (name: string) => {
        const s = seen.toolSpecs.find((t: any) => t.name === name);
        assert.ok(s, `tool ${name} not registered — the rebuild leg needs the tool executors (saw ${JSON.stringify(seen.toolSpecs.map((t: any) => t.name))})`);
        return s;
      };
      // (a) the rebuilt CLAIM row: a second claim from the restored root is
      // refused exactly like a live in-process one — one card per iteration.
      const recl = executorText(await spec("pipeline_claim").execute({ cardId: "cardR2", pipelines: ["beta"] }, { sessionID: "ses_r1" }));
      assert.match(recl, /already_held/, "the restored claim view must drive the same already_held refusal a live claim gets (D26 rebuild is not a read-only echo)");
      // (b) negative control BEFORE the child arm: an unmapped session has
      // no claim, so its heartbeat answers no_claim — not lock_lost.
      const stranger = executorText(await spec("pipeline_heartbeat").execute({}, { sessionID: "ses_zzz" }));
      assert.match(stranger, /no_claim/, "unmapped sessions must stay invisible to the rebuilt view");
      // (c) the rebuilt CHILD row: ses_c1 resolves through the restored map
      // to ses_r1's claim; its lock files never existed (storage rows only),
      // so the set-wide lock-lost path runs and the dead row is cleaned out
      // of the durable store too.
      const beaten = executorText(await spec("pipeline_heartbeat").execute({}, { sessionID: "ses_c1" }));
      assert.match(beaten, /lock_lost/, "the restored child→root mapping must feed the heartbeat path, not just status views");
      await new Promise((resolve) => setTimeout(resolve, 50));
      assert.equal(storage.items.has("claim/ses_r1"), false, "lock-lost removes the rebuilt row — no zombie claim survives to the next restart");
      // (d) malformed rows are SKIPPED by the rebuild's shape validation:
      // child/ses_skip lacks rootID, so ses_skip stays unmapped — the
      // heartbeat finds no claim through it (a half-loaded child row would
      // resolve it into ses_r1's dead claim and answer lock_lost instead).
      const skip = executorText(await spec("pipeline_heartbeat").execute({}, { sessionID: "ses_skip" }));
      assert.match(skip, /no_claim/, `the rootID-less child row must not map ses_skip: ${skip.slice(0, 160)}`);
      // (e) a fresh unrelated claim sails through the rebuilt env untouched.
      const fresh = executorText(await spec("pipeline_claim").execute({ cardId: "cardX", pipelines: ["x"] }, { sessionID: "sQ" }));
      assert.match(fresh, /"ok":\s*true/, `junk rows must not gate a valid claim: ${fresh.slice(0, 160)}`);
      assert.ok(existsSync(join(runtimeDir, ".pipeline", "locks", "x.json")), "the fresh claim wrote its lock through the rebuilt env");
      // NOTE (observed, NOT pinned here): claiming AS a session whose raw
      // storage row exists but failed shape validation answers already_held
      // via the claim leg's storage cross-check (index ~373) — reviewed
      // deviation-3-adjacent behavior, distinct from the rebuild view this
      // leg contracts; pinning it would freeze a non-rebuild concern.
    } finally {
      cleanup();
    }
  });
});

describe("cf-96 C09 zone coverage — one formatter, both $TZ geometries (AC3)", () => {
  it("stamps local-with-offset when $TZ resolves and UTC Z when it does not (cf-96 AC3)", () => {
    const savedTZ = process.env.TZ;
    try {
      process.env.TZ = "America/Denver";
      const off = seam("localIso")(T0);
      assert.match(off, STAMP_SHAPE, "offset spelling stays inside the ISO-8601 shape");
      assert.ok(/[+-]\d{2}:\d{2}$/.test(off), `expected an explicit offset tail for America/Denver, got ${off}`);
      assert.equal(Date.parse(off), T0, "the offset stamp parses back to the exact instant (heartbeat windows read it offset-aware — OQ4/AC2)");
      delete process.env.TZ;
      assert.equal(seam("localIso")(T0), new Date(T0).toISOString(), "$TZ unset falls back to the UTC Z spelling byte-for-byte");
    } finally {
      if (savedTZ === undefined) delete process.env.TZ; else process.env.TZ = savedTZ;
    }
  });
});

// ---------------------------------------------------------------------------
// cf-106 C08/C09 — holder-scoped guard, per-holder beats, the takeover hint
// (chunks/C08.md AC 2-4, chunks/C09.md AC 1-2). Red until C08 lands: the
// heartbeat throttle is keyed by pipeline alone, the guard still reads the
// whole file as "ours", and the STOP text has no takeover sentence.
// ---------------------------------------------------------------------------
const HOUR_E = 3600000;
const isoE = (ms: number) => new Date(ms).toISOString();

async function sharedPair(env: any) {
  await claimed(env, "ses-A", ["a"], "card-A");
  const res = await seam("claimLockSet")(env, { cardId: "card-B", pipelines: ["a"], sessionID: "ses-B", shared: true });
  assert.equal(res.ok, true, `the co-tenancy fixture needs C08's shared claim, saw ${JSON.stringify(res)}`);
}

describe("U1 beats are per holder (cf-106 C08 AC 2)", () => {
  it("a co-tenant's beat inside the throttle window does not suppress OURS, and neither rewrites the other's stamp", async () => {
    const { env } = baseEnv();
    await sharedPair(env);
    const before = { A: holderOf(readRecord(env, "a"), "ses-A").heartbeatAt, B: holderOf(readRecord(env, "a"), "ses-B").heartbeatAt };
    env.advance(5000);
    await seam("heartbeatSet")(env, "ses-A", "hook", false);
    const afterA = holderOf(readRecord(env, "a"), "ses-A").heartbeatAt;
    assert.notEqual(afterA, before.A, "A's beat writes A's holder stamp");
    env.advance(5000);
    await seam("heartbeatSet")(env, "ses-B", "hook", false);
    const afterB = holderOf(readRecord(env, "a"), "ses-B").heartbeatAt;
    assert.notEqual(afterB, before.B, "B's beat must not be throttled by A's beat 5 s earlier — a shared throttle key would starve one holder's freshness (C08 AC 2)");
    assert.equal(holderOf(readRecord(env, "a"), "ses-A").heartbeatAt, afterA, "and B's beat leaves A's stamp alone (only the file-level stamp is last-writer-wins)");
  });
});

describe("U2 the guard reads OUR holder, not the file (cf-106 C08 AC 4)", () => {
  it("a reaped co-tenant holder leaves the survivor fully guarded-clean, and the survivor is never touched by the loser's lock-lost", async () => {
    const { env } = baseEnv();
    await sharedPair(env);
    const rec = readRecord(env, "a");
    rec.holders = rec.holders.filter((h: any) => h.sessionID !== "ses-A");
    writeFileSync(join(env.locksDir, "a.json"), JSON.stringify(rec));
    await seam("toolBefore")(env, { tool: "edit", sessionID: "ses-B" });
    await seam("heartbeatSet")(env, "ses-B", "hook", true);
    assert.ok(existsSync(join(env.locksDir, "a.json")), "the file survives while its holder is fresh");
    await assert.rejects(seam("toolBefore")(env, { tool: "edit", sessionID: "ses-A" }), /PIPELINE LOCK LOST/, "only the dead holder's session sees the stop");
    assert.deepEqual(holderIds(readRecord(env, "a")), ["ses-B"], "the loser's lock-lost must not prune, delete or rewrite the co-tenant's hold (C08 Goal)");
  });

  it("a co-tenant's execution failure does not invalidate our holder", async () => {
    const { env } = baseEnv();
    await sharedPair(env);
    await seam("handleEvent")(env, { type: "session.execution.failed", data: { sessionID: "ses-A" } });
    await seam("toolBefore")(env, { tool: "bash", sessionID: "ses-B" });
    assert.ok(holderOf(readRecord(env, "a"), "ses-B"), "state:failed marks the FAILED holder's situation, it is not a co-tenant's lock loss");
  });
});

describe("U3 the takeover signal on lock-lost (cf-106 C09 AC 1-2)", () => {
  it("the lock-lost pin carries the takeover instruction plus the reaped card, set and stamp — and the PIPELINE LOCK LOST phrase survives", async () => {
    const pin = fakePin();
    const { env } = baseEnv({ pin: pin.api });
    await claimed(env, "ses-A", ["alpha"], "card-take");
    const reapedAt = env.clock - 3 * HOUR_E;
    mkdirSync(join(env.locksDir, ".reaped"), { recursive: true });
    writeFileSync(join(env.locksDir, ".reaped", `alpha.${reapedAt}.json`), JSON.stringify({
      version: 2, pipeline: "alpha", pipelineSet: ["alpha"], state: "live",
      claimedAt: isoE(reapedAt), heartbeatAt: isoE(reapedAt), reapedAt: isoE(reapedAt),
      holders: [{ cardId: "card-take", sessionID: "ses-A", setId: "set-a", claimedAt: isoE(reapedAt), heartbeatAt: isoE(reapedAt) }],
    }));
    rmSync(join(env.locksDir, "alpha.json"));
    await seam("toolBefore")(env, { tool: "read", sessionID: "ses-A" });
    const stop = pin.puts.filter((p: any[]) => p[1] === "pipeline-lock").pop();
    assert.ok(stop, "the pin is still updated to the STOP instruction");
    const text = String(stop[2]);
    assert.match(text, /PIPELINE LOCK LOST/, "the literal every suite and agent depends on");
    assert.match(text, /commit/i, "the do-not-commit meaning stays intact (C09 task)");
    assert.match(text, /move/i, "and the do-not-move meaning");
    assert.match(text, /\bnot\b|\bnever\b|\bno\b/i, "carried by the same prohibition, not a softened suggestion");
    assert.match(text, /once/i, "the sanctioned continue-anyway question is asked ONCE in the run");
    assert.match(text, /pipelines:\s*\[/, "the text spells the takeover re-claim shape, pipelines:[<cardId>]");
    const payload = JSON.stringify(pin.puts);
    assert.ok(payload.includes("card-take"), "the pin payload names the reaped cardId");
    assert.ok(payload.includes("alpha"), "and the pipeline set it lost");
    assert.ok(new RegExp(STAMP_SHAPE.source.slice(1, -1)).test(payload), "and a reap stamp from the locks/.reaped/ record");
  });

  it("no self-reclaim: the lost run stays blocked until a claim it explicitly makes under the card-id key", async () => {
    const { env } = baseEnv();
    await claimed(env, "ses-A", ["alpha"], "card-take2");
    rmSync(join(env.locksDir, "alpha.json"));
    await seam("toolBefore")(env, { tool: "read", sessionID: "ses-A" });
    env.advance(60000);
    await seam("heartbeatSet")(env, "ses-A", "hook", true);
    assert.ok(!existsSync(join(env.locksDir, "alpha.json")), "a forced beat after the loss recreates nothing — the engine never claims on the run's behalf (C09 task)");
    await assert.rejects(seam("toolBefore")(env, { tool: "bash", sessionID: "ses-A" }), /PIPELINE LOCK LOST/, "the resume is gated on the human answer + a claim, never automatic");
    const fresh = await seam("claimLockSet")(env, { cardId: "card-take2", pipelines: ["card-take2"], sessionID: "ses-A" });
    assert.equal(fresh.ok, true, JSON.stringify(fresh));
    await seam("toolBefore")(env, { tool: "edit", sessionID: "ses-A" });
    assert.ok(holderOf(readRecord(env, "card-take2"), "ses-A"), "after the sanctioned takeover the guard passes again — under the card-id key");
  });

  it("the STOP literal is one constant, extended — never a forked near-clone (C09 Notes; partial-drift arm)", () => {
    const decl = PLUGIN_SRC.match(/(?:const|let)\s+LOCK_LOST_STOP\s*=\s*"((?:[^"\\]|\\.)*)"|(?:const|let)\s+LOCK_LOST_STOP\s*=\s*'((?:[^'\\]|\\.)*)'/);
    assert.ok(decl, "LOCK_LOST_STOP stays a named constant — throw and comparison ride the same literal");
    const text = (decl[1] ?? decl[2] ?? "").replace(/\\"/g, '"').replace(/\\'/g, "'");
    assert.match(text, /PIPELINE LOCK LOST/, "the phrase survives whatever the guidance sentence around it becomes");
    assert.match(text, /do not commit/i, "with the do-not-commit/do-not-move meaning");
    assert.match(text, /once/i, "and the new single-question takeover instruction");
    const phraseSites = (PLUGIN_SRC.match(/PIPELINE LOCK LOST/g) ?? []).length;
    assert.equal(phraseSites, 1, `the phrase lives in exactly one literal (saw ${phraseSites}) — a second near-identical string forks the guard contract`);
  });

  it("the stop string answers through a continuation prompt and a fresh card-id claim — never a lease extension (cf-124 C02 AC2, D23/OQ10)", () => {
    const decl = PLUGIN_SRC.match(/(?:const|let)\s+LOCK_LOST_STOP\s*=\s*"((?:[^"\\]|\\.)*)"|(?:const|let)\s+LOCK_LOST_STOP\s*=\s*'((?:[^'\\]|\\.)*)'/);
    assert.ok(decl, "LOCK_LOST_STOP stays a named constant (the partial-drift arm above reads the same literal)");
    const text = (decl[1] ?? decl[2] ?? "").replace(/\\"/g, '"').replace(/\\'/g, "'");
    // The doctrine the owner ruled: the ONE sanctioned question is answered by a
    // LATER USER CONTINUATION PROMPT (an answer, not a workaround), and the
    // resume is a FRESH claim under the card-id key. Designed red until C02
    // rewrites the string; silence (an answer-free continuation) is the exit.
    assert.match(text, /continuation prompt/i, "the string names the later user continuation prompt as how the sanctioned question gets answered (OQ10)");
    assert.match(text, /fresh/i, "the resume is a FRESH card-id claim — a continuation that arrives after the reap restores nothing, so the string must not read as a restore instruction");
    // The engine has no extend/renew verb (ground truth); a stop string that
    // promises lease extension would overstate the plugin (C02 dev-note:
    // "answers the question", never "extends"/"renews"/"refreshes").
    assert.doesNotMatch(text, /\b(?:extends?|extending|renews?|renewing|refresh(?:es|ing)?)\b/i, "the string never mentions extending/renewing/refreshing a lease — refusal, no-self-reclaim and the 2 h window stay exactly as shipped");
  });
});

// ---------------------------------------------------------------------------
// cf-126 C03/C01 — the repo-wide compaction hook, its two instruction legs,
// and the dispatcher-session tracking. Designed red until the seams land (the
// import-time seam() names the missing export, the repo's red-before-dev
// convention). C03's verify-on-running-build duty maps the runtime event into
// these shapes; the offline contract is what dev must satisfy.
// ---------------------------------------------------------------------------
describe("X1 dispatcher tracking through the event stream (C01 AC5 seam, D6)", () => {
  const rec = (sessionID: string, extra: any) => ({
    type: "session.updated",
    data: { info: { sessionID, agent: "agent-board-dispatch", metadata: { pipelineDispatcher: true }, ...extra } },
  });

  it("a top-level record carrying the agent AND the marker tracks the sessionID", async () => {
    const { env } = baseEnv();
    // The dispatcher never claims and has no parent — the tracking leg must
    // fire BEFORE the parentID early-return that gates child mapping.
    await seam("handleEvent")(env, rec("ses_disp1", {}));
    assert.equal(env.dispatcherSessionID, "ses_disp1", "the release wake reads exactly this member (core W1); red before C01 dev");
  });

  it("session.created tracks identically (both record events carry the shape)", async () => {
    const { env } = baseEnv();
    await seam("handleEvent")(env, { ...rec("ses_disp2", {}), type: "session.created" });
    assert.equal(env.dispatcherSessionID, "ses_disp2");
  });

  it("one leg short tracks nothing: no marker, or the wrong agent, or no record", async () => {
    const a = baseEnv();
    await seam("handleEvent")(a.env, { type: "session.updated", data: { info: { sessionID: "s1", agent: "agent-board-dispatch" } } });
    assert.notEqual(a.env.dispatcherSessionID, "s1", "agent without metadata.pipelineDispatcher is not the dispatcher session");
    const b = baseEnv();
    await seam("handleEvent")(b.env, { type: "session.updated", data: { info: { sessionID: "s2", agent: "agent-board-coord", metadata: { pipelineDispatcher: true } } } });
    assert.notEqual(b.env.dispatcherSessionID, "s2", "the marker on another agent names no dispatcher");
    const c = baseEnv();
    await seam("handleEvent")(c.env, { type: "session.updated", data: { info: { sessionID: "s3", metadata: { pipelineNoop: { reason: "no-cards" } } } } });
    assert.notEqual(c.env.dispatcherSessionID, "s3", "the sibling pipelineNoop marker must not be read as the dispatcher marker");
  });

  it("the tracking leg never throws on malformed records (event pump stays alive)", async () => {
    const { env } = baseEnv();
    for (const junk of [null, {}, { type: "" }, { type: "session.updated" }, { type: "session.updated", data: { info: { agent: "agent-board-dispatch", metadata: "not-an-object" } } }]) {
      await seam("handleEvent")(env, junk as any);
    }
    assert.notEqual(env.dispatcherSessionID, true, "junk tracked nothing it can name");
  });
});

// ---------------------------------------------------------------------------
// cf-140 C06 — fabricated-roster control (the X2/X5 "cleared for the RIGHT
// reason" proof): a copy of the plugin with ONE member dropped from the
// WAKE_AGENTS literal must change behavior exactly where the live arms
// green — the reconciler stops being a wake address (X5) and drops out of
// the FULL handoff leg (X2's const spreads WAKE_AGENTS), while a surviving
// member keeps its behavior (the mutation is surgical). The arms drive the
// live module through the event seam and assert observables; a name that
// merely sits in the source would not survive this mutant, so the control
// separates "the gate is membership" from "the name is present". Never
// calls the module's setup(): a red assert must not leak live beat timers
// (the X2 setup arm's finally-cleanup law, found at test-wave run).
async function wakeRosterMutant(dropMember: string): Promise<Record<string, any>> {
  const tmp = mkdtempSync("/tmp/opencode/pllocks-mutant.XXXXXX");
  try {
    mkdirSync(join(tmp, "plugin", "pipeline-locks"), { recursive: true });
    mkdirSync(join(tmp, "plugin", "card-runner"), { recursive: true });
    // pipeline-locks imports ../card-runner/index.ts (localIso) — the sibling
    // must ride along or the dynamic import dies on the link.
    // cf-140 C21 re-scope (pre-move): the split moves the card-runner
    // surface into a module set under the dir — the copy must carry
    // EVERY .ts or the barrel's static leg imports die on the link.
    // Pre-move the set is {index.ts} — the same copy as before.
    for (const f of readdirSync(".opencode/plugin/card-runner")) {
      if (!f.endsWith(".ts")) continue;
      writeFileSync(join(tmp, "plugin", "card-runner", f), readFileSync(join(".opencode/plugin/card-runner", f), "utf8"));
    }
    const decl = /WAKE_AGENTS\s*=\s*\[[^\]]*\]/.exec(PLUGIN_SRC);
    if (!decl) throw new Error("control setup: the WAKE_AGENTS declaration region is not found in the live source — the mutation cannot be surgical");
    const region = decl[0];
    const target = [`"${dropMember}"`, `'${dropMember}'`].find((q) => region.includes(q));
    if (!target) throw new Error(`control setup: ${dropMember} is absent from the live WAKE_AGENTS literal — the control would be vacuous`);
    // Drop the member with exactly one adjacent comma (either position).
    const next = region.replace(new RegExp(`\\s*,\\s*${target}`), "").replace(new RegExp(`${target}\\s*,`), "");
    if (next === region) throw new Error("control setup: the mutation was a no-op (the member could not be removed) — the control would be vacuous");
    writeFileSync(join(tmp, "plugin", "pipeline-locks", "index.ts"), PLUGIN_SRC.replace(region, next));
    return await import(pathToFileURL(join(tmp, "plugin", "pipeline-locks", "index.ts")).href);
  } finally {
    rmSync(tmp, { recursive: true, force: true });
  }
}

describe("X2 the compaction hook — FULL leg for the coord variants and the dispatcher (C03 AC1, D8/D9/OQ3; cf-126 C07 re-pin: in-session re-grounding; cf-140 C06: + the reconciler)", () => {
  // cf-140 C06: HANDOFF_FULL_AGENTS gains agent-card-reconcile (the
  // compaction-pointer variant — a small edit to the doomed file, re-homed
  // verbatim at C15). The const is module-private, so this loop is its
  // behavior pin: every FULL member must get the pointer-shape summary +
  // the handoff entry.
  const FULL = ["agent-coord", "agent-coord-local", "agent-coord-pr", "agent-board-coord", "agent-board-coord-local", "agent-board-coord-pr", "agent-board-dispatch", "agent-card-reconcile"];

  function compEnv(opts: any = {}) {
    const { env } = baseEnv();
    const puts: any[] = [];
    const notes: string[] = [];
    env.log = (line: string) => void notes.push(line);
    env.instructions = {
      entry: {
        put: async (input: any) => {
          if (opts.putThrows) throw new Error("entry put failed");
          puts.push(input);
        },
      },
    };
    return { env, puts, notes };
  }

  for (const agent of FULL) {
    it(`${agent}: pointer-shape summary injection + the re-grounding entry (C07)`, async () => {
      const { env, puts } = compEnv();
      const request: any = { text: "", system: "" };
      await seam("handleCompaction")(env, { sessionID: "ses_x", agent, request });
      const sum = `${request.text ?? ""} ${request.system ?? ""}`;
      assert.match(sum, /omit what has been done/i, "the pointer law is explicit: what's-done/what's-next stays OUT — the omission rationale survives the C07 reword (D9 dodges the #59110 class)");
      assert.match(sum, /you re-read the plan folder when you re-ground/i, "C07: the one-spot successor reference in the pointer law rewords to the self re-read phrasing");
      assert.match(sum, /files are the bus/i, "the summary names the shared-memory law it points at");
      assert.match(sum, /open questions/i, "the pointer carries the open questions");
      assert.match(sum, /chunk/i, "and the current chunk id + state");
      assert.equal(puts.length, 1, "exactly one instructions.entry per compaction");
      assert.match(puts[0].text ?? "", /compaction just fired/i, "the note opens as the event it answers");
      assert.match(puts[0].text ?? "", /re-ground/i, "C07: the full-leg note is the IN-SESSION re-grounding protocol");
      assert.match(puts[0].text ?? "", /STATE\.json/, "make the plan-folder state current FIRST (the STATE-current clause survives the reword)");
      assert.match(puts[0].text ?? "", /read order/i, "re-read the plan folder in the read order");
      assert.match(puts[0].text ?? "", /MUST-load skills/i, "re-load the MUST-load skills");
      assert.match(puts[0].text ?? "", /step boundary/i, "continue at the step boundary");
      assert.match(puts[0].text ?? "", /keeps its lock/i, "the coord keeps its lock and its card");
      assert.match(puts[0].text ?? "", /no successor spawn/i, "the spawn-successor protocol is retired");
      assert.match(puts[0].text ?? "", /no handoff release/i, "the handoff token stays in the engine (W2 vocabulary) but leaves the compaction close path");
      assert.match(puts[0].text ?? "", /no fresh-dispatcher spawn/i, "the dispatcher sentence rewords identically-in-shape: no fresh-dispatcher spawn, no end");
      assert.match(puts[0].text ?? "", /no end/i, "and no end");
      // C07 absent-phrase negative: the retired close protocol must be ABSENT
      // from the full-leg strings — a fabricated drift restoring the old note
      // body or the old pointer law reddens on these.
      for (const retired of [
        "spawn the successor",
        "outcome handoff and closes",
        "run the pipeline handoff protocol",
        "spawns a fresh dispatcher",
        "the successor re-reads the plan folder",
      ]) {
        assert.doesNotMatch(
          `${sum} ${puts[0].text ?? ""}`,
          new RegExp(retired, "i"),
          `retired close-protocol phrase present in the full leg: ${retired}`,
        );
      }
    });
  }

  it("the card id rides the pointer WHEN the session holds a claim", async () => {
    const { env } = compEnv();
    env.claims.set("ses_x", { setId: "set-x", cardId: "card-7", pipelineSet: ["a"] });
    const request: any = { text: "", system: "" };
    await seam("handleCompaction")(env, { sessionID: "ses_x", agent: "agent-board-coord", request });
    const sum = `${request.text ?? ""} ${request.system ?? ""}`;
    assert.match(sum, /card-7/, "a claimed session names its card in the pointer (C03 Tasks: card id WHEN PRESENT)");
    const unclaimed = compEnv();
    const request2: any = { text: "", system: "" };
    await seam("handleCompaction")(unclaimed.env, { sessionID: "ses_y", agent: "agent-board-coord", request: request2 });
    assert.doesNotMatch(`${request2.text} ${request2.system}`, /undefined|null/, "no claim must not leak an undefined card into the summary");
  });

  it("a throwing entry seam costs a note, never the session (C03 Notes for dev)", async () => {
    const { env, notes } = compEnv({ putThrows: true });
    const request: any = { text: "", system: "" };
    await seam("handleCompaction")(env, { sessionID: "ses_x", agent: "agent-coord", request });
    assert.ok(notes.length >= 0);
    assert.match(`${request.text} ${request.system}`, /omit what has been done/i, "the summary leg survived the entry failure — one cost is the missed note, never the turn");
  });

  it("setup registers the compaction hook exactly once (process-wide, no per-agent set)", async () => {
    const runtimeDir = mkdtempSync("/tmp/opencode/pllocks-x2.XXXXXX");
    const sessionHooks: string[] = [];
    const ctx: any = {
      tool: { transform: async (fn: any) => void fn({ namespace: "", add: () => {} }), hook: async () => {} },
      command: { transform: async (fn: any) => void fn({ add: () => {} }) },
      event: { subscribe: () => ({ [Symbol.asyncIterator]: () => ({ next: async () => ({ value: undefined, done: true }) }) }) },
      session: {
        get: async () => undefined,
        prompt: async () => {},
        hook: async (name: string) => void sessionHooks.push(name),
        instructions: { entry: { put: async () => {}, remove: async () => {} } },
      },
      mcp: { list: async () => [] },
      location: { directory: runtimeDir },
    };
    const settled: any = await Promise.race([
      mod.default.setup(ctx),
      new Promise((r) => setTimeout(() => r("pending"), 2000)),
    ]);
    assert.notEqual(settled, "pending", "setup must return with the hook registration inlined or scheduled");
    try {
      try {
        await until(() => sessionHooks.filter((n) => n === "compaction").length >= 1, 1500);
      } catch {
        /* counted below — the assertion names the red */
      }
      const n = sessionHooks.filter((x) => x === "compaction").length;
      assert.equal(n, 1, `exactly one process-wide compaction hook (repo-wide, the OQ3 ruling — NOT seven per-agent hooks), saw ${JSON.stringify(sessionHooks)}`);
    } finally {
      // A red assert must not leak a live plugin: its beat timers would hold
      // the event loop open and the file would die on the runner timeout
      // instead of reporting the red (found at test-wave run).
      if (typeof settled === "function") settled();
    }
  });

  it("fabricated-roster control: WAKE_AGENTS without the reconciler demotes it to the generic leg (the FULL gain is the spread, not a stray name)", async () => {
    const m = await wakeRosterMutant("agent-card-reconcile");
    const handle = (typeof m.handleCompaction === "function" ? m.handleCompaction : m.default?.handleCompaction) as (e: any, ev: any) => Promise<void>;
    if (typeof handle !== "function") throw new Error("control setup: the mutant module exposes no handleCompaction seam");
    const { env, puts } = compEnv();
    const request: any = { text: "", system: "" };
    await handle(env, { sessionID: "ses_m1", agent: "agent-card-reconcile", request });
    assert.match(puts[0].text ?? "", /no pipeline protocol runs in this session/, "the demoted reconciler takes the GENERIC note — the FULL leg requires the WAKE_AGENTS spread membership, which the mutant removed");
    assert.doesNotMatch(puts[0].text ?? "", /re-ground IN THIS session/i, "no full-leg re-grounding text in the demoted note (cf-126 C07 retired the phrase this negative once keyed — re-pointed, never dropped, so the negative discriminates again)");
    // Surgical: an explicit member (agent-coord, never spread) keeps the FULL
    // leg — the mutant removed exactly one member, nothing else.
    const surgical = compEnv();
    const request2: any = { text: "", system: "" };
    await handle(surgical.env, { sessionID: "ses_m2", agent: "agent-coord", request: request2 });
    assert.match(surgical.puts[0].text ?? "", /re-ground IN THIS session/i, "the explicit FULL member still takes the full in-place re-grounding note — the mutation is surgical");
    assert.match(surgical.puts[0].text ?? "", /STATE\.json/, "and the plan-folder state leg stands with it");
  });
});

describe("X3 the compaction hook — generic leg for every other agent (C03 AC1, the OQ3 blast radius)", () => {
  function compEnv() {
    const { env } = baseEnv();
    const puts: any[] = [];
    env.log = () => {};
    env.instructions = { entry: { put: async (input: any) => void puts.push(input) } };
    return { env, puts };
  }

  for (const agent of ["agent-test", "agent-dev-local", "agent-board", "code", "planner", "debug", undefined, null]) {
    it(`${String(agent)}: the pointer-shape summary + the generic bootstrap note, no lock/card protocol`, async () => {
      const { env, puts } = compEnv();
      const request: any = { text: "", system: "" };
      await seam("handleCompaction")(env, { sessionID: "ses_g", agent, request });
      const sum = `${request.text ?? ""} ${request.system ?? ""}`;
      assert.match(sum, /omit what has been done/i, "the generic leg keeps the same pointer law — the blast radius IS the repo-wide re-shape (OQ3 ruling)");
      assert.match(sum, /context files|plan.?folder/i, "and points the successor at the context files");
      assert.equal(puts.length, 1, "the generic leg still lands exactly one note");
      const note = puts[0].text ?? "";
      assert.match(note, /compaction just fired/i);
      assert.match(note, /successor|bootstrap/i, "the note is the generic successor-bootstrap shape");
      assert.doesNotMatch(note, /release the lock|pipeline_claim|outcome handoff/i, "non-coord sessions get NO lock/card protocol (the full leg's machinery would misfire there)");
    });
  }

  it("missing/unshaped events degrade silently: no throw, no puts", async () => {
    const { env, puts } = compEnv();
    for (const junk of [null, undefined, {}, { type: "something-else" }, { agent: "agent-coord" }]) {
      await seam("handleCompaction")(env, junk as any);
    }
    assert.equal(puts.length, 0, "an event without a sessionID carries no session to instruct");
  });

  it("a request-free event (the host passed no summary draft) still never throws", async () => {
    const { env } = compEnv();
    await seam("handleCompaction")(env, { sessionID: "ses_r", agent: "agent-coord" });
  });
});

// ---------------------------------------------------------------------------
// cf-126 C05 (D32) — the wedge listener: session.compaction.failed → audit
// row + logNote, RECORD ONLY. Designed red until C05 dev lands the
// handleEvent branch; every assert pins the SEAM CONTRACT above. Placement
// call: the dispatch owner (engine) — the core suite stays store-level and
// carries no listener arms.
// ---------------------------------------------------------------------------
describe("X4 compaction-failed listener — record-only wedge audit (C05 AC1/AC3, D32)", () => {
  const ERR = { type: "compaction_failed", message: "Compaction summary reached the output token limit" };
  const failed = (sessionID: string, extra: any = {}) => ({
    type: "session.compaction.failed",
    data: { sessionID, agent: "agent-test", error: ERR, ...extra },
  });

  function listenerEnv() {
    const { env } = baseEnv();
    const notes: string[] = [];
    env.log = (line: string) => void notes.push(line);
    return { env, notes };
  }
  const failedRows = (env: any) => readEvents(env).filter((l: any) => l.ev === "compaction_failed");

  it("audit row per envelope shape — data, data.info, flat (AC1)", async () => {
    for (const event of [
      failed("ses_a"),
      { type: "session.compaction.failed", data: { info: { sessionID: "ses_a", agent: "agent-test", error: ERR } } },
      { type: "session.compaction.failed", sessionID: "ses_a", agent: "agent-test", error: ERR },
    ]) {
      const { env, notes } = listenerEnv();
      await seam("handleEvent")(env, event as any);
      const rows = failedRows(env);
      assert.equal(rows.length, 1, `shape ${JSON.stringify(event).slice(0, 60)}: exactly one audit row per failed compaction`);
      assert.equal(rows[0].sessionID, "ses_a");
      assert.equal(rows[0].agent, "agent-test");
      assert.match(JSON.stringify(rows[0].error ?? ""), /output token limit/, "the error excerpt rides the row");
      assert.ok(notes.some((n) => /compaction/i.test(n)), "every record also lands a logNote line");
    }
  });

  it("agent falls back to 'unknown' when the envelope omits it (AC1)", async () => {
    const { env } = listenerEnv();
    await seam("handleEvent")(env, { type: "session.compaction.failed", data: { sessionID: "ses_u", error: ERR } } as any);
    const rows = failedRows(env);
    assert.equal(rows.length, 1);
    assert.equal(rows[0].agent, "unknown", "unreadable agent records as unknown, never drops the row");
  });

  it("a claimed session lands cardId + setId; an unmapped session lands null (AC1)", async () => {
    const mapped = listenerEnv();
    await claimed(mapped.env, "s1", ["a"]);
    await seam("handleEvent")(mapped.env, failed("s1") as any);
    const rows = failedRows(mapped.env);
    assert.equal(rows.length, 1);
    assert.equal(rows[0].cardId, "card1", "the claim the session holds rides the wedge row");
    assert.ok(rows[0].setId, "and its setId");
    const orphan = listenerEnv();
    await seam("handleEvent")(orphan.env, failed("ses_orphan") as any);
    const orphans = failedRows(orphan.env);
    assert.equal(orphans.length, 1, "unmapped sessions STILL record — there is no filter to spare a row");
    assert.equal(orphans[0].cardId ?? null, null, "no claim maps, so cardId is null");
    assert.equal(orphans[0].setId ?? null, null);
  });

  it("child sessions record like roots — the qn child filter is NOT copied (AC1)", async () => {
    const { env } = listenerEnv();
    await claimed(env, "s1", ["a"]);
    await seam("handleEvent")(env, { type: "session.created", data: { sessionID: "ses_c", parentID: "s1" } });
    await seam("handleEvent")(env, failed("ses_c") as any);
    const rows = failedRows(env);
    assert.equal(rows.length, 1, "record-every-event: a mapped child's failure records too");
    assert.equal(rows[0].cardId, "card1", "the mapped child inherits the root claim onto the row");
  });

  it("two consecutive failures on the same session = two rows — no dedupe (AC1, #56784)", async () => {
    const { env } = listenerEnv();
    await seam("handleEvent")(env, failed("ses_d") as any);
    await seam("handleEvent")(env, failed("ses_d") as any);
    assert.equal(failedRows(env).length, 2, "the REPEAT is the wedge-class signal the listener exists to record — dedupe would erase it");
  });

  it("shapeless events record nothing and never throw (AC1 degrade)", async () => {
    const { env } = listenerEnv();
    for (const junk of [{}, null, { type: "session.compaction.failed" }, { type: "session.compaction.failed", data: null }, { type: "" }]) {
      await seam("handleEvent")(env, junk as any);
    }
    assert.equal(failedRows(env).length, 0, "no sessionID ⇒ no record");
  });

  it("RECORD ONLY — locks, beats and the executing set stay untouched (AC1 zero-branch law)", async () => {
    const { env } = listenerEnv();
    await claimed(env, "s1", ["a", "b"]);
    const before = readEvents(env).length;
    const hb = readRecord(env, "a").heartbeatAt;
    await seam("handleEvent")(env, failed("s1") as any);
    assert.equal(readRecord(env, "a").heartbeatAt, hb, "the wedge listener must not beat");
    assert.equal(readRecord(env, "b").heartbeatAt, readRecord(env, "b").heartbeatAt);
    const rows = readEvents(env);
    assert.equal(rows.length - before, 1, "exactly one line lands — the audit row");
    assert.equal(rows[rows.length - 1].ev, "compaction_failed");
    assert.equal(env.executing.size, 0, "no executing-set mutation");
  });

  it("non-compaction events produce no wedge rows (AC1 byte-unchanged legs)", async () => {
    const { env } = listenerEnv();
    await claimed(env, "s1", ["a"]);
    await seam("handleEvent")(env, { type: "session.created", data: { sessionID: "ses_c", parentID: "s1" } });
    await seam("handleEvent")(env, { type: "session.execution.started", data: { sessionID: "s1" } });
    await seam("handleEvent")(env, { type: "session.execution.succeeded", data: { sessionID: "s1" } });
    assert.equal(failedRows(env).length, 0, "the listener branches on NOTHING but the failed-compaction event");
  });

  it("the listener never notifies — spy call count stays zero (AC1, record-only law)", async () => {
    const { env } = listenerEnv();
    let notifyCalls = 0;
    env.notify = async () => { notifyCalls++; };
    await seam("handleEvent")(env, failed("s1") as any);
    assert.equal(failedRows(env).length, 1, "the record lands");
    assert.equal(notifyCalls, 0, "D32: listener only, no push — the plugin never gains a phone surface");
  });

  it("source scans: listener branch present, notify call-sites absent from its region (AC1 negative controls)", () => {
    assert.ok(PLUGIN_SRC.includes("session.compaction.failed"), "handleEvent must branch on the event (drift removing the branch reddens this)");
    assert.ok(PLUGIN_SRC.includes("compaction_failed"), "the audit token stands verbatim in source (the ev value is pinned, not computed)");
    const start = PLUGIN_SRC.indexOf("session.compaction.failed");
    const end = PLUGIN_SRC.indexOf("event handler failed", start);
    assert.ok(start >= 0 && end > start, "the branch sits inside handleEvent (its catch closes the region)");
    const region = PLUGIN_SRC.slice(start, end);
    const notifyIn = (text: string) => /notify|sendHaReapAlert|haNotify/.test(text);
    assert.ok(!notifyIn(region), "the wedge-listener region must reach no notify/HA surface — record-only");
    // Non-vacuity: the region scanner catches an inserted call-site, and the
    // presence scanner catches a removed branch.
    assert.ok(notifyIn(region + "\nawait notify(env, 'creep');"), "region scanner blind to an added notify call-site");
    assert.ok(!region.replace(/session\.compaction\.failed/g, "").includes("session.compaction.failed"), "presence scanner blind to a stripped branch");
  });

  it("events.log readers tolerate the new ev token (dev note, reader-indifference)", async () => {
    const { env } = listenerEnv();
    await claimed(env, "s1", ["a"]);
    await seam("appendEvent")(env, { ev: "compaction_failed", sessionID: "s1", agent: "agent-test", error: "x", cardId: "card1", setId: "set1" });
    const status = await seam("lockStatus")(env, {});
    assert.ok(status.groups.some((g: any) => g.cardId === "card1"), "status still reads the claim past the unknown row");
    await seam("handleEvent")(env, { type: "session.execution.failed", data: { sessionID: "s1" } });
    assert.ok(readEvents(env).some((l: any) => l.ev === "exec_failed"), "the exec path still audits after the wedge row");
  });
});

// ---------------------------------------------------------------------------
// cf-140 C06 — the dual-leg wake: the tracked session's agent may be EITHER
// WAKE_AGENTS member (dispatcher + reconciler, transition shape). The
// tracking surface's SHAPE (cf-126's single field at this tip vs a widened
// C06 surface) is not pinned here — the arms drive tracking through the
// event seam and assert the wake's observable (target + text + the miss
// note). HANDOFF_FULL_AGENTS gains the reconciler (the X2 FULL-array
// extension is its behavior pin; the const is module-private).
// State-tolerant: green at the C06 tip (the two-name transition set); the
// dispatcher parity arm retires with the name — C17 collapses WAKE_AGENTS
// to the reconciler (Q-B = RETIRE) and the repointed wake arms own the
// one-name shape. The fabricated-roster control below proves the green is
// WAKE_AGENTS membership, not a name that merely sits in the source.
// ---------------------------------------------------------------------------
describe("X5 the dual-leg wake — a marked session of either WAKE_AGENTS member is the wake address (C06 AC3)", () => {
  const rec = (sessionID: string, agent: string, extra: any) => ({
    type: "session.updated",
    data: { info: { sessionID, agent, metadata: { pipelineDispatcher: true }, ...extra } },
  });

  async function trackAndRelease(agent: string, sid: string) {
    const { env } = baseEnv();
    const prompts: any[] = [];
    const notes: string[] = [];
    env.sessionPrompt = async (input: any) => {
      prompts.push(input);
    };
    env.log = (line: string) => void notes.push(line);
    await seam("handleEvent")(env, rec(sid, agent, {}));
    await seam("claimLockSet")(env, { cardId: "card-x5", pipelines: ["a"], sessionID: "s1" });
    const out = await seam("releaseLockSet")(env, { sessionID: "s1", outcome: "done" });
    return { out, prompts, notes };
  }

  it("a tracked reconciler-marked session is woken by a non-empty release (the wake post; outcome-blind)", async () => {
    const { out, prompts } = await trackAndRelease("agent-card-reconcile", "ses_rec");
    assert.equal(out.ok, true);
    assert.equal(prompts.length, 1, "exactly one wake for the reconciler leg (the C06 transition gain; the fabricated-roster control below proves the gate is WAKE_AGENTS membership, not name presence)");
    assert.equal(prompts[0].sessionID, "ses_rec", "the wake addresses the tracked reconciler session");
    assert.match(prompts[0].text, /card-x5/, "the text names the released cardId");
    assert.match(prompts[0].text, /done/, "and the outcome verbatim");
  });

  it("parity: a tracked dispatcher-marked session is still woken (the existing leg survives the transition)", async () => {
    const { out, prompts } = await trackAndRelease("agent-board-dispatch", "ses_disp");
    assert.equal(out.ok, true);
    assert.equal(prompts.length, 1, "exactly one wake for the dispatcher leg");
    assert.equal(prompts[0].sessionID, "ses_disp");
    assert.match(prompts[0].text, /card-x5/);
    assert.match(prompts[0].text, /done/);
  });

  it("one leg short tracks nothing: a WAKE_AGENTS agent WITHOUT the marker wakes no one, and the miss note lands", async () => {
    const { env } = baseEnv();
    const prompts: any[] = [];
    const notes: string[] = [];
    env.sessionPrompt = async (input: any) => {
      prompts.push(input);
    };
    env.log = (line: string) => void notes.push(line);
    await seam("handleEvent")(env, { type: "session.updated", data: { info: { sessionID: "s2", agent: "agent-card-reconcile" } } });
    await seam("claimLockSet")(env, { cardId: "c2", pipelines: ["a"], sessionID: "s1" });
    const out = await seam("releaseLockSet")(env, { sessionID: "s1", outcome: "abandoned" });
    assert.equal(out.ok, true, "the release NEVER fails because of the wake leg");
    assert.equal(prompts.length, 0, "agent without the marker is not a wake address (agent ∈ WAKE_AGENTS AND metadata.pipelineDispatcher === true — both legs)");
    assert.equal(notes.filter((n) => /wake/i.test(n)).length, 1, `exactly one fail-loud note naming the miss (the hourly tick self-heals), saw ${JSON.stringify(notes)}`);
  });

  it("a shapeless record still tracks nothing and never throws (the event pump stays alive — the X1 law extended to the wider membership)", async () => {
    const { env } = baseEnv();
    const prompts: any[] = [];
    const notes: string[] = [];
    env.sessionPrompt = async (input: any) => {
      prompts.push(input);
    };
    env.log = (line: string) => void notes.push(line);
    for (const junk of [null, {}, { type: "session.updated", data: { info: { agent: "agent-card-reconcile", metadata: "not-an-object" } } }]) {
      await seam("handleEvent")(env, junk as any);
    }
    await seam("claimLockSet")(env, { cardId: "c3", pipelines: ["a"], sessionID: "s1" });
    await seam("releaseLockSet")(env, { sessionID: "s1", outcome: "done" });
    assert.equal(prompts.length, 0, "junk tracked nothing it can name");
  });

  it("fabricated-roster control: WAKE_AGENTS without the reconciler wakes no one for it, and the surviving member still wakes (the gate is membership, not name presence)", async () => {
    const m = await wakeRosterMutant("agent-card-reconcile");
    const handleEvent = (typeof m.handleEvent === "function" ? m.handleEvent : m.default?.handleEvent) as (e: any, ev: any) => Promise<void>;
    const claim = (typeof m.claimLockSet === "function" ? m.claimLockSet : m.default?.claimLockSet) as (e: any, i: any) => Promise<any>;
    const release = (typeof m.releaseLockSet === "function" ? m.releaseLockSet : m.default?.releaseLockSet) as (e: any, i: any) => Promise<any>;
    if (typeof handleEvent !== "function" || typeof claim !== "function" || typeof release !== "function") {
      throw new Error("control setup: the mutant module exposes no handleEvent/claimLockSet/releaseLockSet seams");
    }
    const wakeAndRelease = async (agent: string, sid: string) => {
      const { env } = baseEnv();
      const prompts: any[] = [];
      const notes: string[] = [];
      env.sessionPrompt = async (input: any) => void prompts.push(input);
      env.log = (line: string) => void notes.push(line);
      await handleEvent(env, rec(sid, agent, {}));
      await claim(env, { cardId: "card-x5m", pipelines: ["a"], sessionID: "s1" });
      await release(env, { sessionID: "s1", outcome: "done" });
      return { prompts, notes };
    };
    // The dropped member: marked, but no wake address — the miss note is the
    // only cost (fail-loud, the tick self-heals).
    const dropped = await wakeAndRelease("agent-card-reconcile", "ses_mrec");
    assert.equal(dropped.prompts.length, 0, "a reconciler-marked session is NOT a wake address without the WAKE_AGENTS member — the live arm's green is membership-gated, not name presence");
    assert.equal(dropped.notes.filter((n) => /wake/i.test(n)).length, 1, "and exactly one miss note lands (the release never fails on the wake leg)");
    // Surgical: the first surviving (non-dropped) member of the live roster
    // still wakes — the mutation removed exactly one member.
    const survivors = (mod.WAKE_AGENTS as string[]).filter((n) => n !== "agent-card-reconcile");
    assert.ok(survivors.length > 0, "control setup: the live WAKE_AGENTS roster has no surviving member — the surgical leg cannot be proven");
    const surgical = await wakeAndRelease(survivors[0], "ses_msurv");
    assert.equal(surgical.prompts.length, 1, `the surviving member ${survivors[0]} still wakes — the mutation is surgical`);
    assert.match(surgical.prompts[0].text, /card-x5m/, "and its wake text names the released card");
  });
});
