// OpenCode V2 location plugin: card-runner — the run registry, the zombie
// firewall, the registration verbs, the compaction contract and the board-block
// hook (cf-140 pivot: the agent-card-reconcile loop owns card mechanics; the
// plugin owns the cross-process state the loop reads and the once-mark that
// keeps the board block out of follow-up prompts).
//
// Registered surfaces, one owner each: ONE prompt hook (the board-block leg;
// the retired prefetch plugin it migrated from was deleted in the same commit,
// because two live prompt hooks would double-inject between commits), ONE
// compaction hook (repo-wide single owner — the double-hook window law), the
// question recorder and the zombie guard as the two execute.before registrants
// (their tool filters are disjoint, so registration order changes no observable
// behaviour — C14 AC9, owner ruled 2026-11-26: no brief may demand an order),
// the capability-gated form.created pump, the four pipeline_* verbs (the three
// registration verbs + the cf-164 reconcile read), and the
// commands. setup returns the cleanup the host calls on unload; the abort stops
// the pump (the suite arm is the evidence, not a host guarantee).
//
// Deletion order is durable law: a swap of a hook's owner is ONE commit, and in
// the working tree the deletion PRECEDES the registration — a zero-injector
// window degrades, a two-injector window corrupts (plugin files hot-reload into
// live sessions, so the reverse order double-injects into sessions running right
// now; no test can catch the violation after the fact).
//
// The claim-time card-details TOOL hook is RETIRED, not migrated: the claim
// answer is the run-identity channel and card dumps belong out of tool answers
// (RV §4.1) — the law is the coord calling get_card_details itself ONCE for the
// claimed card, with the CARD.yaml dump contract in the boards skill.
//
// Why raw MCP JSON-RPC: plugins run in the OpenCode server process, outside
// any agent session — the session's MCP tools exist for models, not for
// plugins. The JSON-RPC-over-streamable-HTTP recipe lives in
// skills/wekan/wekan-api/references/wekan-mcp-ops.md (OIDC is disabled on the
// wekan-mcp deployments: no token here). dev-boards authenticates server-side
// (login-mint, wekan-mcp skill), so this plugin handles no credentials and
// hardcodes no ingress host — the URL is discovered at runtime from
// ctx.mcp.list(), falling back to parsing .opencode/opencode.jsonc.
//
// Never-throw is a correctness requirement, not a style rule: a prompt hook
// that throws or hangs blocks admission outright (OpenCode V2 docs: "If
// preparation fails or is interrupted, OpenCode does not admit the prompt") —
// the scheduled run would die at dispatch. Every arm degrades to an
// unmodified prompt plus one stderr line, and the whole board fetch races a
// FETCH_TIMEOUT_MS budget so a hanging leg cannot stall admission
// indefinitely.
//
// Once-per-session, durable: the refresh command mints a fresh messageID per
// attempt, so server-side id-dedup never protects the prompt hook — the
// guard keys the sessionID. The mark is a file at the canonical root
// (.pipeline/once/<sessionID>.json, the C03 module, NO TTL): two live
// opencode server processes load this plugin independently and share the
// filesystem, so a follow-up riding the OTHER process sees the mark and
// stays suppressed — the exact failure class the process-scoped mark had
// (RV §2(a)). A failed or hanging attempt still consumes the mark (write
// BEFORE fetch): re-firing the fetch on every later prompt of a degraded run
// would pay the admission budget repeatedly for a block the run can resolve
// itself (absence is normal per the boards consumer rule). The canonical-
// header scan is the second belt: a prompt already carrying a pasted block
// (the collector-command paste path) or the refresh command's own reply is
// marked without injecting. A missing once surface degrades with one line
// and does not inject — the mark is the ONLY suppression state; there is no
// in-memory fallback (a process-local guess is exactly the symptom-(a)
// class).
//
// The block format has one normative home — the "Board context block schema"
// section of skills/wekan/wekan-mcp/SKILL.md. formatBlock below mirrors its bytes;
// tests/wekan-mcp/skill-surface.sh t3 keeps the schema owned by that markdown
// file alone (code mirrors are not doc copies).
//
// Shipping state: the board-block leg ships here at cf-140 C04 — the retired
// prefetch plugin (merged on main as cf-75 C04, 7bbca8195, behind the AC6
// degraded outcome; enabled by the 2026-10-29 OQ7 ruling that re-statused
// the live-fire legs as agent-owned) is DELETED in the same commit. The
// live-fire proof citations beside DEFAULT_ENABLED are that run's evidence;
// scripts/board-preload-probe.sh re-points its legs at this plugin post-
// merge so the legs re-run against it. "No half-proven hook ships on"
// still holds — only the surface the citation names moved.
//
// The four laws, recorded at the top by the plan:
//
// 1. TWO-PROCESS TOPOLOGY — this host runs two opencode server processes
//    sharing one db; every cross-process read must answer "which process
//    am I asking?" from a process-agnostic surface. All state below lives
//    at the canonical repo root on the filesystem (the .pipeline/ surface,
//    plugin-owned — agents never read or write it) or in the one db.
//
// 2. ZERO storage-binding law (M1) — no guard in this file may ride a
//    process-scoped store binding: the once-mark is a file at the
//    canonical root, visible to both processes, and a read that cannot see
//    the file degrades to "no mark", never to a process-local guess. The
//    house grep pins the law: the storage-binding token never appears in
//    this file, comment included.
//
// 3. LEAF-IMPORT law — nothing imports this file except the exported leaf
//    functions below; discovery loads the files it scans, so importing a
//    leaf function registers nothing a second time (the dual-registration
//    law). This file itself imports no non-leaf machinery from a sibling.
//
// 4. NODE ERASABLE-SYNTAX contract (R1 F4) — this file type-strips on Node
//    v26 with zero type-checking: erasable syntax only (no enum, no
//    parameter properties, no decorators), .ts extensions on local imports,
//    the type keyword on type-only imports, node: prefixes on builtins.
//    The pinned tsc gate (cf-140 C20) is the only type check.
//
// House shape: the plain `{ id, async setup(ctx) }` default-export object
// the existing plugins ship (NOT the docs' Plugin.define wrapper, no
// runtime @opencode/plugin dependency); C08's setup returns the cleanup
// the host calls on the location's unload (the lease-era proven
// shape — the contract C08 adds, additive over the C03/C04 surface). D31
// degrade-never-throw: the whole
// setup body sits in a try/catch — a sync throw in setup wedged an
// ephemeral location load in the lease-era C01 probe, and a plugin load
// failure would poison the server's plugin group. Seams take an injected
// deps env so the suites run offline against tmp dirs. Hand-written;
// rulesync must never generate or delete this file.
//
// Chunk map (cf-140): C03 shipped the inert core above; C04 lifts the inert
// law — the board-block prompt-hook leg (migrated from the retired prefetch
// plugin, deleted in the same commit) + the board-block reload command; C08
// the question flow (the execute.before record hook + the form.created
// pump, the two-window dedupe law); C12 card-change detection + bounded
// forwarding; C13 the
// forge linkage; C14 the run registry + zombie firewall + the registration-
// verb tools; C15 the compaction re-home — part A landed the bounded
// re-trigger, part B (this commit) registers the ONE compaction hook and
// deletes the lease-era plugin in the same save-set (register-then-delete:
// no both-live double-rewrite window, no neither-live silence), drains every
// citation of the retired name from this module set (the strict-zero h5/h6
// posture — C17 now re-counts live surfaces, never a remembered number), and
// closes the pump-stall law by dispatching every event leg deferred with an
// in-flight cap (the #55318 shape the lease's pump carried). The lease-era
// stores under the runtime dir — the lock files, their .reaped/ copies and
// the reap meta — stay on disk as FROZEN FORENSICS: the cutover seed already
// consumed the live rows, nothing reads them for verdicts, and nothing
// deletes them (history outlives the mechanism). The seam export surface stays additive — later chunks extend this file, never
// reshape what the core suite pins.
// The module set (cf-140 C21 + C12 + C13 + C22 + C14): core.ts (config,
// once-mark, canonical root, audit, the block-leg constants + the coord
// roster), block-fetch.ts + block-hook.ts (the board-block leg, cut at the
// resolution/hook seam), question.ts (the C08 question flow),
// detect.ts (the C12 store/projection family) + detect-classify.ts +
// detect-forward.ts + detect-render.ts (the C22 families), forge.ts (the
// C13 forge-awareness leg), registry-store.ts + registry.ts + firewall.ts
// (the C14 run registry: durable rows + cutover seed + tick verdicts, the
// registration verbs + join + publisher, the zombie guard + wake + event
// pump), reconcile.ts (the cf-164 session-state read + the reconcile write legs)
// — their store seams arrive
// injected, the atomic row write stays single-homed in detect.ts. Star shape: the
// legs import the core leg
// (and the localIso
// leaf, whose single home is this file per cf96-tz t2) — never a sibling
// leg; this file is the barrel: the never-throw setup, the registrations,
// and the re-export surface. The barrel is the SOLE entry: a leg module
// loaded as an entry point crashes on this file's eager Object.assign TDZ
// (the C21 measured hazard) — the cycle is safe in the supported direction
// only (barrel first), and no leg carries module-scope side effects.

