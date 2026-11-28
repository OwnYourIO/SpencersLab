// card-runner registry-store leg: the durable per-card RUN REGISTRY rows
// (.pipeline/runs at the canonical root), the one-time cutover seed from the
// lease-era holder rows, the restart-resume scan, and the tick-side session-
// record refresh + dead classification (cf-140 C14). The registry answers
// "which session runs which card" on the filesystem — visible to both server
// processes, surviving restarts — because the in-process view is a cache the
// restart empties (the lesson the lease era paid for).
//
// The verdict split (C14): the AGENT (the reconciler's doctrine, matrix
// rows) decides board actions — alerts, card moves, spawns; the PLUGIN
// decides write-guards. This leg's dead classification is the firewall's
// local truth, derived from the same signals: terminal record FIELDS ∧
// staleness ∧ no newer registration. The two never branch on each other.
//
// Liveness is derived from session records — this leg holds no pulse of any
// kind, no throttle, no idle-age criminalization; "idle = dead" is the
// doctrine the pivot exists to kill. The dead verdict is the TRIPLE, not a
// single clock subtraction, and an unreachable record never classifies
// anything (absence is unknown, never death — a question-paused run stays
// alive by this rule).
//
// Ruling A (2026-11-27): in-place re-grounding spawns no successor, so
// successorOf/successorSessionID are LINEAGE ONLY — the forward path never
// consumes them and nothing here writes a delivery target. The no-successor
// half of the dead triple is a legacy guard: one row per card means a taken
// card already reads superseded, so "still the same run" is the whole check.
import { randomUUID } from "node:crypto";
import { join } from "node:path";
import { RUNTIME_DIR, logNote, storeFs } from "./core.ts";
import { localIso } from "./index.ts";

const RUNS_DIR = "runs";

// The staleness half of the dead verdict. NOT a lease: a live run refreshes
// it from its own session record (the tick read). C15 routes this ONE
// elapsed comparison through its jump-checked helper (the clock law binds
// this leg retroactively — keep it identifiable at this name).
export const RUN_STALE_MS = 2 * 3600000;
// Ended rows outlive their release only briefly: the store must not hoard
// (the timeouts-hoard lesson — bounded life, membership-driven retirement).
const ENDED_LIFE_MS = 24 * 3600000;

// The in-process view, per canonical root (the globalThis pattern question's
// claims map proved): instances are per-location but every location of one
// repo canonicalises to one root; keyed by root so a two-repo host scopes
// correctly. The disk row stays the truth; this map is the cache.
type RunView = { sets: Map<string, { cardId: string; setId: string }>; stopped: Set<string> };
export function registryView(env: any): RunView {
  const store: Record<string, RunView> = ((globalThis as Record<string, any>).__cardRunnerRegistryViews ??= {});
  const key = `${env?.runtimeDir ?? ""}`;
  return (store[key] ??= { sets: new Map(), stopped: new Set() });
}

export function nowOf(env: any): number {
  return typeof env?.now === "function" ? env.now() : Date.now();
}

export function safeName(cardId: string): string {
  return cardId.replace(/[^A-Za-z0-9._-]/g, "_");
}

export async function getSessionSafe(env: any, sessionID: string): Promise<any> {
  if (typeof env?.getSession !== "function") return undefined;
  try {
    return await env.getSession(sessionID);
  } catch {
    return undefined; // a throwing lookup reads as unreachable (never death)
  }
}

export async function readRowSync(env: any, cardId: string): Promise<any> {
  // Tolerant decode is the whole contract: a torn/corrupt row is NO row,
  // never a throw and never a delete (the next claim rewrites the slot
  // anyway; a guess-based delete would eat a concurrent registration).
  const target = join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, RUNS_DIR, `${safeName(cardId)}.json`);
  return storeFs(env)
    .readFile(target, "utf8")
    .then((raw: string) => {
      try {
        const parsed = JSON.parse(raw);
        return parsed && typeof parsed === "object" && !Array.isArray(parsed) && typeof parsed.cardId === "string" ? parsed : null;
      } catch {
        return null;
      }
    })
    .catch(() => null);
}

export async function listRunRows(env: any): Promise<any[]> {
  const fsx = storeFs(env);
  const dir = join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, RUNS_DIR);
  let entries: string[] = [];
  try {
    entries = await fsx.readdir(dir);
  } catch {
    return []; // a missing dir is the empty registry (the normal pre-claim state)
  }
  const rows: any[] = [];
  for (const name of entries) {
    const file = String(name);
    if (!file.endsWith(".json")) continue;
    const row = await readRowSync(env, file.slice(0, -5));
    if (row) rows.push(row);
  }
  return rows;
}

