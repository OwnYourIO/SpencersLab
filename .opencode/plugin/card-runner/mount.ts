// card-runner mount leg: the setup-side machinery the barrel's registrations
// consume — the injected runtime env (the fs seams, the session surfaces, the
// clock-observation cells, the keyed instruction entry) and the event pump
// (cf-140 C17 seams-aggregator split, owner ruling 2026-11-29: the barrel holds
// the registrations, the seam aggregation and the `localIso` definition whose
// home cf96-tz t2 pins; this leg holds the wiring those registrations call).
//
// Bodies moved VERBATIM from the barrel — zero behaviour change: same seam
// names (a reader/mount split silently unarms a capability-gated surface, the
// C15 review blocker class), same degrade lines, same capability gates, same
// absent-key degrade shapes, same #55318 pump contract (the loop only CONSUMES;
// every leg is dispatched fire-and-forget with its own catch and an in-flight
// cap).
//
// Star shape (C21): imports the core leg and the barrel's cross-leg seams
// (handleFormCreated, handleEvent), never a sibling leg. Collaborators that
// live in other legs arrive INJECTED through `deps` (the barrel wires a leg to
// a leg), so this module reads nothing off the barrel at module scope — no
// side effects, and the barrel-stays-the-sole-entry law holds.
import fsp from "node:fs/promises";
import { join } from "node:path";
import { EVENTS_FILE, FETCH_TIMEOUT_MS, MCP_SERVER_KEY, RUNTIME_DIR, readConfig } from "./core.ts";
import { detectCardTick, enrichTracked, forgeTickPass, handleEvent, handleFormCreated, publishObservedHashes, readCardStore, snapshotRowHashes, writeCardStore } from "./index.ts";

/** `deps` carries the leg surfaces this mount cannot import directly:
 *  `makeCallTool` (the block-fetch leg's transport factory), `haServerKey`
 *  (the alerts leg's server key) and `entryKey` (the compaction leg's keyed
 *  instruction entry). */
export type MountDeps = {
  makeCallTool: (url: string) => (name: string, args: any) => Promise<any>;
  haServerKey: string;
  entryKey: string;
};

// The lazy transport resolvers, re-homed with the env they build: the URL is
// discovered at first board/alert use; a miss retries next pass (fleet config
// can gain an entry without a restart).
export async function discoverServerUrl(ctx: any, serverKey: string): Promise<string | null> {
  try {
    const list = await ctx?.mcp?.list?.();
    const entries = Array.isArray(list) ? list : Array.isArray(list?.servers) ? list.servers : [];
    for (const entry of entries) {
      const [name, cfg] = Array.isArray(entry) ? [entry[0], entry[1]] : [entry?.name, entry];
      if (name === serverKey && typeof cfg?.url === "string") return cfg.url;
    }
  } catch {
    // catalog unavailable
  }
  return null;
}

// The board client: the URL cached on success, and the board id resolved
// against the configured board title once, outside the D24-pinned per-card
// call sequence. The returned object is what `env.client` holds, so the
// discovery closure's cache lives per env — one cache per mounted location.
function makeBoardClient(ctx: any, env: any, log: (line: string) => void, deps: MountDeps): { callTool: (name: string, args: any) => Promise<any> } {
  let cached: ((name: string, args: any) => Promise<any>) | null = null;
  const open = async (): Promise<any> => {
    if (cached) return cached;
    const url = await discoverServerUrl(ctx, MCP_SERVER_KEY);
    if (!url) return null;
    const callTool = deps.makeCallTool(url);
    try {
      const listed = await callTool("list_boards", {});
      const boards = Array.isArray(listed) ? listed : Array.isArray(listed?.boards) ? listed.boards : [];
      const cfg = await readConfig(env);
      const board = boards.find((b: any) => b?.title === cfg.board.boardTitle);
      if (board) env.boardId = String(board.id ?? board._id ?? "");
    } catch (err: any) {
      log(`board id unresolved, dead-run board legs will degrade: ${String(err?.message ?? err)}`);
    }
    cached = callTool;
    return callTool;
  };
  return {
    callTool: async (name: string, args: any) => {
      const callTool = await open().catch((err: any) => {
        log(`dev-boards discovery failed: ${String(err?.message ?? err)}`);
        return null;
      });
      if (!callTool) throw new Error(`no ${MCP_SERVER_KEY} client (URL undiscovered)`);
      return callTool(name, args);
    },
  };
}

