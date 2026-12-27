// C15 acceptance checks (2026/2026-11-cf-140-feat-agent-card-reconcile): the
// the lease-era plugin's COMPACTION CONTRACT re-homed VERBATIM into
// card-runner (the
// OQ3 repo-wide ruling) — (h1) the compaction battery, (h5) the single-owner
// compaction scan + the T15-untouched byte-diff arm + the opencode.jsonc
// comment re-point + the M4 no-op-predicate re-wording, (h6) the C15
// allow-list grep (AC7).
//
// Succession record (C15 Tasks: the four lease test-family files retire
// WITH this record — every contract either (a) migrated or (b) died with its
// mechanism): the X2 FULL-leg battery, the X3 generic leg, the X4
// compaction-failed record-only wedge and the once-registered process-wide
// hook migrate HERE (the pointer law, the entry-keyed note, the degrade
// laws — verbatim). The cardId weave re-points at the C14 run registry
// (the claims map dies with the lease). The mechanism-retired families are
// recorded in the plan's Out-of-scope rulings: beats, throttle, lock-lost,
// reaper detection, .reaped/ forensics, 2 h staleness, shared, occupied —
// none of them had a compaction leg, so nothing compaction-owned dies.
//
// Red before C15: the card-runner compaction leg does not exist yet, so the
// import below fails the whole file with ERR_MODULE_NOT_FOUND — an honest
// structural red naming the missing implementation, never a broken harness.
// At the C15 tip (the lease-era plugin deleted) this file is the ONLY
// compaction coverage in the repo (the four lease suites are gone).
//
// Double-hook window law (C15 Notes for dev): the lease-era plugin is deleted in
// the SAME commit that registers card-runner's compaction hook — two live
// hooks would double-rewrite summaries between commits (hot-reload). The
// h5 single-owner scan is the standing pin for that law after the cutover.
//
// Run from the repo root: node --test tests/opencode/card-runner-compaction.test.ts
// (Node v26 type-strips the .ts directly; no build step, no npm deps, no
// network — the fakes below are the only collaborators; the registry join
// runs against real tmp dirs).
//
// SEAM CONTRACT (what dev must export from .opencode/plugin/card-runner/
// index.ts — the C03 core + C04 hook surface + C08 question leg + C10
// clearQuestionRecord + C12 detection leg + C13 forge leg + C14 registry/
// firewall/verbs are additive; C15 adds the compaction re-home, the
// commands, the dead-run alert legs and the config consolidation):
//   handleCompaction(env, event) — the re-homed compaction handler (verbatim
//     move from the lease-era plugin; the event shape is the host's:
//     {sessionID, agent, request} where request is rewritten IN PLACE —
//     request.text / request.system). The pointer law (D9): the summary is
//     pointer-shaped — it names what the successor must do, never what was
//     done: the text must carry /omit what has been done/i, /files are the
//     bus/i, /open questions/i and the current chunk id. FULL leg (the
//     HANDOFF_FULL_AGENTS members — six coord names + agent-card-reconcile;
//     agent-board-dispatch DROPS at C17's Q-B retirement — the agent is
//     deleted, so its pointer variant goes too): the pointer summary +
//     ONE keyed note via instructions.entry.put({sessionID, key:
//     "pipeline-handoff", value}) — the verified v2.3.0 shape; the legacy
//     {key, text} shape throws on the host, so sending it would lose the
//     note. The note opens with /compaction just fired/i and carries the
//     successor bootstrap: spawn the successor, make the plan-folder state
//     current FIRST (STATE.json), release with outcome handoff (coord) /
//     end after the fresh spawn (dispatcher). The cardId weave: a session
//     whose REGISTRY row (C14) maps it names its card in the pointer WHEN
//     PRESENT; an unmapped session must not leak undefined/null. Generic
//     leg (every other agent, incl. undefined/null): the same pointer law +
//     the generic bootstrap note (/successor|bootstrap/i, the context files
//     / plan folder) and NO lock/card protocol (release the lock /
//     pipeline_claim / outcome handoff must not appear — the full leg's
//     machinery would misfire there). Capability gate: a host without the
//     instructions seam degrades silently — the summary leg carries the law
//     on builds without the seam, the missed note costs nothing. A throwing
//     entry seam costs a note, never the session. A missing/unshaped event
//     degrades silently (no throw, no puts). Disposal: the setup cleanup
//     return disposes the event pump — a compaction.failed after cleanup
//     records nothing.
//   setup(ctx) — ADDITIONALLY registers the ONE process-wide
//     ctx.session.hook("compaction") (exactly once per process — NOT a
//     per-agent set; the repo-wide single-owner law, EXPLORE §6, pinned in
//     h5). The session.compaction.failed RECORD-ONLY listener (X4 re-home,
//     verbatim): an audit row per failed compaction — {sessionID, agent
//     (fallback "unknown"), error excerpt, cardId + setId from the REGISTRY
//     row (C14; unmapped => null — there is no filter to spare a row), at}
//     + a logNote; a mapped child inherits the root mapping (the
//     question-notify child filter is NOT copied); NO dedupe — the repeat
//     IS the #56784 wedge signal; zero-branch law: the registry row stays
//     byte-identical, no other audit line, the executing surface untouched;
//     the listener reaches NO notify/HA surface (record-only — the plugin's
//     phone surface is the C15 dead-run leg, never the wedge).
//   The M4 no-op writer predicate re-wording (boards skill, source + mirror):
//     the No-op marker subsection's predicate sentence moves from "a run
//     that ends without ever claiming" to "zero successful run
//     REGISTRATIONS (a pipeline_claim ok-answer)" — writer predicate only;
//     the reader conjunction (openchamber.kind==="scheduled" ∧
//     pipelineNoop.reason non-empty), the six-token vocabulary, the
//     token-agnostic reader, the archive exit and the recipe ALL stay
//     byte-stable (the N-suite pins own those — this file pins the
//     re-worded sentence only, the N-suite stays untouched per the ticket
//     ledger ruling).
//   ZERO ctx.storage (M1); never-throw on every new arm.

