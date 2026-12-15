// cf-140 C17 test lane — the G1 CLOSURE suite (owner ruling 2026-11-29).
// Successor to the lease engine's "E2 guard fires through a MAPPED CHILD
// session" row, the GAP(G1) of the succession table: the registry firewall
// originally bound rows by session identity + lineage only, so a subagent of
// a superseded run could still write into that run's tree. C17 re-activated
// the child-bind leg in firewall.ts (readChildTwin + the consult gated on
// `own === "" && heldCard === ""`); this suite closes the gap at the
// PRODUCTION SEAM: every input rides the mounted channel — the run rows
// arrive through the registered pipeline_claim verbs, the children/ twin
// through the setup-mounted event pump processing a session.created event
// (never a hand-written twin file, never a hand-assembled env handed to
// makeFirewallGuard), and the verdict is read from the execute.before hook
// located BY BEHAVIOUR (exactly-one-thrower, the g6 AC9 discipline — never
// by registration position).
//
// Faces pinned (the ruling's five, plus the record law): a session that
// binds NOTHING directly consults the child twin map; a child of a LIVE
// occupant is allowed; a child of a SUPERSEDED root answers RUN SUPERSEDED;
// a child of a DEAD root answers RUN SUPERSEDED; an unmapped session is
// allowed (fail-open is the never-throw law's direction); the verdict is
// INHERITED from the root (one literal, the same (cardId, blockedSetId)
// record); the stop lands ONCE per (cardId, blockedSetId) across root and
// child fires alike; and a DIRECTLY-BOUND session never pays the consult
// (the gate's own === "" half — a live run's writes must not be shadowed by
// a stale twin naming some other root).
//
// Run from the repo root: node --test tests/opencode/card-runner-firewall.test.ts
// (Node v26 type-strips the .ts imports; no build step. Every fixture lives
// under a mkdtemp runtimeDir — a test must not mutate the repository it is
// testing, .pipeline/ included.)
import { describe, it } from "node:test";
import assert from "node:assert/strict";
import * as fs from "node:fs/promises";
import * as os from "node:os";
import * as path from "node:path";

import * as plugin from "../../.opencode/plugin/card-runner/index.ts";

const mod = plugin as Record<string, any>;

// The setup ctx (the registry suite's F-2 shape, kept local so the two
// suites drift loudly instead of importing each other): location fixture
// pinned to the tmp root, capturing tool/hook registrations, a pushable
// event stream, and the session-record seam the classification pass reads.
function fakeSetupCtx(opts: { runtimeDir: string; getSession?: (sessionID: string) => any } = { runtimeDir: "" }) {
  const seen: any = {
    toolSpecs: [] as any[],
    hookNames: [] as string[],
    hookFns: [] as any[],
    promptCalls: [] as any[],
  };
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
    command: {
      register: (name: string, spec: any) => { (ctx.__commands ??= {})[name] = spec; },
    },
    event: {
      subscribe: (arg: any) => { seen.subscribeArgs = arg; return events; },
    },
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

async function auditRows(runtimeDir: string): Promise<any[]> {
  const raw = await fs.readFile(path.join(runtimeDir, ".pipeline", "events.log"), "utf8").catch(() => "");
  return raw.split("\n").filter((l: string) => l.trim()).map((l: string) => JSON.parse(l));
}

async function readRow(runtimeDir: string, cardId: string): Promise<any> {
  try {
    return JSON.parse(await fs.readFile(path.join(runtimeDir, ".pipeline", "runs", `${cardId}.json`), "utf8"));
  } catch {
    return null;
  }
}

// The locate-probe thrower: a dedicated card per fixture whose OLD holder is
// guaranteed blocked, so the guard can be found BY BEHAVIOUR without any
// arm's own verdict being pre-consumed by the locator (each arm's cards are
// separate, so the locator's stop row lands on the locate card alone).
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
      ? "the firewall does not fire: NO execute.before registrant threw the pinned stop literal on a superseded guarded call (behaviour-probed — the B2 breach, not a locator miss)"
      : `duplicated guard: ${throwers.length} execute.before registrants threw the pinned stop literal — exactly ONE hook may own the supersession verdict`,
  );
  return throwers[0];
}

