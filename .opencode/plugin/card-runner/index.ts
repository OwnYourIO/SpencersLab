// OpenCode V2 location plugin: card-runner — the plugin that replaces the
// lease locks + the retired board-block prefetch (cf-140 pivot: the
// agent-card-reconcile loop owns card mechanics; the plugin owns the
// cross-process state the loop reads and the once-mark that keeps the board
// block out of follow-up prompts).
//
// C03 shipped the scaffold every later leg builds on: the export shape, the
// never-throw setup, the canonical-root resolution (the D10 port), the
// filesystem once-mark module that replaces the process-scoped store guard
// (symptom (a)'s proven root cause — the mark lived in a process-scoped
// store and the follow-up-serving process had no binding, so it never
// advanced), the config reader (the D8 loader pattern), the re-homed
// localIso leaf, and the audit leg. C04 lifts the inert law: it registers
// exactly ONE prompt hook (the board-block leg, migrated from the retired
// prefetch plugin, which is DELETED in this same commit — two live prompt
// hooks would double-inject between commits) and the board-block reload
// command, and wires the once-mark to the C03 filesystem module. C08
// registers EXACTLY ONE execute.before tool hook (the question-detection
// leg — it only RECORDS the pending-question row; alerting is the
// reconciler's C10 breach procedure) and the capability-gated form.created
// event pump, and setup returns the cleanup that aborts the pump on the
// host's unload (the lease-era proven teardown shape). The
// claim-time card-details TOOL hook is RETIRED, not migrated: the claim
// answer is the lock-identity channel and card dumps belong out of tool
// answers (RV §4.1) — the interim law is the coord calling get_card_details
// itself ONCE for the claimed card, and the CARD.yaml dump contract lands
// in C05 (forward reference, never a gap).
// answer is the lock-identity channel (the lease era's D28) and card dumps
// Deletion order is durable law: the prompt hook and the board-block deletion are ONE commit, and in the working tree the deletion PRECEDES the registration — a zero-injector window degrades, a two-injector window corrupts (plugin files hot-reload into live sessions, so the reverse order would double-inject the board block into sessions running right now; no test can catch the violation after the fact).
//
// Why raw MCP JSON-RPC: plugins run in the OpenCode server process, outside
// any agent session — the session's MCP tools exist for models, not for
// plugins. The JSON-RPC-over-streamable-HTTP recipe lives in
// skills/wekan-api/references/wekan-mcp-ops.md (OIDC is disabled on the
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
// section of skills/wekan-mcp/SKILL.md. formatBlock below mirrors its bytes;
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
// pump) — their store seams arrive injected, the atomic row write stays
// single-homed in detect.ts. Star shape: the legs import the core leg
// (and the localIso
// leaf, whose single home is this file per cf96-tz t2) — never a sibling
// leg; this file is the barrel: the never-throw setup, the registrations,
// and the re-export surface. The barrel is the SOLE entry: a leg module
// loaded as an entry point crashes on this file's eager Object.assign TDZ
// (the C21 measured hazard) — the cycle is safe in the supported direction
// only (barrel first), and no leg carries module-scope side effects.

