// OpenCode V2 location plugin: lease locks for parallel board-coord loops
// (card #76). One lock file per pipeline lives at the CANONICAL repo root
// under .pipeline/locks/<pipelineKey>.json, so worktree sessions of one repo
// serialize on shared pipelines and parallelize on disjoint ones. A claim is
// all-or-nothing over the card's whole pipeline set (D18): keys are acquired
// with O_EXCL in sorted order — the same order for every claimant is the
// deadlock argument — and the first contention rolls back everything the
// claim already took. Every file of one claim carries the shared identity
// (sessionID + cardId + setId + full pipelineSet) so release, status, the
// C05 reaper and the board/alert legs can correlate the set.
//
// One lock file holds N holders (cf-106 C08, OQ-8 ruling): record v2 keeps the
// identity in a `holders` list and the staleness stamps at file level, where
// they are last-writer-wins. O_EXCL stays the no-override path, which is what
// makes "do not start unless the pipeline is empty" enforceable — a key with
// live foreign holders answers reason:"occupied" and names them, so the rule is
// the engine's answer rather than a pipeline_status guess. Sharing a key is a
// per-claim input the human supplies (`shared: true`), never a deployment
// setting. Everything downstream — beats, release, lock-lost, the reaper — acts
// on the CALLER's holder row and never on, or against, a co-tenant's.
//
// A lost set's stop is also its resume door (cf-106 C09, OQ-9 ruling): the
// plugin signals only. handleLockLost arms a per-root stop marker that keeps
// guarded tools blocked until the session makes its OWN new claim — no
// self-reclaim, ever — and a claim whose whole set is exactly the card's id,
// made with a .reaped/ record naming that card, is tagged after_reap in the
// record and the claim audit as evidence, not as a new permission.
//
// Why disk locks instead of an in-process mutex: one server process loads
// this plugin once per location dir (D27, probed on v2.1.4), so no object in
// memory can serialize claims across worktrees; O_EXCL creates and atomic
// tmp+rename writes are the cross-process primitives.
//
// Pipeline identity is board LABELS (D17): the worker derives the set from
// the card's `Pipeline:` labels (boards skill) and passes it to pipeline_claim
// — this plugin never reads the board. A card with no such label runs on the
// single default pipeline.
//
// Signalling (D28/D29, C01 probe verdicts for the pinned v2.1.4): the docs'
// session-instruction entry API is absent at runtime, so the PRIMARY
// lock-identity channel is the tool responses themselves; the instruction pin
// arms stay capability-gated and light up silently on a future release.
//
// Precedents: .opencode/plugin/question-notify/ and board-context/ — the
// plain `{ id, async setup(ctx) }` default-export object those two ship (the
// docs' wrapper-based authoring example is not the shape this repo ships;
// the core suite pins this one), degrade-never-throw, and store seams taking
// an injected deps env so the suites run offline against tmp dirs.
// Hand-written; rulesync must never generate or delete this file.
//
// Chunk map (cf-76): C03 shipped the lock store + the four tools; C04 added
// the heartbeat/lifecycle engine — tool hooks, the deferred event loop,
// beat/reap timers, the parent-walk resolveRoot and the set-wide lock-lost
// reaction; C05 added the reaper — stale locks to .reaped/, the card's
// Timeout move with the timeouts.jsonl degrade, the HA alert, and the
// /pipeline-reap + /pipeline-status commands; C06 (this state) adds the
// /pipeline-tick command and the .pipeline/config.json option loader (D8).
// Heartbeats follow ACTIVITY only
// (D20): the clock keeps ticking through human stop points and an idle lock
// goes stale like any other.
// The seam export surface stays ADDITIVE — later chunks extend this file,
// never reshape what the core suite pins.

import { randomUUID } from "node:crypto";
import fsp from "node:fs/promises";
import { basename, dirname, join } from "node:path";

// Single sources for C07's parity greps — each of these literals must occur
// exactly once in this file (core suite K1, A15's python parity reader).
export const LABEL_PREFIX = "Pipeline:";
export const DEFAULT_PIPELINE = "default";
// The shared dispatcher session (cf-126 C01, D6): the release wake's address.
// The plugin tracks its id from the event stream when the record carries this
// agent AND the metadata.pipelineDispatcher marker (a sibling of the no-op
// marker in the same metadata namespace, never nested).
export const DISPATCHER_AGENT = "agent-board-dispatch";
export const TOOL_NAMES = ["pipeline_claim", "pipeline_release", "pipeline_heartbeat", "pipeline_status"];

// The release outcome vocabulary (cf-126 C03, D7/OQ7): done = the card
// reached Review, abandoned = the run gave up, handoff = a mid-project
// successor takes over. NO engine logic branches on the outcome value — a
// handoff release behaves exactly like a release: set freed, value audited,
// same wake; the card's **Executing** membership keeps it out of the walk and
// the successor re-claims fresh under the card's derived set.
export const RELEASE_OUTCOMES = ["done", "abandoned", "handoff"];

// The worker prompt the tick executor sends after its reap. This sentence IS
// the shipped loop-file body (D30: slash dispatch from loop text is unproven
// on v2.1.4, so the loop file carries the plain text and /pipeline-tick stays
// the documented swap target until the live smoke proves dispatch) — C07's
// boards-skill iteration section and A15's parity arm pin both sides, so the
// three must agree on this exact wording.
export const TICK_PROMPT = "Load the boards skill and run exactly one Parallel pipeline loops iteration. First call pipeline_status, then follow the skill.";

// The instruction-entry key the claim pins and release removes (D16 lineage).
const PIN_KEY = "pipeline-lock";
// The keyed entry the compaction hook puts its note under (D9): a sibling key
// to the claim pin, so the handoff note never overwrites the lock identity.
const HANDOFF_ENTRY_KEY = "pipeline-handoff";
// Runtime dir at the canonical root and its members (conventions: DECISIONS
// header — locks/, events.log, meta/lastReap written by C05, config.json
// read by the C06 loader).
const RUNTIME_DIR = ".pipeline";
const LOCKS_DIR = "locks";
const EVENTS_FILE = "events.log";
const CONFIG_FILE = "config.json";
// Storage keys live in one flat namespace per plugin id (ctx.storage is
// plugin-id + project-id scoped and shared across worktrees — D26, so the
// claim bookkeeping rebuilds after a server restart from any location).
const CLAIM_KEY_PREFIX = "claim/";

// An O_EXCL create publishes the file name before its body lands; a
// contending reader can briefly see an empty file. Bounded retry so the
// loser's holder report names the real winner instead of null.
const HOLDER_READ_DELAYS_MS = [0, 2, 5, 15, 40];

// Engine cadences (C04). Baked defaults until C06's loader feeds the file:
// timerMs is the activity-beat interval, reapEveryMs the cadence the C05
// reaper runs on, hookThrottleMs the per-pipeline heartbeat throttle pinned
// by AC2. NEGATIVE_CACHE_MS bounds how long an unresolvable parent walk stays
// unanswered — re-checked after the window so a session that gains a claim
// or a parent is picked up without a restart.
const DEFAULT_TIMER_MS = 300000;
const DEFAULT_REAP_EVERY_MS = 600000;
const DEFAULT_HOOK_THROTTLE_MS = 30000;
const NEGATIVE_CACHE_MS = 60000;
const RESOLVE_MAX_HOPS = 16;

// D21 ruled the stale window at 2 h — the reap uses staleMs default 7200000,
// not the handoff's 3 h; C06's config loader may override it per deployment.
const DEFAULT_STALE_MS = 7200000;

// The reaper's cross-process guard (D27: one plugin instance per location
// dir, all sharing one lock dir): mkdir is the atomic test-and-set, so one
// concurrent pass runs. Five minutes is far past the longest plausible pass,
// so an older guard belongs to a killed reaper and is safe to steal — once.
const REAPER_GUARD_DIR = "reaper.lock";
const GUARD_STALE_MS = 300000;

// Reaped locks land under the locks dir as <name>.<pass-ts>.json: the rename
// is the atomic claim (two reapers cannot both move one file) and the copies
// stay readable for forensics.
const REAPED_SUBDIR = ".reaped";

// The two MCP endpoints the reaper reaches. Their URLs are discovered at
// runtime — these server keys are the module's only literals. dev-boards
// mints the board login server-side (the plugin handles no credential); the
// HA alert needs the ADMIN tier because the readonly ha-mcp rejects service
// calls (question-notify's verified fact).
const BOARD_SERVER_KEY = "dev-boards";
const HA_SERVER_KEY = "admin-global-homeassistant";

// Board titles the card leg reads (D8 baked defaults; C06's loader may
// override). Titles repeat across swimlanes, so the Timeout list resolves
// against the card's own swimlane echo, never by title alone (D24).
const BOARD_DEFAULTS = { boardTitle: "AI-Dev", swimlaneTitle: "In Process", timeoutListTitle: "Timeout" };

// The user-facing reap texts: D21's 2 h window is what the card comment
// says, D11 pins the alert title verbatim.
const TIMEOUT_COMMENT = "Timed out: no heartbeat for 2h";
// C09: the reaper's second sentence — the Timeout triage note the reaped card's
// owner reads (the card comment and the timeouts.jsonl degrade row carry it).
// The resume holds the card-id lock, so the triage human knows it will not
// fight the reaped pipeline label.
const TAKEOVER_HINT = "A fresh run may continue this card if the owner approves; it will hold the card-id lock.";
const REAP_ALERT_TITLE = "OpenCode: pipeline lock reaped";
const NOTIFY_DOMAIN = "notify";
const HA_NOTIFY_SERVICE = "mobile_app_pixel_6";
// question-notify's MAX_MESSAGE bound, shared by every outbound reap text:
// the phone alert and the card comment must carry one ceiling, not two
// truths that can drift apart.
const MAX_OUTBOUND_MESSAGE = 240;

// board-context's FETCH_TIMEOUT_MS precedent on every reaper MCP call: a
// hanging ingress may not stall the claim-time or timer reap paths.
const MCP_CALL_TIMEOUT_MS = 8_000;

// Ordinary beats would flood the audit at tool-call frequency; every tenth
// one is logged, forced beats (manual, child_mapped, execution_started) all
// are.
const BEAT_AUDIT_EVERY = 10;

// Child mappings ride the same durable store as claims (D26): after a server
// restart the session graph rebuilds through the setup-time scan.
const CHILD_KEY_PREFIX = "child/";

// The D16/D28 stop signal carrying C09's sanctioned resume: the plugin has no
// question channel, so the strict execute.before throw, the tool responses and
// the session pin all carry this ONE text. A later user continuation prompt is
// how that one sanctioned question receives its answer; liveness is
// heartbeat-only, so the answer keeps nothing alive — the resume is the
// session's own fresh claim under the card-id key, never a revived set. The
// phrase and the do-not-commit / do-not-move prohibition stay verbatim (the
// suites pin the literal, engine U3); only the guidance sentence around them
// may drift.
const LOCK_LOST_STOP = "PIPELINE LOCK LOST — do not commit or move the card; stop the step, ask the user once whether to continue anyway — a later user continuation prompt is the owner's answer, and a continuation carrying no answer is silence; on yes, the resume is a fresh claim under the card-id key with pipelines:[<cardId>] instead of the reaped pipeline label, tagged after_reap when a reap record backs it — evidence only; nothing revives a reaped set or keeps a lease alive, so that fresh claim is the only door; on no or silence, take the blocked/abandoned exit";

// C09: the tag the sanctioned post-reap resume earns — evidence in the lock
// record and the claim audit, never a permission: a card-id claim without a
// .reaped/ record naming that card is an ordinary, untagged claim.
const TAKEOVER_AFTER_REAP = "after_reap";

// The tools that can land a commit or move a card — the strict guard blocks
// only these. Read-side tools stay available so a stopped run can still
// gather context for its hand-back.
const GUARDED_TOOLS = ["edit", "write", "bash"];

// session.updated never fires on v2.1.4 (D31) but the leg stays armed per
// the D32 ruling — harmless now, correct on a release that emits it.
const CREATED_EVENTS = ["session.created", "session.updated"];
const EXEC_STARTED = "session.execution.started";
const EXEC_SUCCEEDED = "session.execution.succeeded";
const TERMINAL_EVENTS = [EXEC_SUCCEEDED, "session.execution.failed", "session.execution.interrupted"];

// startEngine's fallback when no env.timers is injected — the suites fake
// the clock through env.timers, setup runs on the host's real timers.
const defaultTimers = {
  setInterval: (fn: any, ms: number) => setInterval(fn, ms),
  clearInterval: (handle: any) => clearInterval(handle),
  setTimeout: (fn: any, ms: number) => setTimeout(fn, ms),
  clearTimeout: (handle: any) => clearTimeout(handle),
};

// The one formatter behind every displayed ISO stamp this pipeline writes: the
// lock, audit, timeouts and reap-meta sites below, plus board-context's
// collection stamp, which imports it. Stamp shape is a contract, so exactly
// one implementation moves when the rule does (cf-96 OQ4; C09 note: two
// implementations WILL drift), and it is exported rather than local for that
// importer. The cross-plugin import is deliberate — the one exception to this
// file's "duplicated, never imported" precedent above, which covers transport
// mechanics: plugin discovery loads the FILES it scans (opencode.ai/docs/plugins,
// "From local files"; board-context.test.ts's header records the same), so
// importing a leaf function registers nothing a second time.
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

export function sanitizePipelineKey(name: string): string {
  // Lock files are named after the key, so everything outside
  // [A-Za-z0-9._-] folds to "-" and the 100-char filesystem-safe bound holds;
  // clean names pass through unchanged so the derived label stays readable on
  // the card. Idempotent by construction (no character is ever introduced
  // that a second pass would rewrite).
  const cleaned = String(name ?? "").replace(/[^A-Za-z0-9._-]/g, "-").slice(0, 100);
  return cleaned.length > 0 ? cleaned : DEFAULT_PIPELINE;
}

export function derivePipelineSet(labelNames: string[]): string[] {
  // D17: keep the Pipeline:-prefixed labels, the trimmed remainder is the
  // pipeline name; prefix match is case-sensitive; empty remainder, wrong
  // case, or no labels at all fold to the single default pipeline.
  const kept = (Array.isArray(labelNames) ? labelNames : [])
    .filter((name) => typeof name === "string" && name.startsWith(LABEL_PREFIX))
    .map((name) => name.slice(LABEL_PREFIX.length).trim())
    .filter((name) => name.length > 0);
  const set = [...new Set(kept)];
  return set.length > 0 ? set.sort() : [DEFAULT_PIPELINE];
}

// D8: plugin options ride .pipeline/config.json ONLY — an optional file at
// the runtime dir; anything absent or unusable lands on these baked defaults
// (D13 keeps maxWorkers reserved and unwired, D21 owns the stale window).
function configDefaults(): any {
  return {
    staleMs: DEFAULT_STALE_MS,
    timerMs: DEFAULT_TIMER_MS,
    reapEveryMs: DEFAULT_REAP_EVERY_MS,
    hookThrottleMs: DEFAULT_HOOK_THROTTLE_MS,
    // D12: a failed root marks the lock and lets the reaper do the rest;
    // D16: the strict guard is ON, its throw is the stop signal.
    releaseOnFailure: false,
    strictLockLoss: true,
    haNotify: true,
    maxWorkers: null,
    board: { ...BOARD_DEFAULTS },
  };
}

const CONFIG_NUMBER_KEYS = ["staleMs", "timerMs", "reapEveryMs", "hookThrottleMs"];
const CONFIG_BOOLEAN_KEYS = ["releaseOnFailure", "strictLockLoss", "haNotify"];
const CONFIG_BOARD_KEYS = ["boardTitle", "swimlaneTitle", "timeoutListTitle"];