import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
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
  const runtimeDir = overrides.runtimeDir ?? (await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-compaction-")));
  const puts: any[] = [];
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
    notify: overrides.notify ?? (async () => undefined),
    instructions:
      overrides.instructionsAbsent === true
        ? undefined
        : {
            entry: {
              put: async (input: any) => {
                if (overrides.putStrict) {
                  // The verified v2.3.0 host shape: {sessionID, key, value}.
                  // The legacy {key, text} shape THROWS on the host — a
                  // recorder that enforces it makes any old-shape send fail
                  // the arm instead of silently passing.
                  if (typeof input?.key !== "string" || input?.text !== undefined || input?.value === undefined) {
                    throw new Error("host rejected the legacy {key, text} shape");
                  }
                }
                puts.push(input);
              },
              remove: async () => undefined,
            },
          },
  };
  return {
    env,
    setNow: (n: number) => {
      now = n;
    },
    logLines,
    puts,
    cleanup: () => fs.rm(runtimeDir, { recursive: true, force: true }),
  };
}

function sha256(p: string): string {
  return createHash("sha256").update(readFileSync(p)).digest("hex");
}

// --- h1: the compaction battery (the X2/X3/X4 re-home, verbatim contract) --
describe("h1: the compaction re-home — pointer law, the entry-keyed note, the registry weave, the wedge (C15 task, AC2)", () => {
  // The C15 list: six coord names + the reconciler + the dispatcher (which
  // stays until C17's retirement — a still-loadable agent keeps its pointer
  // variant).
  // C17 Q-B re-point: the dispatch name drops — the retired agent leaves
  // the FULL set with its deletion (a zombie entry would re-wire a dead
  // wake surface).
  // cf-197 C10 Q-A re-pin (owner ruled 2026-12-11, dev commit ccac17c9f):
  // `agent-coord` and `agent-board-coord` drop the same way — C05 deleted
  // the alias sources, so no loadable session can ever select the FULL leg
  // under those names. Both join the generic-leg battery below, where a
  // zombie roster entry WOULD redden.
  // AD-386 C04 + AD-379 C04 re-pin: the roster is the two coord survivors +
  // dep-coord + the reconciler (the four former coord sources retired in one
  // roster collapse; the topology ruling subsumed agent-local-coord).
  const FULL = ["agent-coord", "agent-card-reconcile"];

  for (const agent of FULL) {
    it(`${agent}: pointer-shape summary + the keyed handoff note`, async () => {
      const o = await makeEnv({ putStrict: true });
      const request: any = { text: "", system: "" };
      await seam("handleCompaction")(o.env, { sessionID: "ses_x", agent, request });
      const sum = `${request.text ?? ""} ${request.system ?? ""}`;
      assert.match(sum, /omit what has been done/i, "the pointer law is explicit: what's-done/what's-next stays OUT — the successor re-reads the plan folder (D9 dodges the #59110 class)");
      assert.match(sum, /files are the bus/i, "the summary names the shared-memory law it points at");
      assert.match(sum, /open questions/i, "the pointer carries the open questions");
      assert.match(sum, /chunk/i, "and the current chunk id + state");
      assert.equal(o.puts.length, 1, "exactly one instructions.entry per compaction");
      const put = o.puts[0];
      assert.equal(put.key, "pipeline-handoff", "the note is KEYS on HANDOFF_ENTRY_KEY (the v2.3.0 verified shape — the legacy {key, text} shape throws on the host)");
      assert.ok(typeof put.value === "string" && put.value.length > 0, "the note rides the `value` field (shape pin — a {key, text} send would have thrown in the recorder)");
      assert.equal(put.text, undefined, "no `text` field — the legacy shape is dead");
      assert.match(put.value ?? "", /compaction just fired/i, "the note opens as the event it answers");
      assert.match(put.value ?? "", /successor/i, "spawn the successor");
      assert.match(put.value ?? "", /STATE\.json/, "make the plan-folder state current FIRST");
      assert.match(put.value ?? "", /handoff/i, "release with outcome handoff (coord) / end after the fresh spawn (dispatcher)");
      await o.cleanup();
    });
  }

  it("the card id rides the pointer WHEN the session holds a registry row (the C14 join — the claims map is dead)", async () => {
    const o = await makeEnv();
    const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(runs, { recursive: true });
    const t = o.env.now();
    await o.env.fs.writeFile(
      path.join(runs, "AD-140.json"),
      JSON.stringify({ cardId: "AD-140", cardNumber: 140, slug: "cf-140-x", sessionID: "ses_x", location: "/tmp/wt", setId: "set-x", registeredAt: t, lastSeenAt: t, status: "live", at: new Date(t).toISOString() }),
    );
    const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    const request: any = { text: "", system: "" };
    await seam("handleCompaction")(o.env, { sessionID: "ses_x", agent: "agent-coord", request });
    const sum = `${request.text ?? ""} ${request.system ?? ""}`;
    assert.match(sum, /AD-140/, "a registry-mapped session names its card in the pointer (C15: the weave reads the registry, not the claims map)");
    await o.cleanup();
  });

  it("an unmapped session must not leak an undefined card into the summary", async () => {
    const o = await makeEnv();
    const request: any = { text: "", system: "" };
    await seam("handleCompaction")(o.env, { sessionID: "ses_y", agent: "agent-coord", request });
    assert.doesNotMatch(`${request.text} ${request.system}`, /undefined|null/, "no mapping must not leak an undefined card into the summary");
    await o.cleanup();
  });

  it("a throwing entry seam costs a note, never the session (capability gate)", async () => {
    const o = await makeEnv();
    o.env.instructions = {
      entry: {
        put: async () => {
          throw new Error("entry put failed");
        },
        remove: async () => undefined,
      },
    };
    const request: any = { text: "", system: "" };
    await assert.doesNotReject(
      () => seam("handleCompaction")(o.env, { sessionID: "ses_x", agent: "agent-coord", request }),
      "the entry failure must never throw the turn",
    );
    assert.match(`${request.text} ${request.system}`, /omit what has been done/i, "the summary leg survived the entry failure — one cost is the missed note, never the turn");
    await o.cleanup();
  });

  it("a host WITHOUT the instructions seam degrades silently — the summary leg carries the law", async () => {
    const o = await makeEnv({ instructionsAbsent: true });
    const request: any = { text: "", system: "" };
    await assert.doesNotReject(() => seam("handleCompaction")(o.env, { sessionID: "ses_x", agent: "agent-coord", request }));
    assert.match(`${request.text} ${request.system}`, /omit what has been done/i, "the capability-gate law: the summary leg stands on builds without the seam");
    await o.cleanup();
  });

  for (const agent of ["agent-test", "agent-dev", "agent-deploy", "agent-board", "agent-board-coord", "agent-variant-coord", "agent-dep-coord", "code", "planner", "debug", undefined, null]) {
    it(`${String(agent)}: the pointer-shape summary + the generic bootstrap note, no lock/card protocol`, async () => {
      const o = await makeEnv();
      const request: any = { text: "", system: "" };
      await seam("handleCompaction")(o.env, { sessionID: "ses_g", agent, request });
      const sum = `${request.text ?? ""} ${request.system ?? ""}`;
      assert.match(sum, /omit what has been done/i, "the generic leg keeps the same pointer law — the blast radius IS the repo-wide re-shape (OQ3 ruling)");
      assert.match(sum, /context files|plan.?folder/i, "and points the successor at the context files");
      assert.equal(o.puts.length, 1, "the generic leg still lands exactly one note");
      const note = o.puts[0].value ?? o.puts[0].text ?? "";
      assert.match(String(note), /compaction just fired/i);
      assert.match(String(note), /successor|bootstrap/i, "the note is the generic successor-bootstrap shape");
      assert.doesNotMatch(String(note), /release the lock|pipeline_claim|outcome handoff/i, "non-coord sessions get NO lock/card protocol (the full leg's machinery would misfire there)");
      await o.cleanup();
    });
  }

  it("missing/unshaped events degrade silently: no throw, no puts", async () => {
    const o = await makeEnv();
    for (const junk of [null, undefined, {}, { type: "something-else" }, { agent: "agent-coord" }]) {
      await assert.doesNotReject(() => seam("handleCompaction")(o.env, junk as any));
    }
    assert.equal(o.puts.length, 0, "an event without a sessionID carries no session to instruct");
    await o.cleanup();
  });

  it("setup registers the compaction hook exactly once (process-wide, no per-agent set)", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await drainEvents(50);
    const n = seen.hookNames.filter((x: string) => x === "compaction").length;
    assert.equal(n, 1, `exactly one process-wide compaction hook (repo-wide, the OQ3 ruling — NOT a per-agent set), saw ${JSON.stringify(seen.hookNames)}`);
    await o.cleanup();
  });
});

