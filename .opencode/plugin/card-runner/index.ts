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
// host's unload (the pipeline-locks proven teardown shape). The
// claim-time card-details TOOL hook is RETIRED, not migrated: the claim
// answer is the lock-identity channel and card dumps belong out of tool
// answers (RV §4.1) — the interim law is the coord calling get_card_details
// itself ONCE for the claimed card, and the CARD.yaml dump contract lands
// in C05 (forward reference, never a gap).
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
//    plugin-owned — agents never read or write it) or in the shared db.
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
// the host calls on the location's unload (the pipeline-locks proven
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
// verb tools; C15 the compaction re-home (the lease-era plugin dies). The
// seam export surface stays additive — later chunks extend this file, never
// reshape what the core suite pins.

import { randomUUID } from "node:crypto";
import fsp from "node:fs/promises";
import { dirname, join } from "node:path";

// The runtime surface at the canonical root — the .pipeline/ tree
// (conventions: DECISIONS header; once/, events.log, config.json).
// Plugin-owned: agents never read or write it.
const RUNTIME_DIR = ".pipeline";
const ONCE_DIR = "once";
const EVENTS_FILE = "events.log";
const CONFIG_FILE = "config.json";

// D8 pattern: plugin options ride .pipeline/config.json ONLY — an optional
// file at the canonical root; anything absent or unusable lands on these
// baked defaults. C03 reserves the card-runner keys; the later chunks
// consume them (forwardCap -> C12's per-card bound, questionWindowMs ->
// C10's 15-minute BREACH clock, questionDedupeWindowMs -> C08's
// seconds-class fan-out dedupe window — the two are SPLIT quantities,
// the 2026-11-26 ruling: one constant serving both let a genuine second
// ask minutes old stay suppressed and a stale stamp breach the live
// question up to ~15 min early, haNotify -> the alert legs, forge ->
// C13's capability gate). The forge default is state-tolerant across the
// C03 -> C13 window: the C03 tip ships the disabled-leg shape, C13's tip
// the O5-ruled canonical surface; the reader fills missing sub-keys with
// the tip's defaults, never with a coercion.
const DEFAULT_FORWARD_CAP = 5;
// The card's 15-minute BREACH window (C10's clock, enforced
// reconciler-side against askedAt) — NOT the fan-out dedupe window.
export const DEFAULT_QUESTION_WINDOW_MS = 900000;
// The seconds-class fan-out DEDUPE window (#56290 re-deliveries spread
// over seconds) — the swallow that decides re-delivery vs a genuine new
// ask in the identity ladder; deliberately << the breach window.
export const DEFAULT_QUESTION_DEDUPE_WINDOW_MS = 30000;
const DEFAULT_HA_NOTIFY = true;
const FORGE_DEFAULTS = { enabled: false, baseUrl: "", owner: "", repo: "" };

export interface ForgeConfig {
  enabled: boolean;
  baseUrl: string;
  owner: string;
  repo: string;
}

export interface CardRunnerConfig {
  forwardCap: number;
  questionWindowMs: number;
  questionDedupeWindowMs: number;
  haNotify: boolean;
  forge: ForgeConfig;
}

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

export async function resolveRoot(deps: any, startDir: string): Promise<string> {
  // The D10 canonical-root chain, ported (not imported — the leaf-import
  // law: card-runner's own copy; the lease-era plugin keeps its own until
  // C15 deletes it). ctx.location.project.canonical (probe-confirmed string
  // path equal to the main checkout root) -> git-common-dir derivation from
  // a worktree .git file -> the start dir. Pure fs reads through the
  // injected readFile; every miss falls through and the function never
  // throws — a bad guess at the root is worse than the start dir it came
  // from.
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

// The once-mark module: the cross-process replacement for the storage-
// based guard (law 2). A mark is one file per session at
// <canonical root>/.pipeline/once/<sessionID>.json carrying { at: epoch-
// ms }. NO TTL — once per session, period: the lease-era 6-hour TTL
// re-injection leg dies with this, and a mark of any age still suppresses;
// stale marks die by sweep, not by age (the §2.2 timeouts-hoard lesson:
// bound the store's life when the session is terminal, not on a clock).
// Tolerant decode (the claimOnce proven shape — the lease-era board-block
// plugin's typeof === "number" test is the failed one): a storage or
// round-trip that stringifies the value must still read back, so a
// number-text at decodes to the number.

function storeFs(env: any): any {
  // Tests inject single fs members to exercise failure legs; production
  // rides the promises API (a sync fs call here would block the server
  // event loop).
  return env?.fs ?? fsp;
}

function logNote(env: any, line: string): void {
  const text = `[card-runner] ${line}`;
  if (typeof env?.log === "function") env.log(text);
  else console.error(text);
}

export async function writeOnceMark(env: any, sessionID: string, at?: number): Promise<void> {
  // tmp sibling + rename (the writeLockAtomic discipline: a torn file is
  // unreadable state, not free state) — readers in the OTHER process never
  // observe a half-written mark. On a failed tmp write or rename the live
  // file keeps its previous bytes: the tmp is what fails, never the
  // target, and the failed tmp is cleaned before the error rethrows.
  const fsx = storeFs(env);
  const dir = join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, ONCE_DIR);
  const target = join(dir, `${sessionID}.json`);
  await fsx.mkdir(dir, { recursive: true });
  const tmp = `${target}.${randomUUID()}.tmp`;
  const stamp = typeof at === "number" && Number.isFinite(at) ? at : (typeof env?.now === "function" ? env.now() : Date.now());
  try {
    await fsx.writeFile(tmp, JSON.stringify({ at: stamp }, null, 2));
    await fsx.rename(tmp, target);
  } catch (err: any) {
    try {
      await fsx.rm(tmp, { force: true });
    } catch {
      // a tmp that never landed needs no cleanup
    }
    throw err;
  }
}

export async function readOnceMark(env: any, sessionID: string): Promise<number | null> {
  // Tolerant decode (law 2's read side): a number at OR a stringified
  // number both read back as the number — the claimOnce proven shape, the
  // one the lease-era board-block plugin's typeof === "number" test got
  // wrong (a stringified round-trip read as undefined, the mark never
  // advanced on the storage-less process, symptom (a)). Missing file,
  // malformed JSON, or a wrong-shape record all answer null — never a
  // throw: a broken mark file is "no mark" here, and the once semantics
  // re-inject at most one block, which the canonical-header scan still
  // dedupes.
  const fsx = storeFs(env);
  try {
    const raw = await fsx.readFile(join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, ONCE_DIR, `${sessionID}.json`), "utf8");
    const parsed = JSON.parse(String(raw));
    if (!parsed || typeof parsed !== "object") return null;
    const at = parsed.at;
    if (typeof at === "number" && Number.isFinite(at)) return at;
    if (typeof at === "string" && at.trim() !== "") {
      const n = Number(at);
      if (Number.isFinite(n)) return n;
    }
    return null;
  } catch {
    return null;
  }
}