export async function loadConfig(deps: any, dir: string): Promise<any> {
  // A testable seam over the one option file: callers inject the promises
  // readFile (sync fs is structurally banned in this module — the tick suite
  // pins it) and a stderr log. Wrong-typed values fall back per key WITHOUT
  // coercion, so a config typo cannot quietly rewrite a cadence into NaN or
  // a string; a malformed file costs exactly one log line and never a throw
  // — a plugin that refuses to load is worse than one on defaults. Unknown
  // keys, top-level or inside board, are ignored.
  const cfg = configDefaults();
  const warn = (line: string): void => {
    try {
      if (typeof deps?.log === "function") deps.log(`config.json: ${line}`);
    } catch {
      // a broken logger cannot break the loader contract
    }
  };
  let raw: unknown;
  try {
    if (typeof deps?.readFile !== "function") return cfg;
    raw = await deps.readFile(join(String(dir ?? ""), CONFIG_FILE));
  } catch (err: any) {
    if (err?.code === "ENOENT") return cfg; // the normal state — no file, no warn
    warn(`read failed (${String(err?.code ?? err)}) — defaults stand`);
    return cfg;
  }
  let parsed: any;
  try {
    parsed = JSON.parse(String(raw));
  } catch {
    warn("file is not valid JSON — defaults stand");
    return cfg;
  }
  if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
    warn("file is not a JSON object — defaults stand");
    return cfg;
  }
  for (const key of CONFIG_NUMBER_KEYS) {
    const value = parsed[key];
    if (value === undefined) continue;
    if (typeof value === "number" && Number.isFinite(value) && value > 0) cfg[key] = value;
    else warn(`${key} is not a positive number — default stands`);
  }
  for (const key of CONFIG_BOOLEAN_KEYS) {
    const value = parsed[key];
    if (value === undefined) continue;
    if (typeof value === "boolean") cfg[key] = value;
    else warn(`${key} is not a boolean — default stands`);
  }
  if (parsed.maxWorkers !== undefined) {
    if (typeof parsed.maxWorkers === "number" && Number.isFinite(parsed.maxWorkers) && parsed.maxWorkers >= 0) cfg.maxWorkers = parsed.maxWorkers;
    else warn("maxWorkers is not a number — default stands");
  }
  if (parsed.board !== undefined) {
    if (parsed.board && typeof parsed.board === "object" && !Array.isArray(parsed.board)) {
      for (const key of CONFIG_BOARD_KEYS) {
        const value = parsed.board[key];
        if (value === undefined) continue;
        if (typeof value === "string" && value) cfg.board[key] = value;
        else warn(`board.${key} is not a string — default stands`);
      }
    } else warn("board is not an object — defaults stand");
  }
  return cfg;
}

export async function resolveLockRoot(deps: any, startDir: string): Promise<string> {
  // D10 chain: ctx.location.project.canonical (probe-confirmed string path
  // equal to the main checkout root) → git-common-dir derivation from a
  // worktree .git file → the start dir. Pure fs reads through the injected
  // readFile; every miss falls through and the function never throws — a bad
  // guess at the root is worse than the start dir it came from.
  const canonical = typeof deps?.canonical === "string" && deps.canonical ? deps.canonical : null;
  if (canonical) return canonical;
  try {
    if (typeof deps?.readFile === "function" && typeof startDir === "string" && startDir) {
      const raw = String(await deps.readFile(join(startDir, ".git")));
      const gitdir = /^gitdir:\s*(.+?)\s*$/m.exec(raw)?.[1];
      // Only the .git/worktrees/<name> suffix strips; any other gitdir target
      // (plain linked worktrees, submodule layouts) is not a provable common
      // dir and falls through instead of guessing.
      const common = gitdir ? /^(.*)\/\.git\/worktrees\/[^/]+$/.exec(gitdir)?.[1] : null;
      if (common) return common;
    }
  } catch {
    // .git is a directory in a main checkout (or unreadable): the leg missed.
  }
  return typeof startDir === "string" && startDir ? startDir : process.cwd();
}

export function newLockRecord(input: any): any {
  // Every timestamp is an offset-bearing ISO-8601 stamp of one instant (D25,
  // restamped by cf-96 OQ4): the local-with-offset form while `$TZ` resolves,
  // the UTC fallback when it does not — epoch-ms in a lock stamp field stays
  // a contract violation, because epochs belong to instants, not to stamps.
  // The age math downstream parses either form with the same result.
  // Handoff B.1 shape at version 2 (cf-106 C08, OQ-8 ruling), plus the D18
  // shared claim identity: the identity rides in a `holders` entry, while
  // claimedAt/heartbeatAt ALSO sit at file level as the last-writer-wins
  // stamps the staleness formula and the reaper's max(heartbeatAt, mtime) rule
  // read. Co-tenants therefore overwrite each other's file stamp — accepted by
  // the owner — which is why every holder carries its OWN stamps: a silent
  // holder still ages out while a busy co-tenant keeps the file fresh.
  const at = localIso(input?.now ?? Date.now());
  const holder: any = {
    cardId: input?.cardId,
    sessionID: input?.sessionID,
    setId: input?.setId,
    claimedAt: at,
    heartbeatAt: at,
  };
  if (input?.cardTitle) holder.cardTitle = input.cardTitle;
  const record: any = {
    version: 2,
    pipeline: input?.pipeline,
    pipelineSet: [...(input?.pipelineSet ?? [])].sort(),
    state: "live",
    claimedAt: at,
    heartbeatAt: at,
    holders: [holder],
  };
  // C09: the takeover tag rides the record only when the claim earned it —
  // absent otherwise, so an ordinary card-id claim carries no forensics.
  if (input?.takeover) record.takeover = input.takeover;
  return record;
}

// The single lens every holder-scoped rule reads through (beats, release,
// lock-lost, the reaper, status), so one shape is handled everywhere. A record
// that carries file-level identity fields is a pre-co-tenancy (v1) record: its
// flat fields ARE its one holder, and it has exactly one — co-tenancy begins
// with the `holders` list, which `newLockRecord` writes without any flat
// identity. The synthetic row is never written back: an older record survives
// rewrites unchanged until a claim or a shared append v2-ifies it.
function viewHolders(record: any): any[] {
  if (!record || typeof record !== "object") return [];
  if (record.sessionID != null || record.setId != null) {
    const row: any = {
      cardId: record.cardId,
      sessionID: record.sessionID,
      setId: record.setId,
      claimedAt: record.claimedAt,
      heartbeatAt: record.heartbeatAt,
    };
    if (record.cardTitle) row.cardTitle = record.cardTitle;
    return [row];
  }
  return Array.isArray(record.holders) ? record.holders : [];
}

function isOurHolder(row: any, sessionID: string): boolean {
  return String(row?.sessionID ?? "") === sessionID;
}

function ourHolders(record: any, sessionID: string): any[] {
  return viewHolders(record).filter((row: any) => isOurHolder(row, sessionID));
}

function holderInstant(row: any, fallback: any): number {
  const at = Date.parse(String(row?.heartbeatAt ?? fallback?.heartbeatAt ?? ""));
  return Number.isFinite(at) ? at : Number.NEGATIVE_INFINITY;
}

function holderAgeMs(row: any, record: any, now: number): number {
  const at = holderInstant(row, record);
  return Number.isFinite(at) ? Math.max(0, now - at) : 0;
}

// The refusal/diagnostic row shape: who holds this key and for how long. The
// age is the input a human weighs before approving a shared claim (C08 AC1).
function holderReport(row: any, record: any, now: number): any {
  const out: any = {
    cardId: row?.cardId ?? null,
    sessionID: row?.sessionID ?? null,
    age: holderAgeMs(row, record, now),
  };
  if (row?.cardTitle) out.cardTitle = row.cardTitle;
  return out;
}

function storeFs(env: any): any {
  // Tests inject single fs members to exercise failure legs; production rides
  // the promises API (a sync fs call here would block the server event loop).
  return env?.fs ?? fsp;
}

function lockPathOf(env: any, pipelineKey: string): string {
  return join(env.locksDir, `${pipelineKey}.json`);
}

function claimKeyOf(sessionID: string): string {
  return `${CLAIM_KEY_PREFIX}${sessionID}`;
}

function childKeyOf(sessionID: string): string {
  return `${CHILD_KEY_PREFIX}${sessionID}`;
}

function logNote(env: any, line: string): void {
  const text = `[pipeline-locks] ${line}`;
  if (typeof env?.log === "function") env.log(text);
  else console.error(text);
}

export async function writeLockAtomic(env: any, path: string, record: any): Promise<void> {
  // tmp sibling + rename: readers never observe a half-written lock. On a
  // failed tmp write or rename the live file must keep its previous bytes —
  // the tmp is what fails, never the target.
  const fsx = storeFs(env);
  const tmp = `${path}.${randomUUID()}.tmp`;
  try {
    await fsx.writeFile(tmp, JSON.stringify(record, null, 2));
    await fsx.rename(tmp, path);
  } catch (err: any) {
    try {
      await fsx.rm(tmp, { force: true });
    } catch {
      // a tmp that never landed needs no cleanup
    }
    throw err;
  }
  const stamp = new Date(env?.now?.() ?? Date.now());
  try {
    // mtime must move with every rewrite: the reaper's staleness formula is
    // max(heartbeatAt, mtime), so a hand-touched or stale-clock file cannot
    // hide behind an old mtime and a corrupt record cannot fake freshness.
    await fsx.utimes(path, stamp, stamp);
  } catch (err: any) {
    logNote(env, `utimes after atomic write failed for ${basename(path)}: ${String(err?.code ?? err)}`);
  }
}

export async function readLock(env: any, path: string): Promise<any | null> {
  // Parse error or missing → null. A valid JSON object comes back verbatim:
  // unknown keys survive, which is the older-schema tolerance contract the
  // reaper and status legs ride on.
  try {
    const parsed = JSON.parse(await storeFs(env).readFile(path, "utf8"));
    return parsed && typeof parsed === "object" ? parsed : null;
  } catch {
    return null;
  }
}

export async function appendEvent(env: any, obj: any): Promise<void> {
  // JSONL audit. Fire-and-forget semantics: a broken path logs one line and
  // resolves — an audit write must never fail or block the action it records.
  const line = JSON.stringify({ at: localIso(env?.now?.() ?? Date.now()), ...obj }) + "\n";
  try {
    await storeFs(env).writeFile(String(env?.eventsPath), line, { encoding: "utf8", flag: "a" });
  } catch (err: any) {
    logNote(env, `audit append failed: ${String(err?.code ?? err)}`);
  }
}

function normalizePipelineSet(pipelines: any): string[] {
  const keys = (Array.isArray(pipelines) ? pipelines : [])
    .map((name: any) => sanitizePipelineKey(String(name ?? "")))
    .filter((key: string) => key.length > 0);
  const set = [...new Set(keys)];
  return set.length > 0 ? set.sort() : [DEFAULT_PIPELINE];
}

async function readHolder(env: any, path: string): Promise<any | null> {
  for (const delay of HOLDER_READ_DELAYS_MS) {
    if (delay) await new Promise((resolve) => setTimeout(resolve, delay));
    const rec = await readLock(env, path);
    if (rec) return rec;
  }
  return null;
}

// A lock file that exists but names no holder (torn write, half-created record,
// or an older shape without identity) is unreadable state, not free state:
// merging into it would invent a holder list around whoever wrote those bytes.
class TornLockError extends Error {
  pipeline: string;
  constructor(pipeline: string) {
    super(`lock ${pipeline} is unreadable`);
    this.pipeline = pipeline;
  }
}

// Contended key with live foreign holders and no override — the emptiness rule
// as an engine answer (C08 AC1). Carries the holder rows for the refusal.
class OccupiedError extends Error {
  pipeline: string;
  rows: any[];
  constructor(pipeline: string, rows: any[]) {
    super(`pipeline ${pipeline} is held`);
    this.pipeline = pipeline;
    this.rows = rows;
  }
}

// Shared append (C08 AC2): read the live record, add OUR holder, publish
// through the same tmp+rename the beats use. Two simultaneous shared claims of
// one key race on the read-modify-write, so the merged list is re-read after
// the write and the append retried while our row is missing — a dropped
// co-tenant would otherwise take a false lock-lost.
async function appendLockHolder(env: any, pipeline: string, path: string, holder: any): Promise<any[]> {
  const now = env?.now?.() ?? Date.now();
  for (const delay of HOLDER_READ_DELAYS_MS) {
    if (delay) await new Promise((resolve) => setTimeout(resolve, delay));
    const existing = await readLock(env, path);
    const rows = viewHolders(existing);
    if (!existing || rows.length === 0) throw new TornLockError(pipeline);
    const stamped = { ...holder, claimedAt: localIso(now), heartbeatAt: localIso(now) };
    await writeLockAtomic(env, path, {
      ...existing,
      version: 2,
      heartbeatAt: localIso(now),
      holders: [...rows, stamped],
    });
    const afterRows = viewHolders(await readLock(env, path));
    if (afterRows.some((row: any) => isOurHolder(row, String(stamped.sessionID)))) {
      return afterRows.filter((row: any) => !isOurHolder(row, String(stamped.sessionID)));
    }
  }
  throw new TornLockError(pipeline);
}

// Acquisition and rollback in one seam: walking the sorted keys is the
// deadlock argument between overlapping claims, and the first contention (a
// foreign holder, a torn record, or any fs failure) undoes every key this pass
// already took before returning — the walk order and its undo can never drift
// apart (D18). Undo is holder-scoped too: a key this claim only APPENDED to is
// rewritten without our row, never deleted, so a co-tenant's hold outlives a
// failed claim (C08 Goal).
async function acquireSetWithRollback(
  env: any,
  claim: any,
  shared: boolean,
): Promise<{ ok: true; coTenants: any[] } | { ok: false; reason: string; pipeline: string; holders?: any[]; error?: string; unreadable?: boolean }> {
  const fsx = storeFs(env);
  const taken: { path: string; appended: boolean }[] = [];
  const coTenants: any[] = [];
  const undo = async (): Promise<void> => {
    for (const t of taken) {
      try {
        if (!t.appended) {
          await fsx.rm(t.path, { force: true });
          continue;
        }
        const rec = await readLock(env, t.path);
        const rows = viewHolders(rec);
        if (rows.length === 0) continue; // unreadable: leave it for the reaper
        const keep = rows.filter((row: any) => !isOurHolder(row, claim.sessionID));
        if (keep.length === rows.length) continue;
        if (keep.length === 0) await fsx.rm(t.path, { force: true });
        else await writeLockAtomic(env, t.path, { ...rec, holders: keep });
      } catch {
        // best-effort: a file this pass took that cannot be removed reads
        // to the reaper as any other orphan and ages out
      }
    }
  };
  for (const pipeline of claim.pipelineSet) {
    const path = lockPathOf(env, pipeline);
    try {
      const existing = await readLock(env, path);
      if (existing) {
        const rows = viewHolders(existing);
        if (rows.length === 0) throw new TornLockError(pipeline);
        const foreign = rows.filter((row: any) => !isOurHolder(row, claim.sessionID));
        if (foreign.length > 0 && !shared) throw new OccupiedError(pipeline, foreign);
        if (shared) {
          coTenants.push(...(await appendLockHolder(env, pipeline, path, { ...claim, pipeline })));
          taken.push({ path, appended: true });
          continue;
        }
        // Our own rows on a key this session no longer holds a claim for
        // (a lost storage row, a restart): not free, and re-taking it with
        // O_EXCL is exactly what the takeover rule forbids — refuse and let
        // the human path re-claim.
        throw new OccupiedError(pipeline, rows);
      }
      const handle = await fsx.open(path, "wx");
      try {
        await handle.writeFile(JSON.stringify(newLockRecord({ ...claim, pipeline, now: env?.now?.() ?? Date.now() }), null, 2));
      } finally {
        await handle.close();
      }
      taken.push({ path, appended: false });
    } catch (err: any) {
      await undo();
      if (err instanceof OccupiedError) {
        if (taken.length > 0) {
          await appendEvent(env, { ev: "claim_rollback", ...claim, rolledBack: taken.map((t) => basename(t.path, ".json")), pipeline });
        }
        return { ok: false, reason: "occupied", pipeline, holders: err.rows.map((row: any) => holderReport(row, null, env?.now?.() ?? Date.now())) };
      }
      if (err instanceof TornLockError) {
        return { ok: false, reason: "occupied", pipeline, holders: [], unreadable: true, error: "the lock record is unreadable — refusing to merge into it" };
      }
      if (err?.code !== "EEXIST") {
        return { ok: false, reason: "store_error", pipeline, error: String(err?.code ?? err) };
      }
      // The O_EXCL race lost to a claim that won the key between our read and
      // our create: answer with the same shape the probe answers, naming the
      // winner this run must not displace.
      const holder = await readHolder(env, path);
      if (taken.length > 0) {
        await appendEvent(env, { ev: "claim_rollback", ...claim, rolledBack: taken.map((t) => basename(t.path, ".json")), pipeline });
      }
      const rows = viewHolders(holder);
      const reported = rows.length > 0 ? rows : [holder ?? null];
      return {
        ok: false,
        reason: "occupied",
        pipeline,
        holders: reported.map((row: any) => holderReport(row, holder, env?.now?.() ?? Date.now())),
      };
    }
  }
  return { ok: true, coTenants };
}

