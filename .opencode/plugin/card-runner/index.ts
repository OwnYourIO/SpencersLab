// OpenCode V2 location plugin: the card-runner core — the inert first
// landing of the plugin that replaces the lease locks + board-context
// (cf-140 pivot: the agent-card-reconcile loop owns card mechanics, the
// plugin owns the cross-process state the loop reads and the once-mark
// that keeps the board block out of follow-up prompts).
//
// C03 ships the scaffold every later leg builds on: the export shape, the
// never-throw setup, the canonical-root resolution (the D10 port), the
// filesystem once-mark module that replaces the storage-based guard
// (symptom (a)'s proven root cause — the mark lived in a process-scoped
// store and the follow-up-serving process had no binding, so it never
// advanced), the config reader (the D8 loader pattern), the re-homed
// localIso leaf, and the audit leg. It registers NOTHING — no prompt hook,
// no tools, no commands — because plugin files hot-reload into live
// sessions on this host: a half-wired hook would fire immediately against
// real board runs. The inert law lifts at C04, the same commit that
// deletes board-context.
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
//    law). This file itself imports no non-leaf machinery from a sibling:
//    resolveRoot is a PORT of the lease-era plugin's D10 chain, not an
//    import, because that plugin's copy dies with the plugin at C15 and
//    cross-importing it would keep a dead plugin load-bearing.
//
// 4. NODE ERASABLE-SYNTAX contract (R1 F4) — this file type-strips on Node
//    v26 with zero type-checking: erasable syntax only (no enum, no
//    parameter properties, no decorators), .ts extensions on local imports,
//    the type keyword on type-only imports, node: prefixes on builtins.
//    The pinned tsc gate (cf-140 C20) is the only type check.
//
// House shape: the plain `{ id, async setup(ctx) }` default-export object
// the three existing plugins ship (NOT the docs' Plugin.define wrapper, no
// runtime @opencode/plugin dependency). D31 degrade-never-throw: the whole
// setup body sits in a try/catch — a sync throw in setup wedged an
// ephemeral location load in the lease-era C01 probe, and a plugin load
// failure would poison the server's plugin group. Seams take an injected
// deps env so the suites run offline against tmp dirs. Hand-written;
// rulesync must never generate or delete this file.
//
// Chunk map (cf-140): C03 (this state) ships the inert core above; C04
// absorbs board-context + the prompt-hook leg (and deletes board-context);
// C08 the question flow; C12 card-change detection + bounded forwarding;
// C13 the forge linkage; C14 the run registry + zombie firewall + the
// registration-verb tools; C15 the compaction re-home (the lease-era
// plugin dies). The seam export surface stays additive — later chunks
// extend this file, never reshape what the core suite pins.

import { randomUUID } from "node:crypto";
import fsp from "node:fs/promises";
import { join } from "node:path";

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
// C08's 15-minute window, haNotify -> the alert legs, forge -> C13's
// capability gate). The forge default is state-tolerant across the C03 ->
// C13 window: the C03 tip ships the disabled-leg shape, C13's tip the
// O5-ruled canonical surface; the reader fills missing sub-keys with the
// tip's defaults, never with a coercion.
const DEFAULT_FORWARD_CAP = 5;
const DEFAULT_QUESTION_WINDOW_MS = 900000;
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
  haNotify: boolean;
  forge: ForgeConfig;
}

// The one formatter behind every displayed ISO stamp this pipeline writes —
// the audit rows below, and (through the leaf import + re-export) the
// lease-era plugin's lock, timeouts and reap-meta sites plus board-
// context's collection stamp while that plugin lives. Stamp shape is a
// contract, so exactly one implementation moves when the rule does (cf-96
// OQ4): cf-140 C03 re-homed it here, the lease-era plugin imports the
// leaf and re-exports it for its importers until C15 deletes it, board-
// context re-points its import, and C15's deletion leaves this file the
// permanent home. The cross-plugin import is deliberate: discovery loads
// the files it scans (opencode.ai/docs/plugins, "From local files"), so
// importing a leaf function registers nothing a second time — the
// leaf-import law above.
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
// Tolerant decode (the claimOnce proven shape — the lease-era board-
// context's typeof === "number" test is the failed one): a storage or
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
  // one the lease-era board-context's typeof === "number" test got wrong
  // (a stringified round-trip read as undefined, the mark never advanced
  // on the storage-less process, symptom (a)). Missing file, malformed
  // JSON, or a wrong-shape record all answer null — never a throw: a
  // broken mark file is "no mark" here, and the once semantics re-inject
  // at most one block, which the canonical-header scan still dedupes.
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
  for (const key of ["forwardCap", "questionWindowMs"] as const) {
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
// Fire-and-forget: a broken path logs one line and resolves — an audit
// write must never fail or block the action it records.
export async function appendAudit(env: any, obj: any): Promise<void> {
  const fsx = storeFs(env);
  const line = JSON.stringify({ at: localIso(typeof env?.now === "function" ? env.now() : Date.now()), ...obj }) + "\n";
  try {
    const dir = join(String(env?.runtimeDir ?? ""), RUNTIME_DIR);
    if (typeof fsx.mkdir === "function") await fsx.mkdir(dir, { recursive: true });
    await fsx.writeFile(join(dir, EVENTS_FILE), line, { encoding: "utf8", flag: "a" });
  } catch (err: any) {
    logNote(env, `audit append failed: ${String(err?.code ?? err)}`);
  }
}

export const plugin = {
  id: "local.card-runner",
  async setup(ctx: any): Promise<void> {
    // D31: the whole body sits inside try/catch — a sync throw in setup
    // wedged an ephemeral location load in the lease-era C01 probe, and a
    // plugin load failure would poison the server's plugin group. A ctx
    // whose log itself throws still resolves: the logger wrapper catches,
    // and nothing below may let the throw escape.
    const log = (line: string): void => {
      try {
        if (typeof ctx?.log === "function") ctx.log(line);
      } catch {
        // a broken logger cannot break setup — the throw cannot escape
      }
    };
    try {
      // C03 is inert: it resolves the root, reads the config (D8: the only
      // options channel — .pipeline/config.json read at setup through the
      // seam, no module-scope fs read; C03 reserves the keys, the later
      // chunks consume them), and appends the setup audit row. It
      // registers NO hooks, NO tools, NO commands — the inert-plugin law:
      // a half-wired hook fires on hot reload into live sessions, and the
      // prompt hook is C04's, the same commit board-context dies.
      // The once-mark sweep leg waits for a state source: classifying
      // terminal/archived needs the run registry (C14), and a sweep
      // without one would be a blind no-op, so C03 does not call it.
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
      };
      await readConfig(env);
      await appendAudit(env, { ev: "setup", root });
    } catch (err: any) {
      log(`setup degraded: ${String(err?.message ?? err)}`);
    }
  },
};

// The named seams also live on the default export object (the SEAM
// CONTRACT: named exports, also reachable off the default export).
export default Object.assign(plugin, { resolveRoot, writeOnceMark, readOnceMark, sweepOnceMarks, readConfig, localIso, appendAudit });