// The HTTP transport forge.ts's lookupForgePr has always read and never had:
// buildRuntimeEnv mounted none, so the PR leg answered
// {state:"unknown", reason:"no fetch transport"} live. Mounting it makes that
// previously-inert leg answer for real, which is why the bound rides
// FETCH_TIMEOUT_MS (the board read's own admission budget) and every consumer
// still degrades to an absent field rather than a guess. The global is read at
// call time, so a host that swaps the implementation stays wired.
function mountFetchTransport(): ((url: any, opts?: any) => Promise<any>) | undefined {
  if (typeof fetch !== "function") return undefined;
  return (url: any, opts?: any) => fetch(url, { ...opts, signal: AbortSignal.timeout(FETCH_TIMEOUT_MS) });
}

// The session-record reads the dead verdict and the reconcile verb consult.
// Capability-gated like every other surface: an absent seam reads as "surface
// absent" — the R-8 conservative degrade, never a guess. These two names are
// the ONE spellings their readers consume (a reader/mount split sends every
// verdict down the absent branch silently — the C15 review blocker).
function mountSessionReads(ctx: any): { sessionForms: ((sessionID: string) => Promise<any>) | undefined; sessionList: ((input: any) => Promise<any>) | undefined } {
  return {
    // C15 X4/formPending: the durable Form read (RESEARCH X4/R-8).
    sessionForms: typeof ctx?.session?.form?.list === "function" ? async (sessionID: string) => await ctx.session.form.list({ sessionID }) : undefined,
    // cf-164 C01: one record set serves every row. The records live in the one
    // db both server processes read, so this list answers across them — the
    // replacement for the per-session GET fan-out the reconcile walk used to pay.
    sessionList: typeof ctx?.session?.list === "function" ? async (input: any) => await ctx.session.list(input) : undefined,
  };
}

// The session-record WRITES the reconcile verb's write actions drive, capability-
// gated like the reads (absent host → undefined → the action's own HTTP fallback).
// The two names are the ONE spellings their readers consume, same rule as
// mountSessionReads: a reader/mount split sends the action down its fallback
// branch silently (the C15 blocker class).
function mountSessionWrites(ctx: any): { sessionFormCancel: ((input: any) => Promise<any>) | undefined; sessionUpdate: ((input: any) => Promise<any>) | undefined } {
  return {
    // Probed on the host binary (opencode 2.4.2): ctx.session.form carries
    // list/reply/cancel, and cancel maps to the session.form.cancel route (DELETE
    // /api/session/:sessionID/form/:formID, query message = why the form was not
    // answered), which fires form.cancelled. The wrapper translates the verb's
    // operand spelling into the host client's (formId → formID; the client maps
    // sessionID/formID/message off the input object and ignores the rest, so the
    // verb spelling stays visible in any recorded call).
    sessionFormCancel: typeof ctx?.session?.form?.cancel === "function" ? async (input: any) => await ctx.session.form.cancel({ ...input, formID: input?.formId }) : undefined,
    // The title write. Only {sessionID, title} is forwarded: the host's
    // session.update body is additionalProperties:false, so passing the verb's
    // whole args object through would carry operand names the route refuses.
    // Carrying the LOCAL host surface is the point — the C03 probe (live
    // 2026-12-06) showed a rename reaches the OpenChamber list only when the
    // process serving the session issues it, and this plugin loads in each one.
    sessionUpdate: typeof ctx?.session?.update === "function" ? async (input: any) => await ctx.session.update({ sessionID: input?.sessionID, title: input?.title }) : undefined,
  };
}