import fsp from "node:fs/promises";
import { join } from "node:path";
import { EVENTS_FILE, MCP_SERVER_KEY, RUNTIME_DIR, appendAudit, readConfig, readOnceMark, resolveRoot, sweepOnceMarks, writeOnceMark, BOARD_COORD_AGENTS, BOARD_TITLE, DEFAULT_ENABLED, DEFAULT_QUESTION_DEDUPE_WINDOW_MS, DEFAULT_QUESTION_WINDOW_MS, FETCH_TIMEOUT_MS, SWIMLANE_TITLE, isBoardCoordAgent } from "./core.ts";
import { formatBlock, makeCallTool, parseSseData, resolveBoardContext, resolveMcpUrl, unwrapToolResult } from "./block-fetch.ts";
import { buildReloadCommand, createPromptHandler } from "./block-hook.ts";
import { clearQuestionRecord, handleFormCreated, readQuestionRecord, recordQuestionAsk } from "./question.ts";
import { applyCardTick as detectCardTick, hashCardProjection, projectCard, readCardStore, retireCardStore, writeCardStore } from "./detect.ts";
import { fetchPullsDelta, forgeTickPass, lookupForgePr } from "./forge.ts";
import { cutoverSeedFromLocks, refreshAndClassify, scanRegistry } from "./registry-store.ts";
import { claimRun, enrichTracked, joinRun, publishAgentHash, publishObservedHashes, registryStatus, releaseRun, RUN_RELEASE_OUTCOMES, snapshotRowHashes, buildVerbSpecs } from "./registry.ts";
import { GUARDED_TOOLS, RUN_SUPERSEDED_STOP, WAKE_AGENTS, handleEvent, kickClassifyPass, makeFirewallGuard, wakeOnRelease } from "./firewall.ts";
import { elapsedJumpChecked } from "./clock.ts";
import { handleCompaction, recordCompactionFailure, HANDOFF_ENTRY_KEY } from "./compaction.ts";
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
      const env = {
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
        // C15 (X4/formPending): the durable Form read the dead verdict must
        // consult (RESEARCH X4/R-8). Capability-gated: an absent seam reads
        // as "surface absent" — the R-8 conservative degrade, never a guess.
        sessionForms: typeof ctx?.session?.form?.list === "function" ? async (sessionID: string) => await ctx.session.form.list({ sessionID }) : undefined,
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
        // C15: the board/alert transports the dead-run legs reach at first
        // use (lazy — discovery must not touch the network at load), and
        // the keyed instruction entry the compaction note rides (verified
        // v2.3.0 shape: {sessionID, key, value}; a host without the seam
        // degrades to the summary leg alone).
        boardId: null as string | null,
        client: {
          callTool: async (name: string, args: any) => {
            const callTool = await openBoardClient().catch((err: any) => {
              log(`dev-boards discovery failed: ${String(err?.message ?? err)}`);
              return null;
            });
            if (!callTool) throw new Error(`no ${MCP_SERVER_KEY} client (URL undiscovered)`);
            return callTool(name, args);
          },
        },
        callHA: async (toolName: string, args: any) => {
          const url = await discoverServerUrl(HA_SERVER_KEY);
          if (!url) throw new Error(`no ${HA_SERVER_KEY} URL discovered`);
          return makeCallTool(url)(toolName, args);
        },
        ...(typeof ctx?.session?.instructions?.entry?.put === "function"
          ? {
              instructions: {
                entry: {
                  put: async (input: any): Promise<any> =>
                    await ctx.session.instructions.entry.put({
                      sessionID: String(input?.sessionID ?? ""),
                      key: String(input?.key ?? HANDOFF_ENTRY_KEY),
                      value: String(input?.value ?? ""),
                    }),
                  remove: typeof ctx?.session?.instructions?.entry?.remove === "function" ? async (input: any) => await ctx.session.instructions.entry.remove({ sessionID: String(input?.sessionID ?? ""), key: String(input?.key ?? HANDOFF_ENTRY_KEY) }) : undefined,
                },
              },
            }
          : {}),
      };

      // Lazy transport resolvers (the lease era's openBoardClient shape,
      // re-homed): the URL is discovered at first board/alert use and cached
      // on success; a miss retries next pass (fleet config can gain an entry
      // without a restart). The board id resolves against the configured
      // board title once, outside the D24-pinned per-card call sequence.
      const discoverServerUrl = async (serverKey: string): Promise<string | null> => {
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
      };
      let boardCallTool: ((name: string, args: any) => Promise<any>) | null = null;
      const openBoardClient = async (): Promise<any> => {
        if (boardCallTool) return boardCallTool;
        const url = await discoverServerUrl(MCP_SERVER_KEY);
        if (!url) return null;
        const callTool = makeCallTool(url);
        try {
          const listed = await callTool("list_boards", {});
          const boards = Array.isArray(listed) ? listed : Array.isArray(listed?.boards) ? listed.boards : [];
          const cfg = await readConfig(env);
          const board = boards.find((b: any) => b?.title === cfg.board.boardTitle);
          if (board) env.boardId = String(board.id ?? board._id ?? "");
        } catch (err: any) {
          log(`board id unresolved, dead-run board legs will degrade: ${String(err?.message ?? err)}`);
        }
        boardCallTool = callTool;
        return callTool;
      };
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
      // One resolve seam for both consumers: the prompt hook's first fetch
      // and the refresh command's on-demand fetch run the same six legs.
      const resolveBlock = async (serverId: string): Promise<string> =>
        resolveBoardContext(
          { callTool: makeCallTool(await discoverUrl()) },
          {
            boardTitle: BOARD_TITLE,
            swimlaneTitle: SWIMLANE_TITLE,
            serverId,
            collectedAt: localIso(),
          },
        );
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

      // C14: the registration-verb tool surface — EXACTLY THREE pipeline_*
      // tools (the names the whole doctrine cites; the pulse verb is retired,
      // liveness derives from session records). Capability-gated like every
      // other surface: an absent transform degrades with one line and the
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
      // leg above is already registered and has its own contract); a
      // missed event is a designed state the hook record stands alone
      // against (events are volatile-by-contract).
      if (typeof ctx?.event?.subscribe === "function") {
        try {
          const stream = await ctx.event.subscribe({ signal: shutdown.signal });
          if (stream) {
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
                  .finally(() => { inFlight -= 1; });
              };
              try {
                for await (const event of stream) {
                  if (shutdown.signal.aborted) break; // the teardown's cancellation contract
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
  formatBlock,
  resolveBoardContext,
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

export { BOARD_COORD_AGENTS, DEFAULT_ENABLED, DEFAULT_QUESTION_DEDUPE_WINDOW_MS, DEFAULT_QUESTION_WINDOW_MS, EVENTS_FILE, FETCH_TIMEOUT_MS, RUNTIME_DIR, appendAudit, isBoardCoordAgent, readConfig, readOnceMark, resolveRoot, sweepOnceMarks, writeOnceMark } from "./core.ts";
// C21 minor-4 (2026-11-26 record): the two config interfaces were silently
// dropped from the barrel surface at the split (zero consumers, inert) —
// restored here so the re-export surface stays complete. Type-only (erasable
// syntax contract, R1 F4): erased by Node's type-strip, no runtime binding.
export type { CardRunnerConfig, ForgeConfig } from "./core.ts";
export { formatBlock, parseSseData, resolveBoardContext, resolveMcpUrl, unwrapToolResult } from "./block-fetch.ts";
export { createPromptHandler } from "./block-hook.ts";
export { clearQuestionRecord, handleFormCreated, readQuestionRecord, recordQuestionAsk } from "./question.ts";
export { hashCardProjection, projectCard, readCardStore, retireCardStore, writeCardStore } from "./detect.ts";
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
export { appendRunAudit, getSessionSafe, listRunRows, nowOf, readRowSync, registryView, safeName, writeRunRow } from "./registry-store.ts";
export { buildVerbSpecs, claimRun, enrichTracked, joinRun, publishAgentHash, publishObservedHashes, registryStatus, releaseRun, RUN_RELEASE_OUTCOMES, snapshotRowHashes } from "./registry.ts";
export { GUARDED_TOOLS, RUN_SUPERSEDED_STOP, WAKE_AGENTS, handleEvent, kickClassifyPass, makeFirewallGuard, wakeOnRelease } from "./firewall.ts";
// C15 (the retirement re-home): the clock leg's jump-checked helper, the
// compaction contract, the commands, and the dead-run alert/forensics legs
// join the star. Same rule as the C22 lines above: re-export lines only —
// registrations live in setup, the seam object above is the full surface.
export { elapsedJumpChecked } from "./clock.ts";
export { handleCompaction, recordCompactionFailure, HANDOFF_ENTRY_KEY } from "./compaction.ts";
export { TICK_PROMPT, buildCommandSpecs } from "./commands.ts";
export { HA_SERVER_KEY, alertDeadRuns, moveCardToTimeout, recordAwaitingAnswer, sendDeadRunAlert } from "./alerts.ts";