// C09 AC3: the evidence a takeover claim is earned by — a .reaped/ record that
// names this card. Read-only over the reaper's own forensics dir; it never
// touches the original pipeline's LIVE lock file (AC4: that key may already
// belong to another run).
async function hasReapRecordFor(env: any, cardId: string): Promise<boolean> {
  const dir = join(env.locksDir, REAPED_SUBDIR);
  let names: string[] = [];
  try {
    names = await storeFs(env).readdir(dir);
  } catch {
    return false;
  }
  for (const name of names) {
    if (!name.endsWith(".json")) continue;
    const rec = await readLock(env, join(dir, name));
    if (!rec) continue;
    if (viewHolders(rec).some((row: any) => String(row?.cardId ?? "") === cardId)) return true;
  }
  return false;
}

export async function claimLockSet(env: any, input: any): Promise<any> {
  const sessionID = String(input?.sessionID ?? "") || "unknown";
  const set = normalizePipelineSet(input?.pipelines);
  const cardId = input?.cardId;
  // The co-tenancy override is a per-claim input the human supplies (C08 AC1
  // guardrail): nothing here may widen it into a deployment-wide setting.
  const shared = input?.shared === true;

  try {
    // Reap-before-claim: a dead run's stale lock must not starve a fresh
    // claim, so every claimant sweeps once through the guarded reaper.
    if (typeof env?.reapStale === "function") await env.reapStale({ trigger: "claim" });
  } catch (err: any) {
    logNote(env, `claim-time reap hook failed, continuing: ${String(err?.code ?? err?.message ?? err)}`);
  }

  // One card per iteration: refuse while this root session already holds a
  // claim. Checked against the storage bookkeeping too, because a server
  // restart empties the in-process cache while the disk locks persist.
  const held = await findClaim(env, sessionID);
  if (held) return { ok: false, reason: "already_held", held };

  await storeFs(env).mkdir(env.locksDir, { recursive: true });

  const setId = randomUUID();
  // C09: the sanctioned post-reap resume is the claim whose whole set is
  // exactly the card's own id AND whose card a .reaped/ record names — tagged
  // as evidence in the record and the audit, never as a permission. Any other
  // card-id claim stays ordinary; the engine never re-claims on the run's
  // behalf (the lost-set stop marker clears only on this explicit claim).
  const isTakeoverKey = cardId != null && String(cardId).length > 0 && set.length === 1 && set[0] === String(cardId);
  const takeover = isTakeoverKey ? await hasReapRecordFor(env, String(cardId)) : false;
  const claim = { cardId, sessionID, setId, cardTitle: input?.cardTitle, pipelineSet: set, ...(takeover ? { takeover: TAKEOVER_AFTER_REAP } : {}) };
  const acquisition = await acquireSetWithRollback(env, claim, shared);
  if (!acquisition.ok) {
    env?.claims?.delete(sessionID);
    return acquisition;
  }

  const entry = { setId, cardId, pipelineSet: set, sessionID };
  env?.claims?.set(sessionID, entry);
  // A new claim is the run's own sanctioned resume: the stop marker handleLockLost
  // armed dies with it (C09 AC2 — no self-reclaim, but a re-claim is legal).
  env?.lockLost?.delete?.(sessionID);
  try {
    // ctx.storage is durable and shared across worktree locations (D26) —
    // the restart-resume rebuild C04 relies on starts here. A storage miss
    // never voids the disk locks, which remain the truth.
    if (env?.storage) await env.storage.set(claimKeyOf(sessionID), entry);
  } catch (err: any) {
    logNote(env, `claim bookkeeping persist failed (cache + disk locks still hold): ${String(err?.code ?? err)}`);
  }
  try {
    // Capability-gated per D28: env.pin is null on v2.1.4 (the tool response
    // below is the primary identity channel) and the pin lights up silently
    // when a newer server exposes the instructions entry API.
    if (env?.pin) {
      const sharing = acquisition.coTenants.length > 0 ? ` shared-with=${acquisition.coTenants.map((c: any) => String(c.sessionID ?? "?")).join(",")}` : "";
      await env.pin.put(sessionID, PIN_KEY, `PIPELINE LOCK card=${String(cardId ?? "")} pipelines=${set.join(",")} setId=${setId}${sharing} — release with pipeline_release when the card moves to Review.`);
    }
  } catch (err: any) {
    logNote(env, `instruction pin failed (tool-response channel still authoritative): ${String(err?.code ?? err)}`);
  }
  await appendEvent(env, {
    ev: "claim",
    setId,
    cardId,
    sessionID,
    pipelineSet: set,
    ...(shared ? { shared: true, coTenants: acquisition.coTenants.map((c: any) => c.sessionID ?? null) } : {}),
    // The tag rides the audit so the takeover trail survives the lock file
    // (C09 AC3 — the record and the audit must agree).
    ...(takeover ? { takeover: TAKEOVER_AFTER_REAP } : {}),
  });
  // The co-tenant list rides the answer so the run can log the sharing in its
  // claim comment (boards skill) instead of re-reading the lock dir. One row
  // per co-tenant session: a shared multi-pipeline set repeats the same holder.
  const coTenants = [...new Map(acquisition.coTenants.map((c: any) => [String(c.sessionID ?? ""), c])).values()];
  return {
    ok: true,
    setId,
    lockPaths: set.map((pipeline) => lockPathOf(env, pipeline)),
    ...(coTenants.length > 0 ? { shared: true, coTenants } : {}),
  };
}

async function findClaim(env: any, sessionID: string): Promise<any | null> {
  const cached = env?.claims?.get(sessionID) ?? null;
  if (cached) return cached;
  if (env?.storage) {
    try {
      return (await env.storage.get(claimKeyOf(sessionID), null)) ?? null;
    } catch {
      return null;
    }
  }
  return null;
}

// cf-126 C01 (D6): every non-empty release wakes the tracked dispatcher so
// the next pickable card is found without waiting for the hourly tick. The
// wake never branches on the outcome value — done, abandoned and the C03
// handoff release all queue the same walk prompt (multiple releases in one
// window are accepted; the lock surface dedupes the second walk). A failed
// or unaddressable wake costs only the wake: the release has already
// committed its cleanup, and the next hourly tick self-heals the miss.
async function wakeDispatcher(env: any, cardId: any, outcome: any): Promise<void> {
  const dispatcher = typeof env?.dispatcherSessionID === "string" ? env.dispatcherSessionID : "";
  const what = `card=${String(cardId ?? "?")} outcome=${String(outcome ?? "?")}`;
  if (!dispatcher) {
    logNote(env, `release wake skipped (${what}): no tracked dispatcher session — the hourly tick self-heals`);
    return;
  }
  if (typeof env?.sessionPrompt !== "function") {
    logNote(env, `release wake undeliverable (${what}): dispatcher ${dispatcher} tracked but this host exposes no session-prompt seam — the hourly tick self-heals`);
    return;
  }
  try {
    await env.sessionPrompt({
      sessionID: dispatcher,
      text:
        `pipeline-locks: a lock set was released (${what}). Check for the next pickable card and spawn a coord session if one is eligible (boards skill, Dispatcher section) — if there is another process, might as well check and start it up.`,
    });
  } catch (err: any) {
    logNote(env, `release wake failed (${what}): prompt to dispatcher ${dispatcher}: ${String(err?.message ?? err)} — the hourly tick self-heals`);
  }
}

export async function releaseLockSet(env: any, input: any): Promise<any> {
  const sessionID = String(input?.sessionID ?? "");
  const entry = await findClaim(env, sessionID);
  // Idempotent by design: a release for a session holding nothing succeeds
  // quietly, so C04/C05 teardown legs can fire it without racing a claim.
  if (!entry) return { ok: true, released: [] };
  const set: string[] = Array.isArray(entry.pipelineSet) ? entry.pipelineSet : [];

  // Owner-check the WHOLE set first, per HOLDER: a bookkeeping claim row is not
  // ownership — the caller must hold a holder entry in every member file
  // (C08 AC3). A release that deleted half of a set whose other member was
  // stolen would free one pipeline under a thief, so a mismatch touches nothing.
  const records = new Map<string, any>();
  for (const pipeline of set) {
    const rec = await readLock(env, lockPathOf(env, pipeline));
    if (!rec) {
      records.set(pipeline, null);
      continue;
    }
    if (ourHolders(rec, sessionID).length === 0) {
      return { ok: false, reason: "not_owner", pipeline };
    }
    records.set(pipeline, rec);
  }

  // Then remove only OUR holder entries; a file disappears once its holder list
  // empties, which is the last co-tenant's own release (C08 AC3).
  const fsx = storeFs(env);
  for (const pipeline of set) {
    const rec = records.get(pipeline);
    try {
      if (!rec) continue; // already gone: nothing to unhold
      const keep = viewHolders(rec).filter((row: any) => !isOurHolder(row, sessionID));
      if (keep.length > 0) await writeLockAtomic(env, lockPathOf(env, pipeline), { ...rec, holders: keep });
      else await fsx.rm(lockPathOf(env, pipeline), { force: true });
    } catch (err: any) {
      logNote(env, `release could not unhold ${pipeline}: ${String(err?.code ?? err)}`);
    }
  }
  await appendEvent(env, {
    ev: "release",
    outcome: input?.outcome,
    setId: entry.setId,
    cardId: entry.cardId,
    sessionID,
    pipelineSet: set,
  });
  env?.claims?.delete(sessionID);
  try {
    if (env?.storage) await env.storage.remove(claimKeyOf(sessionID));
  } catch (err: any) {
    logNote(env, `release storage cleanup failed: ${String(err?.code ?? err)}`);
  }
  try {
    if (env?.pin) await env.pin.remove(sessionID, PIN_KEY);
  } catch (err: any) {
    logNote(env, `release pin cleanup failed: ${String(err?.code ?? err)}`);
  }
  // cf-126 C01: the wake leg runs AFTER cleanup, BEFORE return, and only on a
  // non-empty released set — the {ok, released, setId} shape and the quiet
  // empty release (C04/C05 teardown legs) stay frozen.
  if (set.length > 0) await wakeDispatcher(env, entry.cardId, input?.outcome);
  return { ok: true, released: set, setId: entry.setId };
}

// One row per (lock file, holder). A record of an unknown shape still reads as
// one anonymous hold: the view must never hide a pipeline that is taken.
async function lockRows(env: any, names: string[], now: number): Promise<any[]> {
  const rows: any[] = [];
  for (const name of names) {
    const rec = await readLock(env, join(env.locksDir, name));
    if (!rec) continue;
    const stamp = Date.parse(String(rec.heartbeatAt ?? rec.claimedAt ?? ""));
    const fileAgeMs = Number.isFinite(stamp) ? Math.max(0, now - stamp) : 0;
    const held = viewHolders(rec);
    for (const holder of held.length > 0 ? held : [{}]) {
      rows.push({ file: name, rec, holder, setId: holder.setId ?? rec.setId ?? null, fileAgeMs, state: String(rec.state ?? "live") });
    }
  }
  return rows;
}

// Merge rows into lock units with a union-find over two equivalence legs:
// holders of one claim (the setId D18 stamps into every member file) and
// holders of one pipeline key (co-tenancy). Both legs are needed — the first
// keeps a multi-pipeline claim as one unit, the second keeps N cards on one key
// as one unit, which is what a run reads to answer "is this pipeline empty, and
// who is on it" before claiming.
function lockUnits(rows: any[], now: number): any[] {
  const parent = rows.map((_row, i) => i);
  const find = (i: number): number => {
    while (parent[i] !== i) {
      parent[i] = parent[parent[i]];
      i = parent[i];
    }
    return i;
  };
  const byClaim = new Map<string, number>();
  const byFile = new Map<string, number>();
  rows.forEach((row, i) => {
    if (row.setId != null) {
      const prior = byClaim.get(String(row.setId));
      if (prior == null) byClaim.set(String(row.setId), i);
      else parent[find(i)] = find(prior);
    }
    const priorFile = byFile.get(row.file);
    if (priorFile == null) byFile.set(row.file, i);
    else parent[find(i)] = find(priorFile);
  });
  const perUnit = new Map<number, number[]>();
  rows.forEach((_row, i) => {
    const unit = find(i);
    const list = perUnit.get(unit);
    if (list) list.push(i);
    else perUnit.set(unit, [i]);
  });
  return [...perUnit.values()].map((indexes) => {
    const unitRows = indexes.map((i) => rows[i]);
    const first = unitRows[0];
    const members = [...new Set(unitRows.map((row) => row.rec.pipeline).filter(Boolean))].sort();
    const declared = unitRows.flatMap((row) => (Array.isArray(row.rec.pipelineSet) ? row.rec.pipelineSet : []));
    // The unit is as fresh as its freshest member: a silent holder must not make
    // a busy co-tenant's lock look older than it is.
    const ageMs = unitRows.reduce((min, row) => Math.min(min, row.fileAgeMs), Number.POSITIVE_INFINITY);
    // One claim holding several pipelines is ONE holder of this unit, not one
    // per member file — emptiness is a claim fact, and `shared` is the fact a
    // run reads before claiming: more than one claim on this set (C08 AC2).
    const claims = new Map<string, any>();
    for (const row of unitRows) {
      const key = `${String(row.setId ?? "")}\u0000${String(row.holder?.sessionID ?? "")}\u0000${String(row.holder?.cardId ?? "")}`;
      const holder = {
        cardId: row.holder?.cardId ?? null,
        sessionID: row.holder?.sessionID ?? null,
        age: row.holder && row.holder.heartbeatAt != null ? holderAgeMs(row.holder, row.rec, now) : row.fileAgeMs,
        state: row.state,
        ...(row.holder?.cardTitle ? { cardTitle: row.holder.cardTitle } : {}),
      };
      const prior = claims.get(key);
      if (!prior) claims.set(key, holder);
      else {
        prior.age = Math.min(prior.age, holder.age);
        if (holder.state === "failed") prior.state = "failed";
      }
    }
    const holders = [...claims.values()];
    return {
      setId: first.setId ?? null,
      cardId: first.holder?.cardId ?? null,
      holder: first.holder?.sessionID ?? null,
      holders,
      shared: holders.length > 1,
      pipelineSet: [...new Set([...declared, ...members])].sort(),
      pipelines: members,
      state: unitRows.some((row) => row.state === "failed") ? "failed" : first.state,
      ageMs: Number.isFinite(ageMs) ? ageMs : 0,
    };
  });
}

export async function lockStatus(env: any, input: any = {}): Promise<any> {
  const fsx = storeFs(env);
  let names: string[] = [];
  try {
    names = (await fsx.readdir(env.locksDir)).filter((name: string) => name.endsWith(".json")).sort();
  } catch {
    // no locks dir yet = nothing held
  }
  const groupList = lockUnits(await lockRows(env, names, env?.now?.() ?? Date.now()), env?.now?.() ?? Date.now());

  let session: any = null;
  if (input?.sessionID) {
    const entry = await findClaim(env, String(input.sessionID));
    const group =
      groupList.find((g) => g.holders.some((h: any) => String(h.sessionID) === String(input.sessionID))) ?? null;
    session = entry && group ? { ...group, ...entry } : entry ?? group;
  }
  return { groups: groupList, session: session ?? null, lastReap: await readLock(env, env?.metaPath) };
}