// The env the whole plugin reads: every collaborator is a named seam, so an
// absent host surface mounts `undefined` and the consumer takes its degrade
// branch — never a guess (M1: no process-scoped store binding anywhere here).
export function buildRuntimeEnv(ctx: any, root: string, log: (line: string) => void, deps: MountDeps): any {
  const env: any = {
    runtimeDir: root,
    fs: {
      mkdir: (path: string, opts?: any) => fsp.mkdir(path, opts),
      writeFile: (path: string, data: any, opts?: any) => fsp.writeFile(path, data, opts),
      rename: (path: string, target: string) => fsp.rename(path, target),
      rm: (path: string, opts?: any) => fsp.rm(path, opts),
      readdir: (path: string) => fsp.readdir(path),
      stat: (path: string) => fsp.stat(path),
      readFile: (path: string) => fsp.readFile(path, "utf8"),
      appendFile: (path: string, data: any, opts?: any) => fsp.appendFile(path, data, opts),
    },
    now: () => Date.now(),
    log,
    // C08 leg surfaces (additive to the C03 shape): the session-record
    // fallback lookup for the agent gate (a throwing or missing
    // surface reads as undefined — the throw-safe fallback) and the
    // events path the audit leg appends. The C14 registry leg needs
    // one more: the wake delivery seam, assigned only when the host
    // has it (an absent seam is the "un-wired host" degrade shape).
    getSession: (sessionID: string) => {
      try {
        return ctx?.session?.get?.({ sessionID });
      } catch {
        return undefined; // a throwing lookup reads as undefined
      }
    },
    sessionPrompt: typeof ctx?.session?.prompt === "function" ? (input: any) => ctx.session.prompt(input) : undefined,
    // The Form and session-record reads, mounted with their ONE spelling each.
    ...mountSessionReads(ctx),
    // cf-164 C02/C03: the Form-settle and title WRITE seams (mountSessionWrites
    // holds both, gated and spelled exactly as their readers consume them).
    ...mountSessionWrites(ctx),
    // The HTTP transport the PR/active-map legs read (mountFetchTransport:
    // this line is what makes the forge leg answer for real).
    fetch: mountFetchTransport(),
    // C15 MAJOR-A: the clock-observation seam. env.wallNow / env.monotonicMs
    // are the ONE spelling the clock leg reads (clock.ts clockState); a
    // reader/mount split silently unarms it — the formPending blocker
    // class, so one name here, read by name there. Capability-gated like
    // sessionForms: a real host carries no ctx.clock surface, both mount
    // undefined, and the helper stays in live mode reading Date.now +
    // process.hrtime — production behaviour byte-identical. A host (or a
    // test ctx) that provides BOTH flips the env to seam-pair mode, which
    // makes the two readings independently injectable at any consumer
    // site; the pair is all-or-nothing by design (one seam alone cannot
    // cross-check, and clockState treats it as no seam).
    wallNow: typeof ctx?.clock?.wallNow === "function" ? () => Number(ctx.clock.wallNow()) : undefined,
    monotonicMs: typeof ctx?.clock?.monotonicMs === "function" ? () => Number(ctx.clock.monotonicMs()) : undefined,
    eventsPath: join(root, RUNTIME_DIR, EVENTS_FILE),
    boardId: null as string | null,
    // C15: the board/alert transports the dead-run legs reach at first use
    // (lazy — discovery must not touch the network at load), and the keyed
    // instruction entry the compaction note rides (verified v2.3.0 shape:
    // {sessionID, key, value}; a host without the seam degrades to the
    // summary leg alone). `client` is attached AFTER the literal below: the
    // discovery closure reads this env, and reading it inside its own
    // initializer is the TDZ crash the barrel's own entry law documents.
    callHA: async (toolName: string, args: any) => {
      const url = await discoverServerUrl(ctx, deps.haServerKey);
      if (!url) throw new Error(`no ${deps.haServerKey} URL discovered`);
      return deps.makeCallTool(url)(toolName, args);
    },
  };
  env.client = makeBoardClient(ctx, env, log, deps);
  if (typeof ctx?.session?.instructions?.entry?.put === "function") {
    env.instructions = {
      entry: {
        put: async (input: any): Promise<any> =>
          await ctx.session.instructions.entry.put({
            sessionID: String(input?.sessionID ?? ""),
            key: String(input?.key ?? deps.entryKey),
            value: String(input?.value ?? ""),
          }),
        remove: typeof ctx?.session?.instructions?.entry?.remove === "function" ? async (input: any) => await ctx.session.instructions.entry.remove({ sessionID: String(input?.sessionID ?? ""), key: String(input?.key ?? deps.entryKey) }) : undefined,
      },
    };
  }
  return env;
}