export async function sweepOnceMarks(env: any, stateOf: (sessionID: string) => "live" | "terminal" | "archived"): Promise<void> {
  // Best-effort housekeeping, never correctness: a mark the session state
  // classifies terminal or archived is removed (bounded store life — the
  // §2.2 timeouts-hoard lesson); live marks are untouched, and a mark
  // stateOf cannot classify (throw, unknown) stays. Housekeeping by the
  // failure policy: any fs failure — a missing dir, a readdir that throws,
  // an rm that throws — resolves silently, because a broken .pipeline/
  // must not take the plugin down and a mark left behind costs one
  // re-injection at most, not a correctness loss.
  try {
    const fsx = storeFs(env);
    const dir = join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, ONCE_DIR);
    const entries = await fsx.readdir(dir);
    for (const name of entries) {
      const file = String(name);
      if (!file.endsWith(".json")) continue;
      const sessionID = file.slice(0, -5);
      let state: string;
      try {
        state = stateOf(sessionID);
      } catch {
        continue; // an unclassifiable session's mark stays — housekeeping never deletes on a guess
      }
      if (state !== "terminal" && state !== "archived") continue;
      try {
        await fsx.rm(join(dir, file), { force: true });
      } catch {
        // a mark left behind is store size, not a contract
      }
    }
  } catch {
    // a sweep that cannot run today runs on the next load
  }
}

// The config reader: the D8 loader pattern — read at setup through the
// seam, per-key wrong-type fallback WITHOUT coercion (a wrong-typed value
// takes its default, it is never Number()ed or trimmed into shape, so a
// config typo cannot quietly rewrite a bound into NaN or a string), a
// malformed file costs exactly one log line and never a throw (a plugin
// that refuses to load is worse than one on defaults). The result carries
// the card-runner keys ONLY — foreign keys, top-level or not, are dropped
// by the closed shape (the C15 dead lease keys die the same way, quietly).
export async function readConfig(env: any): Promise<CardRunnerConfig> {
  const cfg: CardRunnerConfig = {
    forwardCap: DEFAULT_FORWARD_CAP,
    questionWindowMs: DEFAULT_QUESTION_WINDOW_MS,
    questionDedupeWindowMs: DEFAULT_QUESTION_DEDUPE_WINDOW_MS,
    haNotify: DEFAULT_HA_NOTIFY,
    forge: { ...FORGE_DEFAULTS },
  };
  const warn = (line: string): void => {
    try {
      if (typeof env?.log === "function") env.log(`config.json: ${line}`);
    } catch {
      // a broken logger cannot break the loader contract
    }
  };
  let raw: unknown;
  try {
    const fsx = storeFs(env);
    raw = await fsx.readFile(join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, CONFIG_FILE), "utf8");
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
  for (const key of ["forwardCap", "questionWindowMs", "questionDedupeWindowMs"] as const) {
    const value = parsed[key];
    if (value === undefined) continue;
    if (typeof value === "number" && Number.isFinite(value) && value > 0) cfg[key] = value;
    else warn(`${key} is not a positive number — default stands`);
  }
  if (parsed.haNotify !== undefined) {
    if (typeof parsed.haNotify === "boolean") cfg.haNotify = parsed.haNotify;
    else warn("haNotify is not a boolean — default stands");
  }
  if (parsed.forge !== undefined) {
    if (parsed.forge && typeof parsed.forge === "object" && !Array.isArray(parsed.forge)) {
      const f = parsed.forge;
      if (f.enabled !== undefined) {
        if (typeof f.enabled === "boolean") cfg.forge.enabled = f.enabled;
        else warn("forge.enabled is not a boolean — default stands");
      }
      for (const key of ["baseUrl", "owner", "repo"] as const) {
        if (f[key] !== undefined) {
          if (typeof f[key] === "string" && f[key]) cfg.forge[key] = f[key];
          else warn(`forge.${key} is not a string — default stands`);
        }
      }
    } else warn("forge is not an object — defaults stand");
  }
  return cfg;
}

// The audit leg: JSONL rows appended to the SAME .pipeline/events.log the
// lease-era plugin writes — the existing vocabulary, an `at` localIso stamp
// plus an `ev` discriminator (new row kinds arrive with the later legs).
// The target is the env's eventsPath when the host names one (the C08 leg
// surface; the injected arm envs set it to their own tmp file), the
// runtimeDir composition otherwise — both resolve to the same file on the
// production env, so the preference changes no behaviour there.
// Fire-and-forget: a broken path logs one line and resolves — an audit
// write must never fail or block the action it records.
export async function appendAudit(env: any, obj: any): Promise<void> {
  const fsx = storeFs(env);
  const line = JSON.stringify({ at: localIso(typeof env?.now === "function" ? env.now() : Date.now()), ...obj }) + "\n";
  try {
    const target =
      typeof env?.eventsPath === "string" && env.eventsPath !== ""
        ? env.eventsPath
        : join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, EVENTS_FILE);
    if (typeof fsx.mkdir === "function") await fsx.mkdir(dirname(target), { recursive: true });
    await fsx.writeFile(target, line, { encoding: "utf8", flag: "a" });
  } catch (err: any) {
    logNote(env, `audit append failed: ${String(err?.code ?? err)}`);
  }
}

// --- The C04 board-block leg (migrated; the retired prefetch plugin's
// prompt-hook surface re-targeted at the C03 filesystem once-mark) -------