// --- ad381: the compaction note carries the skills-to-load clause + order law
// (AD-376 C06, AC1 + Q11 roster). The note today is generic (Scout D §1: no
// per-agent seam — the cheapest travel is a constant branch on event.agent);
// these arms are designed-red until C06 dev lands the clause, and the
// dep-coord roster arm is designed-red until C04 lands HANDOFF_FULL_AGENTS.
describe("ad381: the handoff note's skills clause + the order law (C06 AC1)", () => {
  it("the FULL leg's note names the skills to load and orders them (MUST-load first, then handoff-named)", async () => {
    const o = await makeEnv({ putStrict: true });
    const request: any = { text: "", system: "" };
    await seam("handleCompaction")(o.env, { sessionID: "ses_sk", agent: "agent-coord", request });
    assert.equal(o.puts.length, 1);
    const note = String(o.puts[0].value ?? "");
    assert.match(note, /skill/i, "the note carries a skills-to-load clause (C06 AC1 — the skills are named in the note today by no carrier)");
    assert.match(note, /MUST-load[^.]{0,120}first|first[^.]{0,120}MUST-load/i,
      "the post-compaction order is law: MUST-load skills FIRST, then handoff-named skills (C06 AC1)");
    await o.cleanup();
  });

  it("the reconciler's handoff note names /wekan (not the deleted /wekan-mcp) in its skills clause (C07 review minor, folded into C09)", async () => {
    const o = await makeEnv({ putStrict: true });
    const request: any = { text: "", system: "" };
    await seam("handleCompaction")(o.env, { sessionID: "ses_rec", agent: "agent-card-reconcile", request });
    assert.equal(o.puts.length, 1);
    const note = String(o.puts[0].value ?? "");
    assert.ok(note.includes("/wekan"), "the reconciler trio names the folded /wekan skill");
    assert.ok(!note.includes("/wekan-mcp"), "the deleted /wekan-mcp load name must not survive in the handoff note");
    await o.cleanup();
  });

  it("agent-coord lands the FULL leg (AD-504 C01: the single coord joins HANDOFF_FULL_AGENTS — re-verified here)", async () => {
    const o = await makeEnv({ putStrict: true });
    const request: any = { text: "", system: "" };
    await seam("handleCompaction")(o.env, { sessionID: "ses_dc", agent: "agent-coord", request });
    assert.equal(o.puts.length, 1);
    const note = String(o.puts[0].value ?? "");
    assert.match(note, /STATE\.json/, "a coord compaction rides the FULL handoff (STATE.json current FIRST) — the generic note would leave the coord successor unbootstrapped");
    assert.match(note, /handoff/i, "and the handoff release wording");
    await o.cleanup();
  });

  it("HANDOFF_FULL_AGENTS carries agent-coord by name (the roster literal — a zombie or missing entry is the silent class)", () => {
    const src = readFileSync(".opencode/plugin/card-runner/compaction.ts", "utf8");
    const m = /HANDOFF_FULL_AGENTS[^=]*=\s*\[([^\]]*)\]/.exec(src);
    assert.ok(m, "HANDOFF_FULL_AGENTS literal not found in compaction.ts");
    assert.ok(m[1].includes('"agent-coord"') || m[1].includes("'agent-coord'"),
      "agent-coord is absent from HANDOFF_FULL_AGENTS (AD-504 C01)");
    for (const retired of ["agent-board-coord", "agent-variant-coord", "agent-dep-coord"]) {
      assert.ok(!m[1].includes(`"${retired}"`) && !m[1].includes(`'${retired}'`), `${retired} must not be a live HANDOFF_FULL_AGENTS entry (legacy only)`);
    }
  });
});