import fsp from "node:fs/promises";
import { join } from "node:path";
import { MCP_SERVER_KEY, appendAudit, readConfig, readOnceMark, resolveRoot, sweepOnceMarks, writeOnceMark, BOARD_COORD_AGENTS, BOARD_TITLE, DEFAULT_ENABLED, DEFAULT_QUESTION_DEDUPE_WINDOW_MS, DEFAULT_QUESTION_WINDOW_MS, EVERY_MESSAGE_BOARD_AGENTS, FETCH_TIMEOUT_MS, SWIMLANE_TITLE, isBoardCoordAgent, isEveryMessageBoardAgent } from "./core.ts";
import { formatBlock, makeCallTool, parseSseData, renderExpandedSections, resolveBoardContext, resolveMcpUrl, unwrapToolResult } from "./block-fetch.ts";
import { buildReloadCommand, createPromptHandler } from "./block-hook.ts";
import { clearQuestionRecord, handleFormCreated, readQuestionRecord, recordQuestionAsk } from "./question.ts";
import { hashCardProjection, projectCard, readCardStore, retireCardStore, writeCardStore } from "./detect.ts";
import { fetchPullsDelta, forgeTickPass, lookupForgePr } from "./forge.ts";
import { cutoverSeedFromLocks, listRunRows, refreshAndClassify, scanRegistry } from "./registry-store.ts";
import { claimRun, enrichTracked, joinRun, publishAgentHash, publishObservedHashes, registryStatus, releaseRun, repointRun, RUN_RELEASE_OUTCOMES, snapshotRowHashes, buildVerbSpecs } from "./registry.ts";
import { readReconcileState } from "./reconcile.ts";
import { GUARDED_TOOLS, RUN_SUPERSEDED_STOP, WAKE_AGENTS, handleEvent, kickClassifyPass, makeFirewallGuard, wakeOnRelease } from "./firewall.ts";
import { elapsedJumpChecked } from "./clock.ts";
import { handleCompaction, recordCompactionFailure, HANDOFF_ENTRY_KEY } from "./compaction.ts";
import { applyCardTick, buildRuntimeEnv, startEventPump } from "./mount.ts";
import { TICK_PROMPT, buildCommandSpecs } from "./commands.ts";
import { HA_SERVER_KEY, alertDeadRuns, moveCardToTimeout, recordAwaitingAnswer, sendDeadRunAlert } from "./alerts.ts";

