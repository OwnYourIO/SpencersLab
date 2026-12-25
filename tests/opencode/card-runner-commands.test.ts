// C15 acceptance checks (2026/2026-11-cf-140-feat-agent-card-reconcile): the
// lease-era plugin's COMMANDS re-home (h2; the plugin retired with C15) —
// /pipeline-status (registry grouping)
// + /pipeline-tick (TICK_PROMPT body-parity with .agents/loops/
// pipeline-worker.md — the D30 pin MIGRATES: the constant + the loop-file
// body bytes + the parity test all move to card-runner; the worker loop
// file's BODY stays frozen (cf-178 C07 moved its frontmatter + dated note))
// via ctx.command.transform + ctx.session.prompt
// on the invocation envelope. /pipeline-reap RETIRES (no locks to reap;
// dead-run handling is the reconciler's doctrine — the command's absence is
// noted in the C17 boards-skill rewrite).
//
// Succession record (C15 Tasks): the T2 loop-file contract arm and the
// T3 tick-executor arm (the prompt-on-envelope half; the reap-before-prompt
// ordering half DIES with the lease — mechanism-retired per the plan's
// Out-of-scope rulings: there is no reap left to order) and the cf-106 C08
// TICK_PROMPT↔boards-section parity arm migrate HERE. The T1 loader arms
// migrate to card-runner-core.test.ts (h4). The R9 command-executor routing
// arms re-land here with the registry read in place of the lock view.
//
// Red before C15: the card-runner command legs do not exist yet, so the
// import below fails the whole file with ERR_MODULE_NOT_FOUND — an honest
// structural red naming the missing implementation, never a broken harness.
//
// Run from the repo root: node --test tests/opencode/card-runner-commands.test.ts
// (Node v26 type-strips the .ts directly; no build step, no npm deps, no
// network — the fakes below are the only collaborators; the registry legs
// run against real tmp dirs).
//
// SEAM CONTRACT (what dev must export from .opencode/plugin/card-runner/
// index.ts — the C03–C14 surface is additive; C15 adds the command legs):
//   TICK_PROMPT: string — the constant the tick executor sends as the
//     session prompt; it names the boards skill, pipeline_status-first and
//     exactly one iteration (the boards skill's Parallel pipeline loops
//     section must agree — the parity arm below; C17's rewrite of that
//     section re-pins the parity arm in the cf140-retire work).
//   setup(ctx) registers /pipeline-status and /pipeline-tick through
//     ctx.command.transform (visible names, slash-normalized) — and NOT
//     /pipeline-reap (retired: no locks to reap).
//   /pipeline-status executor: reads the RUN REGISTRY (C14 — the lock view
//     is dead) and answers the registry grouping (rows by status; the
//     named card's row + this session's rows) as the prompt text.
//   /pipeline-tick executor: ctx.session.prompt({sessionID, text}) with
//     text === TICK_PROMPT (or containing it verbatim), exactly once,
//     using the invocation envelope's sessionID; audits the tick (an
//     events.log row with the tick token). A degraded board/HA leg must
//     never eat the tick (no locks to reap means no board dependency —
//     the degrade law survives as: the tick prompts even when every
//     collaborator rejects).
//   The D30 law: the shipped loop file (.agents/loops/pipeline-worker.md)
//     carries the plain-text worker body containing the TICK_PROMPT
//     sentence VERBATIM — never a slash command in the body (opencode run
//     "/cmd" sends the literal text; the bare-command swap stays a
//     documented target in the file's header, not the body).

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
  const runtimeDir = overrides.runtimeDir ?? (await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-commands-")));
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
    cmdSpecs: [] as any[],
    promptCalls: [] as any[],
    hookNames: [] as string[],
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
        await fn({ add: (spec: any) => void seen.cmdSpecs.push(spec) });
      },
    },
    event: {
      subscribe: () => ({ [Symbol.asyncIterator]: () => ({ next: async () => ({ value: undefined, done: true }) }) }),
    },
    session: {
      get: async () => undefined,
      prompt: async (arg: any) => {
        seen.promptCalls.push(arg);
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
  assert.notEqual(settled, "pending", "setup must return with the command wiring done in the background");
  return settled;
}

function cmdName(s: any): string {
  return String(s.name).replace(/^\//, "");
}

async function registryRow(o: Awaited<ReturnType<typeof makeEnv>>, over: Record<string, any>) {
  const runs = path.join(o.env.runtimeDir, ".pipeline", "runs");
  await o.env.fs.mkdir(runs, { recursive: true });
  const t = over.at ?? o.env.now();
  await o.env.fs.writeFile(
    path.join(runs, `${over.cardId}.json`),
    JSON.stringify({
      cardId: over.cardId,
      cardNumber: 1,
      slug: "cf-140-x",
      sessionID: over.sessionID,
      location: "/tmp/wt",
      setId: over.setId ?? `set-${over.sessionID}`,
      registeredAt: t,
      lastSeenAt: t,
      status: over.status ?? "live",
      at: new Date(t).toISOString(),
    }),
  );
}

// --- h2: the command legs (C15 task; AC2/AC3) -------------------------------
describe("h2: the commands re-home — /pipeline-status registry grouping, /pipeline-tick parity, /pipeline-reap absent (C15 AC2/AC3)", () => {
  it("/pipeline-status is registered and answers the registry grouping (the lock view is dead)", async () => {
    const o = await makeEnv();
    await registryRow(o, { cardId: "AD-140", sessionID: "ses_a" });
    await registryRow(o, { cardId: "AD-141", sessionID: "ses_b" });
    await registryRow(o, { cardId: "AD-OLD", sessionID: "ses_old", status: "ended" });
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    const status = seen.cmdSpecs.find((s: any) => cmdName(s) === "pipeline-status");
    assert.ok(status, `/pipeline-status not registered, saw ${JSON.stringify(seen.cmdSpecs.map(cmdName))}`);
    const out = await status.execute({ sessionID: "ses_cmd", prompt: "/pipeline-status", delivery: "auto" });
    const text = seen.promptCalls.map((p: any) => p.text ?? "").join("\n") + String(out ?? "");
    assert.ok(text.includes("AD-140") && text.includes("AD-141"), `the status read carries the registry's live rows (the C14 read surface — the lastReap-era meta is dead), got ${JSON.stringify(text.slice(0, 200))}`);
    assert.ok(/live/i.test(text), "the grouping names the live status class (registry grouping, not the set-grouped lock view)");
    await o.cleanup();
  });

  it("/pipeline-tick prompts EXACTLY ONCE with the TICK_PROMPT constant on the invocation envelope", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    const tick = seen.cmdSpecs.find((s: any) => cmdName(s) === "pipeline-tick");
    assert.ok(tick, `/pipeline-tick not registered, saw ${JSON.stringify(seen.cmdSpecs.map(cmdName))}`);
    await tick.execute({ sessionID: "ses_tick", prompt: "/pipeline-tick", delivery: "auto" });
    assert.equal(seen.promptCalls.length, 1, "exactly one worker prompt per tick");
    const TICK_PROMPT = mod.TICK_PROMPT ?? mod.default?.TICK_PROMPT;
    assert.equal(typeof TICK_PROMPT, "string", "the tick prompt ships as an exported constant (both contract sides pin it)");
    assert.ok((TICK_PROMPT as string).length > 0, "TICK_PROMPT is non-empty");
    const text = String(seen.promptCalls[0].text ?? "");
    assert.ok(text === TICK_PROMPT || text.includes(TICK_PROMPT), `the executor sends the TICK_PROMPT constant verbatim, saw ${JSON.stringify(text.slice(0, 120))}`);
    assert.equal(seen.promptCalls[0].sessionID, "ses_tick", "the prompt rides the invocation envelope's sessionID (C01 fact 4)");
    const raw = o.env.eventsPath ? await o.env.fs.readFile(o.env.eventsPath, "utf8").catch(() => "") : "";
    assert.ok(/"tick"/.test(raw) || /ev[=:]["']?tick/.test(raw), `the tick is audited in the events JSONL, got ${JSON.stringify(raw.slice(0, 200))}`);
    await o.cleanup();
  });

  it("a degraded board/HA leg must never eat the tick (the C15 degrade law)", async () => {
    const o = await makeEnv();
    o.env.notify = async () => {
      throw new Error("ha down");
    };
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    const tick = seen.cmdSpecs.find((s: any) => cmdName(s) === "pipeline-tick");
    await assert.doesNotReject(() => tick.execute({ sessionID: "ses_tick2", prompt: "/pipeline-tick", delivery: "auto" }), "a rejecting alert leg must not throw the tick");
    assert.equal(seen.promptCalls.length, 1, "a degraded board/alert must never eat the tick (there is no reap left to block on — the tick is the prompt + the audit)");
    await o.cleanup();
  });

  it("/pipeline-reap is RETIRED — the command inventory carries no reap (negative inventory arm)", async () => {
    const o = await makeEnv();
    const { ctx, seen } = fakeSetupCtx({ runtimeDir: o.env.runtimeDir });
    await setupBounded(ctx);
    const names = seen.cmdSpecs.map(cmdName);
    assert.ok(names.includes("pipeline-tick") && names.includes("pipeline-status"), `extraction control: the two surviving commands are found (a vacuous negative would pass otherwise), saw ${JSON.stringify(names)}`);
    assert.ok(!names.includes("pipeline-reap"), `/pipeline-reap must be ABSENT — no locks to reap; dead-run handling is the reconciler's doctrine (the absence is noted in the C17 boards-skill rewrite), saw ${JSON.stringify(names)}`);
    await o.cleanup();
  });
});

// --- h2: the D30 pin migrated — TICK_PROMPT ↔ loop file BODY parity ---------
describe("h2-parity: the D30 pin re-lands — the loop file BODY frozen + the body carries the constant verbatim (C15 AC3)", () => {
  const LOOP = ".agents/loops/pipeline-worker.md";

  function parseFrontmatter(text: string): { fields: Record<string, string>; body: string } {
    const m = /^---\r?\n([\s\S]*?)\r?\n---\r?\n?([\s\S]*)$/.exec(text);
    assert.ok(m, `${LOOP}: no YAML frontmatter block`);
    const fields: Record<string, string> = {};
    for (const line of m![1].split(/\r?\n/)) {
      const fm = /^([A-Za-z_-]+):(.*)$/.exec(line);
      if (fm) fields[fm[1]] = fm[2].trim().replace(/^"(.*)"$/, "$1");
    }
    return { fields, body: m![2] };
  }

  it("the worker loop file's BODY is frozen (the body-diff arm — cf-178 C07 moved frontmatter + the dated note only)", () => {
    // The N-suite (cf-126 C01) pins the same law from the scheduler side;
    // this arm pins it from the C15 succession side — the D30 pin re-lands
    // in card-runner with the loop file's BODY as the frozen baseline.
    // cf-178 C07 re-pin: rulings 5 + 6 moved the file's enabled row, its runner
    // row and its dated comment block, so a WHOLE-FILE hash would grade the
    // retirement itself. The body — everything after the comment block's
    // closing --> — is the text OpenChamber sends as the task prompt, and that
    // is what stays frozen, on the same byte cf178-loops S3 and cf140-retire
    // j7 pin.
    const rawLoop = readFileSync(LOOP, "utf8");
    const cut = (t: string): string => t.slice(t.indexOf("-->") + 3);
    const h = createHash("sha256").update(cut(rawLoop)).digest("hex");
    assert.equal(h, "a85bff56e839411c9da1ba69207217a4185c2db6f8831503235379bc82acee82", `${LOOP} BODY (everything after the comment block) is not the frozen baseline (sha256 ${h}) — the retirement may move frontmatter + the dated note only; a deliberate body change re-pins this hash in the same commit`);
    // Bite both ways: the permitted shape must pass the pin and a walk-text
    // edit must not (a pin that reads the whole file would fail the first leg).
    const fmOnly = rawLoop.replace(/^enabled: false$/m, "enabled: true");
    assert.notEqual(fmOnly, rawLoop, "control: no enabled:false row to flip — the frontmatter-only leg never fired, so it proves nothing");
    assert.equal(createHash("sha256").update(cut(fmOnly)).digest("hex"), h, "control: a frontmatter-only copy failed the BODY pin — the leg pins bytes, not the walk text");
    assert.notEqual(createHash("sha256").update(cut(rawLoop) + "\nPlant: walk text moved.\n").digest("hex"), h, "control: an appended body line left the BODY hash unchanged — the leg is not reading the body");
  });

  it("the shipped body contains the TICK_PROMPT sentence verbatim and carries the body contract tokens (D30)", () => {
    const raw = readFileSync(LOOP, "utf8");
    const { body } = parseFrontmatter(raw);
    const prose = body
      .replace(/<!--[\s\S]*?-->/g, "")
      .split(/\r?\n/)
      .map((l) => l.trim())
      .filter(Boolean)
      .join(" ");
    const TICK_PROMPT = String(mod.TICK_PROMPT ?? mod.default?.TICK_PROMPT ?? "");
    assert.ok(TICK_PROMPT.length > 0, "TICK_PROMPT is exported — the body's worker sentence and the executor's prompt are one string");
    assert.ok(prose.includes(TICK_PROMPT), `the shipped body must contain the TICK_PROMPT sentence verbatim, saw ${JSON.stringify(prose.slice(0, 160))} — dev may not paraphrase the worker text into a drift the skill-parity tests cannot see`);
    assert.ok(!prose.includes("/pipeline-tick"), "a slash command in the SHIPPED body would arrive as literal text (D30 fact 4)");
    assert.ok(raw.includes("/pipeline-tick"), "the bare-command swap target stays documented in the file's header docs");
    const low = prose.toLowerCase();
    for (const needle of ["provider: api", "provider: local", "label"]) {
      assert.ok(low.includes(needle), `the single-task body must name ${needle} — one task serves both Provider flavors and routes from the card's label (C10 task (b))`);
    }
    assert.ok(low.includes("board" + "-context") || low.includes("board context"), "the body must name the structural board context block the run starts with (C10 task (c))");
    assert.ok(low.includes("card") && (low.includes("preload") || low.includes("claim answer") || low.includes("claimed card")), "and the claimed card's details arriving on the claim answer (C06/C07 preload)");
    assert.ok(/archived|archive/.test(low) && /no-work|no work|no-op|noop/.test(low), "and the marked+archived no-work exit as a citation (C10 task (d))");
  });

  it("the tick prompt points at the boards skill by name, at pipeline_status-first and at exactly one iteration", () => {
    const prompt = String(mod.TICK_PROMPT ?? mod.default?.TICK_PROMPT ?? "");
    assert.ok(prompt.length > 0, "TICK_PROMPT ships as an exported constant");
    assert.match(prompt, /boards skill/, "the prompt still points at the boards skill by name");
    assert.match(prompt, /one[^.]*iteration/i, "and at exactly one iteration, the section's own framing");
    assert.match(prompt, /pipeline_status/, "and the pipeline_status-first read");
  });

  it("TICK_PROMPT ↔ boards section parity — every vocabulary token present in BOTH sides (cf-106 C08 pin migrated; C17's section rewrite re-pins it)", () => {
    const VOCAB = ["Parallel pipeline loops", "iteration", "pipeline_status"];
    const src = readFileSync(".rulesync/skills/boards-reconcile/SKILL.md", "utf8");
    const at = src.indexOf("## Parallel pipeline loops");
    assert.ok(at >= 0, "the boards skill keeps a `Parallel pipeline loops` section for the tick prompt to name");
    const next = src.indexOf("\n## ", at + 1);
    const section = src.slice(at, next === -1 ? src.length : next);
    const prompt = String(mod.TICK_PROMPT ?? mod.default?.TICK_PROMPT ?? "");
    const miss = (where: string, text: string) => VOCAB.filter((t) => !text.includes(t)).map((t) => `${where} lacks "${t}"`);
    const bad = [...miss("the tick prompt", prompt), ...miss("the boards section", section)];
    assert.deepEqual(bad, [], `the tick prompt and the boards section it names disagree on: ${bad.join(", ")} — fix BOTH sides or neither`);
  });

  it("a one-sided edit of either side reddens the parity check (negative control)", () => {
    const VOCAB = ["Parallel pipeline loops", "iteration", "pipeline_status"];
    const src = readFileSync(".rulesync/skills/boards-reconcile/SKILL.md", "utf8");
    const at = src.indexOf("## Parallel pipeline loops");
    const next = src.indexOf("\n## ", at + 1);
    const section = src.slice(at, next === -1 ? src.length : next);
    const prompt = String(mod.TICK_PROMPT ?? mod.default?.TICK_PROMPT ?? "");
    const drift = (a: string, b: string): string[] => VOCAB.filter((t) => !a.includes(t) || !b.includes(t)).map((t) => `both sides lack "${t}"`);
    const missOne = (where: string, text: string, other: string) => VOCAB.filter((t) => other.includes(t) && !text.includes(t)).map((t) => `${where} lacks "${t}"`);
    const oneSidedSection = section.replace(/pipeline_status/g, "the lock read");
    assert.ok(missOne("the boards section", oneSidedSection, prompt).length > 0, "the checker must catch the skill side moving alone — that is the drift this arm exists for");
    const oneSidedPrompt = "Load the boards skill and run a full sweep of the board.";
    assert.ok(missOne("the tick prompt", oneSidedPrompt, section).length > 0, "and the prompt side moving alone (the fabricated prompt drops the iteration contract)");
    void drift;
  });
});