const MCP_SERVER_KEY = "dev-boards";
const BOARD_TITLE = "AI-Dev";
const SWIMLANE_TITLE = "In Process";
// The schema's canonical header prefix — the idempotence scan and the
// fetched-block sanity check share it.
const CANONICAL_HEADER = "Board context (collected";
// The admission-latency budget: a hanging leg must never hold the first
// prompt's admission open-endedly (RESEARCH.md Implication 2).
export const FETCH_TIMEOUT_MS = 8_000;
// The retired prefetch plugin's 12 s card-details budget died with its leg;
// this 8 s constant is the ONLY admission bound, kept verbatim as a ruling.
// live-fire 2026-10-29T21:17Z-22:03Z (worktree probes, C03 T4):
// LF1 p ses_bpplf1202610292117081098922 — the block read back in the
//   first prompt, zero structural dev-boards reads;
// LF2 p ses_bpplf2202610292117161098922 — the plain-text loop door
//   fires the hook too, OQ-a closed live (no /pipeline-tick swap owed);
// LF4 p x3 + 1 fail recorded — ses_e76799437ffeu7jSBjRwXU2z6Q,
//   ses_e765394b2ffe7ao3oKjw0MXfQK and ses_e765029a3ffeiZBUjzM3XSD4sG
//   wrote the marker live with the probeSentinel sibling intact;
//   ses_e767600b8ffe0dz1BfG8kA1fAu wrapped its api call in `cd … &&`,
//   the whole-string shell allow denied it, the run ended unmarked
//   (alert stands — the safe direction) and the leg prompt since pins
//   the bare command shape;
// LF5 p — the 220244Z record: succeeded + manual shape + well-formed
//   marker ⇒ the conjunction keeps alerting, and the user confirmed the
//   finished-push receipt ~22:03Z (one per run, not a double-fire);
// LF6 degraded per the approved OQ-N2 ceiling — kind:"scheduled" is
//   OpenChamber-stamped and the shared server runs main-checkout
//   plugins until merge, so C02's both-direction unit matrix is the
//   pin and the first post-merge hourly fire the optional belt;
// LF7 p — no FETCH_TIMEOUT_MS (8000 ms) breach or degrade line in the
//   211708Z instance logs.
// Evidence: /tmp/opencode/board-preload-probe/ run dirs 211702Z,
// 211708Z, 211730Z, 212124Z, 215900Z, 220244Z (context/record/log
// readbacks) + the chunk Review-notes ledger. OQ-e caveat: OIDC
// re-enablement breaks this credential-free MCP leg for plugin and
// session alike — the restamp duty rides this note.
export const DEFAULT_ENABLED = true;

// The C04 roster, widened by C06: exact agent names, whole values (no
// prefixes, no globs).
export const BOARD_COORD_AGENTS = [
  "agent-board-coord",
  "agent-board-coord-local",
  "agent-board-coord-pr",
  // cf-126 C01: the shared dispatcher reads the board on every tick and its
  // first prompt is the first tick, so the structural block helps it too.
  // The claim-time card-details leg used to key on the claim tool, never on
  // names — it is retired with the plugin; the dispatcher rides the roster
  // only.
  "agent-board-dispatch",
  // cf-140 C06: a reconciler tick is board-decision context, so its first
  // prompt may ride the block (the hook mark suppresses repeats).
  "agent-card-reconcile",
];

export function isBoardCoordAgent(agent: unknown): boolean {
  // EXACT-name match: a prefix match would admit the -extended class and a
  // C06 widener would be unreachable.
  return BOARD_COORD_AGENTS.includes(agent as string);
}

// Mirrors the schema fence byte-for-byte: the body under the header line is
// one strict YAML document (the header itself is not part of the document),
// card_number is quoted in both derive states so the parsed type stays a
// string across the key-absent degrade, and the footer is `#` comment lines —
// the schema (wekan-mcp skill) declares all three part of the block. Pure —
// the collection stamp comes from the input, never a clock read, so tests and
// callers own the timestamp.
export function formatBlock(fields: any): string {
  const boardKey = fields.boardKey ? String(fields.boardKey) : "";
  const pair = (entry: any) => `  ${JSON.stringify(entry.name)}: ${entry.id}`;
  const cardNumber = (card: any) =>
    JSON.stringify(boardKey ? `${boardKey}-${card.cardNumber}` : String(card.cardNumber));
  const cardsBlock = (cards: any[]) =>
    cards.length === 0
      ? "    cards: []"
      : [
          "    cards:",
          ...cards.map(
            (card: any) =>
              `      - card_number: ${cardNumber(card)}\n` +
              `        card_id: ${card.cardId}\n` +
              `        labels: [${(Array.isArray(card.labels) ? card.labels : [])
                .map((name: any) => JSON.stringify(name))
                .join(", ")}]`,
          ),
        ].join("\n");
  return [
    `Board context (collected ${fields.collectedAt}, ${fields.serverId})`,
    `board_id: ${fields.boardId}`,
    `swimlane_id: ${fields.swimlaneId}`,
    "lists:",
    ...(fields.lists ?? []).map(
      (list: any) =>
        `  - title: ${JSON.stringify(list.name)}\n` +
        `    id: ${list.id}\n` +
        cardsBlock(Array.isArray(list.cards) ? list.cards : []),
    ),
    "custom_fields:",
    ...(fields.customFields ?? []).map(pair),
    "labels:",
    ...(fields.labels ?? []).map(pair),
    ...(boardKey
      ? []
      : [
          "# card_number values are bare: the get_board projection carried no board key at collection time.",
        ]),
    "# Cards are a collection-time snapshot — the walk's get_card confirmation",
    "# and claim-before-move absorb drift. Checklist ids are not included — they",
    "# are live per-card data, resolved at use time. On any id-shaped call",
    "# error, re-resolve this block against the live board before retrying.",
  ].join("\n");
}

// WeKan MCP payloads arrive as an array or wrapped under an envelope key
// ({boards: [...]}, {result: [...]}) — the two result shapes are pinned in
// wekan-mcp-ops.md, the envelope key name is not, so unwrap the first array.
function asArray(value: any): any[] {
  if (Array.isArray(value)) return value;
  if (value && typeof value === "object") {
    const found = Object.values(value).find((entry) => Array.isArray(entry));
    if (Array.isArray(found)) return found;
  }
  return [];
}

