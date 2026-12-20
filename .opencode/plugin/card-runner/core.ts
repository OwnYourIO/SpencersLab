// card-runner core leg: the .pipeline/ filesystem surface (config,
// once-mark, canonical root, audit) + the block-leg constants and the
// coord roster. The barrel keeps the localIso definition (cf96-tz t2:
// the single formatter lives in index.ts), so this leg imports that one
// leaf back; the legs import this, never a sibling leg (star shape).
import { randomUUID } from "node:crypto";
import fsp from "node:fs/promises";
import { dirname, join } from "node:path";
import { localIso } from "./index.ts";

// The runtime surface at the canonical root — the .pipeline/ tree
// (conventions: DECISIONS header; once/, events.log, config.json).
// Plugin-owned: agents never read or write it.
export const RUNTIME_DIR = ".pipeline";
const ONCE_DIR = "once";
export const EVENTS_FILE = "events.log";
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
// The clock-law tolerance (owner ruling 2026-11-26, measured incident: a
// ~7h37m host jump expired a live lease): wall and monotonic readings of one
// elapsed are allowed to differ by this much before the divergence counts as
// the clock having moved. Config-tunable (clockJumpToleranceMs) but never
// zero-effective: the arms inject ±7 h and lockstep ~0, so any sane bound
// separates the two classes.
export const DEFAULT_CLOCK_JUMP_TOLERANCE_MS = 60000;
// The hard bound on one reconcile read's serialized answer (cf-164 C01). The
// reconciler's whole purpose for the verb is to stop a session-state walk from
// eating a context window, so the bound is a config value the caller can see in
// its own answer rather than a code constant it would have to trust; overflow
// is answered with counts, never by truncating transcripts. The number is sized
// to what the verb's OWN default answer costs: 8192 predates the slim record's
// ruled field set and could not carry six running rows (measured 8.4 KB), which
// would shed every session — including the pending Form that answering matrix
// row 1 in one call is the verb's reason to exist. 16384 carries 8 running rows
// and sheds at 9-10 once every row carries a coord session (measured: 8 rows
// 15,265 B fits, 10 rows 18,801 B overflows), and still sits an order of
// magnitude below the ~216 KB board read this verb replaces.
export const DEFAULT_RECONCILE_BYTE_CAP = 16384;
// The lease-era survivors (C15 config consolidation): the board titles the
// Timeout-move leg resolves against. Titles repeat across swimlanes, so the
// target list resolves against the card's own swimlane echo, never by title
// alone. `boardSlug` is the board title's WeKan URL slug and `baseUrl` the web
// UI the human clicks — together they compose the canonical card link
// /b/<board_id>/<board_slug>/<card_id>; the short /cards/<number> form is banned
// (it only ever resolved through the instance redirector). No runtime surface
// reports the web origin or the board id, so both live here rather than in the
// link-building code: this file is the plugin's one admitted home for a site,
// which is what keeps the behaviour files free of hardcoded hosts. `boardId`
// defaults to null — an unknown id answers `cardLink: null`, never a minted one.
// AD-296 C06 (2026-12-17, owner ruling Q14): the card link a run writes comes
// from the PIPELINE channel — this default, or a value handed through the
// launch brief / `pipeline_reconcile_state` row. The human-facing host is the
// owner-configured boards host ONCE the owner sets `board.baseUrl`; today's
// wekan host below is the documented FALLBACK while nothing is configured or
// handed — a ruling, not an oversight (an unconfigured run must link to a
// working UI, never to a host nothing configured). A re-point is CONFIG-ONLY:
// `readConfig` / `.pipeline/config.json` owns the override and no agent writes
// that file; the human host literal lives in the owner-legs runbook, never
// compiled in here (C06 AC1 pins this file free of it).
const BOARD_DEFAULTS = { boardTitle: "AI-Dev", boardSlug: "ai-dev", boardId: null as string | null, swimlaneTitle: "In Process", timeoutListTitle: "Timeout", baseUrl: "https://wekan.spencerslab.com" };
// The C13 flip landed: O5 RULED 2026-11-23 that Forgejo prod IS the canonical
// card-link surface (GitHub stays the main-mirror), so the C13 tip's defaults
// are the canonical surface itself — a future re-point is config-only, zero
// code change (the f4 arm pins exactly that). Key order is part of the pin
// (the core suite compares the whole shape stringified).
const FORGE_DEFAULTS = { enabled: true, baseUrl: "https://git.spencerslab.com", owner: "CuratedForest", repo: "SpencersLab" };

export interface ForgeConfig {
  enabled: boolean;
  baseUrl: string;
  owner: string;
  repo: string;
}

