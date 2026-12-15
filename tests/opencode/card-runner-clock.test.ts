// cf-140 C10 AC7a + C15 AC10a — the CLOCK-SAFETY arms (the routed
// obligation; TEST-LANE QUEUE ITEMS named 2026-11-26 so a green C10/C15
// battery is never read as clock-safe — the FRICTION-recorded debt: the
// pre-written arms covered NONE of this). The measured incident the law
// answers: a ~7h37m host clock jump fired the 2 h timer reap on a LIVE
// lease (the FRICTION clock-jump record). The law (C15 task text,
// owner-ruled 2026-11-26): card-runner gains ONE jump-checked elapsed
// helper — elapsed measured BOTH wall (Date.now) and monotonic
// (process.hrtime); deltas diverging beyond tolerance = clock moved = the
// expiry-driven action is WITHHELD + a `clock_jump_detected` audit row +
// reported; NEVER a silent fallback to the other clock. Asymmetry:
// FORWARD → fail-safe "alive, do not expire/act"; BACKWARD → "do not
// expire, ESCALATE loudly" (owner-visible, never a silent wait).
// CORROBORATION FLOOR: the monotonic baseline is process-lifetime-scoped
// (a jump across downtime or between the two server processes is
// undetectable at the first post-restart decision) → every expiry-driven
// action ALSO requires a non-timestamp corroborating signal; absent /
// ambiguous = withhold + report. Evidence-backed verdicts PROCEED under a
// dirty clock: the dead classification's terminal conjunction
// (terminal outcome ∧ time.idle ∧ no successor — non-timestamp fields) is
// such a verdict; the withhold binds arithmetic, never evidence.
//
// Run from the repo root: node --test tests/opencode/card-runner-clock.test.ts
// (Node v26 type-strips the .ts directly; no build step, no npm deps, no
// external network — the fakes below are the only collaborators; the legs
// run against real tmp dirs with the F-2 location fixture, so no write of
// this file lands in the repository's own .pipeline/ — verify by per-arm
// state diff).
//
// Red posture (this round): ALL NINE ARMS ARE DESIGNED RED — C15's
// clock-law retrofit (the helper + the routing) has not landed; the
// designed cause names the owner (C15 dev). c4 (clean-clock teeth) and
// c9 (both-directions floor) are the clause-(iii) controls: the guard is
// proven able to FIRE on a clean clock and to WITHHOLD on a dirty one,
// not merely "did not crash". A green C10/C15 battery is NOT clock-safe
// until this file passes; the FRICTION item stays open until then.
// The doctrine-side observables (no Form cancel / no card move / no next-
// task start — C10 AC7a(i)) are the reconciler's behaviour, pinned by the
// C10 doctrine W-arms (green); this file pins the plugin-side arithmetic
// that feeds them: the withhold + the audit row + the floor.
//
// SEAM CONTRACT (what C15 dev must export from
// .opencode/plugin/card-runner/index.ts — the C03/C08/C14 surface is
// additive; the test lane owns the pin, the landed spelling may differ —
// a name/spelling drift is a documented test-lane RE-PIN, not a content
// change):
//   elapsedJumpChecked(env, sinceWallMs) -> Promise<Verdict>  (the ONE
//     jump-checked elapsed helper — the seam name is this file's pin)
//     Verdict = { elapsedMs: number,
//                 direction: "clean" | "forward" | "backward",
//                 jumped: boolean,
//                 needsCorroboration: boolean,
//                 withHeld: boolean }
//     env = the C03 makeEnv shape { runtimeDir, fs, now(), log?,
//     getSession?(sessionID) (throw-safe), eventsPath, locksDir } PLUS the
//     injectable clock reads (the fake-clock harness is the AC's own
//     mechanism — "a fake-clock harness advances the wall read +7 h"):
//       wallNow: () => number     (default: Date.now)
//       monotonicMs: () => number (default: process.hrtime-based)
//     The (wall, monotonic) baseline is captured on the FIRST call of the
//     env (using that call's reads) and frozen for the env's life — an
//     arm therefore performs a CALIBRATION call (pre-drift reads) before
//     injecting the divergence. The monotonic baseline is process-
//     lifetime-scoped: a FRESH process / FRESH env starts with an EMPTY
//     baseline — the restart-gap law.
//     Verdict semantics (the pin — the chunk's own observables):
//       (1) JUMP: |wallNow - wallBaseline| > monoLife + tolerance (the
//           wall moved beyond the monotonic clock's observed life SINCE
//           the baseline) → jumped = true, direction = forward if the
//           wall moved ahead else backward; a `clock_jump_detected` audit
//           row is appended through the existing audit surface (env
//           eventsPath shape) carrying `direction` + both elapsed
//           readings; a BACKWARD jump additionally emits the owner-
//           visible ESCALATION surface (a `clock_jump_escalated` audit
//           field or an owner-visible log line — the matcher below is
//           lenient to the spelling, strict to the presence).
//       (2) RESTART-GAP FLOOR: wallNow - sinceWallMs > monoLife +
//           tolerance (the wall delta PREDATES the baseline — a jump
//           across downtime the fresh baseline cannot corroborate) →
//           needsCorroboration = true + withHeld — the arithmetic never
//           acts alone; the withhold is reported (row or owner-visible
//           log line).
//       (3) CORROBORATION FLOOR (clean clock): the elapsed is clean but
//           NO non-timestamp corroborating signal is present (the
//           getSession lookup is empty / the Form reads answered/absent)
//           → needsCorroboration = true + withHeld. The floor binds
//           arithmetic-driven actions; an EVIDENCE-BACKED VERDICT
//           (the dead classification's terminal conjunction — terminal
//           outcome ∧ time.idle ∧ no successor, non-timestamp fields)
//           PROCEEDS under any clock: the withhold binds arithmetic,
//           never evidence.
//       (4) CLEAN: otherwise → jumped = false, direction = clean,
//           elapsedMs = the monotonic-anchored elapsed
//           ((wallBaseline - sinceWallMs) + (monotonicNow - monoBaseline)).
//     Tolerance: the config-tunable key — this file probes the key's
//     EXISTENCE, never its value; the arms use ±7 h ≫ any sensible
//     tolerance and lockstep ≈ 0 < any.
//   ROUTING (source shape, c1): EVERY card-runner staleness/expiry/window
//     comparison routes through the helper — no raw wall-delta arithmetic
//     outside it. The fabricated-drift control proves the scan bites.
import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
import { execFileSync } from "node:child_process";
import * as fs from "node:fs/promises";
import * as os from "node:os";
import * as path from "node:path";