// --- h1 (wedge): the compaction-failed record-only listener (X4 re-home) ----
describe("h1-wedge: session.compaction.failed — record-only, registry join, no dedupe (C15 task)", () => {
  const ERR = { type: "compaction_failed", message: "Compaction summary reached the output token limit" };
  const failed = (sessionID: string, extra: any = {}) => ({
    type: "session.compaction.failed",
    data: { sessionID, agent: "agent-test", error: ERR, ...extra },
  });

  async function registryRow(o: Awaited<ReturnType<typeof makeEnv>>, sessionID: string) {
    const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(runs, { recursive: true });
    const t = o.env.now();
    await o.env.fs.writeFile(
      path.join(runs, "AD-140.json"),
      JSON.stringify({ cardId: "AD-140", cardNumber: 140, slug: "cf-140-x", sessionID, location: "/tmp/wt", setId: "set-1", registeredAt: t, lastSeenAt: t, status: "live", at: new Date(t).toISOString() }),
    );
  }

  function failedRows(env: any): any[] {
    try {
      // readFileSync would throw on the absent file — the tolerant read is
      // the arm's own degrade path.
      return readFileSyncSafe(env.eventsPath).split("\n").filter((l: string) => l.trim()).map((l: string) => JSON.parse(l)).filter((l: any) => l.ev === "compaction_failed");
    } catch {
      return [];
    }
  }

  it("audit row per envelope shape — data, data.info, flat (AC1)", async () => {
    for (const event of [
      failed("ses_a"),
      { type: "session.compaction.failed", data: { info: { sessionID: "ses_a", agent: "agent-test", error: ERR } } },
      { type: "session.compaction.failed", sessionID: "ses_a", agent: "agent-test", error: ERR },
    ]) {
      const o = await makeEnv();
      const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
      await setupBounded(ctx);
      await seam("handleEvent")(o.env, event as any);
      const rows = failedRows(o.env);
      assert.equal(rows.length, 1, `shape ${JSON.stringify(event).slice(0, 60)}: exactly one audit row per failed compaction`);
      assert.equal(rows[0].sessionID, "ses_a");
      assert.equal(rows[0].agent, "agent-test");
      assert.match(JSON.stringify(rows[0].error ?? ""), /output token limit/, "the error excerpt rides the row");
      assert.ok(o.logLines.some((l: string) => /compaction/i.test(l)), "every record also lands a logNote line");
      await o.cleanup();
    }
  });

  it("agent falls back to 'unknown' when the envelope omits it", async () => {
    const o = await makeEnv();
    const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await seam("handleEvent")(o.env, { type: "session.compaction.failed", data: { sessionID: "ses_u", error: ERR } } as any);
    const rows = failedRows(o.env);
    assert.equal(rows.length, 1);
    assert.equal(rows[0].agent, "unknown", "unreadable agent records as unknown, never drops the row");
    await o.cleanup();
  });

  it("a registry-mapped session lands cardId + setId; an unmapped session lands null (the C14 join)", async () => {
    const o = await makeEnv();
    await registryRow(o, "s1");
    const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await seam("handleEvent")(o.env, failed("s1") as any);
    const rows = failedRows(o.env);
    assert.equal(rows.length, 1);
    assert.equal(rows[0].cardId, "AD-140", "the registry row the session holds rides the wedge row (C15: the weave reads the registry)");
    assert.ok(rows[0].setId, "and its setId");
    const o2 = await makeEnv();
    const { ctx: ctx2 } = fakeSetupCtx({ runtimeDir: o2.env.runtimeDir });
    await setupBounded(ctx2);
    await seam("handleEvent")(o2.env, failed("ses_orphan") as any);
    const orphans = failedRows(o2.env);
    assert.equal(orphans.length, 1, "unmapped sessions STILL record — there is no filter to spare a row");
    assert.equal(orphans[0].cardId ?? null, null, "no registry row maps, so cardId is null");
    assert.equal(orphans[0].setId ?? null, null);
    await o.cleanup();
    await o2.cleanup();
  });

  it("child sessions record like roots — the qn child filter is NOT copied (C14 child map)", async () => {
    const o = await makeEnv();
    await registryRow(o, "s1");
    const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await seam("handleEvent")(o.env, { type: "session.created", data: { sessionID: "ses_c", parentID: "s1" } } as any);
    await seam("handleEvent")(o.env, failed("ses_c") as any);
    const rows = failedRows(o.env);
    assert.equal(rows.length, 1, "record-every-event: a mapped child's failure records too");
    assert.equal(rows[0].cardId, "AD-140", "the mapped child inherits the root mapping onto the row");
    await o.cleanup();
  });

  it("two consecutive failures on the same session = two rows — no dedupe (#56784)", async () => {
    const o = await makeEnv();
    const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await seam("handleEvent")(o.env, failed("ses_d") as any);
    await seam("handleEvent")(o.env, failed("ses_d") as any);
    assert.equal(failedRows(o.env).length, 2, "the REPEAT is the wedge-class signal the listener exists to record — dedupe would erase it");
    await o.cleanup();
  });

  it("RECORD ONLY — the registry row stays byte-identical and no other audit line lands", async () => {
    const o = await makeEnv();
    await registryRow(o, "s1");
    const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
    const before = await o.env.fs.readFile(path.join(runs, "AD-140.json"), "utf8");
    const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    const beforeCount = readFileSyncSafe(o.env.eventsPath)
      .split("\n")
      .filter((l: string) => l.trim()).length;
    await seam("handleEvent")(o.env, failed("s1") as any);
    const after = await o.env.fs.readFile(path.join(runs, "AD-140.json"), "utf8");
    assert.equal(after, before, "the wedge listener must not touch the registry row (the zero-branch law — no beats exist here at all)");
    const rows = readFileSyncSafe(o.env.eventsPath)
      .split("\n")
      .filter((l: string) => l.trim());
    assert.equal(rows.length - beforeCount, 1, "exactly one line lands — the audit row");
    assert.equal(JSON.parse(rows[rows.length - 1]).ev, "compaction_failed");
    await o.cleanup();
  });

  it("non-compaction events produce no wedge rows; the listener never notifies", async () => {
    const o = await makeEnv();
    let notifyCalls = 0;
    o.env.notify = async () => {
      notifyCalls++;
    };
    const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await seam("handleEvent")(o.env, { type: "session.created", data: { sessionID: "ses_c", parentID: "s1" } } as any);
    await seam("handleEvent")(o.env, { type: "session.execution.started", data: { sessionID: "s1" } } as any);
    await seam("handleEvent")(o.env, { type: "session.execution.succeeded", data: { sessionID: "s1" } } as any);
    assert.equal(failedRows(o.env).length, 0, "the listener branches on NOTHING but the failed-compaction event");
    await seam("handleEvent")(o.env, failed("s1") as any);
    assert.equal(failedRows(o.env).length, 1, "the record lands");
    assert.equal(notifyCalls, 0, "D32 record-only law: the wedge listener reaches no notify/HA surface — the plugin's phone surface is the C15 dead-run leg, never the wedge");
    await o.cleanup();
  });

  it("disposal on unload: after the cleanup return, a failed event records nothing", async () => {
    const o = await makeEnv();
    const { ctx, events } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    const cleanup = await setupBounded(ctx);
    if (typeof cleanup !== "function") {
      throw new Error("setup must return the cleanup/dispose function (the disposal-on-unload contract)");
    }
    // MECHANISM-EXECUTING control (clause (iii), the C15 duty folded in early
    // because it is this suite's own shape): a pre-disposal stream event must
    // RECORD — it proves the pump is wired and consuming the event surface.
    // Without it the post-cleanup zero can come from an unwired stream
    // instead of the disposal (the vacuous-green this arm used to be: the
    // direct seam call bypassed the pump that cleanup() aborts).
    events.push(failed("ses_pre"));
    await drainEvents(80);
    assert.equal(failedRows(o.env).length, 1, "the LIVE pump records a stream-delivered failed event (the route is alive — the assertion below can fail)");
    cleanup();
    events.push(failed("ses_d"));
    await drainEvents(80);
    assert.equal(failedRows(o.env).length, 1, "a disposed pump records NOTHING NEW — the wedge leg dies with the unload (no timer to clear, the pump IS the leg); a second row here means the abort never stopped the consumer (the N-2 hot-reload leak)");
    await assert.doesNotReject(() => seam("handleEvent")(o.env, failed("ses_x")), "cleanup never makes the seam throw (the never-throw law survives the unload)");
    await o.cleanup();
  });
});