export async function writeRunRow(env: any, row: any): Promise<boolean> {
  // tmp+rename atomic (the C03 discipline the restart property rests on:
  // readers in the other process never observe half a row). A failed write
  // leaves the prior row and no .tmp; the boolean is for callers that must
  // not pretend a refused write landed.
  const fsx = storeFs(env);
  const dir = join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, RUNS_DIR);
  const target = join(dir, `${safeName(String(row?.cardId ?? ""))}.json`);
  const tmp = `${target}.${randomUUID()}.tmp`;
  try {
    await fsx.mkdir(dir, { recursive: true });
    await fsx.writeFile(tmp, JSON.stringify(row, null, 2));
    await fsx.rename(tmp, target);
    return true;
  } catch (err: any) {
    try {
      await fsx.rm(tmp, { force: true });
    } catch {
      // a tmp that never landed needs no cleanup
    }
    logNote(env, `run row write degraded for ${row?.cardId ?? "?"}: ${String(err?.message ?? err)}`);
    return false;
  }
}

export async function appendRunAudit(env: any, obj: any): Promise<void> {
  try {
    const fsx = storeFs(env);
    const target =
      typeof env?.eventsPath === "string" && env.eventsPath !== ""
        ? env.eventsPath
        : join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, "events.log");
    const line = JSON.stringify({ at: localIso(nowOf(env)), ...obj }) + "\n";
    try {
      await fsx.mkdir(join(String(env?.runtimeDir ?? ""), RUNTIME_DIR), { recursive: true });
    } catch {
      // the append below carries its own failure line
    }
    await fsx.writeFile(target, line, { encoding: "utf8", flag: "a" });
  } catch (err: any) {
    logNote(env, `registry audit append failed: ${String(err?.code ?? err)}`);
  }
}

export function recordTimeUpdated(record: any): number | null {
  const raw = record?.time?.updated ?? record?.time?.idle;
  if (typeof raw === "number" && Number.isFinite(raw)) return raw;
  if (typeof raw === "string" && raw !== "") {
    const n = Date.parse(raw);
    if (Number.isFinite(n)) return n;
  }
  return null;
}

export function recordTerminal(record: any): boolean {
  // Field-PRESENCE conjunction (the clock law's non-timestamp half): a
  // terminal outcome stamp, an idle timestamp, or the record's own terminal
  // status answer it. An unreadable status answers NOT terminal — the verdict
  // fails safe toward alive; only the conjunction with staleness + no newer
  // registration ever writes dead.
  if (!record || typeof record !== "object") return false;
  if (record.outcome != null) return true;
  if (record.time && typeof record.time === "object" && record.time.idle != null) return true;
  return record.status === "idle" || record.status === "finished";
}

async function seedOneCard(env: any, holder: any, now: number): Promise<void> {
  const cardId = String(holder.cardId);
  const existing = await readRowSync(env, cardId);
  if (existing) return; // a row already present WINS (idempotence: the seed never clobbers)
  const registeredAt = typeof holder.claimedAt === "number" && Number.isFinite(holder.claimedAt) ? holder.claimedAt : now;
  const lastSeenAt = typeof holder.heartbeatAt === "number" && Number.isFinite(holder.heartbeatAt) ? holder.heartbeatAt : registeredAt;
  const row = {
    cardId,
    cardNumber: typeof holder.cardNumber === "number" ? holder.cardNumber : null,
    slug: "",
    sessionID: String(holder.sessionID),
    location: "",
    setId: typeof holder.setId === "string" && holder.setId ? holder.setId : randomUUID(),
    registeredAt,
    lastSeenAt,
    status: "live",
    seeded: "locks", // the cutover provenance token (the q6-4/g9 window anchor beside the read above)
    at: localIso(now),
  };
  if (await writeRunRow(env, row)) {
    await appendRunAudit(env, { ev: "seeded", cardId, sessionID: row.sessionID, setId: row.setId });
  }
}

// The cutover seed: the ONLY sanctioned reader of the lease-era holder
// rows. It runs at EVERY setup and stays cheap because a row already
// present wins — idempotence by content, not by a once-flag a restart would
// wipe. The holder files are left as frozen forensics: this leg reads them,
// never deletes them (the plugin owns .pipeline/, and history outlives the
// mechanism; the C15 deletion chunk does not touch them either).
export async function cutoverSeedFromLocks(env: any): Promise<void> {
  try {
    const fsx = storeFs(env);
    const dir = String(env?.locksDir ?? join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, "locks"));
    const now = nowOf(env);
    let entries: string[] = [];
    try {
      entries = await fsx.readdir(dir);
    } catch {
      return; // no lease-era store: the seed is the no-op it always re-runs into
    }
    const seenCards = new Set<string>();
    for (const name of entries) {
      const file = String(name);
      if (!file.endsWith(".json")) continue;
      let parsed: any;
      try {
        parsed = JSON.parse(await fsx.readFile(join(dir, file), "utf8"));
      } catch {
        continue; // a malformed holder file seeds nothing (frozen state, not input)
      }
      const holders = Array.isArray(parsed?.holders) ? parsed.holders : [];
      for (const holder of holders) {
        const cardId = typeof holder?.cardId === "string" ? holder.cardId : "";
        const sessionID = typeof holder?.sessionID === "string" ? holder.sessionID : "";
        if (cardId === "" || sessionID === "" || seenCards.has(cardId)) continue;
        seenCards.add(cardId); // ONE row per card: the first holder seeds, co-tenants ride the audit
        await seedOneCard(env, holder, now);
      }
    }
  } catch (err: any) {
    logNote(env, `cutover seed degraded: ${String(err?.message ?? err)}`);
  }
}