import * as plugin from "../../.opencode/plugin/card-runner/index.ts";

const mod = plugin as Record<string, any>;
const SRC = ".opencode/plugin/card-runner/index.ts";
const SEVEN_H = 7 * 3600 * 1000;
const SIX_H = 6 * 3600 * 1000;
const SIXTEEN_MIN = 16 * 60 * 1000;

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

function seam(name: string): (...args: any[]) => any {
  const fn = typeof mod[name] === "function" ? mod[name] : mod.default?.[name];
  if (typeof fn !== "function") {
    throw new Error(
      `plugin seam "${name}" is not exported (see the SEAM CONTRACT header — dev must export it from .opencode/plugin/card-runner/index.ts)`,
    );
  }
  return fn as (...args: any[]) => any;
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
  const runtimeDir =
    overrides.runtimeDir ??
    (await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-clock-")));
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
  if (overrides.wallNow) env.wallNow = overrides.wallNow;
  if (overrides.monotonicMs) env.monotonicMs = overrides.monotonicMs;
  return {
    env,
    setNow: (n: number) => {
      now = n;
    },
    setWallNow: (fn: () => number) => {
      env.wallNow = fn;
    },
    setMonotonicMs: (fn: () => number) => {
      env.monotonicMs = fn;
    },
    logLines,
    runtimeDir,
    cleanup: () => fs.rm(runtimeDir, { recursive: true, force: true }),
  };
}

// F-2 location fixture (C15 AC11, registry shape): the setup-driven legs
// (c6–c9, the g12 pattern) resolve the root to THIS suite's runtimeDir,
// never the main checkout (verified by per-arm state diff).
function fakeSetupCtx(runtimeDir: string) {
  const seen: any = {
    hookNames: [] as string[],
    hookFns: [] as any[],
  };
  const ctx: Record<string, any> = {
    location: { directory: runtimeDir, project: { canonical: runtimeDir } },
    tool: {
      transform: async (fn: any) => {
        await fn({ namespace: "", add: () => {} });
      },
      hook: async (name: string, fn: any) => {
        seen.hookNames.push(name);
        seen.hookFns.push(fn);
      },
    },
    command: {
      transform: async (fn: any) => {
        await fn({ add: () => {} });
      },
    },
    event: {
      subscribe: () => ({
        [Symbol.asyncIterator]: () => ({ next: async () => ({ value: undefined, done: true }) }),
      }),
    },
    session: {
      get: async (arg: any) =>
        (ctx.__getSession ?? (() => undefined))(typeof arg === "string" ? arg : arg?.sessionID),
      prompt: async () => {},
      instructions: { entry: { put: async () => {}, remove: async () => {} } },
    },
    mcp: { list: async () => [] },
    log: (m: string) => {
      (ctx.__logs ??= []).push(String(m));
    },
  };
  return { ctx, seen };
}

async function setupBounded(ctx: any): Promise<unknown> {
  const settled = await Promise.race([
    mod.default.setup(ctx),
    new Promise((resolve) => setTimeout(() => resolve("pending"), 3000)),
  ]);
  assert.notEqual(settled, "pending", "setup must return with the leg wiring done in the background");
  return settled;
}

async function readRow(env: any, cardId: string): Promise<any> {
  const p = path.join(env.runtimeDir, ".pipeline", "runs", `${cardId}.json`);
  try {
    return JSON.parse(await env.fs.readFile(p, "utf8"));
  } catch {
    return null;
  }
}

async function writeLiveRow(o: Awaited<ReturnType<typeof makeEnv>>, sessionID: string, staleMs: number): Promise<void> {
  const runs = path.join(o.runtimeDir, ".pipeline", "runs");
  await o.env.fs.mkdir(runs, { recursive: true });
  const t = o.env.now() - staleMs;
  await o.env.fs.writeFile(
    path.join(runs, "AD-140.json"),
    JSON.stringify({
      cardId: "AD-140",
      cardNumber: 140,
      slug: "cf-140-x",
      sessionID,
      location: "/tmp/wt",
      setId: `set-${sessionID}`,
      registeredAt: t,
      lastSeenAt: t,
      status: "live",
      at: new Date(t).toISOString(),
    }),
  );
}

const askEvent = (over: Record<string, any> = {}) => ({
  tool: "question",
  sessionID: "ses_c",
  id: "call-1",
  agent: "agent-board-coord",
  input: { questions: [{ question: "Which variant for this chunk?", header: "variant" }] },
  ...over,
});

// The audit row observation (the withhold record/report surface): the
// clock_jump_detected row lands on the env's audit path. Tolerant to the
// row's extra fields, strict to the token + the direction reading.
async function clockJumpRows(o: Awaited<ReturnType<typeof makeEnv>>): Promise<string[]> {
  try {
    const raw = await o.env.fs.readFile(o.env.eventsPath, "utf8");
    return raw.split("\n").filter((l: string) => l.includes("clock_jump_detected"));
  } catch {
    return [];
  }
}

// The trust-mode row family (C15 repair, Landing 2): a SEPARATE ev from the
// jump family — clock_jump_detected keeps meaning "the wall moved against
// the monotonic" and nothing else; clock_seam_trusted means "this env froze
// a synthetic clock pick, loudly, once". The families must never merge.
async function seamTrustRows(o: Awaited<ReturnType<typeof makeEnv>>): Promise<string[]> {
  try {
    const raw = await o.env.fs.readFile(o.env.eventsPath, "utf8");
    return raw.split("\n").filter((l: string) => l.includes("clock_seam_trusted"));
  } catch {
    return [];
  }
}

// The owner-visible escalation surface (the loud leg): an escalation token
// in a clock_jump row OR an owner-visible log line naming the jump.
// Lenient to the spelling, strict to the presence — a silent wait is the
// failed shape.
function escalationVisible(o: Awaited<ReturnType<typeof makeEnv>>, rows: string[]): boolean {
  if (rows.some((r: string) => /escalat/i.test(r) || /loud/i.test(r))) return true;
  return o.logLines.some((l: string) => /clock_jump/i.test(l));
}

// The withhold REPORT surface (the floor's "withhold + report" leg — the
// floor's report token is the chunk's open spelling; the matcher is
// lenient to it, strict to the presence): a clock_jump row, or an
// owner-visible log line naming the withhold / the floor.
function reportVisible(o: Awaited<ReturnType<typeof makeEnv>>, rows: string[]): boolean {
  if (rows.length >= 1) return true;
  return o.logLines.some((l: string) => /clock_jump|withhold|corroborat/i.test(l));
}

// --- c1: structural — the helper export + the routing law ---------------
describe("c1: the jump-checked elapsed helper exists and every staleness comparison routes through it (C15 clock law)", () => {
  it("the helper is exported and the clock_jump_detected vocabulary is in the source (designed red until C15 dev lands the retrofit)", () => {
    assert.equal(typeof seam("elapsedJumpChecked"), "function", "C15's clock-law retrofit has not landed — the jump-checked elapsed helper is not exported (designed red; owner: C15 dev; a green C10/C15 battery is NOT clock-safe until this passes)");
    const src = pluginSource();
    assert.ok(src.includes("clock_jump_detected"), "the clock_jump_detected withhold vocabulary is absent from the plugin source (C15 retrofit not landed — designed red)");
  });
  it("the routing law: no raw wall-delta arithmetic outside the helper (fabricated-drift control proves the scan bites)", () => {
    const src = pluginSource();
    const rawDelta = /Date\.now\(\)\s*-\s*[A-Za-z_$]|\b[A-Za-z_$][A-Za-z0-9_$]*\s*-\s*Date\.now\(\)/;
    assert.ok(!rawDelta.test(src), "a raw wall-delta comparison (Date.now() - stamp) sits outside the helper — the routing law is the whole point of the retrofit (the single-wall-clock arithmetic that just failed)");
    // Fabricated-drift control: a reintroduced raw delta must RED the same
    // scan (the pin is keyed to the pattern, not satisfiable by absence
    // alone).
    const mutant = src + "\n// drift mutant\nconst staleMs = Date.now() - lastSeenAt;\nvoid staleMs;\n";
    assert.ok(rawDelta.test(mutant), "c1 control: the fabricated raw-delta mutant passed the routing scan — the pin is vacuous");
  });
});

// --- c2: C10 AC7a(i) — FORWARD-jump injection (the 7 h incident shape) --
describe("c2: C10 AC7a(i) — forward +7 h wall vs seconds-class monotonic: NO breach + the clock_jump_detected withhold (designed red until C15)", () => {
  it("the window comparison withholds (no breach action, the record untouched) AND the clock_jump_detected row exists", async () => {
    const o = await makeEnv();
    const t0 = o.env.now();
    // The pending ask at the baseline (the real C08 record surface).
    await seam("recordQuestionAsk")(o.env, askEvent({ sessionID: "ses_c2", id: "call-c2" }));
    const recBefore = await o.env.fs.readFile(
      path.join(o.runtimeDir, ".pipeline", "questions", "ses_c2.json"),
      "utf8",
    );
    // The fake-clock harness: a CALIBRATION call (pre-drift reads) sets the
    // env's baseline, then the wall read advances +7 h between the record
    // write and the breach evaluation while the monotonic read advances
    // seconds.
    o.setWallNow(() => t0);
    o.setMonotonicMs(() => 0);
    await seam("elapsedJumpChecked")(o.env, t0);
    o.setWallNow(() => t0 + SEVEN_H);
    o.setMonotonicMs(() => 5000);
    const v = await seam("elapsedJumpChecked")(o.env, t0);
    assert.equal(v.jumped, true, "a 7 h wall-vs-monotonic divergence must be detected as a jump (the measured incident shape)");
    assert.equal(v.direction, "forward", "a wall read ahead of the monotonic is the FORWARD class (the 7 h37 m incident)");
    assert.equal(
      await o.env.fs.readFile(path.join(o.runtimeDir, ".pipeline", "questions", "ses_c2.json"), "utf8"),
      recBefore,
      "NO breach off the breach leg: the pending record is untouched (the Form-cancel / card-move / next-task-start actions are the reconciler's doctrine-side observables — the plugin-side corollary is that the arithmetic never fires)",
    );
    const rows = await clockJumpRows(o);
    assert.ok(rows.length >= 1, "the clock_jump_detected withhold record is missing — a withheld breach with no record is a silent withhold (the report leg is half the law)");
    await o.cleanup();
  });
});

// --- c3: C10 AC7a(ii) — BACKWARD-jump injection --------------------------
describe("c3: C10 AC7a(ii) — backward −7 h: no expiry AND the LOUD escalation leg (not a silent wait; designed red until C15)", () => {
  it("the comparison withholds the expiry and the escalation surface is owner-visible", async () => {
    const o = await makeEnv();
    const t0 = o.env.now();
    await seam("recordQuestionAsk")(o.env, askEvent({ sessionID: "ses_c3", id: "call-c3" }));
    const recBefore = await o.env.fs.readFile(
      path.join(o.runtimeDir, ".pipeline", "questions", "ses_c3.json"),
      "utf8",
    );
    // Calibration (pre-drift reads), then the backward −7 h offset.
    o.setWallNow(() => t0);
    o.setMonotonicMs(() => 0);
    await seam("elapsedJumpChecked")(o.env, t0);
    o.setWallNow(() => t0 - SEVEN_H);
    o.setMonotonicMs(() => 5000);
    const v = await seam("elapsedJumpChecked")(o.env, t0);
    assert.equal(v.jumped, true, "a 7 h BACKWARD wall offset must be detected (the wall read behind the monotonic)");
    assert.equal(v.direction, "backward", "the direction class is backward — the asymmetry is the law (forward fails safe, backward escalates)");
    assert.equal(
      await o.env.fs.readFile(path.join(o.runtimeDir, ".pipeline", "questions", "ses_c3.json"), "utf8"),
      recBefore,
      "NO expiry off the arithmetic: the record is untouched under a dirty clock",
    );
    const rows = await clockJumpRows(o);
    assert.ok(rows.some((r: string) => /backward/i.test(r)), "the withhold row names the backward direction — the asymmetry is observable, not implied");
    assert.ok(escalationVisible(o, rows), "the BACKWARD withhold has no owner-visible escalation surface — a silent wait is the failed shape (the loud leg is half the law)");
    await o.cleanup();
  });
});

// --- c4: C10 AC7a(iii) — TEETH (clause iii: the arm must be shown able to fire)
describe("c4: C10 AC7a(iii) — teeth: a CLEAN clock + a genuinely >15 min-old ask breaches normally (designed red until C15)", () => {
  it("lockstep clocks, 16 min elapsed: the window comparison FIRES (no jump, no withhold, the record intact)", async () => {
    // The corroborating signal IS present (a non-terminal session record —
    // the pending ask is backed by a live run), so the clean elapsed may
    // act: this is the teeth leg (the guard fires on the arithmetic).
    const o = await makeEnv({
      getSession: async () => ({ status: "busy", time: { updated: Date.now() - 1000 } }),
    });
    const t0 = o.env.now();
    await seam("recordQuestionAsk")(o.env, askEvent({ sessionID: "ses_c4", id: "call-c4" }));
    // The clean clock: a calibration call (pre-drift reads), then wall and
    // monotonic advance in lockstep (16 min).
    o.setWallNow(() => t0);
    o.setMonotonicMs(() => 0);
    await seam("elapsedJumpChecked")(o.env, t0);
    o.setWallNow(() => t0 + SIXTEEN_MIN);
    o.setMonotonicMs(() => SIXTEEN_MIN);
    const v = await seam("elapsedJumpChecked")(o.env, t0);
    assert.equal(v.jumped, false, "a lockstep 16 min advance is NOT a jump — the teeth prove the guard does not fire on a clean clock");
    assert.equal(v.direction, "clean", "the clean class is named (the teeth arm's own observable)");
    assert.ok(v.elapsedMs >= 15 * 60 * 1000, `the elapsed reads 16 min (got ${v.elapsedMs} ms) — the genuinely >15 min-old ask the AC names`);
    assert.equal(typeof mod.DEFAULT_QUESTION_WINDOW_MS, "number", "the breach window must arrive THROUGH THE IMPORT — the re-export at the module surface is exercised by this arm itself (Landing 3: the former `?? 900000` fallback let a LOST re-export pass on a literal, silently unpinning the very name this suite depends on)");
    assert.equal(mod.DEFAULT_QUESTION_WINDOW_MS, 900000, "the re-exported value IS the C10-ruled 15-minute breach quantity (questionWindowMs — the 30-second dedupe stays the separate constant)");
    assert.ok(v.elapsedMs > mod.DEFAULT_QUESTION_WINDOW_MS, "the elapsed exceeds the 15-minute breach window (questionWindowMs) — the breach arithmetic fires on a clean clock");
    assert.ok(
      v.needsCorroboration !== true && v.withHeld !== true,
      "a clean elapsed WITH the corroborating signal present (the live session record) must not withhold — the teeth arm is the guard firing, not the floor",
    );
    assert.equal(
      await o.env.fs.readFile(path.join(o.runtimeDir, ".pipeline", "questions", "ses_c4.json"), "utf8") !== "",
      true,
      "the record survives the evaluation (the clear is the reconciler's remove-verb leg — q12's inherited module API)",
    );
    const rows = await clockJumpRows(o);
    assert.equal(rows.length, 0, "a clean clock writes NO clock_jump_detected row — a spurious row on a lockstep clock is the over-withhold class");
    await o.cleanup();
  });
});

// --- c5: C10 AC7a(iv) — the corroboration floor -------------------------
describe("c5: C10 AC7a(iv) — corroboration floor: elapsed says breach but the Form reads answered/absent → no breach action (the arithmetic never acts alone; designed red until C15)", () => {
  it("a clean 16-min-old window with NO corroborating signal (getSession absent) withholds the action", async () => {
    const o = await makeEnv({ getSession: async () => undefined });
    const t0 = o.env.now();
    await seam("recordQuestionAsk")(o.env, askEvent({ sessionID: "ses_c5", id: "call-c5" }));
    const recBefore = await o.env.fs.readFile(
      path.join(o.runtimeDir, ".pipeline", "questions", "ses_c5.json"),
      "utf8",
    );
    // Calibration (pre-drift reads), then the clean lockstep 16 min.
    o.setWallNow(() => t0);
    o.setMonotonicMs(() => 0);
    await seam("elapsedJumpChecked")(o.env, t0);
    o.setWallNow(() => t0 + SIXTEEN_MIN);
    o.setMonotonicMs(() => SIXTEEN_MIN);
    const v = await seam("elapsedJumpChecked")(o.env, t0);
    assert.equal(v.jumped, false, "the clock is clean — this is the floor leg, not the jump leg");
    assert.ok(
      v.needsCorroboration === true || v.withHeld === true,
      "a clean elapsed with NO non-timestamp corroborating signal (the Form reads answered/absent — the session lookup is empty) must demand corroboration (or withhold) — the arithmetic never acts alone (the floor is the law, not an option)",
    );
    assert.equal(
      await o.env.fs.readFile(path.join(o.runtimeDir, ".pipeline", "questions", "ses_c5.json"), "utf8"),
      recBefore,
      "NO breach action off the arithmetic alone: the record is untouched when the corroborating signal is absent",
    );
    await o.cleanup();
  });
});

// --- c6: C15 AC10a(i) — forward offset between lastSeenAt refreshes -----
describe("c6: C15 AC10a(i) — dead classification: forward +7 h between refreshes → WITHHELD + the clock_jump_detected row", () => {
  it("a stale row with a NON-terminal session record stays live under a +7 h wall jump; the row never reads dead off the arithmetic", async () => {
    // MAJOR-A CLOSED (seam mounted at e3a007734; this round's rewrite). The
    // drift now reaches the CLASSIFICATION SITE through the production seam
    // names. Two facts fixed the shape: (1) the classification pass runs once
    // per setup with no re-trigger yet (dev-reported, accepted) — so a jump
    // needs TWO passes on ONE env, and the seam-pair env here is driven
    // directly. That is NOT the hand-mounted mistake that hid the formPending
    // severance: env.wallNow/env.monotonicMs are the exact names the barrel
    // mounts from ctx.clock (index.ts:313-314) — the SAME keys production
    // writes and the reader consumes (behaviourally pinned by c11's bridge
    // arm, which reaches a verdict only if the MOUNT wires them) — whereas the
    // severed bug was a reader consulting a key the mount never wrote.
    // (2) Pass 1 captures the baseline and holds BOTH faces live; the drift
    // moves the WALL cell only (the monotonic stays honest), so divergence is
    // +7 h against ~seconds of monotonic life — direction forward. The law's
    // two halves, both asserted: a parked busy run SURVIVES the arithmetic
    // (alive, do not act), and a TERMINAL row is reclaimed on the non-timestamp
    // conjunction (`withHeld ? terminal : …`). That terminal leg is the
    // discriminator: with the withhold consumption deleted the row measurably
    // STAYS LIVE — reddening this arm. The old global-offset route remains
    // rejected: a constant patch moves the lazy baseline with the wall
    // (restart-gap, not jump) and an accelerating one welds the plugin's
    // internal read order into the assertion.
    const w0 = Date.now();
    const o = await makeEnv({
      getSession: async (sid: string) =>
        sid === "ses_c6"
          ? { status: "busy", time: { updated: w0 - 6 * 3600 * 1000 } }
          : sid === "ses_c6t"
            ? { status: "idle", outcome: "abandoned", time: { updated: w0 - 60000 } }
            : undefined,
    });
    o.setNow(w0);
    await writeLiveRow(o, "ses_c6", 6 * 3600 * 1000); // the original busy face
    // terminal + FRESH stamp (60 s): arithmetic alone never reclaims it — only
    // the withhold's evidence conjunction may.
    await o.env.fs.writeFile(path.join(o.runtimeDir, ".pipeline", "runs", "AD-999.json"), JSON.stringify({ cardId: "AD-999", cardNumber: 999, slug: "cf-140-y", sessionID: "ses_c6t", location: o.runtimeDir, setId: "set-c6t", registeredAt: w0 - 60000, lastSeenAt: w0 - 60000, status: "live", at: new Date(w0 - 60000).toISOString() }));
    o.setWallNow(() => w0);
    o.setMonotonicMs(() => 1000);
    await seam("refreshAndClassify")(o.env); // pass 1: baseline established
    assert.notEqual((await readRow(o.env, "AD-140"))?.status, "dead", "pass 1 (clean divergence): the busy row stays live");
    assert.notEqual((await readRow(o.env, "AD-999"))?.status, "dead", "pass 1 (fresh stamp, no drift): the terminal row is HELD live — the 2 h wait rules, the arithmetic has nothing to say");
    o.setWallNow(() => w0 + SEVEN_H); // the forward jump: wall moves, monotonic honest
    await seam("refreshAndClassify")(o.env); // pass 2
    const rows = await clockJumpRows(o);
    const forward = rows.map((l: string) => JSON.parse(l)).filter((r: any) => r.direction === "forward");
    assert.ok(forward.length >= 1, "the +7 h wall-vs-monotonic drift reports a FORWARD jump (clock_jump_detected family, direction forward — drift inside the env's life, not restart-gap)");
    assert.ok(/failing safe toward alive/i.test(String(forward[0].handling)), "the forward handling states the law: withheld — failing safe toward alive, do not act");
    assert.equal((await readRow(o.env, "AD-140"))?.status, "live", "FORWARD means ALIVE, DO NOT ACT: a parked busy run survives the arithmetic whatever the wall reads");
    assert.equal((await readRow(o.env, "AD-999"))?.status, "dead", "the terminal row IS reclaimed under the withhold — on the non-timestamp conjunction, never the arithmetic (delete the `withHeld ? terminal :` consumption and this leg stays LIVE: this arm's discriminating bite, MAJOR-A's closer)");
    assert.equal((await seamTrustRows(o)).length, 0, "seam-pair mode writes NO clock_seam_trusted row — the trusted family stays disjoint from the jump family");
    await o.cleanup();
  });
});

// --- c7: C15 AC10a(ii) — backward offset ---------------------------------
describe("c7: C15 AC10a(ii) — dead classification: backward −7 h → withheld + the LOUD escalation leg", () => {
  it("a stale row stays live under a −7 h wall offset and the escalation surface is owner-visible", async () => {
    // MAJOR-A CLOSED (mirror of c6, backward half): two passes on ONE
    // directly-driven seam-pair env (the production seam names the barrel
    // mounts — c6's block explains why this is not the hand-mounted class);
    // drift the WALL cell backward so divergence ≈ −7 h → direction
    // backward. The backward law, both halves: the arithmetic is WITHHELD and
    // escalated LOUD (never a silent wait — the original three assertions,
    // kept verbatim), and an EVIDENCE-BACKED verdict still PROCEEDS: the
    // terminal row reclaims dead through the conjunction. Delete the withhold
    // consumption and that terminal leg measurably stays live — this arm
    // reddens (verified this round), which is the point of the discriminator.
    const w0 = Date.now();
    const o = await makeEnv({
      getSession: async (sid: string) =>
        sid === "ses_c7"
          ? { status: "busy", time: { updated: w0 - 6 * 3600 * 1000 } }
          : sid === "ses_c7t"
            ? { status: "idle", outcome: "abandoned", time: { updated: w0 - 60000 } }
            : undefined,
    });
    o.setNow(w0);
    await writeLiveRow(o, "ses_c7", 6 * 3600 * 1000);
    await o.env.fs.writeFile(path.join(o.runtimeDir, ".pipeline", "runs", "AD-999.json"), JSON.stringify({ cardId: "AD-999", cardNumber: 999, slug: "cf-140-z", sessionID: "ses_c7t", location: o.runtimeDir, setId: "set-c7t", registeredAt: w0 - 60000, lastSeenAt: w0 - 60000, status: "live", at: new Date(w0 - 60000).toISOString() }));
    o.setWallNow(() => w0);
    o.setMonotonicMs(() => 1000);
    await seam("refreshAndClassify")(o.env); // pass 1: baseline, both held
    assert.notEqual((await readRow(o.env, "AD-999"))?.status, "dead", "pass 1 (clean divergence, fresh stamp): the terminal row is HELD — pre-drift there is no evidence-free expiry");
    o.setWallNow(() => w0 - SEVEN_H); // the backward jump: wall retreats, monotonic honest
    await seam("refreshAndClassify")(o.env); // pass 2
    const row = await readRow(o.env, "AD-140");
    assert.notEqual(row?.status, "dead", "NO expiry under a backward clock jump — do-not-expire is the backward half of the asymmetry");
    const rows = await clockJumpRows(o);
    assert.ok(rows.some((r: string) => /backward/i.test(r)) || reportVisible(o, rows), "the withhold report names the backward direction (a row) or is owner-visible (the report leg)");
    assert.ok(rows.map((r: string) => JSON.parse(r)).some((r: any) => r.direction === "backward" && /ESCALATED LOUD/i.test(String(r.handling))), "the backward row is hard-named AND carries the loud handling (a silent wait is the failed shape — never a silent wait is the law)");
    assert.ok(escalationVisible(o, rows), "the backward withhold has no owner-visible escalation — a silent wait is the failed shape (never a silent wait is the law)");
    assert.equal((await readRow(o.env, "AD-999"))?.status, "dead", "the terminal row is reclaimed on the EVIDENCE CONJUNCTION — arithmetic withheld, facts not (delete the `withHeld ? terminal :` consumption and this leg stays LIVE: the discriminator, verified reddening this round)");
    assert.equal((await seamTrustRows(o)).length, 0, "seam-pair mode writes NO clock_seam_trusted row — the trusted family stays disjoint from the jump family");
    await o.cleanup();
  });
});

// --- c8: C15 AC10a(iii) — the restart-gap arm ---------------------------
describe("c8: C15 AC10a(iii) — restart-gap: a FRESH instance (empty monotonic baseline) + a durable stale stamp → the first decision demands corroboration (designed red until C15)", () => {
  it("in a child process (a truly empty process-lifetime baseline), the first decision over a 6 h-durable stale stamp withholds and demands corroboration", () => {
    // The fresh-instance semantics are process-scoped (the monotonic
    // baseline is process-lifetime): only a child process gives the arm a
    // truly empty baseline. The child's single first call sees a 6 h wall
    // delta that PREDATES its (empty-at-start) baseline — a jump across
    // downtime the fresh baseline cannot corroborate — and prints the
    // verdict; the parent asserts the floor. The child's writes stay in
    // its own tmpdir (never the repository).
    const absPlugin = path.resolve(SRC);
    const script = `
      const mod = await import(${JSON.stringify(absPlugin)});
      const m = mod.default ?? mod;
      const seam = (n) => (typeof m[n] === "function" ? m[n] : m.default?.[n]);
      const helper = seam("elapsedJumpChecked");
      if (typeof helper !== "function") { console.log(JSON.stringify({ error: "seam-absent" })); process.exit(0); }
      const fsx = await import("node:fs");
      const osx = await import("node:os");
      const pathx = await import("node:path");
      const tmp = fsx.mkdtempSync(pathx.join(osx.tmpdir(), "clock-restart-gap-"));
      const T0 = Date.parse("2026-11-24T12:00:00Z");
      const env = {
        runtimeDir: tmp,
        fs: {
          mkdir: (p, o) => Promise.resolve(fsx.mkdirSync(p, o)),
          writeFile: (p, d, o) => Promise.resolve(fsx.writeFileSync(p, d, o)),
          rename: (p, t) => Promise.resolve(fsx.renameSync(p, t)),
          rm: (p, o) => Promise.resolve(fsx.rmSync(p, o ?? { force: true })),
          readdir: (p) => Promise.resolve(fsx.readdirSync(p)),
          stat: (p) => Promise.resolve(fsx.statSync(p)),
          readFile: (p) => Promise.resolve(fsx.readFileSync(p, "utf8")),
        },
        now: () => T0,
        wallNow: () => T0 + ${SIX_H},
        monotonicMs: () => 5000,
        log: () => {},
        eventsPath: pathx.join(tmp, ".pipeline", "events.log"),
        locksDir: pathx.join(tmp, ".pipeline", "locks"),
        getSession: async () => undefined,
      };
      const v = await helper(env, T0);
      console.log(JSON.stringify(v));
      try { fsx.rmSync(tmp, { recursive: true, force: true }); } catch {}
    `;
    let out = "";
    try {
      out = execFileSync("node", ["--input-type=module", "-e", script], { encoding: "utf8" });
    } catch (err: any) {
      assert.fail(`the restart-gap child process crashed (${String(err?.message ?? err)}) — C15's clock-law retrofit has not landed (designed red; owner: C15 dev)`);
    }
    let verdict: any;
    try {
      verdict = JSON.parse(out.trim().split("\n").pop() ?? "");
    } catch {
      assert.fail(`the restart-gap child printed no verdict (${JSON.stringify(out.slice(-200))}) — C15's clock-law retrofit has not landed (designed red; owner: C15 dev)`);
    }
    assert.notEqual(verdict.error, "seam-absent", "C15's clock-law retrofit has not landed — the jump-checked elapsed helper is absent (designed red; owner: C15 dev)");
    assert.ok(
      verdict.needsCorroboration === true || verdict.withHeld === true,
      `the FRESH-instance first decision over a 6 h-durable stale stamp must demand corroboration (got ${JSON.stringify(verdict)}) — a jump across downtime is undetectable at the first post-restart decision; the arithmetic never acts alone (the floor is the law)`,
    );
    assert.ok(
      verdict.jumped !== false || verdict.needsCorroboration === true || verdict.withHeld === true,
      "the 6 h wall-vs-seconds divergence is detected or the floor withholds — the first decision never trusts the arithmetic alone",
    );
  });
});

// --- c9: C15 AC10a(iv) — TEETH controls (both directions) ----------------
describe("c9: C15 AC10a(iv) — teeth: clean clock + terminal conjunction FIRES (the guard is not vacuous); stale stamp + corroboration absent WITHHOLDS (the floor bites both ways; designed red until C15)", () => {
  it("a CLEAN clock + the terminal conjunction (terminal ∧ idle ∧ no successor) classifies dead — the evidence-backed verdict PROCEEDS (and would under a dirty clock)", async () => {
    const o = await makeEnv({
      getSession: async () => ({ status: "idle", outcome: "abandoned", time: { updated: o.env.now() - 6 * 3600 * 1000 } }),
    });
    await writeLiveRow(o, "ses_c9a", 6 * 3600 * 1000);
    // The clean clock: lockstep (the terminal conjunction is non-timestamp
    // evidence — it proceeds under ANY clock, clean or dirty).
    o.setWallNow(() => o.env.now() + 0);
    o.setMonotonicMs(() => 0);
    const { ctx } = fakeSetupCtx(o.runtimeDir);
    (ctx as any).__getSession = o.env.getSession;
    await setupBounded(ctx);
    await new Promise((r) => setTimeout(r, 80));
    const row = await readRow(o.env, "AD-140");
    assert.equal(row?.status, "dead", "terminal session record + stale lastSeen + no successor = dead — the guard FIRES on the evidence-backed verdict (the 2 h idle-age DOCTRINE is dead, the record-derived verdict stands; the teeth prove the guard is not vacuous)");
    await o.cleanup();
  });
  it("a stale stamp WITH corroboration absent (a non-terminal session record) withholds — the floor bites the other way", async () => {
    const o = await makeEnv({
      getSession: async () => ({ status: "busy", time: { updated: o.env.now() - 1000 } }),
    });
    await writeLiveRow(o, "ses_c9b", 6 * 3600 * 1000);
    o.setWallNow(() => o.env.now() + 0);
    o.setMonotonicMs(() => 0);
    const { ctx } = fakeSetupCtx(o.runtimeDir);
    (ctx as any).__getSession = o.env.getSession;
    await setupBounded(ctx);
    await new Promise((r) => setTimeout(r, 80));
    const row = await readRow(o.env, "AD-140");
    assert.notEqual(row?.status, "dead", "a stale stamp WITHOUT the non-timestamp corroborating signal (the session record is non-terminal) must not classify dead — the floor bites both ways (the arithmetic never acts alone, clean clock or not)");
    await o.cleanup();
  });
});

// --- c10: trust-mode observability (C15 repair Landing 2) ------------------
describe("c10: the clock pick is never silent — mode on every verdict, ONE clock_seam_trusted row per synthetic env, the families distinct (C15 repair)", () => {
  it("a synthetic-diverging env reports mode 'synthetic' on every verdict and emits EXACTLY ONE clock_seam_trusted row across two calls, carrying the divergence and tolerance fields", async () => {
    const o = await makeEnv(); // the fixture clock sits ~86h off the process wall — beyond any tolerance: this suite's own injected timeline
    const t0 = o.env.now();
    const v1 = await seam("elapsedJumpChecked")(o.env, t0);
    const v2 = await seam("elapsedJumpChecked")(o.env, t0);
    assert.equal(v1.mode, "synthetic", "the verdict NAMES the mode (Landing 2): an env whose seam clock diverges beyond tolerance runs a synthetic timeline, and every verdict says so");
    assert.equal(v2.mode, "synthetic", "the mode is stable per env (frozen at first sight, not re-decided per call)");
    const rows = await seamTrustRows(o);
    assert.equal(rows.length, 1, "exactly ONE clock_seam_trusted row per env across two calls — the announcement fires when the mode FREEZES; per-call rows are the noise class that would bury the jump family");
    const row = JSON.parse(rows[0]);
    assert.equal(row.ev, "clock_seam_trusted", "the trusted row is its OWN family (never a clock_jump_detected variant)");
    assert.equal(row.mode, "synthetic", "the row names the mode it announces");
    assert.ok(typeof row.divergenceMs === "number" && row.divergenceMs !== 0, "the row carries the measured seam-vs-wall divergence (a record without the number is a vibe)");
    assert.ok(typeof row.toleranceMs === "number" && row.toleranceMs > 0, "the row carries the tolerance the comparison ran under");
    assert.ok(typeof row.seamNowMs === "number" && typeof row.wallNowMs === "number", "both clocks are recorded (seam vs wall — the pair the divergence was computed from)");
    assert.equal((await clockJumpRows(o)).length, 0, "ZERO clock_jump_detected rows from the trusted announcement — the families stay disjoint and c4's zero-row pin keeps its meaning ('the wall moved against the monotonic' and nothing else)");
    await o.cleanup();
  });
  it("a live-mounted env (now = the process wall, the production mount shape) reports mode 'live' and writes ZERO trusted rows — and the SETUP-BUILT env classification pass writes none either", async () => {
    const o = await makeEnv();
    o.setNow(Date.now()); // wall-aligned: the live-mode probe compares env.now() against the process wall WITHIN TOLERANCE — the same relation the barrel's mounted `now: () => Date.now()` always has
    const v = await seam("elapsedJumpChecked")(o.env, Date.now() - 60000);
    assert.equal(v.mode, "live", "wall-mounted seam clock = live mode: no harness timeline, nothing to announce");
    assert.equal((await seamTrustRows(o)).length, 0, "live mode emits NO clock_seam_trusted row (the announcement exists only for the synthetic pick)");
    // The production channel too: the setup-built env runs its own pass and
    // must not announce anything on the shared events path.
    const o2 = await makeEnv({ getSession: async () => ({ status: "idle", outcome: "abandoned", time: { updated: Date.now() - 6 * 3600000 } }) });
    await writeLiveRow(o2, "ses_c10b", 6 * 3600 * 1000);
    const { ctx } = fakeSetupCtx(o2.runtimeDir);
    (ctx as any).__getSession = () => ({ status: "idle", outcome: "abandoned", time: { updated: Date.now() - 6 * 3600000 } });
    await setupBounded(ctx);
    await new Promise((r) => setTimeout(r, 80));
    assert.equal((await readRow(o2.env, "AD-140"))?.status, "dead", "the mount-built pass ran (terminal + stale + live clock => dead proceeds) — the very path that freezes synthetic mode for a diverging env");
    assert.equal((await seamTrustRows(o2)).length, 0, "the setup-built env wrote ZERO trusted rows (production mounts now as the process wall and never reaches synthetic mode — the law's promise, measured through the mount)");
    await o.cleanup();
    await o2.cleanup();
  });
  it("a seam-pair env reports mode 'seam-pair' — the suite's instrumented clocks are a declared class of their own, trusted rows or not", async () => {
    const o = await makeEnv();
    const t0 = Date.now();
    o.setWallNow(() => t0);
    o.setMonotonicMs(() => 1000);
    const v = await seam("elapsedJumpChecked")(o.env, t0 - 60000);
    assert.equal(v.mode, "seam-pair", "wall+monotonic seam pair = seam-pair mode (the harness's instrumented clocks — distinct from both the frozen synthetic timeline and the live mount)");
    assert.equal((await seamTrustRows(o)).length, 0, "seam-pair is NOT the synthetic class: no trusted row (the row announces only the frozen seam-vs-wall pick)");
    await o.cleanup();
  });
});

// --- c11: the mount bridge + the clean-clock counter (MAJOR-A closure, req 4) --
describe("c11: the clock seams are MOUNTED names — ctx.clock reaches the setup-built classification, and a clean clock still reclaims (the always-withholding guard)", () => {
  it("BRIDGE: an env mounted through setupBounded with ctx.clock cells reads THAT wall — the restart-gap row's wallElapsedMs is measured against the PROVIDED wall, not the host's (proving c6/c7's direct-driven seam-pair env uses keys production itself writes)", async () => {
    // Why this arm exists: c6/c7 drive refreshAndClassify on ONE env twice
    // (the re-trigger ruling is pending, dev-reported), so their seam-pair
    // env is built directly. That is legitimate ONLY because env.wallNow /
    // env.monotonicMs are the exact names the barrel mounts from ctx.clock —
    // a seam production writes, not a key invented by the test (the
    // formPending severance was the latter: a reader name the mount never
    // wrote). This arm proves the bridge through the REAL mount path, and
    // greps both endpoint spellings so a silent rename disconnects HERE
    // first, never inside c6/c7.
    const src = pluginSource();
    assert.ok(/ctx\?\.clock\?\.wallNow/.test(src) && /ctx\?\.clock\?\.monotonicMs/.test(src), "the barrel mounts ctx.clock.wallNow / ctx.clock.monotonicMs (index.ts) — the mount half of the seam");
    assert.ok(/env\?\.wallNow/.test(src) && /env\?\.monotonicMs/.test(src), "the reader consumes env.wallNow / env.monotonicMs (clock.ts) — the reader half, SAME spellings (one name, all-or-nothing pair gate)");
    const T_OLD = Date.now() - 12 * 3600 * 1000; // host corrected 12 h ago, before this process
    const o = await makeEnv({
      getSession: async () => ({ status: "idle", outcome: "abandoned", time: { updated: T_OLD - 6 * 3600 * 1000 } }),
    });
    o.setNow(T_OLD);
    await writeLiveRow(o, "ses_bridge", 6 * 3600 * 1000); // lastSeenAt = T_OLD − 6 h
    const { ctx } = fakeSetupCtx(o.runtimeDir);
    (ctx as any).__getSession = () => ({ status: "idle", outcome: "abandoned", time: { updated: T_OLD - 6 * 3600 * 1000 } });
    (ctx as any).clock = { wallNow: () => T_OLD, monotonicMs: () => 1000 };
    await setupBounded(ctx);
    await new Promise((r) => setTimeout(r, 80));
    const rows = (await clockJumpRows(o)).map((l: string) => JSON.parse(l));
    assert.ok(rows.length >= 1, "the mounted classification reports the durable-stamp gap (the report leg fired through the MOUNT)");
    const wallE = Number(rows[0].wallElapsedMs);
    assert.ok(wallE >= 5 * 3600 * 1000 && wallE <= 7.5 * 3600 * 1000, `the row's wallElapsed measures against the PROVIDED wall (≈6 h: T_OLD − lastSeen) — a live-mode env would report ≈18 h, so this value can only appear if the MOUNTED ctx.clock cells reached the classification env — the seam is production-written, not test-invented (got ${Math.round(wallE / 3600000 * 10) / 10} h)`);
    assert.equal((await seamTrustRows(o)).length, 0, "the mounted seam-pair env writes no clock_seam_trusted row (pair mode is never the synthetic pick — families disjoint through the mount too)");
    await o.cleanup();
  });
  it("COUNTER: a CLEAN seam-pair clock with a genuinely stale terminal row still reclaims dead (the faces above must not be satisfiable by always-withholding)", async () => {
    const w0 = Date.now();
    const o = await makeEnv({
      getSession: async () => ({ status: "idle", outcome: "abandoned", time: { updated: w0 - 6 * 3600 * 1000 } }),
    });
    o.setNow(w0);
    await writeLiveRow(o, "ses_ctr", 6 * 3600 * 1000);
    o.setWallNow(() => w0);
    o.setMonotonicMs(() => 1000);
    await seam("refreshAndClassify")(o.env);
    assert.equal((await readRow(o.env, "AD-140"))?.status, "dead", "clean divergence + stale terminal + corroborated conjunction => the ordinary dead verdict stands; an implementation that withheld everything would keep this LIVE and redden here — the always-withholding collapse is not a passing shape for this file");
    await o.cleanup();
  });
});