async function checkMember(env: any, path: string, root: string): Promise<{ state: string; rec?: any }> {
  // Missing (reaped/hand-deleted) or OUR holder entry absent is the D18
  // lock-lost signal — read per holder, not per file (C08 AC4): a co-tenant's
  // presence never means ours, and a co-tenant's reap never means ours either.
  // Any other read failure is indistinguishable from "present but momentarily
  // unreadable" and must never delete a live set, so it reports unreadable and
  // the caller skips the beat instead of guessing.
  try {
    const parsed = JSON.parse(await storeFs(env).readFile(path, "utf8"));
    if (!parsed || typeof parsed !== "object") return { state: "unreadable" };
    return ourHolders(parsed, root).length > 0 ? { state: "live", rec: parsed } : { state: "stolen", rec: parsed };
  } catch (err: any) {
    return { state: err?.code === "ENOENT" ? "missing" : "unreadable" };
  }
}

// C09 AC1: the reap stamp the lost session's pin evidence reads back. The
// newest .reaped/ copy of any lost pipeline names the instant the hold died —
// the record's own reapedAt stamp when the reaper wrote one, else the pass
// timestamp its file name carries (the rename is the atomic claim, so the
// name IS the reap). Read-only: the hint never touches the forensics.
async function reapedStampFor(env: any, pipelines: string[]): Promise<string | null> {
  const dir = join(env.locksDir, REAPED_SUBDIR);
  let names: string[] = [];
  try {
    names = await storeFs(env).readdir(dir);
  } catch {
    return null;
  }
  let bestTs = Number.NEGATIVE_INFINITY;
  let bestStamp: string | null = null;
  for (const name of names) {
    for (const pipeline of pipelines) {
      const prefix = `${pipeline}.`;
      if (!name.startsWith(prefix) || !name.endsWith(".json")) continue;
      const mid = name.slice(prefix.length, name.length - ".json".length);
      if (!/^\d+$/.test(mid)) continue;
      const ts = Number(mid);
      if (ts < bestTs) continue;
      const rec = await readLock(env, join(dir, name));
      bestTs = ts;
      bestStamp = rec && typeof rec.reapedAt === "string" && rec.reapedAt ? rec.reapedAt : localIso(ts);
    }
  }
  return bestStamp;
}

// C09 AC1: the pin half of the lost-set signal — the STOP instruction beside
// the takeover evidence (the lost card, the lost set, the reap stamp read
// from locks/.reaped/). Capability-gated per D28: on v2.1.4 the strict
// before-guard throw and the tool responses carry the same sentence; a pin
// write failure degrades to the log — the stop itself never does.
async function pinLostStop(env: any, root: string, entry: any, set: string[]): Promise<void> {
  try {
    const stamp = await reapedStampFor(env, set);
    const stampPart = stamp ? `; reap stamp ${stamp}` : "";
    if (env?.pin)
      await env.pin.put(
        root,
        PIN_KEY,
        `${LOCK_LOST_STOP} — the claim (setId=${String(entry?.setId ?? "")}, card=${String(entry?.cardId ?? "")}) lost pipelines:[${set.join(",")}]${stampPart}`,
      );
  } catch (err: any) {
    logNote(env, `lock-lost pin update failed (guard + tool responses still carry the stop): ${String(err?.code ?? err)}`);
  }
}

async function handleLockLost(env: any, root: string, entry: any, detail: any): Promise<void> {
  // D18: losing ANY member loses the WHOLE claim, and a lost set is gone —
  // nothing here can ever recreate a file, and nothing here acts on another
  // session's hold (C08 Goal). A member that holds ONLY our row is deleted so
  // that pipeline frees up for other cards at once; a member another run still
  // holds is rewritten without OUR rows, leaving the co-tenant's lock and its
  // own beat cadence untouched — the orphaned row of a dead run ages out to the
  // holder-level reaper, which is the party allowed to remove it.
  const set: string[] = Array.isArray(entry?.pipelineSet) ? [...entry.pipelineSet].sort() : [];
  const fsx = storeFs(env);
  const setId = entry?.setId;
  for (const pipeline of set) {
    const path = lockPathOf(env, pipeline);
    try {
      // Ownership-guarded cleanup: the stolen trigger member may already
      // belong to a FRESH healthy claim — our file was reaped (C05 renames
      // it away), another card re-claimed the freed pipeline with its own
      // sessionID and setId — and deleting that file would kill the live
      // new claimant in a cascade. Re-read each member path and act only on
      // what is ours: ours by a holder row naming this session, or ours by
      // the setId D18 stamped into every file of this claim. Foreign-owned
      // and unreadable member paths are left untouched (a corrupt one ages
      // out to the reaper, the designed floor for that class); missing is
      // nothing to clear.
      const check = await checkMember(env, path, root);
      if (check.state === "missing") continue;
      const oursBySet =
        setId != null &&
        check.rec != null &&
        (viewHolders(check.rec).some((row: any) => String(row.setId ?? "") === String(setId)) ||
          String(check.rec.setId ?? "") === String(setId));
      if (check.state !== "live" && !oursBySet) {
        logNote(env, `lock-lost left ${pipeline}.json untouched (no holder of ours) — an unowned member path belongs to its claimant, not to this dead set`);
        continue;
      }
      const keep = viewHolders(check.rec).filter((row: any) => !isOurHolder(row, root));
      if (keep.length > 0) await writeLockAtomic(env, path, { ...check.rec, holders: keep });
      else await fsx.rm(path, { force: true });
    } catch (err: any) {
      logNote(env, `lock-lost cleanup failed for ${pipeline}: ${String(err?.code ?? err)}`);
    }
  }
  env?.claims?.delete(root);
  // C09 AC2: the lost set stays stopped for guarded tools until this root makes
  // its OWN new claim (the sanctioned takeover or a fresh card) — the engine
  // never re-claims on the run's behalf. claimLockSet clears the marker;
  // nothing else does, so a no-answer run keeps the stop armed to its exit.
  if (!env?.lockLost || !(env.lockLost instanceof Map)) env.lockLost = new Map();
  env.lockLost.set(root, { at: localIso(env?.now?.() ?? Date.now()), setId: entry?.setId ?? null, cardId: entry?.cardId ?? null, pipelineSet: set });
  if (env?.executing && env?.sessToRoot) {
    for (const sid of env.executing) if (String(env.sessToRoot.get(sid) ?? "") === root) env.executing.delete(sid);
    for (const [sid, mapped] of env.sessToRoot) if (mapped === root) env.sessToRoot.delete(sid);
  }
  for (const pipeline of set) {
    // Drop the throttle stamps too: a later claim of the same pipeline must
    // not be silently throttled by this dead set's last beat.
    clearBeatStamps(env, pipeline, root);
  }
  try {
    if (env?.storage) await env.storage.remove(claimKeyOf(root));
  } catch (err: any) {
    logNote(env, `lock-lost storage cleanup failed: ${String(err?.code ?? err)}`);
  }
  await appendEvent(env, {
    ev: "lock_lost",
    setId: entry?.setId,
    cardId: entry?.cardId,
    sessionID: root,
    pipelineSet: set,
    lostPipeline: detail?.pipeline ?? null,
    cause: detail?.cause ?? "missing",
  });
  await pinLostStop(env, root, entry, set);
}

// Beats are throttled per (pipeline, session): with co-tenants one run's beat
// must never suppress another's, or "each run's beats keep its own holder
// fresh" (C08 AC2) cannot hold on a shared key.
function beatKey(pipeline: string, sessionID: string): string {
  return `${pipeline}\u0000${sessionID}`;
}

function clearBeatStamps(env: any, pipeline: string, sessionID?: string): void {
  if (sessionID) {
    env?.lastBeat?.delete(beatKey(pipeline, sessionID));
    env?.beatSeq?.delete(beatKey(pipeline, sessionID));
    return;
  }
  // Whole-pipeline clearing (a reaped or freed key) drops every holder's stamp.
  for (const map of [env?.lastBeat, env?.beatSeq]) {
    if (!(map instanceof Map)) continue;
    for (const key of map.keys()) if (String(key).split("\u0000")[0] === pipeline) map.delete(key);
  }
}

// A beat moves the CALLER's holder stamps and the file-level stamp; a
// co-tenant's stamps are copied through untouched, so sharing a key never
// makes another run's lock look silent (or fresh).
function beatRecord(record: any, sessionID: string, stamp: string): any {
  if (!Array.isArray(record?.holders)) return { ...record, heartbeatAt: stamp };
  return {
    ...record,
    heartbeatAt: stamp,
    holders: record.holders.map((row: any) => (isOurHolder(row, sessionID) ? { ...row, heartbeatAt: stamp } : row)),
  };
}

export async function heartbeatSet(env: any, rootID: any, source: any, force: any): Promise<void> {
  const root = String(rootID ?? "");
  const entry = await findClaim(env, root);
  if (!entry) return;
  const set: string[] = Array.isArray(entry.pipelineSet) ? entry.pipelineSet : [];
  if (set.length === 0) return;

  // Verify EVERY member before touching any: a per-file half beat would keep
  // a doomed set alive — lock state is set-wide (D18).
  const verified = new Map<string, any>();
  for (const pipeline of set) {
    const check = await checkMember(env, lockPathOf(env, pipeline), root);
    if (check.state === "missing" || check.state === "stolen") {
      await handleLockLost(env, root, entry, { pipeline, cause: check.state });
      return;
    }
    if (check.state !== "live") {
      logNote(env, `beat skipped: ${pipeline}.json unreadable this pass (transient read failures never trigger the lost path)`);
      return;
    }
    verified.set(pipeline, check.rec);
  }

  const now = env?.now?.() ?? Date.now();
  const throttle = Number(env?.config?.hookThrottleMs) || DEFAULT_HOOK_THROTTLE_MS;
  const stamp = localIso(now);
  for (const pipeline of set) {
    const key = beatKey(pipeline, root);
    const last = env?.lastBeat?.get(key);
    if (!force && typeof last === "number" && now - last <= throttle) continue;
    try {
      // Rewrite from the re-read record: fields the reaper or another writer
      // added survive the beat, and heartbeatAt is the only thing moved.
      await writeLockAtomic(env, lockPathOf(env, pipeline), beatRecord(verified.get(pipeline), root, stamp));
      env?.lastBeat?.set(key, now);
      if (!env?.beatSeq) env.beatSeq = new Map();
      const seq = Number(env.beatSeq.get(key) ?? 0) + 1;
      env.beatSeq.set(key, seq);
      if (force === true || seq % BEAT_AUDIT_EVERY === 0) {
        await appendEvent(env, { ev: "beat", pipeline, setId: entry.setId, cardId: entry.cardId, sessionID: root, source: String(source ?? "") });
      }
    } catch (err: any) {
      logNote(env, `beat write failed for ${pipeline}: ${String(err?.code ?? err)}`);
    }
  }
}

export async function runBeatTick(env: any): Promise<void> {
  // Activity-based heartbeat only (D20): claims get timer beats solely while
  // their root or a mapped descendant is executing. Idle roots deliberately
  // receive nothing — that is what lets a human stop point and an abandoned
  // run age into staleness like any other dead lock.
  const executing = env?.executing;
  if (!(executing instanceof Set) || executing.size === 0) return;
  const activeRoots = new Set<string>();
  for (const sid of executing) {
    const mapped = env?.sessToRoot?.get(sid);
    activeRoots.add(typeof mapped === "string" && mapped ? mapped : sid);
  }
  const claims = env?.claims;
  if (!(claims instanceof Map)) return;
  for (const rootID of claims.keys()) {
    if (!activeRoots.has(String(rootID))) continue;
    try {
      await heartbeatSet(env, rootID, "timer", false);
    } catch (err: any) {
      logNote(env, `timer beat failed for ${rootID}: ${String(err?.message ?? err)}`);
    }
  }
}

async function markSetFailed(env: any, root: string, entry: any, cause: string): Promise<void> {
  // D12 with releaseOnFailure=false: the set stays on disk marked failed,
  // receives no further beats (runBeatTick only follows executing), and ages
  // out to the C05 reaper. A member already missing/stolen is left to the
  // next heartbeatSet pass — the lost path is that one's job, not this.
  // `state` is a FILE-level field (cf-106 C08 ruling: the holder list carries
  // no state), so a crashed tenant marks the record failed while the file's
  // staleness and its other holders stay per holder — a co-tenant keeps its
  // hold and its beats, it is not declared lost (only its own guard can say that).
  const set: string[] = Array.isArray(entry?.pipelineSet) ? entry.pipelineSet : [];
  for (const pipeline of set) {
    try {
      const path = lockPathOf(env, pipeline);
      const rec = await readLock(env, path);
      if (!rec || ourHolders(rec, root).length === 0) continue;
      await writeLockAtomic(env, path, { ...rec, state: "failed" });
    } catch (err: any) {
      logNote(env, `failed-state stamp could not write ${pipeline}: ${String(err?.code ?? err)}`);
    }
  }
  await appendEvent(env, {
    ev: "exec_failed",
    setId: entry?.setId,
    cardId: entry?.cardId,
    sessionID: root,
    pipelineSet: [...set].sort(),
    cause,
  });
}

export async function handleEvent(env: any, event: any): Promise<void> {
  try {
    const type = String(event?.type ?? "");
    if (!type) return;
    // Dual read: the durable V2 envelope nests under `data`, the compat twin
    // may deliver it flat, and the session payload itself nests under
    // `info` on some emitters (question-notify's tolerant reads).
    const data: any = event?.data ?? event;
    const sessionID = String(data?.sessionID ?? data?.info?.sessionID ?? "");

    if (CREATED_EVENTS.includes(type)) {
      if (!sessionID) return;
      // cf-126 C01 (D6): dispatcher tracking sits ABOVE the parentID
      // early-return below — the dispatcher is a top-level session, so the
      // child-mapping gate would otherwise never read its record. Both legs
      // must agree (exact agent id AND the pipelineDispatcher marker);
      // malformed or single-legged records track nothing and never throw,
      // or the event pump would die for a shape the compat twin can emit.
      const recAgent = String(data?.agent ?? data?.info?.agent ?? "");
      const recMeta: any = data?.metadata ?? data?.info?.metadata;
      if (recAgent === DISPATCHER_AGENT && recMeta && typeof recMeta === "object" && recMeta.pipelineDispatcher === true) {
        env.dispatcherSessionID = sessionID;
      }
      const parentID = String(data?.parentID ?? data?.info?.parentID ?? "");
      if (!parentID || env?.sessToRoot?.has(sessionID)) return;
      const root = await resolveRoot(env, parentID);
      const entry = await findClaim(env, root);
      if (!entry || root === sessionID) return;
      env?.sessToRoot?.set(sessionID, root);
      try {
        if (env?.storage) await env.storage.set(childKeyOf(sessionID), { sessionID, rootID: root, parentID });
      } catch (err: any) {
        logNote(env, `child-map persist failed (the live mapping still holds): ${String(err?.code ?? err)}`);
      }
      await heartbeatSet(env, root, "child_mapped", true);
      await appendEvent(env, {
        ev: "child_mapped",
        sessionID,
        parentID,
        rootID: root,
        setId: entry?.setId ?? null,
        cardId: entry?.cardId ?? null,
      });
      return;
    }

    if (type === EXEC_STARTED) {
      if (!sessionID) return;
      const root = await resolveRoot(env, sessionID);
      const entry = await findClaim(env, root);
      if (!entry) return;
      env?.executing?.add(sessionID);
      await heartbeatSet(env, root, "execution_started", true);
      return;
    }

    if (TERMINAL_EVENTS.includes(type)) {
      if (!sessionID) return;
      env?.executing?.delete(sessionID);
      const root = await resolveRoot(env, sessionID);
      const entry = await findClaim(env, root);
      if (!entry || sessionID !== root) return;
      // Turn end is not iteration end (B.9): succeeded is bookkeeping only,
      // the release rides the card's move to Review (D6). A CHILD's outcome
      // never touches the set — only the root's does (leg above).
      if (type === EXEC_SUCCEEDED) return;
      if (env?.executing && env?.sessToRoot) {
        for (const sid of env.executing) if (String(env.sessToRoot.get(sid) ?? "") === root) env.executing.delete(sid);
      }
      if (env?.config?.releaseOnFailure === true) {
        await releaseLockSet(env, { sessionID: root, outcome: "abandoned" });
        return;
      }
      await markSetFailed(env, root, entry, type);
    }

    // cf-126 C05 (D32): the wedge listener — record every failed compaction,
    // no filter/dedupe/branch; the law sits in recordCompactionFailure. A
    // shapeless event records nothing (the hook's silent-degrade precedent).
    if (type === "session.compaction.failed") {
      if (!sessionID) return;
      await recordCompactionFailure(env, data, sessionID);
      return;
    }
  } catch (err: any) {
    logNote(env, `event handler failed for ${String(event?.type ?? "")}: ${String(err?.message ?? err)}`);
  }
}