// The C12+C13+C14 composed tick (the ONE apply entry the reconciler drives):
// the tracked entries are first enriched from the RUN REGISTRY (the join:
// sessionID / planFolder / dumpFile ride the row, so a caller that names
// only a card still forwards to the right session and the right dump —
// M4's sibling-dump home), the detection pass owns the card-content diff
// and the row writes, the forge pass runs after it and reads the row the
// detection pass left — so a forge slot update can never clobber a
// hash/stamp write — and the publish pass runs LAST: it records the run's
// own observed generations into agentPublishedHashes (the M3 home) after
// every attribution write of this tick is durable. The store seams arrive
// as parameters (star shape: a leg imports core, never a sibling leg; the
// barrel wires a leg to another leg's surface by injection, and the atomic
// row write stays single-homed in detect.ts).
export async function applyCardTick(env: any, ctx: any, opts: any): Promise<void> {
  const tracked = await enrichTracked(env, opts?.tracked);
  const tickOpts = opts && typeof opts === "object" ? { ...opts, tracked } : { tracked };
  const storeSeams = { read: readCardStore, write: writeCardStore };
  const before = await snapshotRowHashes(env, storeSeams, tracked);
  await detectCardTick(env, ctx, tickOpts);
  await forgeTickPass(env, ctx, tickOpts, storeSeams);
  await publishObservedHashes(env, storeSeams, tracked, before);
}

// The event pump: the form.created accelerator plus the registry legs, on the
// same capability-gated posture. A subscription that cannot start must not
// reject setup (the hook leg has its own contract); a missed event is a
// designed state the hook record stands alone against (events are
// volatile-by-contract).
export async function startEventPump(ctx: any, env: any, log: (line: string) => void, signal: AbortSignal): Promise<void> {
  const stream = await ctx?.event?.subscribe({ signal });
  if (!stream) return;
  // The #55318 pump-stall law, migrated with the lease's E6/E8 rows
  // (G2 closure, C15 part B): the loop only CONSUMES — every leg is
  // dispatched fire-and-forget with its own catch, so a slow or
  // never-settling collaborator read delays no event and cannot
  // stall the stream. The in-flight cap is the bound: the legs are
  // content-idempotent (consume-once claims, the coalesced classify
  // kick, the durable record is always re-readable), so an
  // over-cap drop costs at most one redundant pass, re-derived by
  // the next event or the load-time kick.
  void (async () => {
    let inFlight = 0;
    const PUMP_LEG_CAP = 32;
    const dispatch = (work: () => Promise<unknown>, label: string): void => {
      if (inFlight >= PUMP_LEG_CAP) {
        log(`event pump at leg cap — ${label} dispatch dropped (durable truth re-derives on the next event)`);
        return;
      }
      inFlight += 1;
      void Promise.resolve()
        .then(work)
        .catch((err: any) => log(`event pump leg failed (${label}): ${String(err?.message ?? err)}`))
        .finally(() => {
          inFlight -= 1;
        });
    };
    try {
      for await (const event of stream) {
        if (signal.aborted) break; // the teardown's cancellation contract
        if (event?.type === "form.created") {
          dispatch(() => handleFormCreated(env, event), "form.created");
        } else {
          // C14: the registry's event pump legs (child mapping +
          // wake-address tracking + execution-terminal status
          // candidate + the bounded classify kick + the wedge
          // record) — handleEvent branches on nothing else and
          // never throws; the disposal arm pins the abort.
          dispatch(() => handleEvent(env, event), String(event?.type ?? "event"));
        }
      }
    } catch (err: any) {
      // A stream that ends by the abort is a clean teardown, not
      // a degrade — name it as such either way.
      log(`form.created stream ended: ${String(err?.message ?? err)}`);
    }
  })();
}