// The collector's resolution sequence (wekan-mcp skill): board by title ->
// get_board (labels + the board key, the card_number prefix source) ->
// swimlane by title -> lists filtered by swimlane id (titles repeat across
// swimlanes; list_lists items carry swimlane_id) -> custom fields keyed on
// `name` -> preload_board, asked lean ({ board_id, with_checklists: false }
// — the arg contract's home is the wekan-mcp skill, cited not restated) with
// exactly ONE build-tolerant board_id-only retry: a deployed pre-bump build
// answers the unknown lean arg with a deterministic validation error
// (measured, cf-123 R2 D14), and the block's fence never renders checklist
// state, so the lean ask only bounds the payload. The In Process scope is
// applied client-side: a server-side title filter would answer an empty
// grouping on a renamed swimlane, and every list rendering cards: [] reads as
// an empty board — the throw here degrades to no block instead. A successful
// preload whose swimlane grouping is absent renders every list empty cards +
// one stderr line, never a throw. Unknown titles throw — the caller's failure
// policy turns that into an untouched prompt.
export async function resolveBoardContext(deps: any, opts: any): Promise<string> {
  const { callTool, log } = deps;
  const { boardTitle, swimlaneTitle, serverId, collectedAt } = opts;

  const boards = asArray(await callTool("list_boards", {}));
  const board = boards.find((b: any) => b?.title === boardTitle);
  if (!board) throw new Error(`board not found: ${boardTitle}`);

  const boardInfo = await callTool("get_board", { board_id: board.id });
  const swimlanes = asArray(await callTool("list_swimlanes", { board_id: board.id }));
  const swimlane = swimlanes.find((s: any) => s?.title === swimlaneTitle);
  if (!swimlane) throw new Error(`swimlane not found: ${swimlaneTitle}`);

  const lists = asArray(await callTool("list_lists", { board_id: board.id }));
  const laneLists = lists.filter((l: any) => l?.swimlane_id === swimlane.id);
  const customFields = asArray(await callTool("list_custom_fields", { board_id: board.id }));
  let preload: any;
  try {
    preload = await callTool("preload_board", { board_id: board.id, with_checklists: false });
  } catch {
    // Exactly ONE build-tolerant retry of an idempotent read; the second
    // failure propagates — a failed preload rejects the whole resolve (the
    // outer never-throw budget turns that into an untouched prompt), never
    // a half-shaped block.
    preload = await callTool("preload_board", { board_id: board.id });
  }

  const laneGrouping = asArray(preload?.swimlanes).find((s: any) => s?.id === swimlane.id);
  if (!laneGrouping) {
    (typeof log === "function" ? log : console.error)(
      "board context: the preload carried no swimlane grouping for the target lane — every list renders empty cards",
    );
  }
  const labelNames =
    preload?.label_names && typeof preload.label_names === "object" ? preload.label_names : {};
  const cardsFor = (listId: any) => {
    const entry = asArray(laneGrouping?.lists).find((l: any) => l?.id === listId);
    if (!entry) return [];
    return asArray(entry.cards)
      .filter((card: any) => card?.archived !== true)
      .sort(
        (a: any, b: any) =>
          (typeof a?.sort === "number" ? a.sort : 0) - (typeof b?.sort === "number" ? b.sort : 0),
      )
      .map((card: any) => ({
        cardNumber: card?.card_number,
        cardId: card?.id,
        labels: asArray(card?.label_ids).map((id: any) => labelNames[id] ?? id),
      }));
  };

  return formatBlock({
    collectedAt,
    serverId,
    boardId: board.id,
    swimlaneId: swimlane.id,
    boardKey: boardInfo?.key,
    lists: laneLists.map((l: any) => ({ name: l.title, id: l.id, cards: cardsFor(l.id) })),
    customFields: customFields.map((f: any) => ({ name: f.name, id: f.id })),
    labels: asArray(boardInfo?.labels).map((l: any) => ({ name: l.name, id: l.id })),
  });
}