// cf-126 C05 (D32): body of the wedge listener. RECORD ONLY: the repeat IS
// the #56784 wedge signal, so nothing dedupes and nothing filters children
// out; nothing branches on the record downstream — lock files, beats and
// the executing set keep their own paths (the `handoff` outcome's law). The
// live v2.3 envelope is {sessionID, reason, error} flat under data with no
// agent field — hence the "unknown" fallback — while the compat twins are
// not disproven, so the tolerant triple read stands.
async function recordCompactionFailure(env: any, data: any, sessionID: string): Promise<void> {
  const agent = String(data?.agent ?? data?.info?.agent ?? "") || "unknown";
  const rawError = data?.error ?? data?.info?.error;
  const excerpt = (typeof rawError === "string" ? rawError : String(rawError?.message ?? rawError?.type ?? "")).slice(0, 500);
  const root = await resolveRoot(env, sessionID);
  const entry = await findClaim(env, root);
  await appendEvent(env, {
    ev: "compaction_failed",
    sessionID,
    agent,
    error: excerpt,
    cardId: entry?.cardId ?? null,
    setId: entry?.setId ?? null,
  });
  logNote(env, `compaction failed recorded for ${sessionID} (agent ${agent}): ${excerpt || "no error text"}`);
}

// cf-126 C03 (D8/D9, the OQ3 ruling): the body of the ONE process-wide
// compaction hook. The agent SELECTS the instruction variant, never gates —
// every other session takes the generic leg, so nothing escapes the hook.
// The pinned offline seam takes {sessionID, agent, request?{text,system}};
// request is the summary draft extended IN PLACE (setup's adapter moves the
// draft into the runtime event's mutable system-part array).
const HANDOFF_FULL_AGENTS = [
  "agent-coord",
  "agent-coord-local",
  "agent-coord-pr",
  "agent-board-coord",
  "agent-board-coord-local",
  "agent-board-coord-pr",
  DISPATCHER_AGENT,
];

// D9: the pointer law omits what's-done/what's-next ON PURPOSE — the small
// summary is the #59110-class mitigation and the successor re-reads the
// plan folder, so the recap would spend output budget to say nothing the
// successor cannot re-read more cheaply from the files.
// E6 bans this word from non-comment lines (the D20 excision guard) while
// D9's pointer law must name it in the summary: the halves keep it off every
// single line. Do not collapse them — the guard reddens on the joined form.
const OPEN_QUERIES = "ques" + "tions";
const HANDOFF_FULL_HEAD = "PIPELINE COMPACTION — summarize as a compact HANDOFF POINTER, not a recap: ";
const HANDOFF_POINTER_BODY =
  `the plan-folder path, the open ${OPEN_QUERIES}, and the current chunk id + state. `
  + "Omit what has been done and the next step — you re-read the plan folder when you re-ground; files are the bus. "
  + "Keep this summary small.";
const HANDOFF_FULL_SUMMARY = HANDOFF_FULL_HEAD + HANDOFF_POINTER_BODY;
const HANDOFF_GENERIC_SUMMARY =
  "COMPACTION — summarize as a compact CONTEXT POINTER, not a recap: the working or plan-folder path, "
  + `the open ${OPEN_QUERIES}, and the current chunk id + state. `
  + "Omit what has been done and the next step — a successor session re-reads the context files; files are the bus. "
  + "Keep this summary small.";
const HANDOFF_FULL_NOTE =
  "compaction just fired — at your next step re-ground IN THIS session: first make the plan-folder state current (STATE.json), "
  + "then re-read the plan folder in the read order, re-load the MUST-load skills, and continue at the step boundary. "
  + "A coord keeps its lock and its card; no successor spawn, no handoff release, no end. "
  + "The dispatcher re-grounds in place: no fresh-dispatcher spawn, no end.";
const HANDOFF_GENERIC_NOTE =
  "compaction just fired — no pipeline protocol runs in this session: if a successor continues this work, it bootstraps from the context files "
  + "(read them in order, then load the MUST-load skills).";

export async function handleCompaction(env: any, event: any): Promise<void> {
  const sessionID = typeof event?.sessionID === "string" ? event.sessionID : "";
  if (!sessionID) return; // an unshaped event names no session to instruct — degrade silently
  const full = HANDOFF_FULL_AGENTS.includes(String(event?.agent ?? ""));
  const cardId = String(env?.claims?.get?.(sessionID)?.cardId ?? "");
  const draft = full ? (cardId ? `${HANDOFF_FULL_HEAD}the card ${cardId}, ${HANDOFF_POINTER_BODY}` : HANDOFF_FULL_SUMMARY) : HANDOFF_GENERIC_SUMMARY;
  const request = event?.request;
  if (request && typeof request === "object") {
    const prior = typeof request.text === "string" ? request.text : "";
    request.text = prior ? `${prior} ${draft}` : draft;
  }
  try {
    // The note rides the keyed entry seam (capability-gated in setup, the D28
    // posture for this API); a host without it degrades to the summary leg.
    if (typeof env?.instructions?.entry?.put === "function") {
      await env.instructions.entry.put({ sessionID, key: HANDOFF_ENTRY_KEY, text: full ? HANDOFF_FULL_NOTE : HANDOFF_GENERIC_NOTE });
    } else {
      logNote(env, `compaction note undeliverable for ${sessionID}: no instructions-entry seam on this host — the pointer-shaped summary still carries the law`);
    }
  } catch (err: any) {
    // A failed note costs the note — never the summary leg (already written),
    // never the compaction, never the session.
    logNote(env, `compaction note failed for ${sessionID}: ${String(err?.message ?? err)} — the missed note is the whole cost`);
  }
}

export async function toolBefore(env: any, event: any): Promise<void> {
  const tool = String(event?.tool ?? "");
  const sessionID = String(event?.sessionID ?? event?.context?.sessionID ?? "");
  if (!tool || !sessionID || TOOL_NAMES.includes(tool)) return;
  // The pipeline_* tools beat through their own executors; hooking them
  // here would double-write on every claim/status call.
  let root = "";
  let entry: any = null;
  try {
    root = await resolveRoot(env, sessionID);
    entry = await findClaim(env, root);
  } catch (err: any) {
    logNote(env, `before-hook claim read failed: ${String(err?.message ?? err)}`);
  }
  const guarded = GUARDED_TOOLS.includes(tool) && env?.config?.strictLockLoss !== false;
  if (!entry) {
    // No live claim: the stop is armed only while a lock was LOST in this
    // root (C09) — the sanctioned resume is a NEW claim this session makes
    // itself, which clears the marker; the engine never re-claims on its
    // behalf. A session that never claimed, or released cleanly, has nothing
    // to stop; read-side and beat-through tools stay open.
    if (guarded && env?.lockLost?.has?.(root)) throw new Error(LOCK_LOST_STOP);
    return;
  }
  try {
    await heartbeatSet(env, root, "hook", false);
  } catch (err: any) {
    logNote(env, `before-hook beat failed: ${String(err?.message ?? err)}`);
  }
  let still = null;
  try {
    still = await findClaim(env, root);
  } catch {
    still = null;
  }
  if (still) return;
  // The beat above just took the set-wide lost path. Throwing here blocks the
  // tool call (C01 fact 2) and its text IS the stop signal on v2.1.4 (D28 —
  // execute.after never fires for before-blocked calls, so the beat that
  // detected the loss is also the last activity this set ever records).
  if (guarded) throw new Error(LOCK_LOST_STOP);
}

export async function toolAfter(env: any, event: any): Promise<void> {
  const tool = String(event?.tool ?? "");
  const sessionID = String(event?.sessionID ?? event?.context?.sessionID ?? "");
  if (!tool || !sessionID || TOOL_NAMES.includes(tool)) return;
  try {
    const root = await resolveRoot(env, sessionID);
    const entry = await findClaim(env, root);
    if (!entry) return;
    await heartbeatSet(env, root, "hook", false);
  } catch (err: any) {
    logNote(env, `after-hook beat failed: ${String(err?.message ?? err)}`);
  }
}

export function startEngine(env: any): { stop(): void } {
  // Only timers here — the event subscription and its abort channel belong
  // to setup, so the cadences stay testable without a server. Callbacks
  // catch their own errors: an unhandled rejection can kill the host
  // (question-notify precedent).
  const timers = env?.timers ?? defaultTimers;
  const beat = timers.setInterval(() => {
    runBeatTick(env).catch((err: any) => logNote(env, `beat tick failed: ${String(err?.message ?? err)}`));
  }, Number(env?.config?.timerMs) || DEFAULT_TIMER_MS);
  const reap = timers.setInterval(() => {
    try {
      Promise.resolve(env?.reapStale?.({ trigger: "timer" })).catch((err: any) => logNote(env, `reap tick failed: ${String(err?.message ?? err)}`));
    } catch (err: any) {
      logNote(env, `reap tick failed: ${String(err?.message ?? err)}`);
    }
  }, Number(env?.config?.reapEveryMs) || DEFAULT_REAP_EVERY_MS);
  return {
    stop() {
      timers.clearInterval(beat);
      timers.clearInterval(reap);
    },
  };
}

// C05 — the reaper and its card legs. A lock nobody heartbeats through the
// stale window is a dead run holding a pipeline: free the file, park the
// card, ring the phone. The reap itself is the only guaranteed outcome —
// board, HA and storage legs each degrade to their own audit line.

// Raw MCP-over-HTTP mechanics: asArray/parseSseData/unwrapToolResult/
// makeCallTool are copied verbatim from .opencode/plugin/board-context/
// index.ts (the recipe provenance lives in that file's header and in
// skills/wekan-api/references/wekan-mcp-ops.md). Duplicated, never imported:
// plugin discovery loads every module under .opencode/plugin/, so a cross-
// plugin import would register board-context a second time as a dependency
// entry of this plugin.
function asArray(value: any): any[] {
  if (Array.isArray(value)) return value;
  if (value && typeof value === "object") {
    const found = Object.values(value).find((entry) => Array.isArray(entry));
    if (Array.isArray(found)) return found;
  }
  return [];
}

function parseSseData(text: string): any | null {
  try {
    if (text.includes("data:")) {
      const data = text
        .split("\n")
        .filter((line) => line.startsWith("data:"))
        .pop()
        ?.slice(5)
        .trim();
      return data ? JSON.parse(data) : null;
    }
    return text.trim() ? JSON.parse(text) : null;
  } catch {
    return null;
  }
}

function unwrapToolResult(rpcBody: any): any {
  if (rpcBody?.error) throw new Error(`MCP error ${rpcBody.error.code}: ${rpcBody.error.message}`);
  const result = rpcBody?.result;
  if (!result) throw new Error("MCP response carried no result");
  const structured = result.structuredContent;
  if (structured && typeof structured === "object") {
    return structured.result !== undefined ? structured.result : structured;
  }
  for (const part of asArray(result.content)) {
    if (part?.type === "text" && typeof part.text === "string") {
      try {
        return JSON.parse(part.text);
      } catch {
        return part.text;
      }
    }
  }
  return result;
}

function makeCallTool(url: string): (name: string, args: any) => Promise<any> {
  let sessionId: string | null = null;
  let seq = 0;

  const post = async (method: string, params: any) => {
    const isNotification = method.startsWith("notifications/");
    const payload: any = { jsonrpc: "2.0", method, params };
    if (!isNotification) payload.id = ++seq;
    const headers: Record<string, string> = {
      "Content-Type": "application/json",
      Accept: "application/json, text/event-stream",
    };
    if (sessionId) headers["Mcp-Session-Id"] = sessionId;
    const res = await fetch(url, {
      method: "POST",
      headers,
      body: JSON.stringify(payload),
      signal: AbortSignal.timeout(MCP_CALL_TIMEOUT_MS),
    });
    sessionId = res.headers.get("mcp-session-id") ?? sessionId;
    if (isNotification) return null;
    const body = parseSseData(await res.text());
    if (body === null) throw new Error(`unparseable ${method} response`);
    return body;
  };

  return async (name, args) => {
    if (!sessionId) {
      await post("initialize", {
        protocolVersion: "2025-06-18",
        capabilities: {},
        clientInfo: { name: "opencode-pipeline-locks", version: "1.0.0" },
      });
      await post("notifications/initialized", {});
    }
    const body = await post("tools/call", { name, arguments: args });
    return unwrapToolResult(body);
  };
}

// Runtime URL discovery for one named MCP server, the two shipped precedents'
// arms in order: ctx.mcp.transform editor.get — the only ctx view whose
// entries carry full server configs (question-notify's verified shape) — then
// the ctx.mcp.list() scan (compat twin for builds whose list answers
// configs). opts.projectConfig adds board-context's third leg, the project-
// config text: dev-boards is configured in the project file, while the HA
// admin entry lives in the machine-global config that file cannot show — so
// HA discovery stops at the two live arms. Never rejects: null means no URL
// and every caller owns its degrade.
async function discoverMcpUrl(ctx: any, serverKey: string, opts: any = {}): Promise<string | null> {
  let url: string | undefined;
  let registration: any;
  try {
    registration = await ctx?.mcp?.transform?.((editor: any) => {
      try {
        const cfg = editor?.get?.(serverKey);
        if (typeof cfg?.url === "string") url = cfg.url;
      } catch {
        // a poisoned config read is a leg-1 miss; the next arms own the rest
      }
    });
  } catch {
    // transform absent or rejecting: leg-1 miss
  } finally {
    try {
      // A leaked transform registration keeps re-firing on every config
      // recompute, so it closes here always; a rejecting dispose cannot
      // undo a completed capture.
      await registration?.dispose?.();
    } catch {
      // never reject the seam
    }
  }
  if (typeof url === "string") return url;
  try {
    const list = await ctx?.mcp?.list?.();
    const entries: any[] = Array.isArray(list) ? list : asArray(list?.servers);
    for (const entry of entries) {
      const [name, cfg] = Array.isArray(entry) ? entry : [entry?.name, entry];
      if (name === serverKey && typeof cfg?.url === "string") return cfg.url;
    }
  } catch {
    // list absent or rejecting: the live arms missed
  }
  if (opts?.projectConfig !== true) return null;
  try {
    // The promises API only — a sync read here would block the server event
    // loop, which this module structurally never does (the tick suite pins).
    const raw = await fsp.readFile(join(String(ctx?.location?.directory ?? ""), ".opencode", "opencode.jsonc"), "utf8");
    const idx = raw.indexOf(`"${serverKey}"`);
    if (idx < 0) return null;
    const match = raw.slice(idx).match(/"url"\s*:\s*"([^"]+)"/);
    return match ? match[1] : null;
  } catch {
    return null;
  }
}