// The one formatter behind every displayed ISO stamp this pipeline writes —
// the audit rows below, the board-block collection stamp below, and (through
// the leaf import + re-export) the lease-era plugin's lock, timeouts and
// reap-meta sites while it lives until C15 deletes it; C15's deletion
// leaves this file the permanent home. Stamp shape is a contract, so
// exactly one implementation moves when the rule does (cf-96 OQ4): cf-140
// C03 re-homed it here, and the lease-era plugin imports the leaf and
// re-exports it for its importers. The cross-plugin import is deliberate:
// discovery loads the files it scans (opencode.ai/docs/plugins, "From local
// files"), so importing a leaf function registers nothing a second time —
// the leaf-import law above.
export function localIso(ms?: number): string {
  // Workspace-local ISO-8601 with an explicit offset while `$TZ` names a zone
  // this runtime resolves; the UTC `Z` spelling of the SAME instant otherwise.
  // Unset, blank, and an unresolvable zone all land on that fallback, so a bad
  // `$TZ` costs a shape and never a write. Milliseconds ride through so
  // `Date.parse(localIso(x)) === x` holds and either spelling parses back to
  // the instant it was stamped from.
  const date = new Date(typeof ms === "number" && Number.isFinite(ms) ? ms : Date.now());
  const zone = typeof process.env.TZ === "string" ? process.env.TZ.trim() : "";
  if (!zone) return date.toISOString();
  try {
    const parts = new Intl.DateTimeFormat("en-CA", {
      timeZone: zone,
      timeZoneName: "longOffset",
      year: "numeric",
      month: "2-digit",
      day: "2-digit",
      hour: "2-digit",
      minute: "2-digit",
      second: "2-digit",
      hourCycle: "h23",
    }).formatToParts(date);
    const field = (type: string): string => parts.find((part) => part.type === type)?.value ?? "";
    // longOffset answers "GMT-07:00"; an empty remainder or a zero offset is
    // UTC, and `Z` is that offset's own ISO-8601 designator — one spelling per
    // instant, so a TZ=UTC workspace and the fallback never look like two
    // different eras of the same contract.
    let offset = field("timeZoneName").replace(/^GMT/, "");
    if (offset === "" || offset === "+00:00" || offset === "-00:00") offset = "Z";
    return `${field("year")}-${field("month")}-${field("day")}T${field("hour")}:${field("minute")}:${field("second")}.${String(date.getMilliseconds()).padStart(3, "0")}${offset}`;
  } catch {
    return date.toISOString();
  }
}