// Streamable-HTTP answers as SSE frames or plain JSON; "data:" frames win when
// present. Anything unparseable is null — never a throw on the failure path.
export function parseSseData(text: string): any | null {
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

// wekan-mcp-ops.md: tool results arrive in result.structuredContent.result or
// as a JSON string in result.content[].text needing a second parse — prefer
// structured, fall through to the text parts.
export function unwrapToolResult(rpcBody: any): any {
  if (rpcBody?.error) throw new Error(`MCP error ${rpcBody.error.code}: ${rpcBody.error.message}`);
  const result = rpcBody?.result;
  if (!result) throw new Error("MCP response carried no result");
  // A tool-level error result is not a payload: the pre-bump unknown-arg
  // rejection (measured, cf-123 R2 D14) arrives as an isError text part, and
  // parsing that text as data is how a failed preload would reach the caller
  // wearing the every-list cards: [] shape the resolve law above forbids. An
  // isError answer throws, like the protocol-error arm does.
  if (result.isError === true) {
    const firstText = asArray(result.content).find(
      (part: any) => part?.type === "text" && typeof part.text === "string",
    );
    throw new Error(`tool call reported isError: ${firstText?.text ?? "no text part"}`);
  }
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

// Named-server match, no credentials: the live catalog first, then the project
// config text (question-notify's parsing precedent — locate the quoted server
// key, take the first url after it). null means "no URL discovered", which the
// handler degrades; there is no invented default.
export async function resolveMcpUrl(deps: any): Promise<string | null> {
  try {
    const list = await deps.mcpList?.();
    const entries = Array.isArray(list) ? list : asArray(list?.servers);
    for (const entry of entries) {
      const [name, cfg] = Array.isArray(entry) ? entry : [entry?.name, entry];
      if (name === MCP_SERVER_KEY && typeof cfg?.url === "string") return cfg.url;
    }
  } catch {
    // catalog unavailable — fall through to the config arm
  }
  try {
    const raw = await deps.readConfig();
    if (typeof raw !== "string") return null;
    const idx = raw.indexOf(`"${MCP_SERVER_KEY}"`);
    if (idx < 0) return null;
    const match = raw.slice(idx).match(/"url"\s*:\s*"([^"]+)"/);
    return match ? match[1] : null;
  } catch {
    return null;
  }
}

// The claim-time card-details leg is RETIRED here, not migrated: the claim
// answer is the lock-identity channel (pipeline-locks D28) and card dumps
// belong out of tool answers (RV §4.1), so the tool-hook on the claim tool,
// its 12 s budget, its field-shape tolerance and its block formatter all die
// with the retired plugin. Interim law (until C05 lands the CARD.yaml dump
// contract): the coord calls get_card_details itself ONCE for the claimed
// card — today's degrade shape, which is already the live behavior.

// Multi-line and padded values would break the line-per-field format the doc
// home and the parity pin read, so every value lands on one line.
function oneLine(value: any): string {
  if (value === null || value === undefined) return "";
  return String(value).replace(/\s+/g, " ").trim();
}

// The prompt hook's deps ride injected seams (suite shape): getAgent resolves
// the agent name for a session, resolve runs the six-leg fetch for a server
// id, log is the degrade line, fetchTimeoutMs overrides the admission budget
// (tests), once is the C03 filesystem mark adapter { write, read } — NO
// in-memory fallback: a missing once degrades with one line and does not
// inject, the mark is the ONLY suppression state.
export function createPromptHandler(deps: any, opts: any = {}) {
  const enabled = opts?.enabled ?? DEFAULT_ENABLED;
  const safeLog = (message: string): void => {
    try {
      deps.log(message);
    } catch {
      // a broken logger cannot break the degrade law — the throw cannot
      // escape the hook
    }
  };

  return async (event: any): Promise<void> => {
    if (!enabled) return;
    try {
      const sessionID: string | undefined = event?.sessionID;
      const text = event?.prompt?.text;
      if (!sessionID || typeof text !== "string") return;

      // The agent filter is checked BEFORE any board work: a non-board-coord
      // prompt costs nothing (no resolve, no mark, no log). Dual read,
      // question-notify's tolerant shape: the prompt event carries no agent
      // field on the checked types, but a present string is free.
      const agent =
        typeof event?.agent === "string" ? event.agent : await deps.getAgent(sessionID);
      if (!isBoardCoordAgent(agent)) return;

      const once = deps.once;
      if (!once || typeof once.write !== "function" || typeof once.read !== "function") {
        // No in-memory fallback: a process-local guess is exactly the
        // symptom-(a) class (the mark the other process never saw). One
        // line, no injection — the mark is the ONLY suppression state.
        safeLog("once-mark surface absent — not injecting (the mark is the only suppression state)");
        return;
      }

      // The canonical-header scan is the second belt: a prompt already
      // carrying a pasted block (the collector-command paste path) or the
      // refresh command's own reply is marked WITHOUT injecting — brief-
      // carried spawns never double-inject.
      if (text.includes(CANONICAL_HEADER)) {
        await once.write(sessionID);
        return;
      }
      const seen = await once.read(sessionID);
      if (seen != null) return; // no-TTL mark: a mark of any age suppresses

      // Write BEFORE fetch: a failed or hanging attempt still consumes the
      // mark — re-firing the fetch on every later prompt of a degraded run
      // would pay the admission budget repeatedly for a block the run can
      // resolve itself (absence is designed-normal).
      await once.write(sessionID);
      const block = await withinBudget(
        Promise.resolve(deps.resolve(MCP_SERVER_KEY)),
        deps.fetchTimeoutMs ?? FETCH_TIMEOUT_MS,
        "prompt board context",
      );
      if (typeof block !== "string" || !block.startsWith(CANONICAL_HEADER)) {
        safeLog("board context unresolved — prompt left untouched");
        return;
      }
      // Append-only: rewriting the text would stale the attachment and
      // mention offsets the expanded command text may carry.
      event.prompt.text = `${text}\n\n${block}`;
    } catch (err: any) {
      safeLog(`prompt hook degraded: ${err?.message ?? err}`);
    }
  };
}

// The race never rejects with an unhandled rejection: the work promise is
// wrapped into a settled-marker so a late board-fetch failure cannot crash the
// server process after the budget already fired. `leg` names the caller's own
// leg in the breach text: each leg has its own budget constant and its own
// consumer, so a shared label would blame the wrong one in the log line.
async function withinBudget<T>(work: Promise<T>, ms: number, leg = "board fetch"): Promise<T> {
  let timer: ReturnType<typeof setTimeout> | undefined;
  const settled = work.then(
    (value) => ({ state: "done" as const, value }),
    (error) => ({ state: "failed" as const, error }),
  );
  try {
    const outcome: any = await Promise.race([
      settled,
      new Promise((resolve) => {
        timer = setTimeout(() => resolve({ state: "timeout" as const }), ms);
      }),
    ]);
    if (outcome.state === "done") return outcome.value;
    if (outcome.state === "failed") throw outcome.error;
    throw new Error(`${leg} exceeded its ${ms} ms budget`);
  } finally {
    clearTimeout(timer);
  }
}

// One MCP-over-HTTP session per resolve: initialize -> notifications/
// initialized -> tools/call (wekan-mcp-ops.md recipe). Transport failures
// throw into the handler's degrade arm.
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
      signal: AbortSignal.timeout(FETCH_TIMEOUT_MS),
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
        clientInfo: { name: "opencode-card-runner", version: "1.0.0" },
      });
      await post("notifications/initialized", {});
    }
    const body = await post("tools/call", { name, arguments: args });
    return unwrapToolResult(body);
  };
}

// The board-block reload command: a manual refresh of the once-per-session
// block. The executor itself NEVER marks — a failed fetch must leave the
// session's first-prompt attempt intact, and a successful reply is marked by
// the hook's header scan when the host dispatches it.
const RELOAD_CMD_NAME = "reload-board-context";

function buildReloadCommand(ctx: any, resolveBlock: (serverId: string) => Promise<string>, log: (line: string) => void) {
  const say = async (envelope: any, text: string): Promise<void> => {
    try {
      // The post rides the invocation envelope (the live host's
      // SessionPromptInput carries the text at the top level); the same
      // object second keeps two-arg seams honest — a bare string envelope
      // must not spread into numeric junk keys on the prompt call.
      const base = envelope?.prompt && typeof envelope.prompt === "object" ? envelope.prompt : {};
      const payload = {
        ...base,
        sessionID: envelope?.sessionID,
        text,
        delivery: envelope?.delivery,
      };
      await ctx?.session?.prompt?.(payload, payload);
    } catch (err: any) {
      log(`refresh reply could not be posted: ${err?.message ?? err}`);
    }
  };
  return {
    name: RELOAD_CMD_NAME,
    description:
      "Fetch a fresh AI-Dev board context block and post it into this session as a reply — the manual refresh of the once-per-session board block. Takes no arguments.",
    execute: async (input: any, _arg: any): Promise<string> => {
      let reply: string;
      let summary: string;
      try {
        const block = await withinBudget(
          Promise.resolve(resolveBlock(MCP_SERVER_KEY)),
          FETCH_TIMEOUT_MS,
          "reload board context",
        );
        if (typeof block !== "string" || !block.startsWith(CANONICAL_HEADER)) {
          reply = "board context refresh failed: the fetch returned no board context block";
          summary = reply;
        } else {
          reply = block;
          summary = "board context refreshed";
        }
      } catch (err: any) {
        reply = `board context refresh failed: ${oneLine(err?.message ?? err)}`;
        summary = reply;
      }
      await say(input, reply);
      return summary;
    },
  };
}