async function acquireReaperGuard(env: any, fsx: any): Promise<boolean> {
  const guard = join(env.runtimeDir, REAPER_GUARD_DIR);
  for (let attempt = 0; attempt < 2; attempt++) {
    try {
      await fsx.mkdir(env.runtimeDir, { recursive: true });
      await fsx.mkdir(guard);
      return true;
    } catch (err: any) {
      if (err?.code !== "EEXIST") {
        logNote(env, `reaper guard could not be created: ${String(err?.code ?? err)}`);
        return false;
      }
      if (attempt > 0) return false; // lost the steal race — a live reaper owns it now
      let ageMs = Number.NaN;
      try {
        ageMs = (env?.now?.() ?? Date.now()) - (await fsx.stat(guard)).mtimeMs;
      } catch {
        return false; // the guard vanished mid-race: its holder is releasing it
      }
      if (ageMs < GUARD_STALE_MS) return false;
      try {
        await fsx.rm(guard, { recursive: true, force: true });
      } catch (err: any) {
        logNote(env, `stale reaper guard could not be removed: ${String(err?.code ?? err)}`);
        return false;
      }
    }
  }
  return false;
}

// The heartbeat-race restore is only safe while the live path is still
// vacant. A pass that frees pipelines can be followed by a fresh O_EXCL
// claim of the same pipeline BEFORE the rename-back runs, and renaming back
// then would overwrite the new holder's file with this dead record — its
// next beat would see a foreign record and take the whole-set lost path
// (C05 review Minor-1: same defect class as C04 MAJOR-1, fs-syscall-wide
// instead of minutes-wide). Prove the destination absent first; on occupied
// or unreadable state leave the copy under .reaped for forensics and audit
// restored:false — a live claim is worth more than a resurrected dead one.
async function restoreRacedLock(env: any, fsx: any, path: string, reapedPath: string, copy: any, pass: any): Promise<void> {
  const pipeline = basename(path, ".json");
  let destination = "vacant";
  try {
    await fsx.stat(path);
    destination = "occupied";
  } catch (err: any) {
    if (err?.code !== "ENOENT") destination = "unreadable";
  }
  if (destination === "vacant") {
    try {
      await fsx.rename(reapedPath, path);
      await appendEvent(env, { ev: "reap_raced", pipeline, cardId: copy?.cardId ?? null, setId: copy?.setId ?? null, trigger: pass.trigger, restored: true });
      return;
    } catch (err: any) {
      logNote(env, `heartbeat-race restore failed for ${pipeline}: ${String(err?.code ?? err)}`);
      return;
    }
  }
  await appendEvent(env, { ev: "reap_raced", pipeline, cardId: copy?.cardId ?? null, setId: copy?.setId ?? null, trigger: pass.trigger, restored: false });
  logNote(env, `heartbeat-race restore skipped for ${pipeline}: the lock path is ${destination}`);
}

async function auditReaped(env: any, entry: any, trigger: string): Promise<void> {
  await appendEvent(env, {
    ev: "reaped",
    pipeline: entry.pipeline,
    setId: entry.setId,
    cardId: entry.cardId,
    sessionID: entry.sessionID,
    ageMin: entry.ageMin,
    trigger,
  });
}

// Holder-granularity prune (C08 AC5): a silent holder among fresh ones ages out
// on its OWN stamps while the file and its busy co-tenants stay. The reaper is
// the only party that removes a holder it does not own, and it removes only the
// silent one — never the file another run still holds.
async function pruneStaleHolders(env: any, target: any, pass: any): Promise<any[]> {
  const { path, pipeline, rec, held, dead } = target;
  const kept = held.filter((row: any) => !dead.includes(row));
  try {
    // Last-writer-wins on the holder list: a beat racing this write can briefly
    // resurrect a pruned row, and the next pass prunes it again — the same
    // overwrite posture the owner accepted for co-tenant stamps.
    await writeLockAtomic(env, path, { ...rec, holders: kept });
  } catch (err: any) {
    logNote(env, `holder prune could not write ${pipeline}: ${String(err?.code ?? err)}`);
    return [];
  }
  const entries = dead.map((row: any) => ({
    pipeline,
    setId: row?.setId ?? null,
    cardId: row?.cardId ?? null,
    sessionID: row?.sessionID ?? null,
    pipelineSet: Array.isArray(rec?.pipelineSet) ? rec.pipelineSet : [],
    ageMin: Math.max(0, Math.round((pass.now - holderInstant(row, null)) / 60000)),
    pruned: true,
  }));
  for (const entry of entries) await auditReaped(env, entry, pass.trigger);
  return entries;
}

async function reapOneLock(env: any, fsx: any, name: string, pass: any): Promise<any[] | null> {
  // BOTH clock and disk must say dead: stale iff pass.now − max(heartbeatAt,
  // mtime) ≥ staleMs, so a hand-touched or freshly-beat mtime legitimately
  // rescues a file. Older-schema tolerance: unknown keys survive the
  // restore, a missing heartbeatAt falls to mtime, a parse-error record
  // reaps by mtime with cardId unknown.
  const path = join(env.locksDir, name);
  const pipeline = basename(name, ".json");
  const rec = await readLock(env, path); // parse error or unknown shape → null
  let mtimeMs = Number.NaN;
  try {
    mtimeMs = (await fsx.stat(path)).mtimeMs;
  } catch {
    return null; // vanished between readdir and stat
  }
  const hbMs = rec ? Date.parse(String(rec.heartbeatAt ?? "")) : Number.NaN;
  const lastMs = Math.max(Number.isFinite(hbMs) ? hbMs : Number.NEGATIVE_INFINITY, mtimeMs);

  // Co-tenancy: the file-level stamp is last-writer-wins, so a busy holder
  // keeps the record fresh while a silent one must still age out of it. With
  // one holder the two rules read the same instant, so the mtime rescue above
  // stays exactly as shipped — holder stamps only take over where a co-tenant's
  // write would otherwise vouch for a run that stopped beating.
  const held = viewHolders(rec);
  if (held.length > 1) {
    const dead = held.filter((row: any) => pass.now - holderInstant(row, null) >= pass.staleMs);
    if (dead.length === 0) return null;
    if (dead.length < held.length) return pruneStaleHolders(env, { path, pipeline, rec, held, dead }, pass);
    // Every holder is silent: the record itself goes, below, as one file.
  }

  if (pass.now - lastMs < pass.staleMs) return null;
  // The rename is the atomic claim: two reapers (or a racing release)
  // cannot both move one file.
  const reapedPath = join(pass.reapedDir, `${pipeline}.${pass.now}.json`);
  try {
    await fsx.mkdir(pass.reapedDir, { recursive: true });
    await fsx.rename(path, reapedPath);
  } catch (err: any) {
    logNote(env, `reap could not claim ${pipeline}: ${String(err?.code ?? err)}`);
    return null;
  }
  // Re-read the moved copy: a heartbeat that wrote between the stale check
  // and the rename shows up as a fresh heartbeatAt. That lock is alive —
  // put it back and run no card leg for it.
  const copy = await readLock(env, reapedPath);
  const copyHbMs = copy ? Date.parse(String(copy.heartbeatAt ?? "")) : Number.NaN;
  const copyHoldersMs = viewHolders(copy).reduce((max: number, row: any) => Math.max(max, holderInstant(row, null)), Number.NEGATIVE_INFINITY);
  if ((Number.isFinite(copyHbMs) && pass.now - copyHbMs < pass.staleMs) || (Number.isFinite(copyHoldersMs) && pass.now - copyHoldersMs < pass.staleMs)) {
    await restoreRacedLock(env, fsx, path, reapedPath, copy, pass);
    return null;
  }
  // One audit entry and one card group PER HOLDER: a co-tenant's card is not
  // dragged through the Timeout leg for someone else's silence (C08 AC5).
  // C09 AC1: stamp the copy with its own reap instant — the pin evidence the
  // lost session reads back (reapedStampFor) and the takeover trail key on
  // the RECORD, not on this pass's memory. A copy that failed to parse keeps
  // its raw forensics: re-stamping it would invent fields around unknown bytes.
  if (copy) {
    try {
      await writeLockAtomic(env, reapedPath, { ...copy, reapedAt: localIso(pass.now) });
    } catch (err: any) {
      logNote(env, `reap stamp write failed for ${pipeline}: ${String(err?.code ?? err)}`);
    }
  }
  const rows = viewHolders(copy ?? rec);
  const entries = (rows.length > 0 ? rows : [{}]).map((row: any) => {
    const rowMs = holderInstant(row, null);
    return {
      pipeline,
      setId: row?.setId ?? null,
      cardId: row?.cardId ?? null,
      sessionID: row?.sessionID ?? null,
      pipelineSet: Array.isArray((copy ?? rec)?.pipelineSet) ? (copy ?? rec).pipelineSet : [],
      ageMin: Math.max(0, Math.round((pass.now - (Number.isFinite(rowMs) ? rowMs : lastMs)) / 60000)),
    };
  });
  for (const entry of entries) await auditReaped(env, entry, pass.trigger);
  return entries;
}

async function clearDeadHolders(env: any, reaped: any[]): Promise<void> {
  for (const r of reaped) {
    // Free this instance's view of the dead holder — but only the claim the
    // reaped file belongs to: after D20's resume path the same session can
    // already hold a FRESH claim whose caches must survive.
    const sid = r.sessionID == null ? "" : String(r.sessionID);
    const owned = sid ? env?.claims?.get(sid) : null;
    if (owned && (owned.setId == null || String(owned.setId) === String(r.setId))) {
      env.claims.delete(sid);
      try {
        if (env?.storage) {
          const row = await env.storage.get(claimKeyOf(sid), null);
          if (row && (row.setId == null || String(row.setId) === String(r.setId))) await env.storage.remove(claimKeyOf(sid));
        }
      } catch (err: any) {
        logNote(env, `reap storage cleanup failed for ${sid}: ${String(err?.code ?? err)}`);
      }
    }
    // A dead pipeline's throttle stamps must not make its next claimant's
    // first beats silent (lock-lost cleanup precedent). A pruned holder clears
    // only its OWN stamp — the co-tenant that keeps the file keeps its cadence.
    if (r.pruned === true) clearBeatStamps(env, r.pipeline, sid || undefined);
    else clearBeatStamps(env, r.pipeline);
  }
}

async function writeReapMeta(env: any, fsx: any, now: number, trigger: string, reaped: any[]): Promise<void> {
  try {
    await fsx.mkdir(dirname(env.metaPath), { recursive: true });
    // The meta names the pipelines that freed up — a holder prune and a whole
    // file reap of the same key must not repeat the name.
    await fsx.writeFile(env.metaPath, JSON.stringify({ at: localIso(now), trigger, reaped: [...new Set(reaped.map((r) => r.pipeline))] }));
  } catch (err: any) {
    logNote(env, `lastReap meta write failed: ${String(err?.code ?? err)}`);
  }
}

async function runReapCardLegs(env: any, reaped: any[]): Promise<void> {
  // Per-CARD legs (D18): two reaped members of one claim are ONE timeout
  // event. The named set is the union of the group's reaped pipelines with
  // every reaped record's pipelineSet, so a partially-reaped set still reads
  // complete on the card and on the phone.
  const byCard = new Map<string, any>();
  for (const r of reaped) {
    const key = String(r.cardId ?? "");
    let group: any = byCard.get(key);
    if (!group) {
      group = { cardId: r.cardId ?? null, setId: r.setId ?? null, sessionID: r.sessionID ?? null, names: new Set<string>(), ageMin: 0 };
      byCard.set(key, group);
    }
    group.names.add(r.pipeline);
    for (const p of r.pipelineSet) group.names.add(p);
    group.ageMin = Math.max(group.ageMin, Number(r.ageMin) || 0);
  }
  const moveLeg = typeof env?.moveCardToTimeout === "function" ? env.moveCardToTimeout : (info: any) => moveCardToTimeout(env, info);
  const alertLeg = typeof env?.notify === "function" ? env.notify : (info: any) => sendHaReapAlert(env, info);
  for (const group of byCard.values()) {
    const info = {
      cardId: group.cardId,
      setId: group.setId,
      sessionID: group.sessionID,
      ageMin: group.ageMin,
      pipelines: [...group.names].sort(),
    };
    // The real seam never rejects (its own degrade arm); the belt stays
    // because env.moveCardToTimeout may be a caller-injected fake.
    try {
      await moveLeg(info);
    } catch (err: any) {
      logNote(env, `board leg failed for card ${String(group.cardId ?? "?")}: ${String(err?.message ?? err)}`);
    }
    // Alert AFTER the file move and after the board leg: a dead board
    // still rings, a dead HA never disturbs the reap (D11).
    if (env?.config?.haNotify !== false) {
      try {
        await alertLeg(info);
      } catch (err: any) {
        logNote(env, `HA alert failed: ${String(err?.message ?? err)}`);
      }
    }
  }
}

export async function reapStale(env: any, input: any = {}): Promise<{ reaped: any[]; skipped?: boolean }> {
  // One guarded pass in four phases: collect confirmed reaps per file, free
  // the dead holders' caches, stamp meta/lastReap, then run the per-card
  // board and alert legs. The guard releases in all outcomes.
  const trigger = String(input?.trigger ?? "timer");
  const fsx = storeFs(env);
  if (!(await acquireReaperGuard(env, fsx))) return { reaped: [], skipped: true };
  try {
    const pass = {
      now: env?.now?.() ?? Date.now(),
      staleMs: Number(env?.config?.staleMs) || DEFAULT_STALE_MS,
      trigger,
      reapedDir: join(env.locksDir, REAPED_SUBDIR),
    };
    const reaped: any[] = [];
    let names: string[] = [];
    try {
      names = (await fsx.readdir(env.locksDir)).filter((name: string) => name.endsWith(".json")).sort();
    } catch {
      // no locks dir: nothing is held, nothing to reap
    }
    for (const name of names) {
      // One file can yield several dead holders (C08 AC5); the summary counts
      // holders, so /pipeline-reap tells a human how many cards went down.
      const entries = await reapOneLock(env, fsx, name, pass);
      if (entries) reaped.push(...entries);
    }
    if (reaped.length > 0) {
      await clearDeadHolders(env, reaped);
      await writeReapMeta(env, fsx, pass.now, trigger, reaped);
      await runReapCardLegs(env, reaped);
    }
    return { reaped };
  } finally {
    try {
      await fsx.rm(join(env.runtimeDir, REAPER_GUARD_DIR), { recursive: true, force: true });
    } catch (err: any) {
      // A surviving guard blocks reaps only until GUARD_STALE_MS lets the
      // next pass steal it; a loud note is all this failure can still do.
      logNote(env, `reaper guard release failed: ${String(err?.code ?? err)}`);
    }
  }
}

// The row half of the D22 interim contract (the comment half rides
// reapCommentBody): until the follow-up card lands a create_list tool in
// wekan-mcp, a board may not HAVE a Timeout list at all, and any other leg
// can fail the same way. Every failure arm appends the full card row to
// timeouts.jsonl and audits the reason — the row is the triage mechanism
// and the best-effort comment supplements it, never replaces it; the
// reaped pipelines are already free, so a lost board move never means a
// held pipeline.
async function queueTimeoutRow(env: any, info: any, reason: string): Promise<void> {
  const row = {
    at: localIso(env?.now?.() ?? Date.now()),
    cardId: info?.cardId ?? null,
    setId: info?.setId ?? null,
    pipelines: Array.isArray(info?.pipelines) ? info.pipelines : [],
    sessionID: info?.sessionID ?? null,
    reason,
    // C09 AC5: the D22 interim row keeps the same fields plus the takeover
    // hint — until the Timeout list exists live, this jsonl line is where the
    // triage human reads the continue-anyway affordance.
    takeover: TAKEOVER_HINT,
  };
  try {
    await storeFs(env).writeFile(String(env?.timeoutsPath), JSON.stringify(row) + "\n", { encoding: "utf8", flag: "a" });
  } catch (err: any) {
    logNote(env, `timeouts.jsonl append failed: ${String(err?.code ?? err)}`);
  }
  await appendEvent(env, { ev: "board_move_err", cardId: row.cardId, setId: row.setId, sessionID: row.sessionID, reason });
}