export const plugin = {
  id: "local.card-runner",
  async setup(ctx: any): Promise<() => void> {
    // D31: the whole body sits inside try/catch — a sync throw in setup
    // wedged an ephemeral location load in the lease-era C01 probe, and a
    // plugin load failure would poison the server's plugin group. A ctx
    // whose log itself throws still resolves: the logger wrapper catches,
    // and nothing below may let the throw escape. Aborting this signal is
    // the cancellation channel for the form.created pump. The host's
    // documented lifecycle contract: setup may return a cleanup function
    // that runs when the plugin unloads (the lease-era proven shape);
    // the invocation is not documented as unconditional. It is returned
    // even on the degrade path because without it each hot reload leaks
    // one live stream consumer; the q13 R-2 arm (the harness captures the
    // setup return and calls it) is the evidence the abort stops the
    // pump, not a host guarantee.
    const shutdown = new AbortController();
    let compactionRegistration: any = null; // the hook handle the teardown disposes
    const log = (line: string): void => {
      try {
        if (typeof ctx?.log === "function") ctx.log(line);
      } catch {
        // a broken logger cannot break setup — the throw cannot escape
      }
    };
    try {
      const hasLocation = ctx?.location != null;
      const startDir =
        typeof ctx?.location?.directory === "string" && ctx.location.directory !== ""
          ? ctx.location.directory
          : process.cwd();
      if (!hasLocation) log("setup degraded: ctx.location absent — the canonical root falls back to process.cwd()");
      const root = await resolveRoot(
        {
          canonical: typeof ctx?.location?.project?.canonical === "string" ? ctx.location.project.canonical : null,
          readFile: (path: string) => fsp.readFile(path, "utf8"),
        },
        startDir,
      );
      // The runtime env is the mount leg's job (C17 seams-aggregator split):
      // every collaborator is a named seam, so an absent host surface mounts
      // undefined and the consumer takes its degrade branch. The leg surfaces
      // that live in other modules arrive injected — star shape holds (a leg
      // never imports a sibling leg).
      const env = buildRuntimeEnv(ctx, root, log, { makeCallTool, haServerKey: HA_SERVER_KEY, entryKey: HANDOFF_ENTRY_KEY });
      await readConfig(env);
      await appendAudit(env, { ev: "setup", root });

      // C14: the restart-resume rebuild runs SYNCHRONOUSLY (the suites and
      // the next claim read the store the instant setup returns): the
      // one-time cutover seed from the lease-era holder rows (idempotent —
      // a row already present wins; the holder files stay frozen forensics),
      // then the registry scan (in-process view rebuild + bounded-life
      // retirement of old ended rows). The session-record refresh + dead
      // classification is transport-bound and runs in the background: a
      // hanging record lookup may delay a verdict, never plugin load.
      await cutoverSeedFromLocks(env);
      await scanRegistry(env);
      void refreshAndClassify(env).catch((err: any) => log(`registry refresh failed: ${String(err?.message ?? err)}`));

      // C04: the inert law lifts. EXACTLY ONE prompt hook (the board-block
      // leg) + the reload command. The claim-time tool-hook leg is retired
      // (the interim law stands: the coord calls get_card_details itself
      // once; C05 lands the CARD.yaml dump contract). C08 registers the
      // ONE execute.before tool hook that follows (the question-detection
      // leg — it only RECORDS). C14's zombie firewall, when it lands, is a
      // legitimate SECOND execute.before registrant: the two hooks' tool
      // filters are disjoint (this one: tool === "question"; the firewall:
      // the guarded edit/write/bash), so registration order cannot change
      // observable plugin behaviour — no registration-order constraint
      // exists on C14 or on this block (C14 AC9, owner-ruled 2026-11-26:
      // dev's registration order is unconstrained; no AC, review or brief
      // may demand "firewall registers first"). The registry suite
      // identifies the firewall BY BEHAVIOUR — the hook that throws the
      // pinned stop literal on a superseded guarded call, asserted
      // exactly-one-thrower — never by registration position.
      const discoverUrl = async (): Promise<string> => {
        const url = await resolveMcpUrl({
          mcpList: async () => ctx.mcp?.list?.(),
          readConfig: async (): Promise<string | null> => {
            try {
              return await fsp.readFile(join(root, ".opencode", "opencode.jsonc"), "utf8");
            } catch {
              return null;
            }
          },
        });
        if (!url) throw new Error(`no URL discovered for ${MCP_SERVER_KEY}`);
        return url;
      };
      // One resolve seam for both consumers: the prompt hook's fetch and the
      // refresh command's on-demand fetch run the same six legs, and since
      // AD-381 C06 (owner ruling Q9) BOTH ride the expanded sessions:/prs:
      // sections behind the board block — the every-message block's compact
      // summary rows, inside the trimming law (block-fetch's section caps +
      // per-section degrade; the deepest call shapes live only in the
      // on-demand reference doc, skills/wekan/wekan-mcp/references/reconcile-context.md).
      const resolveBlock = async (serverId: string): Promise<string> => {
        const block = await resolveBoardContext(
          { callTool: makeCallTool(await discoverUrl()) },
          {
            boardTitle: BOARD_TITLE,
            swimlaneTitle: SWIMLANE_TITLE,
            serverId,
            collectedAt: localIso(),
          },
        );
        const sections = await renderExpandedSections({
          listRows: () => listRunRows(env),
          lookupPr: (slug: string) => lookupForgePr(env, slug),
          log,
        });
        return `${block}\n${sections}`;
      };
      const handler = createPromptHandler({
        getAgent: async (sessionID: string) => (await ctx.session.get({ sessionID }))?.agent,
        resolve: resolveBlock,
        log,
        once: {
          write: (sessionID: string) => writeOnceMark(env, sessionID),
          read: (sessionID: string) => readOnceMark(env, sessionID),
        },
      });
      // Capability-gated like every other seam: a host without session.hook
      // degrades with one line and the command/tool registrations below
      // still land (the commands-suite ctx is exactly this shape).
      if (typeof ctx?.session?.hook === "function") {
        try {
          await ctx.session.hook("prompt", handler);
        } catch (err: any) {
          log(`prompt hook registration degraded: ${String(err?.message ?? err)}`);
        }
      } else {
        log("setup degraded: ctx.session.hook absent — the board-block prompt hook is not registered");
      }

      // The command surface is tolerant of both host shapes: a direct
      // register (name, spec) first, then the docs' transform(editor) — a
      // host with neither degrades with one line, the hook stands alone.
      // C15: the re-homed commands (registry-grouped /pipeline-status and
      // the /pipeline-tick prompt-on-envelope) ride the SAME channel as the
      // reload command; /pipeline-reap RETIRES with the lease (no locks to
      // reap — its absence is a negative-inventory arm in the commands
      // suite, noted in the boards rewrite).
      const command = buildReloadCommand(ctx, resolveBlock, log);
      const commandSpecs = [command, ...buildCommandSpecs(env, ctx)];
      if (typeof ctx?.command?.register === "function") {
        for (const spec of commandSpecs) await ctx.command.register(spec.name, spec);
      } else if (typeof ctx?.command?.transform === "function") {
        await ctx.command.transform((editor: any) => {
          for (const spec of commandSpecs) editor.add(spec);
        });
      } else {
        log("setup degraded: ctx.command absent — the reload and pipeline commands are not registered");
      }

      // C15 part B (the switchover, owner ruling 2026-11-28 "now is good"):
      // the ONE process-wide ctx.session.hook("compaction") registration lands
      // in the same save-set as the lease plugin's deletion — registration
      // here, deletion immediately after, one atomic swap: the double-hook
      // window (both rewriting summaries) and the zero-hook window (notes
      // silently stopping) are each prevented by that order. The agent SELECTS
      // the instruction variant, never gates — every session in this repo gets
      // the pointer-shaped summary and the keyed note (the OQ3 repo-wide
      // ruling, verbatim from the lease contract). Never throws: a misbehaving
      // leg costs at most one summary, never a session.
      if (typeof ctx?.session?.hook === "function") {
        try {
          compactionRegistration = await ctx.session.hook("compaction", async (event: any) => {
            try {
              // Live-fired shape: {sessionID, agent, system[], messages,
              // model, tools, options}. The adapter collects the draft on the
              // seam's request and pushes it back as one mutable text part.
              const request: any = { text: "", system: "" };
              await handleCompaction(env, { sessionID: event?.sessionID, agent: event?.agent, request });
              if (request.text && Array.isArray(event?.system)) event.system.push({ type: "text", text: request.text });
            } catch (err: any) {
              log(`compaction hook leg failed (default summary stands): ${String(err?.message ?? err)}`);
            }
          });
        } catch (err: any) {
          log(`compaction hook not registered (summaries keep their default shape): ${String(err?.message ?? err)}`);
        }
      } else {
        log("setup degraded: ctx.session.hook absent — compaction summaries keep their default shape");
      }

      // C14: the registration-verb tool surface, widened by cf-164 C01 —
      // EXACTLY FOUR pipeline_* tools (the three registration verbs the whole
      // doctrine cites, plus pipeline_reconcile_state; the pulse verb stays
      // retired, liveness derives from session records). Capability-gated like
      // every other surface: an absent transform degrades with one line and the
      // store legs still load (the suites' ctx shapes differ on purpose).
      if (typeof ctx?.tool?.transform === "function") {
        try {
          await ctx.tool.transform((editor: any) => {
            for (const spec of buildVerbSpecs(env)) editor.add(spec);
          });
        } catch (err: any) {
          log(`registration verbs degraded: ${String(err?.message ?? err)}`);
        }
      } else {
        log("setup degraded: no ctx.tool.transform — the registration verbs are not registered, store seams still load");
      }

      // C08: the question-detection leg. Capability-gated: EXACTLY ONE
      // execute.before tool hook RECORDS a question ask (the fan-out guard
      // is the dedupe surface, not a second hook); a missing surface
      // degrades with one line and the C03/C04 legs stand. NO push, NO
      // cooldown: this leg only RECORDS (alerting is the reconciler's
      // C10 breach procedure).
      if (typeof ctx?.tool?.hook === "function") {
        try {
          await ctx.tool.hook("execute.before", (event: any) =>
            recordQuestionAsk(env, event),
          );
        } catch (err: any) {
          log(`question hook registration degraded: ${String(err?.message ?? err)}`);
        }
        // C14: the zombie firewall — the SECOND execute.before registrant,
        // the legitimate one AC9 rules order-free (the two filters are
        // disjoint: tool === "question" here, the guarded write set there,
        // so registration order changes no observable behaviour — the
        // registry suite locates each hook BY BEHAVIOUR). Order IS chosen
        // here: the committed question-suite join arms locate the recorder
        // positionally ([0]), so the recorder registers first and those
        // arms stay green through the transition; nothing may read that
        // choice as a contract (AC9, owner-ruled 2026-11-26).
        try {
          const guard = makeFirewallGuard(env);
          await ctx.tool.hook("execute.before", async (event: any) => {
            try {
              await guard(event);
            } catch (err: any) {
              // Only the stop's own literal may reach the host (the throw
              // IS the signal on the shipping fact: a before-blocked call
              // never runs the after leg). An internal failure must not
              // block normal work.
              if (err instanceof Error && err.message === RUN_SUPERSEDED_STOP) throw err;
              log(`execute.before firewall failed open: ${String(err?.message ?? err)}`);
            }
          });
        } catch (err: any) {
          log(`firewall hook registration degraded: ${String(err?.message ?? err)}`);
        }
      } else {
        log("setup degraded: ctx.tool absent — the question hook and the firewall guard are not registered");
      }
      // The form.created accelerator: the same capability-gated posture.
      // A subscription that cannot start must not reject setup (the hook
      // legs above are already registered and have their own contract); a
      // missed event is a designed state the hook record stands alone
      // against (events are volatile-by-contract). The pump body lives in
      // the mount leg (C17 seams-aggregator split): same dispatch, same
      // in-flight cap, same abort contract, same degrade lines.
      if (typeof ctx?.event?.subscribe === "function") {
        try {
          await startEventPump(ctx, env, log, shutdown.signal);
        } catch (err: any) {
          log(`form.created subscription degraded: ${String(err?.message ?? err)}`);
        }
      } else {
        log("setup degraded: ctx.event absent — the form.created accelerator is not subscribed");
      }
    } catch (err: any) {
      log(`setup degraded: ${String(err?.message ?? err)}`);
    }
    return () => {
      // Abort first (the subscription's cancellation contract): a
      // surviving pump would keep consuming the stream — and writing
      // accelerator rows — past this location's unload, one leak per hot
      // reload (the N-2 class the lease-era teardown shape exists
      // to close). The host only documents that a returned cleanup runs
      // when the plugin unloads; the q13 R-2 arm is the evidence this
      // abort stops the pump, not a host guarantee.
      shutdown.abort();
      // C15 part B: a surviving hook registration would keep steering
      // summaries past this location's unload; dispose is a Promise on the
      // real runtime, so a rejection gets a line and never blocks the sync
      // teardown (the lease-era proven disposal contract).
      try {
        const dispose = compactionRegistration?.dispose;
        if (typeof dispose === "function") {
          const done = dispose.call(compactionRegistration);
          if (done && typeof done.catch === "function") done.catch((err: any) => log(`compaction hook dispose failed: ${String(err?.message ?? err)}`));
        }
      } catch (err: any) {
        log(`compaction hook dispose failed: ${String(err?.message ?? err)}`);
      }
    };
  },
};