// The C08 question-detection leg (O2 = ABSORB, ruled 2026-11-23): the
// detection half of the disabled question-notify plugin lives here; that
// plugin stays disabled and byte-untouched (its T15 no-compaction-leg pin
// included). The leg only RECORDS: the durable pending-question record at
// <root>/.pipeline/questions/<sessionID>.json — the cardId join + the
// askedAt accelerator the volatile Form read lacks. NO push, NO cooldown:
// alerting is the reconciler's C10 breach procedure, and the 15-minute
// CLOCK is enforced reconciler-side against askedAt with the R3 fallback
// chain (event created -> time.busy); this leg guarantees the stamp exists
// whenever the hook saw the ask — that split is the law, not an
// implementation detail. The M1 law holds with the new legs: the claim
// rides the filesystem + a globalThis map, never a process-scoped store
// binding.
//
// Consume-once fan-out guard (#56290/R-3): the hook may fire N× per event
// (multi-instance setup() fan-out — every instance subscribes the whole
// stream). The guard decides RE-DELIVERY vs a GENUINE NEW ASK by the
// ask-identity ladder (the 2026-11-26 ruling — the two conflated windows
// SPLIT: questionDedupeWindowMs, seconds-class fan-out swallow, default
// 30 s; questionWindowMs, the card's 15-min BREACH window, C10's clock —
// one constant serving both let a genuine second ask minutes old stay
// suppressed, and a stale stamp breach the live question up to ~15 min
// early):
//   1. the same callId -> the same delivery, swallow (any age — the id
//      IS the delivery's identity);
//   2. a different callId carrying the SAME first-question text within
//      the dedupe window -> the R-3 mixed outer/nested shapes of ONE ask
//      (since 2.3.1 nested Code-Mode calls carry their OWN call id),
//      swallow with the first-arriving id standing (the tolerance
//      survives by identity, not by window conflation);
//   3. different text, or any delivery outside the dedupe window ->
//      GENUINE NEW ASK -> re-stamp the record (askedAt/text/callId +
//      audit) — one pending question per session is the tool's own shape
//      (a batched round is ONE call, so the first question's text is the
//      record's);
//   4. no-id degenerate deliveries keep the window-only fallback and stay
//      loud: within the window the earlier record stands, outside it the
//      delivery re-stamps — never silently dropped. The hook-missed-new-
//      ask residual stays covered by the R3 fallback chain (event created
//      -> time.busy), documented, not pinned. The in-process globalThis
//      map is the fast path; the durable record itself is the cross-
//      process claim (write-before-return: a second instance's read of an
//      existing fresh record for the same session skips the rewrite).
//
// Staleness is tolerated on read exactly like the slug-stack's
// frozen-history law: a stale record still reads; the sweep
// (terminal-outcome / answered-Form removal) is the reconciler's/tick's
// leg (C10 doctrine), never the reader's.

const QUESTIONS_DIR = "questions";

// The in-process claim surfaces. The map bounds itself (the host runs
// long-lived server processes); a passed window means the ask is stale and
// a later delivery is a NEW ask, so pruning loses nothing. The form
// created-claims are permanent (consume-once per event id) and FIFO-pruned
// past a large bound — a pruned id re-applies at most one accelerator row,
// which the reconciler's durable Form read resolves. The map is
// process-scoped (globalThis) while instances are per-location: on the
// proven topology every location canonicalises to one root, so the first
// hook to fire records into the shared root and the map only
// short-circuits re-deliveries — a two-project host would need location
// scoping; it belongs on the R-2 re-prove checklist (fan-out factor +
// location scoping) before the reconciler relies on record presence.
const askClaims: Map<string, { askedAt: number; windowMs: number; callId: unknown; text: string }> = (
  (globalThis as Record<string, any>).__cardRunnerQuestionClaims ??= new Map()
);
const formCreatedClaims: Map<string, number> = (
  (globalThis as Record<string, any>).__cardRunnerFormCreatedClaims ??= new Map()
);

function firstQuestion(input: any): string {
  // The question-notify firstQuestion shape, ported (not imported — the
  // leaf-import law and the O2 separation: the detection half moves here
  // self-contained): the first question's `question ?? header`, the
  // "question pending" floor.
  const questions = input?.questions;
  if (Array.isArray(questions) && questions.length > 0) {
    const head = questions[0];
    return String(head?.question ?? head?.header ?? "question pending");
  }
  return "question pending";
}

function degradeNote(env: any, line: string): void {
  // Throw-safe degrade line: a logger that throws cannot escape a leg (the
  // never-throw law extends to the degrade line itself — the tool
  // execution must not fail because of a note about a failure).
  try {
    logNote(env, line);
  } catch {
    // a broken logger cannot break the leg — the throw cannot escape
  }
}

async function writeQuestionRecord(env: any, record: any): Promise<void> {
  // tmp sibling + rename (the writeOnceMark discipline: a torn file is
  // unreadable state, not free state) — a failed write leaves ANY prior
  // record intact and leaves no .tmp behind (the failed tmp is cleaned
  // before the error rethrows to the caller's degrade arm).
  const fsx = storeFs(env);
  const dir = join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, QUESTIONS_DIR);
  const target = join(dir, `${record.sessionID}.json`);
  await fsx.mkdir(dir, { recursive: true });
  const tmp = `${target}.${randomUUID()}.tmp`;
  try {
    await fsx.writeFile(tmp, JSON.stringify(record, null, 2));
    await fsx.rename(tmp, target);
  } catch (err: any) {
    try {
      await fsx.rm(tmp, { force: true });
    } catch {
      // a tmp that never landed needs no cleanup
    }
    throw err;
  }
}

async function joinCardId(env: any, sessionID: string): Promise<string | null> {
  // The interim lock-holder join (C08-C13): the .pipeline/locks/*.json
  // holder rows (cardId + sessionID). Plugin-side reads of plugin-owned
  // files are sanctioned (the agent-never-read law binds AGENTS, not
  // plugins). No holder row for the session => null — the reconciler joins
  // via slug-stack/board instead; the degrade is recorded in the row, never
  // a failure. Any read failure (missing dir, a throwing readdir, a
  // malformed file) degrades to null the same way.
  // TODO(cf-140 C14): re-point this join at the run registry
  // (.pipeline/runs/<cardId>.json); the lock file then becomes frozen
  // forensics, read only by the cutover seed.
  try {
    const fsx = storeFs(env);
    const dir = String(
      env?.locksDir ?? join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, "locks"),
    );
    const entries = await fsx.readdir(dir);
    for (const name of entries) {
      const file = String(name);
      if (!file.endsWith(".json")) continue;
      let parsed: any;
      try {
        parsed = JSON.parse(String(await fsx.readFile(join(dir, file), "utf8")));
      } catch {
        continue; // a malformed lock file degrades to a miss
      }
      const holders = Array.isArray(parsed?.holders) ? parsed.holders : [];
      const hit = holders.find(
        (h: any) =>
          h && h.sessionID === sessionID && typeof h.cardId === "string" && h.cardId !== "",
      );
      if (hit) return hit.cardId;
    }
  } catch {
    // missing dir or a throwing readdir: the join degrades, never throws
  }
  return null;
}