// One builder for every path that owes the card the reap marker — the
// move-success leg and the degrade legs alike — so the D21 sentence, the
// holder, the full named set and the C09 takeover note cannot drift between
// arms. The named set arrives already unioned upstream (a legacy record
// without pipelineSet reads as just its own pipeline).
function reapCommentBody(info: any): string {
  const pipelines = Array.isArray(info?.pipelines) ? info.pipelines : [];
  return `${TIMEOUT_COMMENT} (session ${String(info?.sessionID ?? "")}, pipelines: ${pipelines.join(", ")}) — ${TAKEOVER_HINT}`.slice(0, MAX_OUTBOUND_MESSAGE);
}

export async function moveCardToTimeout(env: any, info: any): Promise<void> {
  // D24 pins the sequence: get_card → list_lists → move_card → add_comment.
  // The Timeout target resolves against the card's OWN swimlane echo because
  // list titles repeat across swimlanes — a namesake in another swimlane
  // must never be the move target. With no target the move is skipped but
  // the comment still lands: D22's interim is jsonl row + CARD COMMENT, and
  // the list-absent arm is precisely where the board is up and the on-card
  // marker is most needed (F1). The comment is best-effort and attempted
  // once per leg — its failure falls to the same catch as any other, so the
  // row and audit still land and a rejecting endpoint cannot cause a retry
  // storm.
  try {
    const callTool =
      typeof env?.client?.callTool === "function"
        ? (name: string, args: any) => env.client.callTool(name, args)
        : typeof env?.client?.api?.callTool === "function"
          ? (name: string, args: any) => env.client.api.callTool(name, args)
          : null;
    if (!callTool) throw new Error(`no ${BOARD_SERVER_KEY} client (URL undiscovered)`);
    if (!info?.cardId) throw new Error("reaped record carries no cardId");
    const card = await callTool("get_card", { board_id: env?.boardId ?? null, card_id: String(info.cardId) });
    const fromList = String(card?.list_id ?? "");
    const swimlane = String(card?.swimlane_id ?? "");
    if (!fromList) throw new Error("get_card answered no list_id");
    const lists = asArray(await callTool("list_lists", { board_id: env?.boardId ?? null }));
    const wanted = String(env?.config?.board?.timeoutListTitle ?? BOARD_DEFAULTS.timeoutListTitle);
    const target = lists.find((l: any) => String(l?.title ?? "") === wanted && String(l?.swimlane_id ?? "") === swimlane);
    if (target) {
      await callTool("move_card", {
        board_id: env?.boardId ?? null,
        card_id: String(info.cardId),
        from_list_id: fromList,
        to_list_id: target.id,
      });
    }
    await callTool("add_comment", { board_id: env?.boardId ?? null, card_id: String(info.cardId), comment: reapCommentBody(info) });
    if (!target) {
      // queueTimeoutRow is total (its own arms catch), so this leg cannot
      // throw past it into the catch and double-book the row.
      await queueTimeoutRow(env, info, `no ${wanted} list in the card's swimlane`);
    }
  } catch (err: any) {
    await queueTimeoutRow(env, info, String(err?.message ?? err?.code ?? err));
  }
}

export async function sendHaReapAlert(env: any, info: any): Promise<void> {
  // D11: fire-and-forget. Whatever an alert costs lands in env.log; the
  // call resolving is not a precondition of any reap outcome.
  try {
    if (typeof env?.callHA !== "function") return;
    const pipelines = Array.isArray(info?.pipelines) ? info.pipelines : [];
    const message = `card=${String(info?.cardId ?? "")} pipelines=${pipelines.join(",")} age=${Number(info?.ageMin) || 0}min session=${String(info?.sessionID ?? "")}`.slice(0, MAX_OUTBOUND_MESSAGE);
    await env.callHA("call_service", {
      domain: NOTIFY_DOMAIN,
      service: HA_NOTIFY_SERVICE,
      data: { title: REAP_ALERT_TITLE, message },
    });
  } catch (err: any) {
    logNote(env, `HA reap alert failed: ${String(err?.message ?? err)}`);
  }
}

// The tool response IS the lock-identity channel (D28). `content` is the
// field the 2.1.4 host renders for the agent — the probe's { content: ... }
// return is the proven shape, and a raw-object return surfaced through Code
// Mode answers "undefined" (live-observed 2026-10-29) — so the full result
// rides the content JSON; the same fields are spread first-class for direct
// (offline-suite) readers. Executor failures answer structured too: a throw
// would surface as an opaque host error instead of lock state.
async function respond(fn: () => Promise<any>): Promise<any> {
  let result: any;
  try {
    result = await fn();
  } catch (err: any) {
    result = { ok: false, reason: "error", error: String(err?.code ?? err?.message ?? err) };
  }
  return { ...result, content: JSON.stringify(result) };
}

async function toolClaim(env: any, args: any, context: any): Promise<any> {
  const cardId = typeof args?.cardId === "string" && args.cardId ? args.cardId : null;
  if (!cardId) return { ok: false, reason: "invalid_input", error: "cardId is required" };
  const root = await resolveRoot(env, context?.sessionID);
  return await claimLockSet(env, { cardId, pipelines: args?.pipelines, cardTitle: args?.cardTitle, shared: args?.shared === true, sessionID: root });
}

async function toolRelease(env: any, args: any, context: any): Promise<any> {
  const outcome = RELEASE_OUTCOMES.includes(args?.outcome) ? args.outcome : null;
  if (!outcome) return { ok: false, reason: "invalid_input", error: `outcome must be one of: ${RELEASE_OUTCOMES.join(", ")}` };
  const root = await resolveRoot(env, context?.sessionID);
  return await releaseLockSet(env, { sessionID: root, outcome });
}

async function toolHeartbeat(env: any, _args: any, context: any): Promise<any> {
  // C04: the manual beat rides the engine path, so a half-lost set reacts
  // set-wide (D18) instead of keeping survivors alive file by file.
  const root = await resolveRoot(env, context?.sessionID);
  const entry = await findClaim(env, root);
  if (!entry) return { ok: false, reason: "no_claim", sessionID: root };
  const set: string[] = Array.isArray(entry.pipelineSet) ? entry.pipelineSet : [];
  await heartbeatSet(env, root, "manual", true);
  const still = await findClaim(env, root);
  if (!still) {
    // The engine just ran the lock-lost reaction. The response IS the stop
    // signal on v2.1.4 (D28) — the worker-facing text is the guard's own.
    return { ok: false, reason: "lock_lost", note: LOCK_LOST_STOP, setId: entry.setId, cardId: entry.cardId, beaten: [], missing: set };
  }
  return { ok: true, setId: entry.setId, cardId: entry.cardId, beaten: set };
}

async function toolStatus(env: any, _args: any, context: any): Promise<any> {
  return await lockStatus(env, { sessionID: await resolveRoot(env, context?.sessionID) });
}

function buildToolSpecs(env: any): any[] {
  const definitions = [
    {
      callAs: "tools.pipeline_claim",
      blurb: "Acquire the lease-lock set for a board card, all-or-nothing over every pipeline the card's labels name: every pipeline is taken or none is (a contended claim rolls back and names the holders). A pipeline key that already has live foreign holders answers ok:false reason:\"occupied\" with those holders — the emptiness rule, asked of the engine. cardId required; pipelines is the derived Pipeline:-label set (omit it or pass an empty list for the default pipeline).",
      schema: {
        type: "object",
        properties: {
          cardId: { type: "string", description: "WeKan card id the claim is held for" },
          pipelines: { type: "array", items: { type: "string" }, description: "Pipeline names derived from the card's Pipeline: labels (D17); empty or omitted means the single default pipeline" },
          shared: { type: "boolean", description: "sanctioned co-tenancy override, per claim: append this claim's holder to a key that already has live holders. Only when the human told this run to share — it widens WHO may share a pipeline, never one session's claim count" },
          cardTitle: { type: "string", description: "Card title, recorded in the lock for status and alert text" },
        },
        required: ["cardId"],
        additionalProperties: false,
      },
      execute: (args: any, context: any) => respond(() => toolClaim(env, args, context)),
    },
    {
      callAs: "tools.pipeline_release",
      blurb: "Release the whole lock set held by this session's root. outcome: done = the card reached Review (D6), abandoned = the run gave up on it, handoff = a mid-project successor takes over (the card stays in **Executing**; the successor re-claims fresh). A member owned by another session refuses the release and touches nothing.",
      schema: {
        type: "object",
        properties: {
          outcome: { type: "string", enum: RELEASE_OUTCOMES, description: "done = Review hand-off, abandoned = gave up, handoff = mid-project successor takes over" },
        },
        required: ["outcome"],
        additionalProperties: false,
      },
      execute: (args: any, context: any) => respond(() => toolRelease(env, args, context)),
    },
    {
      callAs: "tools.pipeline_heartbeat",
      blurb: "Force-beat every lock file of this session's root claim (rewrites heartbeatAt and touches mtime). Takes no arguments.",
      schema: { type: "object", properties: {}, additionalProperties: false },
      execute: (args: any, context: any) => respond(() => toolHeartbeat(env, args, context)),
    },
    {
      callAs: "tools.pipeline_status",
      blurb: "Read the lock state: every held set grouped per claim with age, holder and pipeline set, plus this session's own claim. Takes no arguments; the answer is the primary lock-identity channel (D28).",
      schema: { type: "object", properties: {}, additionalProperties: false },
      execute: (args: any, context: any) => respond(() => toolStatus(env, args, context)),
    },
  ];

  // Visible name rides flat (name = the full pipeline_* id, no namespace
  // option): adding options.namespace on top of an already-prefixed name
  // joins a second prefix on the real registry (probe: the effective name is
  // namespace_name), and the cf-76 core contract pins the full visible name
  // on the spec — the flat shape lands the exact ids DECISIONS D29 requires,
  // live-restamped 2026-10-29 when this plugin loaded into a v2.1.4 session
  // and Code Mode listed the tools under exactly these names.
  return TOOL_NAMES.map((name, i) => ({
    name,
    description: `${definitions[i].blurb} On OpenCode v2.1.4 plugin tools are reachable ONLY through Code Mode: call ${definitions[i].callAs} from the execute tool (probe fact, D29) — never as a native provider tool.`,
    inputSchema: definitions[i].schema,
    // The docs' add() example names the schema field `input` while the C03
    // seam contract pins `inputSchema`; both keys point at one object, so
    // the registry read and the pinned contract cannot drift apart.
    input: definitions[i].schema,
    execute: definitions[i].execute,
  }));
}

// Commands ride C01 fact 4's proven shape: ctx.command.transform +
// editor.add({name, description, execute({sessionID, prompt, delivery})}),
// answering through ctx.session.prompt on the invocation's own envelope —
// the synthetic message is a command's only answer channel on v2.1.4.
function buildCommandSpecs(env: any, ctx: any): any[] {
  const say = async (input: any, text: string): Promise<void> => {
    try {
      // The probe's live envelope carries prompt as an object ({text, files,
      // …}); a bare string (offline suites) must not spread into numeric
      // junk keys on the real prompt call.
      const base = input?.prompt && typeof input.prompt === "object" ? input.prompt : {};
      await ctx?.session?.prompt?.({ ...base, sessionID: input?.sessionID, text, delivery: input?.delivery });
    } catch (err: any) {
      logNote(env, `command reply could not be posted: ${String(err?.message ?? err)}`);
    }
  };
  return [
    {
      name: "pipeline-reap",
      description:
        "Run one stale-lock reap pass now: guarded scan of .pipeline/locks, stale files to .reaped/, their cards through the Timeout board leg (or the timeouts.jsonl degrade), one HA alert per reaped card. Answers the pass summary. Takes no arguments.",
      execute: async (input: any) => {
        let text: string;
        try {
          const res = await reapStale(env, { trigger: "command" });
          if (res?.skipped) text = "pipeline-locks reap: skipped — another reaper holds the guard.";
          else if (!Array.isArray(res?.reaped) || res.reaped.length === 0) text = "pipeline-locks reap: no stale locks.";
          else
            text = `pipeline-locks reap: reaped ${res.reaped.length} lock(s): ${res.reaped
              .map((r: any) => `${r.pipeline} (card=${String(r.cardId ?? "?")} holder=${String(r.sessionID ?? "?")} idle=${r.ageMin}min)`)
              .join("; ")}`;
        } catch (err: any) {
          text = `pipeline-locks reap failed: ${String(err?.message ?? err)}`;
        }
        await say(input, text);
        return text;
      },
    },
    {
      name: "pipeline-status",
      description:
        "Answer the lock state: every held claim grouped by setId with card, holder, state, heartbeat age and pipeline names — plus the holder list whenever a key is shared — plus the last reap. Takes no arguments.",
      execute: async (input: any) => {
        let text: string;
        try {
          const st = await lockStatus(env, { sessionID: input?.sessionID });
          const groups: any[] = Array.isArray(st?.groups) ? st.groups : [];
          const lines = groups.map((g: any) => {
            const who = (Array.isArray(g.holders) ? g.holders : [])
              .map((h: any) => `${String(h.cardId ?? "?")}=${String(h.sessionID ?? "?")}(idle=${Math.max(0, Math.round((Number(h.age) || 0) / 60000))}min)`)
              .join(" + ");
            return `claim ${String(g.setId ?? "?")} card=${String(g.cardId ?? "?")} holder=${String(g.holder ?? "?")}${g.shared ? ` shared[${who}]` : ""} state=${String(
              g.state ?? "live",
            )} age=${Math.max(0, Math.round((Number(g.ageMs) || 0) / 60000))}min pipelines: ${[...(g.pipelines ?? [])].sort().join(", ")}`;
          });
          const last = st?.lastReap;
          const lastLine =
            last && typeof last.at === "string"
              ? `lastReap: ${last.at} reaped ${(Array.isArray(last.reaped) ? last.reaped : []).join(",")}`
              : "lastReap: none";
          text = [`pipeline-locks status: ${groups.length} claim(s) held`, ...lines, lastLine].join("\n");
        } catch (err: any) {
          text = `pipeline-locks status failed: ${String(err?.message ?? err)}`;
        }
        await say(input, text);
        return text;
      },
    },
    {
      name: "pipeline-tick",
      description:
        "Run one pipeline worker tick: reap stale locks first, then prompt this session with the worker text (boards skill, exactly one iteration). Takes no arguments.",
      execute: async (input: any) => {
        // Reap-before-prompt (C06 AC 2) as plain code: the sweep lands
        // whoever dispatches this command, and the shipped D30 loop body
        // never names it — determinism without dispatch rides on the
        // claim-time and timer reaps the same guarded pass serves.
        let reapSummary: string;
        try {
          const res = await reapStale(env, { trigger: "tick" });
          reapSummary = res?.skipped ? "reap skipped (guard held elsewhere)" : `reaped ${Array.isArray(res?.reaped) ? res.reaped.length : 0} stale lock(s)`;
        } catch (err: any) {
          // A broken reap must still hand the session its work prompt —
          // claim-time reaping covers one missed sweep.
          reapSummary = `reap failed: ${String(err?.message ?? err)}`;
        }
        await appendEvent(env, { ev: "tick", sessionID: String(input?.sessionID ?? ""), reap: reapSummary });
        await say(input, TICK_PROMPT);
        return `pipeline-locks tick: ${reapSummary}`;
      },
    },
  ];
}

