// C04b acceptance checks (2026/2026-12-ad-309-chore-dep-mgr-fine-tune),
// re-pointed by AD-504 C05: the review-dependency posture plugin — one
// hand-written plugin registering ONLY the `context` hook seam, injecting
// the approve-only posture into the system instructions of every model
// call whose event.agent === "agent-review" (duty-scoped to review-dependency),
// and degrading quietly wherever a seam is absent.
// Covers chunks/C04b.md Tests: agent key match/mismatch, injection content
// non-empty, absent-hook degrade, and the never-throw law (AC 1–3). The lane
// laws (erasable syntax, .ts-extension import, node: prefixes) are the tsc
// gate's job (plugin-lanes-ts), run separately — this file is the runtime arm.
//
// Red before C04b dev: the module does not exist yet, so the import below
// fails the whole file with ERR_MODULE_NOT_FOUND — an honest structural red
// naming the missing implementation, never a broken harness (the
// card-runner-core.test.ts precedent).
//
// Run from the repo root: node --test tests/opencode/dep-mgr-posture.test.ts
// (Node v26 type-strips the .ts directly; no build step, no npm deps, no
// network — the fakes below are the only collaborators).
//
// This file lives in the repo-root tests/ tree, deliberately NOT under
// .opencode/: plugin discovery loads every .ts it scans there, so a test file
// inside the plugin dir would be imported as a plugin entry at server startup.

import { describe, it } from "node:test";
import assert from "node:assert/strict";

import * as plugin from "../../.opencode/plugin/dep-mgr-posture/index.ts";

const AGENT = "agent-review";

interface SystemPart {
  type: string;
  text: string;
}

interface ContextEvent {
  agent?: string;
  system: SystemPart[];
}

type HookHandler = (event: ContextEvent) => void | Promise<void>;

interface RegisteredHook {
  name: string;
  handler: HookHandler;
}

function fakeCtx() {
  const seen: { hooks: RegisteredHook[]; logs: unknown[][] } = { hooks: [], logs: [] };
  const ctx = {
    session: {
      hook(name: string, handler: HookHandler) {
        seen.hooks.push({ name, handler });
      },
    },
    log: (...args: unknown[]) => {
      seen.logs.push(args);
    },
  };
  return { ctx, seen };
}

// The plugin's setup may be sync or async and its handler sync or async; the
// assertions await whatever comes back and inspect the mutated event after.
async function setupAndCollect(
  ctx: unknown,
): Promise<RegisteredHook[]> {
  const def = plugin.default as unknown;
  assert.ok(def != null, "plugin must have a default export");
  const setup =
    typeof def === "function"
      ? (def as (c: unknown) => unknown)
      : (def as { setup?: (c: unknown) => unknown }).setup;
  assert.equal(typeof setup, "function", "plugin must expose setup (function export or { setup })");
  // The runtime assert above is the existence proof; the cast narrows the
  // boundary the host's untyped plugin surface leaves open.
  const callSetup = setup as (c: unknown) => unknown;
  await callSetup(ctx);
  const seen = (ctx as { __seen?: { hooks: RegisteredHook[] } }).__seen;
  assert.ok(seen, "harness: fake ctx must carry its seen record");
  return seen.hooks;
}

// The degrade arms pass bare shapes ({} / { session: {} }) — the param is
// `object` so those ride the same bookkeeping attach without a fake ctx.
function withSeen(ctx: object, seen: ReturnType<typeof fakeCtx>["seen"]) {
  Object.defineProperty(ctx, "__seen", { value: seen });
  return ctx;
}

async function contextHook(hooks: RegisteredHook[]): Promise<HookHandler> {
  const names = hooks.map((h) => h.name);
  assert.ok(
    names.includes("context"),
    `setup must register the context hook seam, saw: ${JSON.stringify(names)}`,
  );
  const match = hooks.filter((h) => h.name === "context");
  assert.equal(
    match.length,
    1,
    `exactly ONE context hook registrant expected, saw ${match.length} — duplicate injection`,
  );
  assert.equal(typeof match[0].handler, "function", "the context hook needs a handler");
  return match[0].handler;
}

describe("export shape and hook surface (AC1)", () => {
  it("registers ONLY the context hook — no second prompt-hook registrant", async () => {
    const { ctx, seen } = fakeCtx();
    const hooks = await setupAndCollect(withSeen(ctx, seen));
    const names = hooks.map((h) => h.name);
    assert.deepEqual(
      names,
      ["context"],
      `card-runner's prompt-hook law stays untouched — the plugin registers no prompt hook, saw: ${JSON.stringify(names)}`,
    );
  });
});

describe("agent-keyed injection (AC2)", () => {
  it("pushes a non-empty approve-only posture block for agent-review", async () => {
    const { ctx, seen } = fakeCtx();
    const hooks = await setupAndCollect(withSeen(ctx, seen));
    const handler = await contextHook(hooks);
    const event: ContextEvent = { agent: AGENT, system: [] };
    await handler(event);
    assert.ok(event.system.length > 0, "the posture block must be pushed into event.system");
    const text = event.system.map((p) => p.text).join("\n");
    assert.ok(text.trim().length > 0, "the pushed part must carry text");
    assert.match(text, /review-dependency/i, "the injected block must name the review-dependency duty it steers");
    assert.match(text, /never merge/i, "the injected block must carry the approve-only, never-merge law");
  });

  it("fires nothing for other agents", async () => {
    const { ctx, seen } = fakeCtx();
    const hooks = await setupAndCollect(withSeen(ctx, seen));
    const handler = await contextHook(hooks);
    for (const agent of ["agent-dev", "agent-dep-mgr", "agent-coord", undefined]) {
      const event: ContextEvent = { agent, system: [] };
      await handler(event);
      assert.equal(
        event.system.length,
        0,
        `agent ${agent ?? "(none)"} must receive no injection — the key is the exact agent id`,
      );
    }
  });
});

describe("degrade + never-throw (AC3)", () => {
  it("setup resolves when the session surface is absent", async () => {
    await setupAndCollect(withSeen({}, fakeCtx().seen));
  });

  it("setup resolves when session carries no hook method", async () => {
    await setupAndCollect(withSeen({ session: {} }, fakeCtx().seen));
  });

  it("the handler never throws on a malformed event", async () => {
    const { ctx, seen } = fakeCtx();
    const hooks = await setupAndCollect(withSeen(ctx, seen));
    const handler = await contextHook(hooks);
    // A missing system part list is the dangerous shape: the handler must
    // skip the injection, not throw into the host's dispatch loop.
    await handler({ agent: AGENT } as unknown as ContextEvent);
    await handler({ agent: AGENT, system: [] });
  });
});