async function dedupeWindowMs(env: any): Promise<number> {
  // The FAN-OUT DEDUPE window (seconds-class — #56290 re-deliveries
  // spread over seconds), the config key questionDedupeWindowMs, read
  // here through the C03 readConfig seam (per-key fallback without
  // coercion already stands on a wrong type). SPLIT from
  // questionWindowMs (the card's 15-min BREACH window, C10's clock) by
  // the 2026-11-26 ruling: one constant serving both let a genuine
  // second ask minutes old stay suppressed and a stale stamp breach the
  // live question up to ~15 min early.
  const cfg = await readConfig(env);
  const value = cfg.questionDedupeWindowMs;
  return typeof value === "number" && Number.isFinite(value) && value > 0
    ? value
    : DEFAULT_QUESTION_DEDUPE_WINDOW_MS;
}

// The ask-identity ladder (the 2026-11-26 ruling) as a shared predicate:
// ref is a map claim ({askedAt, windowMs, callId, text}) or a durable
// record ({askedAt, callId, questionText}) — the two rungs differ only
// in where the reference row lives. The ladder:
//   1. the same callId -> the same delivery, swallow (any age — the id
//      IS the delivery's identity);
//   2. a different callId, the SAME first-question text, within the
//      dedupe window -> the R-3 mixed outer/nested shapes of ONE ask,
//      swallow (the first-arriving id stands — the tolerance survives by
//      identity, not by window conflation);
//   4. a no-id delivery (either side id-less) -> the window-only
//      fallback, within the window — such deliveries stay loud, never
//      silently dropped (outside the window they re-stamp below).
// Everything else is a GENUINE NEW ASK (3): different text, or any
// delivery outside the dedupe window -> the caller re-stamps.
function isAskRedelivery(
  ref: { askedAt?: unknown; callId?: unknown; text?: unknown; questionText?: unknown },
  callId: unknown,
  text: string,
  now: number,
  windowMs: number,
): boolean {
  const refAt = ref?.askedAt;
  if (typeof refAt !== "number" || !Number.isFinite(refAt)) return false;
  const within = now - refAt < windowMs;
  const hasId = (v: unknown): boolean => typeof v === "string" && v !== "";
  const refId = ref?.callId;
  const refText = ref?.text !== undefined ? ref?.text : ref?.questionText;
  const sameId = hasId(callId) && hasId(refId) && callId === refId;
  const eitherNoId = !hasId(callId) || !hasId(refId);
  const sameText = text === refText;
  return sameId || (within && sameText && !eitherNoId) || (within && eitherNoId);
}

function pruneAskClaims(now: number): void {
  // Bounded growth of the in-process map (see the section header): drop
  // entries whose own window has passed — only on the size trigger, so a
  // busy hook path pays no per-call walk.
  if (askClaims.size <= 512) return;
  for (const [key, entry] of askClaims) {
    if (now - entry.askedAt >= entry.windowMs) askClaims.delete(key);
  }
}

export async function recordQuestionAsk(env: any, event: any): Promise<void> {
  // The hook body (the seam): the filter order is the question-notify
  // proven order, ported — tool first; sessionID from the event with the
  // session-record fallback; agent from the event with the throw-safe
  // session-record fallback (a throwing lookup reads as undefined); the
  // "agent-" prefix gate; then the record. NO agent => no record, no log
  // (the gate is silent — a non-record is not a degrade).
  try {
    if (event?.tool !== "question") return;
    const sessionID: unknown = event.sessionID ?? event.context?.sessionID;
    if (typeof sessionID !== "string" || sessionID === "") return;
    let agent: unknown = event.agent;
    if (typeof agent !== "string" && typeof env?.getSession === "function") {
      try {
        agent = (await env.getSession(sessionID))?.agent;
      } catch {
        agent = undefined; // a throwing lookup reads as undefined (throw-safe)
      }
    }
    if (typeof agent !== "string" || !agent.startsWith("agent-")) return;

    const now = typeof env?.now === "function" ? env.now() : Date.now();
    const key = `${sessionID}\0question`;
    const callId: unknown = event.id ?? event.messageID;
    const text = firstQuestion(event.input);
    // The consume-once fan-out guard, both rungs (the in-process map
    // fast path, then the durable record as the cross-process claim —
    // write-before-return), each deciding re-delivery vs a genuine new
    // ask with the ask-identity ladder (the 2026-11-26 ruling, see
    // isAskRedelivery). A re-stamp below is rung 3: a genuine new ask
    // overwrites (askedAt/text/callId + audit) — the record's stamp
    // stays the CURRENT ask's, which C10's breach clock keys on.
    const windowMs = await dedupeWindowMs(env);
    const claim = askClaims.get(key);
    if (claim && isAskRedelivery(claim, callId, text, now, claim.windowMs)) return;
    const existing = await readQuestionRecord(env, sessionID);
    if (existing && isAskRedelivery(existing, callId, text, now, windowMs)) {
      return; // a fresh record for this session: the rewrite is skipped
    }
    const record = {
      sessionID,
      cardId: await joinCardId(env, sessionID),
      askedAt: now,
      questionText: text,
      callId,
      at: localIso(now),
      source: "hook",
    };
    await writeQuestionRecord(env, record); // write BEFORE return: the file is the claim
    askClaims.set(key, { askedAt: now, windowMs, callId, text });
    pruneAskClaims(now);
    await appendAudit(env, {
      ev: "question_recorded",
      sessionID,
      cardId: record.cardId,
      askedAt: now,
      source: "hook",
    });
  } catch (err: any) {
    degradeNote(env, `question record degraded: ${String(err?.message ?? err)}`);
  }
}

