// C15 acceptance checks (2026/2026-11-cf-140-feat-agent-card-reconcile): the
// reaper's SURVIVING legs re-homed onto the reconciler's dead-run verdict
// (C07 row 4) via the registry `dead` classification (C14's plugin-side
// verdict leg performs the alert/forensics; the agent doctrine performs the
// card comment/triage): (h3) the HA push (admin-tier raw-MCP transport,
// haNotify-gated, fire-and-forget, 240-char ceiling), the
// timeouts.jsonl-class row, the board leg (card → Timeout move when the
// list exists, swimlane-echo title resolution; degrade = row + comment, the
// O3-gated shape) and the awaiting-answers.jsonl (C10) transport re-home.
// The reaper DETECTION policy (2 h idle-age criminalizing question pauses)
// is NOT re-homed — it is the doctrine the pivot kills (mechanism-retired,
// recorded in the succession table).
//
// Succession record (C15 Tasks): the R6 HA-alert legs, the R7
// moveCardToTimeout legs (sequence + swimlane-echo + degrade), the R3
// degrade-row legs, the R10 audit-line shape battery and the R11
// degrade-path card-comment legs migrate HERE — re-triggered by the dead
// verdict instead of the 2 h reap (the 2 h window wording dies with the
// mechanism; no 2h/3h text survives). The R1/R2/R4/R5/V3/V4 reap-detection
// and lock-lost arms are mechanism-retired (no locks, no beats, no
// reaper detection — the plan's Out-of-scope rulings). The R8 hygiene arm
// migrates in its card-runner shape (the forge URL default is C13's — the
// blanket no-URL ban of the lease era is replaced by the no-HA-host ban).
//
// Red before C15: the card-runner dead-run legs do not exist yet, so the
// import below fails the whole file with ERR_MODULE_NOT_FOUND — an honest
// structural red naming the missing implementation, never a broken harness.
//
// Run from the repo root: node --test tests/opencode/card-runner-alerts.test.ts
// (Node v26 type-strips the .ts directly; no build step, no npm deps, NO
// live HA/forge calls — the injected collaborators below are the only
// network surfaces; the jsonl legs run against real tmp dirs).
//
// SEAM CONTRACT (what dev must export from .opencode/plugin/card-runner/
// index.ts — the C03–C14 surface is additive; C15 adds the alert/forensics
// legs + the jsonl family transport + the config consolidation):
//   sendDeadRunAlert(env, info) — the HA push leg (re-homed from
//     sendHaReapAlert; info = {cardId, sessionID, …}). Transport: the
//     ADMIN-tier raw-MCP surface — one callHA("call_service", {domain:
//     "notify", service, data: {title, message}}) call, the server key
//     "admin-global-homeassistant" as the ONE named constant (runtime
//     discovery only — no host/URL literal, no credential in the source).
//     GATED by config haNotify (default true; false => zero callHA calls,
//     the leg degrades silently). FIRE-AND-FORGET: a rejecting callHA is
//     swallowed into a log line — never surfaced to the caller (a dead run
//     must not be delayed by a phone). The 240-char ceiling (the
//     question-notify MAX_MESSAGE discipline) caps data.message.
//   moveCardToTimeout(env, info) — the board leg (re-homed, name kept;
//     info = {cardId, sessionID, …}). The resolution sequence (dev-boards
//     mcp client, flat {callTool} OR nested {api:{callTool}} — both
//     shapes converge on the same calls): get_card → list_lists →
//     move_card → add_comment. SWIMLANE-ECHO title resolution: the target
//     is the list titled with config board.timeoutListTitle INSIDE THE
//     CARD'S OWN SWIMLANE (list_lists carries titles across swimlanes —
//     a same-titled list in another swimlane must not be picked). Degrade
//     (O3-gated shape): ANY failing board leg (or no Timeout list in the
//     swimlane, or a null client) queues the jsonl row instead of the move
//     and attempts the card comment best-effort — exactly ONE attempt, no
//     retry storm; a failing comment still queues the row. Grouping: the
//     legs run ONCE PER CARD (one move + one comment + one row per card).
//   The jsonl row (timeouts.jsonl-class): <runtimeDir>/.pipeline/
//     timeouts.jsonl — one JSON line per degraded dead run: {cardId,
//     sessionID, setId, reason (a non-empty string — the dead-verdict
//     reason), at (the localIso stamp shape, instant-preserving)}. The
//     file name rides the class (the move is a move, not a rename); the
//     2 h "timed out" wording dies with the detection policy.
//   recordAwaitingAnswer(env, {sessionID}) — the C10 awaiting-answers.jsonl
//     transport re-home: appends one JSON line to <runtimeDir>/.pipeline/
//     awaiting-answers.jsonl ({sessionID, at} — the stop record's triage
//     row); a failing append degrades to a log line, never a throw.
//   The verdict trigger: the plugin-side verdict leg (C14) classifies a
//     registry row dead (terminal session record + stale lastSeen + no
//     successor); on a row whose status reads "dead" the leg fires the
//     alert/forensics — a live row fires nothing.
//   ZERO ctx.storage (M1); never-throw on every new arm.