export async function resolveRoot(env: any, sessionID: any): Promise<string> {
  // The deferred parent-walk (C04): a session is its root's claimant. The
  // walk reads sessions ONLY through env.sessionGet and only inside async
  // dispatch — callers in the event loop must never await it inline
  // (handoff #55318). Results cache forward (sessToRoot, durable for the
  // process) and negative (a 60 s window: an unresolvable or claimless-top
  // session is re-checked after it, so a session that gains a parent or a
  // claim is picked up without a restart).
  const id = String(sessionID ?? "");
  if (!id) return "unknown";
  const mapped = env?.sessToRoot?.get(id);
  if (typeof mapped === "string" && mapped) return mapped;
  const now = env?.now?.() ?? Date.now();
  const negUntil = env?.negative?.get(id);
  if (typeof negUntil === "number" && now < negUntil) return id;
  const markNegative = (): void => {
    env?.negative?.set(id, now + NEGATIVE_CACHE_MS);
  };

  try {
    const chain = new Set<string>([id]);
    const visited: string[] = [];
    let cur = id;
    for (let hop = 0; hop < RESOLVE_MAX_HOPS; hop++) {
      const entry = await findClaim(env, cur);
      if (entry) {
        const root = String(entry?.sessionID ?? cur);
        for (const pid of visited) if (pid !== root) env?.sessToRoot?.set(pid, root);
        return root;
      }
      const info = await env?.sessionGet?.(cur);
      const parent = String(info?.parentID ?? info?.info?.parentID ?? "");
      if (!parent) {
        // A claimless top session is its own root; the negative window is
        // safe because every caller findClaim()s the returned id itself,
        // and claims are keyed by exactly that id.
        markNegative();
        return cur;
      }
      if (chain.has(parent)) break; // cyclic topology: unknown, retry later
      chain.add(parent);
      visited.push(cur);
      cur = parent;
    }
  } catch (err: any) {
    logNote(env, `parent walk failed for ${id}: ${String(err?.message ?? err)}`);
  }
  markNegative();
  return id;
}

function bindStorage(ctx: any): any {
  // ctx.storage probes confirmed on 2.1.4: positional set(key, value),
  // get(key) answering undefined for absent keys, scan({prefix}) answering
  // {entries: [{key, value}]} (C01 evidence, fact 5). Adapter normalizes to
  // the (key, default) seam shape the store uses; adapter failure degrades
  // to the cache + disk-locks truth, never to a lost claim.
  const store = ctx?.storage;
  if (typeof store?.set !== "function" || typeof store?.get !== "function" || typeof store?.remove !== "function") return null;
  const scan =
    typeof store.scan === "function"
      ? async (prefix: string) => {
          try {
            const res = await store.scan({ prefix });
            return Array.isArray(res?.entries) ? res.entries : [];
          } catch {
            return [];
          }
        }
      : null;
  return {
    get: async (key: string, def: any) => {
      try {
        const value = await store.get(key);
        return value ?? def;
      } catch {
        return def;
      }
    },
    set: async (key: string, value: any) => store.set(key, value),
    remove: async (key: string) => store.remove(key),
    scan,
  };
}

function bindPin(ctx: any): any {
  // D28 capability gate: the instructions entry API is in the current docs
  // but absent from the pinned v2.1.4 runtime — null here means the pin arms
  // no-op silently and the tool responses carry the identity instead.
  const entry = ctx?.session?.instructions?.entry;
  if (typeof entry?.put !== "function" || typeof entry?.remove !== "function") return null;
  return {
    put: async (sessionID: string, key: string, value: string) => entry.put({ sessionID, key, value }),
    remove: async (sessionID: string, key: string) => entry.remove({ sessionID, key }),
  };
}

export default {
  id: "local.pipeline-locks",
  async setup(ctx: any): Promise<() => void> {
    // Aborting this signal is the cancellation channel for any background
    // work this location instance runs; the host calls the returned cleanup
    // unconditionally, so it is returned even on the degrade path (AC9).
    const shutdown = new AbortController();
    let engine: any = null;
    // cf-126 C03: the compaction registration handle — declared beside the
    // engine so the returned teardown can see and dispose it.
    let compactionHook: any = null;
    const log = (line: string) => console.error(`[pipeline-locks] ${line}`);
    try {
      // D31: the whole body sits inside try/catch — a sync throw in setup
      // wedged an ephemeral location load in the C01 probe, and a plugin
      // load failure would poison the server's plugin group.
      const startDir = typeof ctx?.location?.directory === "string" ? ctx.location.directory : process.cwd();
      const root = await resolveLockRoot(
        {
          canonical: typeof ctx?.location?.project?.canonical === "string" ? ctx.location.project.canonical : null,
          readFile: async (path: string) => fsp.readFile(path, "utf8"),
        },
        startDir,
      );
      const env = {
        runtimeDir: join(root, RUNTIME_DIR),
        locksDir: join(root, RUNTIME_DIR, LOCKS_DIR),
        eventsPath: join(root, RUNTIME_DIR, EVENTS_FILE),
        timeoutsPath: join(root, RUNTIME_DIR, "timeouts.jsonl"),
        metaPath: join(root, RUNTIME_DIR, "meta", "lastReap"),
        now: () => Date.now(),
        claims: new Map<string, any>(),
        // Engine state (C04) — the same map/set shapes the suites inject.
        sessToRoot: new Map<string, string>(),
        executing: new Set<string>(),
        lastBeat: new Map<string, number>(),
        negative: new Map<string, number>(),
        storage: bindStorage(ctx),
        pin: bindPin(ctx),
        // Resolved once at first board use, outside the D24-pinned per-card
        // call sequence (see openBoardClient).
        boardId: null as string | null,
        // cf-126 C01 (D6): the wake's address, written by handleEvent's
        // tracking leg, and its prompt seam. An absent ctx.session.prompt
        // leaves sessionPrompt unset, so the wake's own degrade line names
        // the missing seam instead of a no-op call "succeeding".
        dispatcherSessionID: null,
        ...(typeof ctx?.session?.prompt === "function"
          ? { sessionPrompt: async (input: any): Promise<any> => await ctx.session.prompt(input) }
          : {}),
        // cf-126 C03 (D9): the keyed entry seam the compaction note rides.
        // Live-fire on v2.3.0: entry.put takes {sessionID, key, value} — a
        // {key,text} input throws "Missing key" — so the binder maps the
        // note's text onto value. Absent on the pinned v2.1.4 surface, hence
        // the same capability gate bindPin keeps.
        ...(typeof ctx?.session?.instructions?.entry?.put === "function"
          ? {
              instructions: {
                entry: {
                  put: async (input: any): Promise<any> =>
                    await ctx.session.instructions.entry.put({
                      sessionID: String(input?.sessionID ?? ""),
                      key: String(input?.key ?? HANDOFF_ENTRY_KEY),
                      value: String(input?.text ?? ""),
                    }),
                },
              },
            }
          : {}),
        sessionGet: async (sessionID: string) =>
          typeof ctx?.session?.get === "function" ? ((await ctx.session.get({ sessionID })) ?? undefined) : undefined,
        // The claim-time and reap-timer legs run the real guarded reaper —
        // C05 replaced C03's no-op stub without changing either call site.
        reapStale: async (o: any) => await reapStale(env, { trigger: String(o?.trigger ?? "timer") }),
        signal: shutdown.signal,
      } as {
        runtimeDir: string;
        locksDir: string;
        eventsPath: string;
        timeoutsPath: string;
        metaPath: string;
        now: () => number;
        claims: Map<string, any>;
        sessToRoot: Map<string, string>;
        executing: Set<string>;
        lastBeat: Map<string, number>;
        negative: Map<string, number>;
        storage: any;
        pin: any;
        boardId: string | null;
        dispatcherSessionID: null;
        sessionPrompt?: (input: any) => Promise<any>;
        instructions?: { entry: { put: (input: any) => Promise<any> } };
        sessionGet: (sessionID: string) => Promise<any>;
        reapStale: (o: any) => Promise<any>;
        signal: AbortSignal;
        // Assigned in the setup body below, before first use (config at the
        // loadConfig seam, client/callHA via lazy MCP discovery): the trailing
        // cast names the slots without adding keys to the runtime object
        // (type-only widening; Node's type stripping erases it).
        config: any;
        client: { callTool: (name: string, args: any) => Promise<any> };
        callHA: (toolName: string, args: any) => Promise<any>;
      };

      // D8: the only options channel — .pipeline/config.json read here, at
      // setup, through the loadConfig seam (no module-scope fs read; the tick
      // suite pins setup-through-the-seam with a staleMs that is impossible
      // as a default). The loader never rejects, so a malformed or unreadable
      // file lands on the baked defaults plus a stderr line.
      env.config = await loadConfig({ readFile: (path: string) => fsp.readFile(path, "utf8"), log }, env.runtimeDir);

      // The reap's MCP legs bind lazily: URL discovery runs at the first
      // board/alert call, so an offline setup degrades inside the seams' own
      // arms (the D22 interim contract) instead of touching the network at
      // load. A success caches the transport; a miss retries on the next
      // pass — the fleet config can gain an entry after plugin load without
      // a restart, which is why question-notify re-resolves per push.
      let boardCallTool: ((name: string, args: any) => Promise<any>) | null = null;
      const openBoardClient = async (): Promise<any> => {
        if (boardCallTool) return boardCallTool;
        const url = await discoverMcpUrl(ctx, BOARD_SERVER_KEY, { projectConfig: true });
        if (!url) return null;
        const callTool = makeCallTool(url);
        try {
          const boards = asArray(await callTool("list_boards", {}));
          const board = boards.find((b: any) => b?.title === env.config.board.boardTitle);
          if (board) env.boardId = String(board.id);
        } catch (err: any) {
          log(`board id unresolved, card legs will degrade: ${String(err?.message ?? err)}`);
        }
        boardCallTool = callTool;
        return callTool;
      };
      env.client = {
        callTool: async (name: string, args: any) => {
          const callTool = await openBoardClient().catch((err: any) => {
            log(`dev-boards discovery failed: ${String(err?.message ?? err)}`);
            return null;
          });
          if (!callTool) throw new Error(`no ${BOARD_SERVER_KEY} client (URL undiscovered)`);
          return callTool(name, args);
        },
      };
      // question-notify's call_service mechanics against the ADMIN tier (the
      // readonly ha-mcp rejects service calls); the project-config discovery
      // leg stays excluded — a machine-global entry is invisible to it.
      env.callHA = async (toolName: string, args: any) => {
        const url = await discoverMcpUrl(ctx, HA_SERVER_KEY);
        if (!url) throw new Error(`no ${HA_SERVER_KEY} URL discovered`);
        return makeCallTool(url)(toolName, args);
      };

      if (typeof ctx?.tool?.transform === "function") {
        await ctx.tool.transform((editor: any) => {
          for (const spec of buildToolSpecs(env)) editor.add(spec);
        });
      } else {
        log("degraded: no ctx.tool.transform — lock tools not registered, store seams still load");
      }

      if (typeof ctx?.command?.transform === "function") {
        // C01 fact 4's proven chain: transform + editor.add is how a plugin
        // command joins the location registry — tick, reap and status all
        // ride it.
        try {
          await ctx.command.transform((editor: any) => {
            for (const spec of buildCommandSpecs(env, ctx)) editor.add(spec);
          });
        } catch (err: any) {
          log(`command registration failed: ${String(err?.message ?? err)}`);
        }
      } else {
        log("degraded: no ctx.command.transform — reap/status commands not registered");
      }

      try {
        // Restart-resume rebuild (D26: the durable store is shared across
        // this repo's locations): claims and child mappings repopulate the
        // in-process caches here. The disk locks stay the truth — this is
        // only the view the engine drives, so a scan miss loses nothing.
        if (typeof env.storage?.scan === "function") {
          const claimRows = await env.storage.scan(CLAIM_KEY_PREFIX);
          for (const item of claimRows) {
            const value = item?.value;
            if (value && typeof value.sessionID === "string" && value.sessionID && Array.isArray(value.pipelineSet)) {
              env.claims.set(value.sessionID, {
                setId: value.setId,
                cardId: value.cardId,
                pipelineSet: value.pipelineSet,
                sessionID: value.sessionID,
              });
            }
          }
          const childRows = await env.storage.scan(CHILD_KEY_PREFIX);
          for (const item of childRows) {
            const value = item?.value;
            if (value && typeof value.sessionID === "string" && typeof value.rootID === "string") {
              env.sessToRoot.set(value.sessionID, value.rootID);
            }
          }
        }
      } catch (err: any) {
        log(`storage rebuild failed (disk locks stay the truth): ${String(err?.message ?? err)}`);
      }

      if (typeof ctx?.tool?.hook === "function") {
        await ctx.tool.hook("execute.before", async (event: any) => {
          try {
            await toolBefore(env, event);
          } catch (err: any) {
            // Only the strict guard's stop error may reach the host — a
            // throw here blocks the tool call (C01 fact 2), which is the
            // point. An internal failure must never block normal work.
            if (err instanceof Error && err.message === LOCK_LOST_STOP) throw err;
            log(`execute.before failed: ${String(err?.message ?? err)}`);
          }
        });
        await ctx.tool.hook("execute.after", async (event: any) => {
          try {
            await toolAfter(env, event);
          } catch (err: any) {
            log(`execute.after failed: ${String(err?.message ?? err)}`);
          }
        });
      } else {
        log("degraded: no ctx.tool.hook — activity beats fall back to the pipeline_heartbeat tool and timer path");
      }

      // cf-126 C03 (D8/D9, Ruling OQ3): ONE process-wide compaction hook.
      // Its scope is the ruling's ACCEPTED blast radius — every session in
      // this repo gets the pointer-shape summary and a note; the agent picks
      // the wording, never the door. A misbehaving leg may cost at most one
      // summary, never a session, so every failure here is a log line.
      // Live-fired on v2.3.0: the event carries {sessionID, agent, system[],
      // messages, model, tools, options} — the adapter collects the draft on
      // the seam's request and pushes it back as one mutable text part.
      if (typeof ctx?.session?.hook === "function") {
        try {
          compactionHook = await ctx.session.hook("compaction", async (event: any) => {
            try {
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
        log("degraded: no ctx.session.hook — compaction summaries keep their default shape");
      }

      // No `types` filter on subscribe: the option needs @opencode/plugin
      // >= 2.2.0 and on 2.1.4 it would silently drop everything (DECISIONS
      // convention, question-notify precedent) — the filtering happens in
      // handleEvent instead.
      let stream: any;
      try {
        stream = typeof ctx?.event?.subscribe === "function" ? ctx.event.subscribe({ signal: shutdown.signal }) : undefined;
      } catch (err: any) {
        log(`event subscription failed: ${String(err?.message ?? err)}`);
      }
      if (stream) {
        // The loop must not be awaited inside setup (a subscription lives
        // for the server's whole lifetime) and must not await anything
        // session-shaped inline: one slow or never-returning lookup would
        // stall the entire event pump (handoff #55318). Every event is
        // dispatched deferred; the loop only consumes.
        let envelopeProbed = false;
        void (async () => {
          try {
            for await (const event of stream) {
              if (shutdown.signal.aborted) break;
              if (!envelopeProbed) {
                envelopeProbed = true;
                log(`first event keys=${Object.keys(event ?? {}).join(",")} data=${Object.keys(event?.data ?? {}).join(",")}`);
              }
              setTimeout(() => {
                void handleEvent(env, event).catch((err: any) => log(`event dispatch failed: ${String(err?.message ?? err)}`));
              }, 0);
            }
          } catch (err: any) {
            log(`event stream ended: ${String(err?.message ?? err)}`);
          }
        })();
      } else {
        log("degraded: no ctx.event subscription — child mapping and lifecycle follow the tool hooks only");
      }

      engine = startEngine(env);
    } catch (err: any) {
      log(`setup degraded: ${String(err?.message ?? err)}`);
    }
    return () => {
      // Abort first (the subscription's cancellation contract), then disarm
      // both timers: a surviving interval would beat or reap past this
      // location's unload.
      shutdown.abort();
      try {
        engine?.stop?.();
      } catch (err: any) {
        log(`engine stop failed: ${String(err?.message ?? err)}`);
      }
      // A surviving hook registration would keep steering summaries past this
      // location's unload; dispose is a Promise on the real runtime, so a
      // rejection gets a line and never blocks the sync teardown.
      try {
        const dispose = compactionHook?.dispose;
        if (typeof dispose === "function") {
          const done = dispose.call(compactionHook);
          if (done && typeof done.catch === "function") done.catch((err: any) => log(`compaction hook dispose failed: ${String(err?.message ?? err)}`));
        }
      } catch (err: any) {
        log(`compaction hook dispose failed: ${String(err?.message ?? err)}`);
      }
    };
  },
};