export async function handleFormCreated(env: any, event: any): Promise<void> {
  // The form.created accelerator (capability-gated in setup; events are
  // volatile-by-contract — a missed event is a designed state the hook
  // record stands alone against). It only ENRICHES an existing record —
  // the hook's askedAt is preferred, so the enrichment is a no-op on a
  // complete hook record (a rewrite would re-stamp or double-audit, the
  // failure class this leg exists to avoid) — or creates a minimal one
  // flagged source: "event" (askedAt = the event `created` epoch-ms, the
  // R3 fallback chain's first rung). Consume-once per event id, the same
  // guard shape as the hook leg. Never throws: a shapeless or
  // created-less event is a designed miss, not a failure.
  // Dual read (the pipeline-locks handleEvent proven law, pinned by its
  // 84/84 engine suite feeding {type, data:{sessionID}}): the durable V2
  // envelope nests under `data`, the compat twin may deliver it flat,
  // and the session payload may nest under `info` on some emitters — both
  // shapes are the contract, not one or the other. created/id ride the
  // envelope top level (already envelope-correct). The execute.before
  // hook leg is NOT affected: its flat {tool, sessionID, agent,
  // messageID, id} shape is question-notify's live-proven surface.
  try {
    if (!event || typeof event !== "object") return;
    const id: unknown = event.id;
    if (typeof id === "string" && id !== "") {
      if (formCreatedClaims.has(id)) return; // consume-once per event id
      formCreatedClaims.set(id, typeof env?.now === "function" ? env.now() : Date.now());
      if (formCreatedClaims.size > 4096) {
        // FIFO prune past the bound: the oldest claim yields first (a
        // pruned id re-applies at most one accelerator row — the
        // reconciler's durable Form read is the truth).
        const oldest = formCreatedClaims.keys().next().value;
        if (oldest !== undefined) formCreatedClaims.delete(oldest);
      }
    }
    const data: any = event?.data ?? event;
    const sessionID: unknown = data?.sessionID ?? data?.info?.sessionID;
    if (typeof sessionID !== "string" || sessionID === "") return;
    const existing = await readQuestionRecord(env, sessionID);
    if (existing) return; // the hook record stands — enrich is a no-op, no re-stamp
    const created = event.created;
    if (typeof created !== "number" || !Number.isFinite(created)) return;
    const record = {
      sessionID,
      cardId: await joinCardId(env, sessionID),
      askedAt: created,
      questionText: "question pending",
      callId: null,
      at: localIso(created),
      source: "event",
    };
    await writeQuestionRecord(env, record);
    await appendAudit(env, {
      ev: "question_recorded",
      sessionID,
      cardId: record.cardId,
      askedAt: created,
      source: "event",
    });
  } catch (err: any) {
    degradeNote(env, `form.created handler degraded: ${String(err?.message ?? err)}`);
  }
}

export async function readQuestionRecord(env: any, sessionID: string): Promise<Record<string, any> | null> {
  // Tolerant decode (missing file, malformed JSON, wrong shape => null)
  // and NEVER a throw: a reader that throws would kill the tick leg. NO
  // TTL — a stale record (its session terminal, its Form answered) still
  // READS; the sweep is the reconciler's/tick's leg (C10 doctrine), never
  // the reader's.
  const fsx = storeFs(env);
  try {
    const raw = await fsx.readFile(
      join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, QUESTIONS_DIR, `${sessionID}.json`),
      "utf8",
    );
    const parsed = JSON.parse(String(raw));
    if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) return null;
    return parsed;
  } catch {
    return null;
  }
}

export async function clearQuestionRecord(env: any, sessionID: string): Promise<void> {
  // The C10 breach procedure's step (5) as a module verb: remove the
  // record file. Idempotent — a missing record is a no-op (force removal
  // swallows the absent path), never a throw (the breach procedure is one
  // pass; a re-clear of an already-cleared record is the retry path). A
  // failed removal degrades with a line, never throws (the tool execution
  // must not fail because of a clear).
  const fsx = storeFs(env);
  const target = join(
    String(env?.runtimeDir ?? ""),
    RUNTIME_DIR,
    QUESTIONS_DIR,
    `${sessionID}.json`,
  );
  try {
    await fsx.rm(target, { force: true });
  } catch (err: any) {
    degradeNote(env, `question record clear failed for ${sessionID}: ${String(err?.code ?? err)}`);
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
    // that runs when the plugin unloads (the pipeline-locks proven shape);
    // the invocation is not documented as unconditional. It is returned
    // even on the degrade path because without it each hot reload leaks
    // one live stream consumer; the q13 R-2 arm (the harness captures the
    // setup return and calls it) is the evidence the abort stops the
    // pump, not a host guarantee.
    const shutdown = new AbortController();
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
        },
        now: () => Date.now(),
        log,
        // C08 leg surfaces (additive to the C03 shape): the session-record
        // fallback lookup for the agent gate (a throwing or missing
        // surface reads as undefined — the throw-safe fallback), the
        // locks dir the interim cardId join reads, and the events path
        // the audit leg appends.
        getSession: (sessionID: string) => {
          try {
            return ctx?.session?.get?.({ sessionID });
          } catch {
            return undefined; // a throwing lookup reads as undefined
          }
        },
        locksDir: join(root, RUNTIME_DIR, "locks"),
        eventsPath: join(root, RUNTIME_DIR, EVENTS_FILE),
      };
      await readConfig(env);
      await appendAudit(env, { ev: "setup", root });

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
      await ctx.session.hook("prompt", handler);

      // The command surface is tolerant of both host shapes: a direct
      // register (name, spec) first, then the docs' transform(editor) — a
      // host with neither degrades with one line, the hook stands alone.
      const command = buildReloadCommand(ctx, resolveBlock, log);
      if (typeof ctx?.command?.register === "function") {
        await ctx.command.register(RELOAD_CMD_NAME, command);
      } else if (typeof ctx?.command?.transform === "function") {
        await ctx.command.transform((editor: any) => {
          editor.add(command);
        });
      } else {
        log("setup degraded: ctx.command absent — the reload command is not registered");
      }

      // C08: the question-detection leg. Capability-gated: EXACTLY ONE
      // execute.before tool hook when the host provides the tool surface
      // (a second hook would double-record every ask — the fan-out guard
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
      } else {
        log("setup degraded: ctx.tool absent — the question hook is not registered");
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
            void (async () => {
              try {
                for await (const event of stream) {
                  if (shutdown.signal.aborted) break; // the teardown's cancellation contract
                  if (event?.type === "form.created") {
                    await handleFormCreated(env, event);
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
      // reload (the N-2 class the pipeline-locks teardown shape exists
      // to close). The host only documents that a returned cleanup runs
      // when the plugin unloads; the q13 R-2 arm is the evidence this
      // abort stops the pump, not a host guarantee.
      shutdown.abort();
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
});