// --- h5: the single-owner scan + T15 untouched + the jsonc re-point + M4 ----
describe("h5: the single-owner compaction scan + the T15 byte-diff arm + the re-home completeness pins (C15 AC2)", () => {
  it("exactly ONE plugin file repo-wide registers the compaction hook — and it is card-runner", async () => {
    const dir = ".opencode/plugin";
    const entries = await fs.readdir(dir, { withFileTypes: true });
    const owners: string[] = [];
    for (const e of entries) {
      if (!e.isDirectory()) continue;
      const p = path.join(dir, e.name, "index.ts");
      let text = "";
      try {
        text = readFileSync(p, "utf8");
      } catch {
        continue;
      }
      if (/hook\(\s*["']compaction["']/.test(text)) {
        owners.push(e.name);
      }
    }
    assert.equal(owners.length, 1, `exactly ONE compaction-hook owner repo-wide (the EXPLORE §6 law — the double-hook window law), saw ${JSON.stringify(owners)}`);
    assert.equal(owners[0], "card-runner", `the owner is card-runner (the lease-era plugin owner dies with the file), saw ${JSON.stringify(owners)}`);
  });

  it("T15 stays UNTOUCHED — the byte-diff arm: question-notify.test.ts is byte-identical to the pre-C15 bytes", () => {
    // O2 ruled no re-enable-tied re-point: T15's three arms read ONLY
    // question-notify's own source, so deleting the lease-era plugin leaves T15
    // green as-is — and this arm makes 'as-is' a byte contract. Jurisdiction
    // is this chunk: a future ticket that legitimately re-pins T15 re-pins
    // this hash in the same commit.
    // RE-PIN (this lane, C15 phase-1 window): the original constant predated
    // the file's own current state — it matched blob at `1448737dc`, while
    // `31ecfdbbc` (an ANCESTOR of ad48132d8, verified by lineage, content
    // hashes only) legitimately edited the file's provenance COMMENTS
    // (pipeline-locks -> "lease-era plugin ... retired in cf-140 C15"; zero
    // assertion lines changed). Verified by `git log --oneline -- <file>`:
    // 31ecfdbbc is the file's LAST touch, and ad48132d8 carries NO diff to
    // it or to the plugin — the C15 chunk left both byte-untouched (O2
    // holds). The constant now pins the pre-C15 state itself.
    const h = sha256("tests/opencode/question-notify.test.ts");
    assert.equal(h, "5f112ecf81b96fcd33f646abf6bfd1abac2dd57ae22fab5132066338e3cae26a", `question-notify.test.ts changed in the C15 chunk (sha256 ${h}) — T15 must stay UNMODIFIED (AC2); a legitimate future re-pin re-pins this hash`);
  });

  it("the opencode.jsonc compaction comment re-points to card-runner; the plugins array and keep.tokens stay byte-stable", () => {
    const src = readFileSync(".opencode/opencode.jsonc", "utf8");
    const at = src.indexOf('"compaction"');
    assert.ok(at >= 0, "the compaction block is present");
    const section = src.slice(at, src.indexOf('"compaction", "enabled"') > at ? src.indexOf('"compaction", "enabled"') : src.length);
    const comment = section.split("\n").filter((l: string) => l.trim().startsWith("//")).join("\n");
    const retired = "pipeline" + "-locks";
    assert.ok(!new RegExp(retired, "i").test(comment), `the compaction comment no longer names the lease-era plugin as the hook owner (the re-point; the search string is halves-assembled so this file cannot self-match the AC7 drain grep), saw: ${JSON.stringify(comment)}`);
    assert.ok(/card-runner/i.test(comment), "the compaction comment names card-runner as the hook owner (the re-homed contract)");
    assert.ok(src.includes('"plugins": ["-local.question-notify"]'), "the plugins array is byte-stable (the plugin-dir deletion never touched it — the server loads the remaining plugins by path)");
  });

  it("M4: the boards No-op marker predicate re-words to zero successful run registrations (source + mirror; the N-suite structural pins stay untouched)", () => {
    for (const f of [".rulesync/skills/boards-reconcile/SKILL.md", ".opencode/skills/boards-reconcile/SKILL.md"]) {
      const src = readFileSync(f, "utf8");
      const m = /^#{3,4}[^\n]*No-op marker[^\n]*\n([\s\S]*?)(?=^#{1,4}[^\n]*$|\Z)/m.exec(src);
      assert.ok(m, `${f} lost its No-op marker subsection`);
      const s = m[1];
      assert.ok(/zero successful run registrations/i.test(s), `${f}'s No-op marker subsection does not carry the M4 predicate re-wording (zero successful run REGISTRATIONS — a pipeline_claim ok-answer; designed red before C15 dev lands it)`);
      assert.ok(!/without ever claiming/i.test(s), `${f}'s No-op marker subsection still carries the pre-M4 predicate sentence (without ever claiming) — the re-wording replaces it`);
    }
  });
});

// --- h6: the drained allow-list grep (C15 AC7 temporary class -> C17 final shape) ---
describe("h6: zero live-surface references to the retired plugin name outside the final allow-list (C17 AC2 drain of the C15 temporary class)", () => {
  it("the repo carries no references outside the allow-list — FINAL classes plus the owner-ruled permanent class enumerated file-by-file with counts (no wildcards, no directory entries; new references in unlisted files redden, and so does silent drift inside listed ones; the C15 temporary class is drained to ZERO remaining — C17 AC2)", async () => {
    // SHAPE NOTE (C17 final re-pin, 2026-11-29 — replacing the part-B shape
    // note and the C16-shrink ledger, both now history): the temporary class
    // held six rows; C17's own diff drained five of them to zero
    // (boards pair 7+7 -> 0+0 under the registration rewrite, overview.md 1
    // and AGENTS.md 1 under the doc rewrite, scripts/session-noop-audit.sh 2
    // under the AC2 comment-only drain — each verified zero-hit live before
    // its row was deleted, per table rule 3), and the owner's keep ruling
    // (O2: question-notify stays BYTE-UNTOUCHED — the file is outside every
    // C15-C17 write set) moves the sixth row, question-notify's two
    // historical comments, into the PERMANENT class below. It is the sole
    // survivor of the retired name on a live surface; its count pin keeps it
    // from growing even if the file is ever re-opened by a ruled edit.
    // THE RULES OF THIS TABLE: (1) every path enumerated individually — no
    // wildcard, no directory entry, so a NEW line in a listed file drifts
    // RED and a hit in an unlisted file is an OFFENDER; (2) the historical
    // plan folders (.agents/plans/**) and the .gitignore forensics line
    // keep their classes (append-only history); (3) a chunk that drains a
    // file DELETES its row in the same commit — both directions of drift
    // are red; (4) the TEMPORARY class is GONE — zero remaining is the C17
    // AC2 end state, and a new temporary row may only arrive through a
    // ruling recorded beside it, never silently.
    const PLS = "pipeline" + "-locks"; // halves: the C04 self-match-avoidance pattern
    const ALLOW_DIR = [".agents/plans"];
    const ALLOW_FILE = [".gitignore"];
    const PERMANENT: Record<string, number> = {
      // owner ruling O2 (2026-11-28): byte-untouched; the pair is the
      // historical record of the haNotify gating it inherited — the ONLY
      // live-surface survivor of the retired name by design.
      ".opencode/plugin/question-notify/index.ts": 2,
    };
    const perFile = new Map<string, number>();
    const linesOf = new Map<string, string[]>();
    const inClass = (p: string): boolean => {
      const norm = p.replace(/\\/g, "/");
      if (ALLOW_DIR.some((d) => norm === d || norm.startsWith(d + "/"))) return true;
      if (ALLOW_FILE.includes(norm)) return true;
      return norm in PERMANENT;
    };
    const tally = async (p: string): Promise<void> => {
      const norm = p.replace(/\\/g, "/");
      if (ALLOW_DIR.some((d) => norm === d || norm.startsWith(d + "/"))) return; // history class — uncounted by design
      if (ALLOW_FILE.includes(norm)) return; // forensics note class — uncounted
      const text = await fs.readFile(p, "utf8").catch(() => "");
      const where: string[] = [];
      for (const [i, line] of text.split("\n").entries()) {
        if (!line.includes(PLS)) continue;
        where.push(`${norm}:${i + 1}`);
      }
      if (where.length) {
        perFile.set(norm, where.length);
        linesOf.set(norm, where);
      }
    };
    for (const dir of [".opencode", ".rulesync", "scripts", "skills", ".agents"]) {
      let entries: any[] = [];
      try {
        entries = await fs.readdir(dir, { withFileTypes: true });
      } catch {
        continue;
      }
      const scan = async (d: string, es: any[]): Promise<void> => {
        for (const e of es) {
          if (e.name === ".git") continue;
          const p = path.join(d, e.name);
          if (e.isDirectory()) {
            await scan(p, await fs.readdir(p, { withFileTypes: true }));
          } else if (/\.(ts|md|sh|jsonc?|py|ya?ml|toml)$/.test(e.name)) {
            await tally(p); // EVERY file is counted — listed or not; classification happens on the tallies
          }
        }
      };
      await scan(dir, entries);
    }
    // .gitignore + AGENTS.md sit at the repo root, outside the walked
    // dirs — the same classes cover them (root files included, not just
    // the tree).
    for (const f of [".gitignore", "AGENTS.md"]) {
      await tally(f);
    }
    const offenders: string[] = [];
    for (const [p, where] of linesOf) {
      if (!inClass(p)) offenders.push(...where);
    }
    assert.deepEqual(offenders, [], `live-surface references to the retired plugin name OUTSIDE the allow-list (a new hit in an unlisted file — the table is the fence; references never join it silently): ${offenders.join("; ")}`);
    const drift: string[] = [];
    for (const [f, want] of Object.entries(PERMANENT)) {
      const have = perFile.get(f) ?? 0;
      if (have !== want) drift.push(`${f}: table says ${want}, file has ${have}`);
    }
    assert.deepEqual(drift, [], `allow-list DRIFT (counts are per-file contracts: a drained file must delete its row in the same commit, an added line must go through a ruled amendment — this red means the table stopped describing reality): ${drift.join("; ")}`);
  });
});

// Shared harness pieces (the C14 registry shape + the setup-bounded guard).
function fakeSetupCtx(opts: { runtimeDir?: string; events?: any } = {}) {
  const seen: any = {
    toolSpecs: [] as any[],
    hookNames: [] as string[],
    hookFns: [] as any[],
    promptCalls: [] as any[],
    cmdSpecs: [] as any[],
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
  const ctx: Record<string, any> = {
    // Location fixture (C15 AC11, registry F-2 shape): wires the
    // previously-dead runtimeDir option into the plugin's root resolution.
    // Without it setup falls back to process.cwd(), whose .git file (a
    // worktree) resolves to the MAIN checkout, and the setup audit line —
    // and every .pipeline/ write this suite drives — lands in the main
    // checkout's live .pipeline/ (verified by per-arm state diff, never
    // local observation).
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
      get: async () => undefined,
      prompt: async (envelope: any, arg: any) => {
        seen.promptCalls.push({ envelope, arg });
      },
      instructions: {
        entry: { put: async () => undefined, remove: async () => undefined },
      },
    },
    command: {
      register: (name: string, spec: any) => {
        (ctx.__commands ??= {})[name] = spec;
      },
      transform: async (fn: any) => {
        await fn({ add: (spec: any) => void seen.cmdSpecs.push(spec) });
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

async function drainEvents(ms: number): Promise<void> {
  await new Promise((r) => setTimeout(r, ms));
}

function readFileSyncSafe(p: string): string {
  try {
    return readFileSync(p, "utf8");
  } catch {
    return "";
  }
}