export interface BoardConfig {
  boardTitle: string;
  boardSlug: string;
  boardId: string | null;
  swimlaneTitle: string;
  timeoutListTitle: string;
  baseUrl: string;
}

export interface CardRunnerConfig {
  forwardCap: number;
  questionWindowMs: number;
  questionDedupeWindowMs: number;
  clockJumpToleranceMs: number;
  reconcileByteCap: number;
  haNotify: boolean;
  forge: ForgeConfig;
  board: BoardConfig;
}

// C15 consolidation: the surviving keys ride the closed shape; the lease-era
// dead keys (staleMs/timerMs/reapEveryMs/hookThrottleMs/maxWorkers/
// strictLockLoss/releaseOnFailure) are dropped by the same foreign-key law —
// their mechanisms are gone, no error on reading them.

export async function resolveRoot(deps: any, startDir: string): Promise<string> {
  // The D10 canonical-root chain, ported (not imported — the leaf-import
  // law: card-runner's own copy is the only one, the lease-era plugin's
  // duplicate died with it). ctx.location.project.canonical (probe-confirmed string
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

export function storeFs(env: any): any {
  // Tests inject single fs members to exercise failure legs; production
  // rides the promises API (a sync fs call here would block the server
  // event loop).
  return env?.fs ?? fsp;
}

export function logNote(env: any, line: string): void {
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
    clockJumpToleranceMs: DEFAULT_CLOCK_JUMP_TOLERANCE_MS,
    reconcileByteCap: DEFAULT_RECONCILE_BYTE_CAP,
    haNotify: DEFAULT_HA_NOTIFY,
    forge: { ...FORGE_DEFAULTS },
    board: { ...BOARD_DEFAULTS },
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
  for (const key of ["forwardCap", "questionWindowMs", "questionDedupeWindowMs", "clockJumpToleranceMs", "reconcileByteCap"] as const) {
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
  if (parsed.board !== undefined) {
    if (parsed.board && typeof parsed.board === "object" && !Array.isArray(parsed.board)) {
      const b = parsed.board;
      for (const key of ["boardTitle", "boardSlug", "swimlaneTitle", "timeoutListTitle", "baseUrl"] as const) {
        if (b[key] !== undefined) {
          if (typeof b[key] === "string" && b[key]) cfg.board[key] = b[key];
          else warn(`board.${key} is not a string — default stands`);
        }
      }
      // boardId is the one nullable board member (an unknown id degrades the card
      // link rather than minting one), so it reads outside the string loop.
      if (b.boardId !== undefined) {
        if (typeof b.boardId === "string" && b.boardId) cfg.board.boardId = b.boardId;
        else warn("board.boardId is not a string — default stands");
      }
    } else warn("board is not an object — defaults stand");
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

export const MCP_SERVER_KEY = "dev-boards";

export const BOARD_TITLE = "AI-Dev";
export const SWIMLANE_TITLE = "In Process";
// The schema's canonical header prefix — the idempotence scan and the
// fetched-block sanity check share it.
export const CANONICAL_HEADER = "Board context (collected";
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
//   OpenChamber-stamped and the server process running main-checkout code
//   until merge, so C02's both-direction unit matrix is the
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
  // AD-380 (2026-12-19): the test-replay conversion of the retired -local
  // board-coord name — exact-value roster, whole values only.
  "agent-local-coord",
  "agent-board-coord-pr",
  // cf-140 C06: a reconciler tick is board-decision context, so its first
  // prompt may ride the block (the hook mark suppresses repeats).
  "agent-card-reconcile",
  // AD-376 C04 (owner ruling Q11): the solo dependency-lane coordinator is a
  // board-coord-class agent — its dep cards are BOARD cards (Q5).
  "agent-dep-coord",
  // cf-140 C17 (Q-B = RETIRE, owner ruled): `agent-board-dispatch` drops out.
  // A retired name in a live injection filter is the stale-present-tense class
  // in code form — the agent source is deleted in this same chunk, so the
  // filter would key on an unloadable agent.
  // cf-197 C10 (Q-A = RETIRE the alias twins, owner ruled 2026-12-11) applies
  // that same ruling to `agent-board-coord`: C05 deleted the alias source and
  // the hourly launch mints `-local`, so the filter would key on an agent no
  // session can load.
];

export function isBoardCoordAgent(agent: unknown): boolean {
  // EXACT-name match: a prefix match would admit the -extended class and a
  // C06 widener would be unreachable.
  return BOARD_COORD_AGENTS.includes(agent as string);
}