// The named seams also live on the default export object (the SEAM
// CONTRACT: named exports, also reachable off the default export).
export default Object.assign(plugin, {
  resolveRoot,
  writeOnceMark,
  readOnceMark,
  sweepOnceMarks,
  readConfig,
  localIso,
  appendAudit,
  BOARD_COORD_AGENTS,
  isBoardCoordAgent,
  EVERY_MESSAGE_BOARD_AGENTS,
  isEveryMessageBoardAgent,
  formatBlock,
  resolveBoardContext,
  // AD-381 C06 (Q9): the expanded sessions:/prs: section renderer — the
  // trimming law's home (additive seam, barrel surface).
  renderExpandedSections,
  parseSseData,
  unwrapToolResult,
  resolveMcpUrl,
  createPromptHandler,
  FETCH_TIMEOUT_MS,
  DEFAULT_ENABLED,
  // C08 question-detection leg seams (additive): the hook body, the
  // form.created accelerator, the record module (read + the C10 breach
  // clear verb), and the split-window defaults (breach + dedupe).
  recordQuestionAsk,
  handleFormCreated,
  readQuestionRecord,
  clearQuestionRecord,
  DEFAULT_QUESTION_WINDOW_MS,
  DEFAULT_QUESTION_DEDUPE_WINDOW_MS,
  // C12 card-change detection + bounded forwarding seams (additive): the
  // canonical projection + content hash, the .pipeline/cards/ per-card
  // store (read/write/retire — bounded life), and the ONE apply function
  // (C13 composes the forge pass into it after the detection pass).
  projectCard,
  hashCardProjection,
  readCardStore,
  writeCardStore,
  retireCardStore,
  applyCardTick,
  // C13 forge-awareness seams (additive): the credential-free branch→PR
  // lookup verb, the tick's forge pass (the composed applyCardTick runs it
  // with the store seams injected), and the optional repo-wide since-delta
  // accelerator — exported for the wiring tick, never called by the pass.
  lookupForgePr,
  forgeTickPass,
  fetchPullsDelta,
  // C14 run-registry + zombie-firewall seams (additive): the registration
  // verbs' engines (the tools wrap these), the event pump leg, the cutover
  // seed / scan / refresh legs, the ONE join both later legs share, the
  // publisher + tick enrichment, the wake delivery, and the firewall's
  // constants (the suites grep the stop literal and the verb inventory).
  claimRun,
  releaseRun,
  registryStatus,
  // AD-351 C01: the reconcile verb's session-override engine — the re-point
  // write leg (the dispatcher in reconcile.ts calls it through the barrel).
  repointRun,
  // cf-164 C01: the fourth verb's engine — the reconcile session-state read the
  // Reconcile leg calls through pipeline_reconcile_state.
  readReconcileState,
  // C15 MAJOR-C: the bounded pump re-trigger lives in the firewall leg (it
  // shares the pump's state); the seam is the barrel's.
  kickClassifyPass,
  handleEvent,
  cutoverSeedFromLocks,
  scanRegistry,
  refreshAndClassify,
  joinRun,
  publishAgentHash,
  publishObservedHashes,
  snapshotRowHashes,
  enrichTracked,
  wakeOnRelease,
  makeFirewallGuard,
  buildVerbSpecs,
  RUN_RELEASE_OUTCOMES,
  GUARDED_TOOLS,
  WAKE_AGENTS,
  RUN_SUPERSEDED_STOP,
  // C15 re-home seams (additive): the jump-checked elapsed helper (the ONE
  // clock seam every staleness comparison now measures through), the
  // compaction contract (pointer handler + record-only wedge listener + the
  // keyed entry), the commands (TICK_PROMPT + executor specs) and the
  // dead-run alert/forensics legs with the C10 awaiting-answers transport.
  // The compaction hook REGISTRATION is the cutover's one remaining line —
  // see the deferral note in setup (double-hook window law).
  elapsedJumpChecked,
  handleCompaction,
  recordCompactionFailure,
  HANDOFF_ENTRY_KEY,
  TICK_PROMPT,
  buildCommandSpecs,
  sendDeadRunAlert,
  moveCardToTimeout,
  recordAwaitingAnswer,
  alertDeadRuns,
});