async function mkRuntime(): Promise<string> {
  return fs.mkdtemp(path.join(os.tmpdir(), "card-runner-firewall-"));
}

const block = (guard: any, event: any): Promise<string> =>
  guard(event).then(() => "").catch((e: any) => String(e?.message ?? e));

describe("G1 closure: the firewall's child-bind path, driven through the setup-mounted seam (owner ruling 2026-11-29; closes the succession table's GAP(G1))", () => {
  it("a child of a SUPERSEDED root is blocked — the guard consults the pump-written child twin and throws the ONE pinned literal, and the stop record names the bound root", async () => {
    const dir = await mkRuntime();
    const { ctx, seen, events } = fakeSetupCtx({ runtimeDir: dir });
    await setupBounded(ctx);
    // the locator thrower (its own card, never an arm's)
    await callTool(seen, "pipeline_claim", { cardId: "AD-LOC" }, "ses_probe_old");
    await callTool(seen, "pipeline_claim", { cardId: "AD-LOC" }, "ses_probe_new");
    const guard = await locateGuard(seen, { tool: "edit", sessionID: "ses_probe_old" });
    // the arm: root claims, the pump maps a child, a successor displaces the root
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_root");
    events.push({ type: "session.created", properties: { info: { id: "ses_child", parentID: "ses_root" } } });
    await new Promise((r) => setTimeout(r, 80));
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_next");
    const threw = await block(guard, { tool: "edit", sessionID: "ses_child" });
    assert.ok(threw.includes("RUN SUPERSEDED"), `the child-bind leg must stop the write (without the consult the child passes free — the G1 breach this suite exists for): got ${JSON.stringify(threw)}`);
    assert.ok(threw.includes("may I continue anyway?"), "the child inherits the FULL resume posture, not a truncated signal");
    const row = await readRow(dir, "AD-140");
    const stops = (await auditRows(dir)).filter((l: any) => l.ev === "firewall_stop" && l.cardId === "AD-140");
    assert.equal(stops.length, 1, "the child's first stop lands its ONE record");
    assert.equal(stops[0].sessionID, "ses_child", "the row names the WRITING session");
    assert.equal(stops[0].boundRoot, "ses_root", "and the bound ROOT the verdict was inherited through (the G1 leg's own fingerprint)");
    assert.equal(stops[0].blockedSetId, row.supersededSetId, "the blocked identity is the root's displaced setId — the verdict keys on identity, not on a label");
    assert.ok(Array.isArray(row.stoppedSets) && row.stoppedSets.includes(row.supersededSetId), "the durable row carries the stopped set (the cross-process half of the once-claim)");
    await fs.rm(dir, { recursive: true, force: true });
  });

  it("the verdict is INHERITED, not a new signal: child and root throw the byte-identical literal and share ONE (cardId, blockedSetId) stop record across all their fires", async () => {
    const dir = await mkRuntime();
    const { ctx, seen, events } = fakeSetupCtx({ runtimeDir: dir });
    await setupBounded(ctx);
    await callTool(seen, "pipeline_claim", { cardId: "AD-LOC" }, "ses_probe_old");
    await callTool(seen, "pipeline_claim", { cardId: "AD-LOC" }, "ses_probe_new");
    const guard = await locateGuard(seen, { tool: "bash", sessionID: "ses_probe_old" });
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_root");
    events.push({ type: "session.created", properties: { info: { id: "ses_child", parentID: "ses_root" } } });
    await new Promise((r) => setTimeout(r, 80));
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_next");
    const childFirst = await block(guard, { tool: "edit", sessionID: "ses_child" });
    const childAgain = await block(guard, { tool: "write", sessionID: "ses_child" });
    const rootCall = await block(guard, { tool: "bash", sessionID: "ses_root" });
    assert.ok(childFirst.includes("RUN SUPERSEDED") && childAgain.includes("RUN SUPERSEDED") && rootCall.includes("RUN SUPERSEDED"), "all three calls stop (the verdict is a registry READ, idempotent, never an accumulated marker)");
    assert.equal(childAgain, childFirst, "ONE literal across re-fires");
    assert.equal(rootCall, childFirst, "the root's own stop is byte-identical to its child's — INHERITANCE, not a second signal class");
    const stops = (await auditRows(dir)).filter((l: any) => l.ev === "firewall_stop" && l.cardId === "AD-140");
    assert.equal(stops.length, 1, "three blocked calls, ONE stop record — the once-per-(cardId, blockedSetId) key spans root and child fires alike (the storm class stays dead through G1)");
    await fs.rm(dir, { recursive: true, force: true });
  });

  it("a child of a LIVE occupant is allowed (the control that keeps the block arms from reading as 'block all children'); a read-side tool from a blocked child stays free (GUARDED_TOOLS unchanged)", async () => {
    const dir = await mkRuntime();
    const { ctx, seen, events } = fakeSetupCtx({ runtimeDir: dir });
    await setupBounded(ctx);
    await callTool(seen, "pipeline_claim", { cardId: "AD-LOC" }, "ses_probe_old");
    await callTool(seen, "pipeline_claim", { cardId: "AD-LOC" }, "ses_probe_new");
    const guard = await locateGuard(seen, { tool: "edit", sessionID: "ses_probe_old" });
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_root");
    events.push({ type: "session.created", properties: { info: { id: "ses_child", parentID: "ses_root" } } });
    await new Promise((r) => setTimeout(r, 80));
    await assert.doesNotReject(() => guard({ tool: "edit", sessionID: "ses_child" }), "a live root's child writes freely — the consult inherits the root's verdict, and the live verdict is NO verdict");
    // and on the SUPERSEDED fixture, the read side stays open even for the blocked child
    await callTool(seen, "pipeline_claim", { cardId: "AD-999" }, "ses_root9");
    events.push({ type: "session.created", properties: { info: { id: "ses_child9", parentID: "ses_root9" } } });
    await new Promise((r) => setTimeout(r, 80));
    await callTool(seen, "pipeline_claim", { cardId: "AD-999" }, "ses_next9");
    await assert.doesNotReject(() => guard({ tool: "read", sessionID: "ses_child9" }), "GUARDED_TOOLS is edit/write/bash — a blocked child reads freely");
    await assert.rejects(() => guard({ tool: "bash", sessionID: "ses_child9" }), (e: any) => String(e?.message).includes("RUN SUPERSEDED"), "the same child's guarded bash still stops (the arm is not vacuous across tool classes)");
    await fs.rm(dir, { recursive: true, force: true });
  });

  it("a child of a DEAD root is blocked — the dead verdict (classified by the setup tick through the mounted reads) flows to the child through the twin", async () => {
    const dir = await mkRuntime();
    const staleMs = 6 * 3600000;
    const t = Date.now() - staleMs;
    await fs.mkdir(path.join(dir, ".pipeline", "runs"), { recursive: true });
    // Seeded durable input only (the g12/g13 discipline): the VERDICT itself
    // is produced by the setup-mounted classification pass, never hand-written.
    await fs.writeFile(
      path.join(dir, ".pipeline", "runs", "AD-140.json"),
      JSON.stringify({ cardId: "AD-140", cardNumber: 140, slug: "cf-140-x", sessionID: "ses_deadroot", location: "/tmp/wt", setId: "set-deadroot", registeredAt: t, lastSeenAt: t, status: "live", at: new Date(t).toISOString() }),
    );
    const { ctx, seen, events } = fakeSetupCtx({
      runtimeDir: dir,
      getSession: async () => ({ status: "idle", outcome: "abandoned", time: { idle: Date.now() - staleMs, updated: Date.now() - staleMs } }),
    });
    await setupBounded(ctx);
    await new Promise((r) => setTimeout(r, 120));
    const dead = await readRow(dir, "AD-140");
    assert.equal(dead?.status, "dead", "harness: the setup tick classified the stale terminal row dead — the block below is the dead verdict, not a lineage accident");
    await callTool(seen, "pipeline_claim", { cardId: "AD-LOC" }, "ses_probe_old");
    await callTool(seen, "pipeline_claim", { cardId: "AD-LOC" }, "ses_probe_new");
    const guard = await locateGuard(seen, { tool: "edit", sessionID: "ses_probe_old" });
    events.push({ type: "session.created", properties: { info: { id: "ses_child_d", parentID: "ses_deadroot" } } });
    await new Promise((r) => setTimeout(r, 80));
    const threw = await block(guard, { tool: "edit", sessionID: "ses_child_d" });
    assert.ok(threw.includes("RUN SUPERSEDED"), `a dead root's child is stopped — the dead verdict blocks through the twin (record-derived, the firewall's local truth): got ${JSON.stringify(threw)}`);
    const stops = (await auditRows(dir)).filter((l: any) => l.ev === "firewall_stop" && l.cardId === "AD-140");
    assert.equal(stops.length, 1);
    assert.equal(stops[0].boundRoot, "ses_deadroot", "the audit names the dead root the verdict was inherited from");
    assert.equal(stops[0].blockedSetId, dead.setId, "the dead occupant's own setId (the current === rootID branch)");
    await fs.rm(dir, { recursive: true, force: true });
  });

  it("an unmapped session is allowed, and a twin whose parent no row carries fail-opens (null join, no bound rows, no verdict to inherit)", async () => {
    const dir = await mkRuntime();
    const { ctx, seen, events } = fakeSetupCtx({ runtimeDir: dir });
    await setupBounded(ctx);
    await callTool(seen, "pipeline_claim", { cardId: "AD-LOC" }, "ses_probe_old");
    await callTool(seen, "pipeline_claim", { cardId: "AD-LOC" }, "ses_probe_new");
    const guard = await locateGuard(seen, { tool: "edit", sessionID: "ses_probe_old" });
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_holder");
    await assert.doesNotReject(() => guard({ tool: "edit", sessionID: "ses_nobody" }), "a session binding nothing and mapped nowhere is the ordinary unregistered writer — free (fail-open is the never-throw direction)");
    events.push({ type: "session.created", properties: { info: { id: "ses_ghost", parentID: "ses_no_such_parent" } } });
    await new Promise((r) => setTimeout(r, 80));
    await assert.doesNotReject(() => guard({ tool: "write", sessionID: "ses_ghost" }), "a twin naming a parent no row carries joins cardId:null — the consult finds nothing bound and must NOT invent a verdict");
    await assert.doesNotReject(() => guard({ tool: "edit", sessionID: "ses_holder" }), "and the live holder itself writes freely beside all of it");
    await fs.rm(dir, { recursive: true, force: true });
  });

  it("a directly-bound session never pays the consult — a LIVE holder whose twin names a DISPLACED run still writes freely (the own === \"\" gate; a live run's writes must not be shadowed by a stale topology row)", async () => {
    const dir = await mkRuntime();
    const { ctx, seen, events } = fakeSetupCtx({ runtimeDir: dir });
    await setupBounded(ctx);
    await callTool(seen, "pipeline_claim", { cardId: "AD-141" }, "ses_old");
    await callTool(seen, "pipeline_claim", { cardId: "AD-141" }, "ses_third"); // ses_old displaced — the twin's root will name it
    const guard = await locateGuard(seen, { tool: "edit", sessionID: "ses_old" });
    await callTool(seen, "pipeline_claim", { cardId: "AD-140" }, "ses_root"); // this session HOLDS a card (own binding)
    events.push({ type: "session.created", properties: { info: { id: "ses_root", parentID: "ses_old" } } }); // a stale/adversarial twin for the HOLDER itself
    await new Promise((r) => setTimeout(r, 80));
    await assert.doesNotReject(() => guard({ tool: "edit", sessionID: "ses_root" }), "the guard consults the twin ONLY when the session binds nothing directly — the live holder's own row wins, the twin is never read (a mutant that consults unconditionally blocks here)");
    // teeth for the inverse: the same displaced lineage DOES block a session bound to nothing
    events.push({ type: "session.created", properties: { info: { id: "ses_sub", parentID: "ses_old" } } });
    await new Promise((r) => setTimeout(r, 80));
    const threw = await block(guard, { tool: "edit", sessionID: "ses_sub" });
    assert.ok(threw.includes("RUN SUPERSEDED"), "the unmapped child of the same displaced root IS blocked — the difference is the direct binding, exactly the gate the arm pins");
    await fs.rm(dir, { recursive: true, force: true });
  });
});