import { describe, it } from "node:test";
import assert from "node:assert/strict";
import * as fs from "node:fs/promises";
import * as os from "node:os";
import * as path from "node:path";
import { readFileSync, readdirSync } from "node:fs";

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

const STAMP_SHAPE = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}(?:Z|[+-]\d{2}:\d{2})$/;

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
  const runtimeDir = overrides.runtimeDir ?? (await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-alerts-")));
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
    notify: overrides.notify,
    callHA: overrides.callHA,
    client: overrides.client,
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

function fakeSetupCtx(opts: { runtimeDir?: string } = {}) {
  const seen: any = {
    hookNames: [] as string[],
    promptCalls: [] as any[],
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
        await fn({ namespace: "", add: () => {} });
      },
      hook: async (name: string) => {
        seen.hookNames.push(name);
      },
    },
    command: {
      transform: async (fn: any) => {
        await fn({ add: () => {} });
      },
    },
    event: {
      subscribe: () => ({ [Symbol.asyncIterator]: () => ({ next: async () => ({ value: undefined, done: true }) }) }),
    },
    session: {
      get: async () => undefined,
      prompt: async (a: any) => {
        seen.promptCalls.push(a);
      },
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

// A recording dev-boards client (the R7 fixture shape, flat + nested).
function recordingClient(failures: Record<string, Error | any> = {}) {
  const calls: any[] = [];
  const callTool = async (name: string, args: any = {}) => {
    if (failures[name]) {
      // ATTEMPTS are logged, not just successes (the R11 fix): "the comment
      // is attempted exactly once, no retry" is a claim about attempts — a
      // success-only log made it unfalsifiable through the very fixture
      // meant to prove it (the arm read 0 where the contract says 1). The
      // failed entries carry a marker so name-filtered consumers can tell.
      calls.push({ name, args, failed: true });
      throw failures[name];
    }
    calls.push({ name, args });
    if (name === "get_card") {
      return { _id: args.cardId, swimlane_id: "SW-in", list_id: "L-exec" };
    }
    if (name === "list_lists") {
      return failures.list_lists ?? [
        { id: "L-not", title: "Not Started", swimlane_id: "SW-in" },
        { id: "L-exec", title: "Executing", swimlane_id: "SW-in" },
        { id: "L-timeout-in", title: "Timeout", swimlane_id: "SW-in" },
        { id: "L-timeout-other", title: "Timeout", swimlane_id: "SW-other" },
      ];
    }
    return null;
  };
  return { calls, api: { callTool }, client: { callTool } };
}

async function readJsonl(env: any, name: string): Promise<any[]> {
  try {
    const raw = await env.fs.readFile(path.join(env.runtimeDir, ".pipeline", name), "utf8");
    return raw.split("\n").filter((l: string) => l.trim()).map((l: string) => JSON.parse(l));
  } catch {
    return [];
  }
}

// --- h3: the HA transport (R6 re-home, dead-verdict trigger) ---------------
describe("h3-ha: the HA push — admin-tier raw-MCP transport, haNotify-gated, fire-and-forget, 240 ceiling (C15 task)", () => {
  it("fires ONE call_service with the pinned transport shape (domain notify, mobile_app service, title+message data)", async () => {
    const o = await makeEnv();
    const calls: any[] = [];
    o.env.callHA = async (toolName: string, args: any) => {
      calls.push({ toolName, args });
    };
    await seam("sendDeadRunAlert")(o.env, { cardId: "AD-140", sessionID: "ses_a" });
    assert.equal(calls.length, 1, "one HA call per dead run (the phone is a notification, not a channel)");
    assert.equal(calls[0].toolName, "call_service", "the admin-tier raw-MCP transport is the call_service route (the server key is the named constant, not a URL)");
    const args = calls[0].args;
    assert.equal(args.domain, "notify", "the notify domain is the transport target");
    assert.match(String(args.service), /mobile_app/, "the service is the owner's mobile_app target (runtime discovery — no host literal)");
    const data = args.data ?? args.service_data ?? {};
    assert.equal(typeof data.title, "string", "the data carries a title");
    assert.ok(data.title.length > 0 && data.title.length <= 240, `the title is non-empty and inside the 240 ceiling, got ${JSON.stringify(data.title)}`);
    assert.equal(typeof data.message, "string", "the data carries a message");
    assert.ok(data.message.includes("AD-140"), "the message names the dead run's card");
    assert.ok(data.message.includes("ses_a"), "and the session");
    await o.cleanup();
  });

  it("the 240-char ceiling truncates long inputs (the question-notify MAX_MESSAGE discipline)", async () => {
    const o = await makeEnv();
    const calls: any[] = [];
    o.env.callHA = async (_t: string, args: any) => {
      calls.push({ args });
    };
    await seam("sendDeadRunAlert")(o.env, { cardId: "c".repeat(80), sessionID: "s".repeat(80) });
    assert.ok(String(calls[0].args.data?.message ?? calls[0].args.service_data?.message ?? "").length <= 240, "the message is truncated to the 240 ceiling (the outbound-text contract)");
    await o.cleanup();
  });

  it("a rejecting callHA is swallowed — the alert never rejects (fire-and-forget)", async () => {
    const o = await makeEnv();
    o.env.callHA = async () => {
      throw new Error("ha refused");
    };
    await assert.doesNotReject(() => seam("sendDeadRunAlert")(o.env, { cardId: "AD-140", sessionID: "ses_a" }), "an alert failure must never surface to the caller — it would delay the dead-run pass");
    await o.cleanup();
  });

  it("haNotify: false gates the push — zero callHA calls, the leg degrades silently", async () => {
    const o = await makeEnv({ config: { haNotify: false } });
    let calls = 0;
    o.env.callHA = async () => {
      calls++;
    };
    await assert.doesNotReject(() => seam("sendDeadRunAlert")(o.env, { cardId: "AD-140", sessionID: "ses_a" }));
    assert.equal(calls, 0, "the config gate is the whole switch (haNotify false => no phone); the leg degrades to silence, never a failure");
    await o.cleanup();
  });
});

// --- h3: the board leg (R7/R11 re-home — swimlane-echo + degrade) ----------
describe("h3-board: the board leg — swimlane-echo title resolution, the exact sequence, the O3 degrade (C15 task)", () => {
  it("the happy sequence moves the card to the Timeout list IN THE CARD'S SWIMLANE and comments (R7 re-home)", async () => {
    const o = await makeEnv();
    const rec = recordingClient();
    o.env.client = rec.client;
    await seam("moveCardToTimeout")(o.env, { cardId: "AD-140", sessionID: "ses_a" });
    const names = rec.calls.map((c: any) => c.name);
    assert.deepEqual(names, ["get_card", "list_lists", "move_card", "add_comment"], "the task's exact resolution sequence (swimlane-echo: the title resolves against the card's own swimlane)");
    const move = rec.calls.find((c: any) => c.name === "move_card").args;
    assert.equal(move.from_list_id, "L-exec", "from the card's current list");
    assert.equal(move.to_list_id, "L-timeout-in", "to the Timeout list in the CARD'S swimlane — the same-titled list in the other swimlane must not be picked (the swimlane-echo resolution)");
    const comment = JSON.stringify(rec.calls.find((c: any) => c.name === "add_comment")?.args ?? {});
    assert.ok(comment.length > 2, "the comment leg rides the call");
  });

  it("accepts the client FLAT ({callTool}) and NESTED ({api:{callTool}}) identically (the convergence law survives the re-home)", async () => {
    const outcomes: any[] = [];
    for (const shape of ["flat", "nested"]) {
      const o = await makeEnv();
      const rec = recordingClient();
      o.env.client = shape === "flat" ? rec.client : rec.api;
      await seam("moveCardToTimeout")(o.env, { cardId: "AD-140", sessionID: "ses_a" });
      outcomes.push({
        names: rec.calls.map((c: any) => c.name),
        move: rec.calls.find((c: any) => c.name === "move_card")?.args,
      });
      await o.cleanup();
    }
    assert.deepEqual(outcomes[0].names, ["get_card", "list_lists", "move_card", "add_comment"], "flat arm keeps the sequence");
    assert.deepEqual(outcomes[1].names, outcomes[0].names, "nested arm must converge on the same sequence");
    assert.deepEqual(outcomes[1].move, outcomes[0].move, "same move args from both shapes");
  });

  it("each failing board leg degrades to the jsonl row + the board_move_err audit (R3 re-home)", async () => {
    for (const failing of ["get_card", "list_lists", "move_card", "add_comment"]) {
      const o = await makeEnv();
      // The row's identity is resolved best-effort info -> REGISTRY ROW ->
      // session join (alerts.ts:108-114); with neither an info.setId nor a
      // runs row the code honestly HAS no identity to report — the fixture
      // must give the join something to join, exactly as h3-verdict's
      // deadRow seeds. (Dev-routed fixture fix, not an implementation
      // change: asserting an identity the code cannot know would be the
      // fabricated-green class.)
      const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
      await o.env.fs.mkdir(runs, { recursive: true });
      const tR = Date.now();
      await o.env.fs.writeFile(path.join(runs, "AD-140.json"), JSON.stringify({ cardId: "AD-140", cardNumber: 140, slug: "cf-140-x", sessionID: "ses_a", location: "/tmp/wt", setId: "set-a", registeredAt: tR, lastSeenAt: tR, status: "live", at: new Date(tR).toISOString() }));
      const rec = recordingClient({ [failing]: new Error(`${failing} exploded`) });
      o.env.client = rec.client;
      await assert.doesNotReject(() => seam("moveCardToTimeout")(o.env, { cardId: "AD-140", sessionID: "ses_a" }), `${failing}: the degrade must never throw`);
      const rows = await readJsonl(o.env, "timeouts.jsonl");
      assert.equal(rows.length, 1, `${failing}: the card row must queue in timeouts.jsonl (the O3-gated degrade)`);
      assert.equal(rows[0].cardId, "AD-140");
      assert.equal(rows[0].sessionID, "ses_a");
      assert.equal(rows[0].setId, "set-a", "the row carries the run identity RESOLVED VIA THE REGISTRY ROW (the C14 registry join — the ladder's second rung; seeded by fixture, named by assertion: a row present must BE used, not merely allowed)");
      assert.equal(typeof rows[0].reason, "string", "the row carries a reason");
      assert.ok(rows[0].reason.length > 0, `${failing}: the reason is non-empty (the degrade must name why the card stayed)`);
      assert.match(String(rows[0].at), STAMP_SHAPE, `the queued row carries the contract stamp shape (cf-96 AC3)`);
      assert.ok(Number.isFinite(Date.parse(rows[0].at)), "the stamp parses to a real instant");
      const raw = await o.env.fs.readFile(o.env.eventsPath, "utf8").catch(() => "");
      assert.ok(raw.includes("board_move_err"), `${failing}: the failed leg is audited (board_move_err)`);
      await o.cleanup();
    }
  });

  it("a board with NO Timeout list in the card's swimlane degrades the same way — no move_card, row + best-effort comment (R11 re-home)", async () => {
    const o = await makeEnv();
    const rec = recordingClient({
      list_lists: [
        { id: "L-not", title: "Not Started", swimlane_id: "SW-in" },
        { id: "L-exec", title: "Executing", swimlane_id: "SW-in" },
        { id: "L-timeout-other", title: "Timeout", swimlane_id: "SW-other" },
      ],
    });
    o.env.client = rec.client;
    await seam("moveCardToTimeout")(o.env, { cardId: "AD-140", sessionID: "ses_a" });
    assert.equal(rec.calls.filter((c: any) => c.name === "move_card").length, 0, "nothing to move to in the card's swimlane — no move_card (the other-swimlane same-title list is not a target)");
    const comments = rec.calls.filter((c: any) => c.name === "add_comment");
    assert.equal(comments.length, 1, "the degrade promises an on-card marker — the comment is attempted ONCE when the board is up and the card id known");
    const body = comments[0]?.args?.comment;
    assert.equal(typeof body, "string", "the comment rides the args.comment body key (the live call shape)");
    assert.ok(body.length > 0 && body.length <= 240, "the marker is non-empty and inside the 240 discipline");
    const rows = await readJsonl(o.env, "timeouts.jsonl");
    assert.equal(rows.length, 1, "the jsonl queue is the triage mechanism — the comment supplements it, never replaces it");
    const raw = await o.env.fs.readFile(o.env.eventsPath, "utf8").catch(() => "");
    assert.ok(raw.includes("board_move_err"), "the skipped move stays audited beside the comment");
    await o.cleanup();
  });

  it("a failing degrade comment still queues the row — exactly ONE attempt, no retry storm (R11 re-home)", async () => {
    for (const legs of [
      { add_comment: new Error("comment leg down") },
      { list_lists: [{ id: "L-exec", title: "Executing", swimlane_id: "SW-in" }], add_comment: new Error("comment leg down") },
    ]) {
      const o = await makeEnv();
      const rec = recordingClient(legs as any);
      o.env.client = rec.client;
      await seam("moveCardToTimeout")(o.env, { cardId: "AD-140", sessionID: "ses_a" });
      const comments = rec.calls.filter((c: any) => c.name === "add_comment");
      assert.equal(comments.length, 1, "best-effort means ONE ATTEMPT — the attempt log now records failures too, so this counts the real call count: a retry storm against a rejecting board endpoint would show as 2+ entries and stall the pass");
      assert.ok(comments[0]?.failed === true, "the single attempt is the FAILURE itself (the fixture planted it down — a logged success here would mean the plant never reached the leg)");
      assert.equal((await readJsonl(o.env, "timeouts.jsonl")).length, 1, "a failed comment must still fall to the jsonl row (the degrade = row + best-effort comment)");
      await o.cleanup();
    }
  });

  it("a null client (no board discovered) still queues the row", async () => {
    const o = await makeEnv();
    o.env.client = null;
    await assert.doesNotReject(() => seam("moveCardToTimeout")(o.env, { cardId: "AD-140", sessionID: "ses_a" }));
    const rows = await readJsonl(o.env, "timeouts.jsonl");
    assert.equal(rows.length, 1, "the degrade row lands with no board at all");
    await o.cleanup();
  });

  it("grouping: the legs run ONCE PER CARD (one move + one comment + one row)", async () => {
    const o = await makeEnv();
    const rec = recordingClient();
    o.env.client = rec.client;
    // Two dead members of one card = one card's worth of legs (the R2/R11
    // union discipline re-homed: the per-card grouping is the contract).
    await seam("moveCardToTimeout")(o.env, { cardId: "AD-140", sessionID: "ses_a" });
    await seam("moveCardToTimeout")(o.env, { cardId: "AD-140", sessionID: "ses_a" });
    assert.equal(rec.calls.filter((c: any) => c.name === "move_card").length, 1, "two leg invocations for one card = ONE move (the per-card grouping)");
    assert.equal(rec.calls.filter((c: any) => c.name === "add_comment").length, 1, "one comment per card");
    assert.equal((await readJsonl(o.env, "timeouts.jsonl")).length, 1, "one queued row per card");
    await o.cleanup();
  });
  it("the dead-run comment AND the timeouts.jsonl row carry the takeover hint (the lease V4-1/V4-2 legs — the Timeout triage was never a dead end, succession-table S6)", async () => {
    // V4 successor law: both the on-card marker and the durable row must
    // name the sanctioned exit (a fresh run may continue the card under the
    // registry with the owner's approval) — the lease carried it in the
    // comment + degrade row; the alerts leg re-homed the SAME sentence via
    // the ONE builder (a per-path fork of the hint is the drift this pin
    // closes). Planted-violation proof this round: dropping the hint from
    // either surface reddens exactly this arm.
    const o = await makeEnv();
    const rec = recordingClient({ move_card: new Error("no Timeout list yet") });
    o.env.client = rec.client;
    await seam("moveCardToTimeout")(o.env, { cardId: "AD-140", sessionID: "ses_v4", setId: "set-v4" });
    const rows = await readJsonl(o.env, "timeouts.jsonl");
    assert.equal(rows.length, 1, "the degrade row landed (the queue is the triage mechanism)");
    assert.ok(typeof rows[0].takeover === "string" && /registers the card again/i.test(rows[0].takeover), `the ROW carries the takeover hint (the sanctioned resume is spelled to the owner where they read it), saw ${JSON.stringify(rows[0].takeover)}`);
    const comments = rec.calls.filter((c: any) => c.name === "add_comment");
    assert.equal(comments.length, 1, "the comment leg fired (degraded move, best-effort marker)");
    assert.ok(/registers the card again/i.test(String(comments[0]?.args?.comment)), "the COMMENT carries the SAME hint sentence through the one builder (the move-path and degrade-path texts cannot drift — one constant, two surfaces)");
    await o.cleanup();
  });
});

// --- h3: the verdict trigger (C14 dead classification → the legs) ----------
describe("h3-verdict: the dead classification triggers the legs; a live row fires nothing (C15 task, C14 verdict)", () => {
  async function deadRow(o: Awaited<ReturnType<typeof makeEnv>>, sessionID: string) {
    const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(runs, { recursive: true });
    const t = Date.parse("2026-11-24T06:00:00Z");
    await o.env.fs.writeFile(
      path.join(runs, "AD-140.json"),
      JSON.stringify({ cardId: "AD-140", cardNumber: 140, slug: "cf-140-x", sessionID, location: "/tmp/wt", setId: "set-a", registeredAt: t, lastSeenAt: t, status: "dead", at: new Date(t).toISOString() }),
    );
  }

  async function liveRow(o: Awaited<ReturnType<typeof makeEnv>>, cardId: string, sessionID: string, ageMs: number) {
    const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(runs, { recursive: true });
    // Age rides the ENV clock (this suite pins now at 2026-11-24T12:00Z): a
    // Date.now()-seeded stamp sits in the simulated present's future and
    // reads never-stale — an arm that way would pass vacuously.
    const t = o.env.now() - ageMs;
    await o.env.fs.writeFile(
      path.join(runs, `${cardId}.json`),
      JSON.stringify({ cardId, cardNumber: 194, slug: "cf-194-x", sessionID, location: "/tmp/wt", setId: `set-${cardId}`, registeredAt: t, lastSeenAt: t, status: "live", at: new Date(t).toISOString() }),
    );
  }

  const STALE_AGE = 4 * 3600000; // > RUN_STALE_MS on the env clock
  const STALE_STAMP = () => Date.parse("2026-11-24T08:00:00Z"); // env now minus exactly that age

  it("a row reading dead fires the alert/forensics legs (board down + HA down: the degrade rows land, nothing throws)", async () => {
    const o = await makeEnv();
    await deadRow(o, "ses_dead");
    o.env.callHA = async () => {
      throw new Error("ha down");
    };
    o.env.client = null;
    const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await assert.doesNotReject(() => setupBounded(ctx), "the dead leg must never throw the setup (never-throw law)");
    await new Promise((r) => setTimeout(r, 80));
    const rows = await readJsonl(o.env, "timeouts.jsonl");
    assert.ok(rows.length >= 1, "the dead verdict fired the degrade row (the forensics leg ran)");
    assert.equal(rows[0].cardId, "AD-140");
    await o.cleanup();
  });

  it("a live row with a live session record fires NO legs (no row, no alert)", async () => {
    const o = await makeEnv({
      getSession: async () => ({ status: "running", time: { updated: o.env.now() } }),
    });
    const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(runs, { recursive: true });
    const t = o.env.now();
    await o.env.fs.writeFile(
      path.join(runs, "AD-140.json"),
      JSON.stringify({ cardId: "AD-140", cardNumber: 140, slug: "cf-140-x", sessionID: "ses_live", location: "/tmp/wt", setId: "set-l", registeredAt: t, lastSeenAt: t, status: "live", at: new Date(t).toISOString() }),
    );
    let calls = 0;
    o.env.callHA = async () => {
      calls++;
    };
    const { ctx } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    await new Promise((r) => setTimeout(r, 80));
    assert.equal(calls, 0, "a live row must not fire the phone");
    assert.equal((await readJsonl(o.env, "timeouts.jsonl")).length, 0, "a live row must not queue a degrade row");
    await o.cleanup();
  });
  it("an idle+stale row with no positive terminal evidence pages nothing and stamps NOTHING at all (RED-BEFORE-C10 — the alertedAt half of the D8 false zombie: today the sweep reclaims on present-idle and the alert claim lands on a live coordinator)", async () => {
    const o = await makeEnv({
      getSession: async () => ({ id: "ses_idle", time: { updated: STALE_STAMP(), idle: STALE_STAMP() } }),
    });
    await liveRow(o, "AD-141", "ses_idle", STALE_AGE);
    let calls = 0;
    o.env.callHA = async () => { calls++; };
    await seam("refreshAndClassify")(o.env);
    const row = JSON.parse(await o.env.fs.readFile(path.join(o.env.runtimeDir, ".pipeline", "runs", "AD-141.json"), "utf8"));
    assert.equal(calls, 0, "a row that no positive terminal evidence condemns must not reach the phone");
    assert.equal(row.status, "live", "and must not be reclaimed by the classification pass either");
    assert.equal(row.alertedAt, undefined, "alertedAt on a live coordinator is the false-zombie page with a paper trail — never set");
    assert.equal((await readJsonl(o.env, "timeouts.jsonl")).length, 0, "no degrade row for a run that never died");
    await o.cleanup();
  });

  it("a positively terminated run is alerted EXACTLY once across two sweeps: one page, one alertedAt stamp, one degrade row (the once-claim the C10 predicate must not re-arm)", async () => {
    const o = await makeEnv({
      getSession: async () => ({ id: "ses_term", outcome: "abandoned", time: { updated: STALE_STAMP() } }),
    });
    await liveRow(o, "AD-142", "ses_term", STALE_AGE);
    const stamps: any[] = [];
    o.env.callHA = async () => { stamps.push(Date.now()); };
    await seam("refreshAndClassify")(o.env);
    const first = JSON.parse(await o.env.fs.readFile(path.join(o.env.runtimeDir, ".pipeline", "runs", "AD-142.json"), "utf8"));
    assert.ok(first.alertedAt, "the alert claim lands on the positively terminated row");
    assert.equal(stamps.length, 1, "one page on the verdict pass");
    assert.equal((await readJsonl(o.env, "timeouts.jsonl")).length, 1, "one Timeout degrade row (no board client in this fixture)");
    await seam("refreshAndClassify")(o.env);
    const second = JSON.parse(await o.env.fs.readFile(path.join(o.env.runtimeDir, ".pipeline", "runs", "AD-142.json"), "utf8"));
    assert.equal(stamps.length, 1, "the second sweep is silent: the dead verdict is idempotent and the alertedAt claim holds the once-per-card law");
    assert.equal(second.alertedAt, first.alertedAt, "the stamp is not re-written");
    assert.equal((await readJsonl(o.env, "timeouts.jsonl")).length, 1, "no second degrade row");
    await o.cleanup();
  });
});

// --- h3: the awaiting-answers.jsonl transport re-home (C10) -----------------
describe("h3-aa: the awaiting-answers.jsonl (C10) joins the jsonl family — the transport re-homes (C15 task)", () => {
  it("recordAwaitingAnswer appends one row per call to .pipeline/awaiting-answers.jsonl with the contract stamp", async () => {
    const o = await makeEnv();
    await seam("recordAwaitingAnswer")(o.env, { sessionID: "ses_a" });
    await seam("recordAwaitingAnswer")(o.env, { sessionID: "ses_b" });
    const rows = await readJsonl(o.env, "awaiting-answers.jsonl");
    assert.equal(rows.length, 2, "one row per recorded stop (the C10 stop procedure's triage transport)");
    assert.deepEqual(
      rows.map((r: any) => r.sessionID).sort(),
      ["ses_a", "ses_b"],
    );
    for (const r of rows) {
      assert.match(String(r.at), STAMP_SHAPE, "the row carries the contract stamp shape");
      assert.ok(Number.isFinite(Date.parse(r.at)), "the stamp parses to a real instant");
    }
    await o.cleanup();
  });

  it("a failing append degrades to a log line, never a throw", async () => {
    const o = await makeEnv();
    o.env.fs.appendFile = async () => {
      throw new Error("disk full");
    };
    await assert.doesNotReject(() => seam("recordAwaitingAnswer")(o.env, { sessionID: "ses_a" }));
    await o.cleanup();
  });
});

// --- h3: the source hygiene (R8 re-home, card-runner shape) -----------------
// --- h3-race: the alert stamp vs the live trigger (the MAJOR-C race fix) -----
describe("h3-race: the alertedAt stamp re-reads under identity — a takeover healed mid-alert-flight is NOT resurrected dead, and the stamp still lands when nothing moved (the alerts.ts race fix the trigger exposed)", () => {
  it("the stamp re-reads: a same-session takeover claim that lands BETWEEN the alert row-read and the stamp survives — the row stays LIVE with its takeover tag (with the re-read reverted, the stale dead copy overwrites it: this arm is that fix's pin)", async () => {
    // Deterministic window, no sleeps: the alert pass appends the
    // timeouts.jsonl row BEFORE stamping; the hook heals the row exactly
    // inside that window (awaited, so the pass cannot pass it by racing).
    let o: any;
    let healed = false;
    const realAppend = fs.appendFile;
    const hooks: Record<string, any> = {
      appendFile: async (p: any, data: any, opts?: any) => {
        if (!healed && String(p).endsWith("timeouts.jsonl")) {
          healed = true;
          await seam("claimRun")(o.env, { cardId: "AD-R1" }, { session: { id: "ses_r1" } }); // the sanctioned own-dead resume
        }
        return (realAppend as any)(p, data, opts);
      },
    };
    o = await makeEnv({ fs: hooks });
    const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(runs, { recursive: true });
    const t = Date.now() - 7200000;
    await o.env.fs.writeFile(path.join(runs, "AD-R1.json"), JSON.stringify({ cardId: "AD-R1", cardNumber: 140, slug: "x", sessionID: "ses_r1", location: "/tmp/wt", setId: "set-r1", registeredAt: t, lastSeenAt: t, status: "dead", deadAt: t, at: new Date(t).toISOString() }));
    await seam("refreshAndClassify")(o.env);
    assert.equal(healed, true, "harness: the heal fired inside the alert window (the hook met the pass, not the timeout)");
    const row = JSON.parse(await o.env.fs.readFile(path.join(runs, "AD-R1.json"), "utf8"));
    assert.equal(row.status, "live", "the healed takeover SURVIVES the stamp — the re-read found a moved row and abstained (pre-fix, the stale dead snapshot was written back here: a dead copy resurrected over the new run, the takeover erased, the alert storm re-armed)");
    assert.equal(row.takeover, true, "the resume tag rides on — the overwrite would also have erased it");
    assert.notEqual(row.setId, "set-r1", "the fresh identity holds (the re-claim's new setId is not rolled back by a dead world's stamp)");
    await o.cleanup();
  });
  it("the stamp still LANDS when the row did not move: a plain dead run gets alertedAt, and a second pass stays silent (the fix abstains on movement — it must not abstain forever)", async () => {
    const o = await makeEnv();
    const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
    await o.env.fs.mkdir(runs, { recursive: true });
    const t = Date.now() - 7200000;
    await o.env.fs.writeFile(path.join(runs, "AD-R2.json"), JSON.stringify({ cardId: "AD-R2", cardNumber: 140, slug: "x", sessionID: "ses_r2", location: "/tmp/wt", setId: "set-r2", registeredAt: t, lastSeenAt: t, status: "dead", deadAt: t, at: new Date(t).toISOString() }));
    await seam("refreshAndClassify")(o.env);
    const stamped = JSON.parse(await o.env.fs.readFile(path.join(runs, "AD-R2.json"), "utf8"));
    assert.ok(stamped.alertedAt != null, "the identity-matched stamp lands (an always-abstain implementation would leave every dead row re-alerting — the storm the durable claim exists to stop)");
    const before = (await readJsonl(o.env, "timeouts.jsonl")).length;
    await seam("refreshAndClassify")(o.env);
    assert.equal((await readJsonl(o.env, "timeouts.jsonl")).length, before, "the second pass is silent: alertedAt held, the claim sticks (consume-once across passes)");
    await o.cleanup();
  });
});

describe("h3-hygiene: no HA host literal, the named-constant discovery, no credential (R8 re-home)", () => {
  it("the alert transport rides the ONE named server constant; no HA host/URL/credential literal in the source", () => {
    const src = pluginSource();
    assert.equal((src.match(/"admin-global-homeassistant"/g) ?? []).length, 1, "admin-global-homeassistant appears once — as the named constant (runtime discovery only; the server key is the contract, the host is not)");
    assert.ok(!/homeassistant\.(com|farm|local|io)/.test(src), "no HA host literal — discovery is runtime-only (a hard-coded host would drift the fleet)");
    assert.ok(!/scifi\.farm/.test(src), "no scifi.farm literal (the lease-era ban survives the re-home)");
    assert.ok(!/Authorization|password/i.test(src.replace(/\/\*[\s\S]*?\*\//g, "").replace(/\/\/.*$/gm, "")), "no credential token in live code (O4: the forge leg is credential-free; the HA leg rides the MCP auth, not a token)");
  });
});