export { BOARD_COORD_AGENTS, DEFAULT_ENABLED, DEFAULT_QUESTION_DEDUPE_WINDOW_MS, DEFAULT_QUESTION_WINDOW_MS, EVENTS_FILE, EVERY_MESSAGE_BOARD_AGENTS, FETCH_TIMEOUT_MS, RUNTIME_DIR, appendAudit, isBoardCoordAgent, isEveryMessageBoardAgent, readConfig, readOnceMark, resolveRoot, sweepOnceMarks, writeOnceMark } from "./core.ts";
// C21 minor-4 (2026-11-26 record): the two config interfaces were silently
// dropped from the barrel surface at the split (zero consumers, inert) —
// restored here so the re-export surface stays complete. Type-only (erasable
// syntax contract, R1 F4): erased by Node's type-strip, no runtime binding.
export type { CardRunnerConfig, ForgeConfig } from "./core.ts";
export { formatBlock, parseSseData, renderExpandedSections, resolveBoardContext, resolveMcpUrl, unwrapToolResult } from "./block-fetch.ts";
export { createPromptHandler } from "./block-hook.ts";
export { clearQuestionRecord, handleFormCreated, readQuestionRecord, recordQuestionAsk } from "./question.ts";
export { hashCardProjection, projectCard, readCardStore, retireCardStore, writeCardStore } from "./detect.ts";
// The detection pass rides the barrel under its own name so the mount leg can
// reach it (star shape: a leg imports the barrel, never a sibling leg — the
// composed applyCardTick in mount.ts calls this one through this line).
export { applyCardTick as detectCardTick } from "./detect.ts";
export { fetchPullsDelta, forgeTickPass, lookupForgePr } from "./forge.ts";
// C22 (the detect.ts split): the detection leg now spans four families — store
// + projection + orchestration stay in detect.ts, the classification, forwarding
// and rendering families move to the sibling sub-legs below. Star shape holds
// (a sub-leg imports core + this barrel, never a sibling leg), so these are the
// cross-leg seams the barrel wires (C21 precedent — re-export lines only, no
// barrel logic grows and the seam object above is unchanged).
export { rowStamp } from "./detect.ts";
export { changedFields, classifyChange, messageFieldNames } from "./detect-classify.ts";
export { deliverHumanDelta, flagCapped, inboxId } from "./detect-forward.ts";
export { rewriteCardYaml } from "./detect-render.ts";
// C14 (the run registry + zombie firewall): the three legs below join the
// star (store rows / verbs+join+publisher / guard+wake+pump). Same rule as
// the C22 lines above: re-export lines only — registrations live in setup,
// the seam object above is the full surface, and no logic moves into the
// barrel to even out the split.
export { cutoverSeedFromLocks, refreshAndClassify, scanRegistry } from "./registry-store.ts";
// The store's helpers ride the barrel for the C14 sibling legs (star shape:
// a leg reaches another leg's surface through the barrel only, never by a
// direct import; all of these are hoisted function declarations, so the
// cross-cycle bindings are live well before any call).
export { appendRunAudit, getSessionSafe, listRunRows, nowOf, readRowSync, registryView, RUN_STALE_MS, recordTerminal, recordTimeUpdated, safeName, writeRunRow } from "./registry-store.ts";
export { buildVerbSpecs, callingSession, claimRun, enrichTracked, joinRun, publishAgentHash, publishObservedHashes, registryStatus, releaseRun, repointRun, RUN_RELEASE_OUTCOMES, snapshotRowHashes } from "./registry.ts";
// cf-164 C04 (the reconcile re-home): the registry leg keeps the verb specs and
// imports reconcileAction off the barrel (star shape — a leg reaches another leg
// only through here); both are hoisted function declarations, so the cross-cycle
// read is live well before any call.
export { readReconcileState, reconcileAction } from "./reconcile.ts";
export { GUARDED_TOOLS, RUN_SUPERSEDED_STOP, WAKE_AGENTS, handleEvent, kickClassifyPass, listMappedChildIDs, liveChildEvidence, makeFirewallGuard, wakeOnRelease } from "./firewall.ts";
// C15 (the retirement re-home): the clock leg's jump-checked helper, the
// compaction contract, the commands, and the dead-run alert/forensics legs
// join the star. Same rule as the C22 lines above: re-export lines only —
// registrations live in setup, the seam object above is the full surface.
export { elapsedJumpChecked } from "./clock.ts";
export { handleCompaction, recordCompactionFailure, HANDOFF_ENTRY_KEY } from "./compaction.ts";
export { TICK_PROMPT, buildCommandSpecs } from "./commands.ts";
export { HA_SERVER_KEY, alertDeadRuns, moveCardToTimeout, recordAwaitingAnswer, sendDeadRunAlert } from "./alerts.ts";