export async function scanRegistry(env: any): Promise<void> {
  // The restart-resume rebuild (B3's property), SYNCHRONOUS at setup: the
  // suites (and the next claim) read the store the instant setup returns.
  // The in-process view repopulates from the rows; old ended rows retire.
  try {
    const view = registryView(env);
    const now = nowOf(env);
    const rows = await listRunRows(env);
    for (const row of rows) {
      if (row.status === "ended" && now - (Number(row.lastSeenAt) || now) > ENDED_LIFE_MS) {
        try {
          await storeFs(env).rm(join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, RUNS_DIR, `${safeName(row.cardId)}.json`), { force: true });
        } catch (err: any) {
          logNote(env, `ended row retirement degraded for ${row.cardId}: ${String(err?.code ?? err)}`);
        }
        continue;
      }
      if (row.status !== "ended" && typeof row.sessionID === "string" && row.sessionID) {
        view.sets.set(row.sessionID, { cardId: row.cardId, setId: String(row.setId ?? "") });
        for (const stopped of Array.isArray(row.stoppedSets) ? row.stoppedSets : []) view.stopped.add(`${row.cardId}\u0000${stopped}`);
      }
    }
  } catch (err: any) {
    logNote(env, `registry scan degraded: ${String(err?.message ?? err)}`);
  }
}

export async function refreshAndClassify(env: any): Promise<void> {
  // The tick-side session-record read (kicked in the background at setup —
  // transport-bound work may not stall plugin load): lastSeenAt is REFRESHED
  // from record timestamps, never from pulses. The dead verdict is the
  // triple: terminal record fields ∧ staleness past RUN_STALE_MS ∧ no newer
  // registration (one row per card: a taken card already reads superseded,
  // so "the row is still this run" is the successor check — legacy-scoped
  // under ruling A, in-place re-grounding creates no new successors).
  const rows = await listRunRows(env);
  for (const row of rows) {
    if (row.status !== "live") continue;
    const record = await getSessionSafe(env, String(row.sessionID ?? ""));
    if (record == null || typeof record !== "object") continue; // unreachable ≠ dead
    const updated = recordTimeUpdated(record);
    const prior = Number(row.lastSeenAt) || 0;
    const lastSeen = Math.max(prior, updated ?? prior);
    let next = { ...row, lastSeenAt: lastSeen };
    if (recordTerminal(record) && nowOf(env) - lastSeen > RUN_STALE_MS) {
      next = { ...next, status: "dead", deadAt: nowOf(env), at: localIso(nowOf(env)) };
      await appendRunAudit(env, { ev: "run_dead", cardId: row.cardId, sessionID: row.sessionID, setId: row.setId });
    }
    if (next.lastSeenAt !== row.lastSeenAt || next.status !== row.status) await writeRunRow(env, next);
  }
  await resolveRunFolders(env);
}

async function resolveRunFolders(env: any): Promise<void> {
  // planFolder resolves LAZILY here (the join contract): the slug convention
  // names the run's feature folder under the run's own checkout — one
  // readdir per leg, never a plans-tree-wide scan (the P2 rule). A row
  // without a slug or without a readable tree simply gains no field.
  const fsx = storeFs(env);
  const rows = await listRunRows(env);
  for (const row of rows) {
    if (row.planFolder || typeof row.slug !== "string" || row.slug === "") continue;
    const base = join(String(row.location || env?.runtimeDir || ""), ".agents", "plans");
    try {
      const years = await fsx.readdir(base);
      let found = "";
      for (const year of years) {
        try {
          const dirs = await fsx.readdir(join(base, String(year)));
          const hit = dirs.find((d: string) => d.endsWith(row.slug));
          if (hit) {
            found = join(base, String(year), String(hit));
            break;
          }
        } catch {
          // not a directory / unreadable year: keep walking
        }
      }
      if (found) await writeRunRow(env, { ...row, planFolder: found, dumpFile: "CARD.yaml" });
    } catch {
      // no plans tree at this location: the folder stays unresolved
    }
  }
}
