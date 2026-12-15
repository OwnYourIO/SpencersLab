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
// local truth, derived from the same signals: positive terminal evidence ∧
// staleness on a clean clock ∧ no newer registration (refreshAndClassify
// carries the exact conjunction and the withhold route). The two never
// branch on each other.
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
// row is the current run's, so "the row still names THIS run" is the whole
// successor check (a newer registration replaced the row's identity — the
// supersession rides the lineage fields, never a label on the occupant).
import { randomUUID } from "node:crypto";
import { join } from "node:path";
import { RUNTIME_DIR, logNote, storeFs } from "./core.ts";
import { localIso, elapsedJumpChecked, alertDeadRuns, liveChildEvidence } from "./index.ts";

const RUNS_DIR = "runs";

// The staleness half of the dead verdict. NOT a lease: a live run refreshes
// it from its own session record (the tick read). The comparison measures
// through the clock leg's jump-checked helper (the CLOCK LAW retrofit landed
// at C15).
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
  // POSITIVE terminal evidence (cf-194 C10): only a stamp that NAMES an
  // ending — a terminal `outcome`, or the record's own archived stamp. The
  // retired leg was a merely PRESENT `time.idle`: a coordinator waiting on a
  // background child is idle by definition, so idle-presence condemned live
  // runs (the D8 false-zombie class this ticket exists to kill). A timestamp
  // sitting there is activity shape, never evidence of an end. The
  // board-membership leg of the reconciler's finished conjunction is NOT
  // here — it lives in the reconciler's doctrine (the boards skill's Reconcile
  // matrix rows, which only act on cards this registry tracks); this site
  // keeps the field-evidence half. The status leg reads record.status, and
  // production records carry no documented status enum — R3 ruled
  // session.idle/session.status must never be depended on. C17's doctrine
  // rewrite ruled this site's shape: the leg stands as a host-shape
  // tolerance for hosts that happen to emit one, and it may never
  // corroborate beyond that — the Reconcile verdict rule reads terminal
  // evidence, never a status word. An unreadable record
  // answers NOT terminal — the verdict fails safe toward alive, and only
  // positive evidence plus (on a clean clock) staleness against a row no live
  // mapped child holds, or that evidence alone under a withhold, writes dead.
  if (!record || typeof record !== "object") return false;
  if (record.outcome != null) return true;
  if (record.time && typeof record.time === "object" && record.time.archived != null) return true;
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
  // The in-process view repopulates from the rows; old ended rows retire —
  // the bounded-life comparison is CLOCK-LAW routed too (C15 sweep finding
  // beyond the four-symbol map): the row's own ended status is the
  // non-timestamp corroborator, and a withheld read keeps the row (a
  // hoarded ended row costs store size, never correctness).
  try {
    const view = registryView(env);
    const rows = await listRunRows(env);
    for (const row of rows) {
      if (row.status === "ended") {
        const seen = Number(row.lastSeenAt);
        let retire = false;
        if (Number.isFinite(seen) && seen > 0) {
          const clk = await elapsedJumpChecked(env, seen, { corroborated: true });
          retire = !clk.withHeld && clk.elapsedMs > ENDED_LIFE_MS;
        }
        if (retire) {
          try {
            await storeFs(env).rm(join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, RUNS_DIR, `${safeName(row.cardId)}.json`), { force: true });
          } catch (err: any) {
            logNote(env, `ended row retirement degraded for ${row.cardId}: ${String(err?.code ?? err)}`);
          }
          continue;
        }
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

async function formPending(env: any, sessionID: string): Promise<boolean | null> {
  // The X4 discriminator (re-homed duty from C14's falsification): a run
  // parked on a pending Form is ALIVE — its session record may read idle +
  // stale, and the matrix's row 1 precedes every dead verdict. The durable
  // Form read is the truth, never a timestamp heuristic. env.sessionForms is
  // the ONE seam name the barrel setup mounts; a reader/mount name split
  // makes every verdict take the absent-degrade branch silently — the
  // false-zombie state C14 measured, re-lived by a spelling (C15 review
  // blocker). Capability-gated per the R-8 law: an absent seam answers null
  // (unknown) — the CONSERVATIVE degrade, where the dead verdict may not
  // rest on freshness/staleness alone; the positive terminal-evidence half
  // is the evidence that still carries it, and the unknown gets flagged.
  // The pending hold is never sticky: this read runs fresh on every
  // classification pass, so the hold ends the moment the Form leaves pending
  // — C10's breach-cancel (form.cancelled at >15 min) is what bounds the
  // never-answered case; a permanently-pending Form on a truly dead run
  // cannot outlive the next pass after that cancel lands.
  if (typeof env?.sessionForms !== "function") return null;
  try {
    const res = await env.sessionForms(sessionID);
    const forms = Array.isArray(res) ? res : Array.isArray(res?.data) ? res.data : Array.isArray(res?.forms) ? res.forms : [];
    return forms.some((f: any) => f?.metadata?.kind === "question" && (f?.state?.status === "pending" || f?.status === "pending"));
  } catch {
    return null; // an unreadable Form surface is absence, not an answer
  }
}

async function recordIdentityOk(env: any, row: any, record: any): Promise<boolean> {
  // C14 residual, kept: the verdict binds the record it READ to the row it
  // writes. A record naming a different id is not this run's evidence.
  const claimed = record?.sessionID ?? record?.id;
  if (typeof claimed === "string" && claimed !== "" && claimed !== String(row.sessionID ?? "")) {
    logNote(env, `registry verdict skipped for ${String(row.cardId ?? "?")}: the session record names ${claimed}, not ${String(row.sessionID ?? "?")}`);
    return false;
  }
  return true;
}

export async function refreshAndClassify(env: any): Promise<void> {
  // Background kick from setup, and from every bounded EXEC_TERMINAL trigger
  // (the pump's kickClassifyPass in the firewall leg): a transport-bound leg
  // may not stall plugin load or the event pump. CLOCK LAW (C15 retrofit,
  // the owner-ruled composition): the ONE staleness comparison measures
  // through the jump-checked helper — a detected jump/uncertain gap
  // WITHHOLDS the dead write (the helper appends the clock_jump_detected row
  // + the owner-visible report); recordTerminal's POSITIVE terminal evidence
  // is the named non-timestamp corroborator (its comment states what the
  // predicate is and where the ruled conjunction's missing leg lives), so an
  // evidence-backed reclamation PROCEEDS under a dirty clock while a
  // freshness-only claim never does. A pending Form (the X4 read) blocks the
  // verdict outright — the false-zombie class C14's falsification reproduced.
  // A live mapped child holds it outright too (the C10 leg below).
  // Unparseable stamps never satisfy staleness (C14 residual, kept).
  const rows = await listRunRows(env);
  for (const row of rows) {
    if (row.status !== "live") continue;
    const record = await getSessionSafe(env, String(row.sessionID ?? ""));
    if (record == null || typeof record !== "object") continue; // unreachable ≠ dead
    if (!(await recordIdentityOk(env, row, record))) continue;
    const updated = recordTimeUpdated(record);
    const prior = Number(row.lastSeenAt) || 0;
    let lastSeen = Math.max(prior, updated ?? prior);
    // Live-children leg (cf-194 C10): a coordinator waiting on a background
    // child is idle by definition; the helper consults the same durable child
    // map the firewall reads and a live child lifts lastSeenAt from its own
    // record — no pulse, no keepalive, no new verb.
    const kidHold = await liveChildEvidence(env, String(row.sessionID ?? ""), lastSeen);
    lastSeen = kidHold.lastSeen;
    let next = { ...row, lastSeenAt: lastSeen };
    const terminal = recordTerminal(record);
    // Corroboration for the staleness read: the record's positive terminal
    // evidence (recordTerminal — its comment carries the conjunction/
    // disjunction truth and the C17 routing) or an ACTIVE record. The active
    // leg reads record.status, which production does not document as an
    // emitted enum (R3: never depend on session.idle/session.status emission)
    // — where the host answers no status, the leg simply never corroborates
    // (absent ≠ busy, fail-safe toward the withhold), and C17's rewrite owns
    // whether it stays. A live run's protection does not rest on this leg:
    // the reclaim below is gated on `terminal` regardless of the clock.
    const active = String(record.status ?? record?.state ?? "") === "busy" || String(record.status ?? "") === "running";
    const clk = await elapsedJumpChecked(env, lastSeen, { sessionID: String(row.sessionID ?? ""), corroborated: terminal || active });
    // The asymmetry, exact: with a trustworthy clock the verdict is the C14
    // triple — POSITIVELY TERMINAL ∧ STALE ∧ no-successor — and the stale
    // half needs a parseable stamp (unparseable/NaN never satisfies a
    // staleness claim). With the arithmetic withheld (detected jump or
    // unconfirmed restart gap) the stale half cannot be measured; the
    // positive terminal evidence is evidence, not arithmetic, and reclamation
    // proceeds on it — while a freshness-only claim never fires at all (the
    // false-zombie direction the withhold exists to protect). A live mapped
    // child abstains the reclaim on either clock face.
    const stampOk = typeof lastSeen === "number" && Number.isFinite(lastSeen) && lastSeen > 0;
    const reclaimed = !kidHold.alive && (clk.withHeld ? terminal : terminal && stampOk && clk.elapsedMs > RUN_STALE_MS);
    if (reclaimed) {
      const pending = await formPending(env, String(row.sessionID ?? ""));
      if (pending === true) {
        // Row 1 precedes every dead verdict: a pending ask keeps the run
        // alive whatever the timestamps read (C14's falsification face).
        logNote(env, `dead verdict withheld for ${String(row.cardId ?? "?")}: a pending question Form corroborates a live run (idle+stale record notwithstanding)`);
      } else {
        if (pending === null) logNote(env, `dead verdict on ${String(row.cardId ?? "?")}: the Form surface is absent — the terminal conjunction alone carries it, staleness-alone never does (R-8 degrade, flagged)`);
        next = { ...next, status: "dead", deadAt: nowOf(env), at: localIso(nowOf(env)) };
        await appendRunAudit(env, { ev: "run_dead", cardId: row.cardId, sessionID: row.sessionID, setId: row.setId, formProbe: pending === null ? "absent" : "clear" });
      }
    }
    if (next.lastSeenAt !== row.lastSeenAt || next.status !== row.status) await writeRunRow(env, next);
  }
  // The dead-run alerting/forensics trigger (C15 re-home of the reaper's
  // surviving legs): rows reading dead — newly classified or already — run
  // the board/alert legs ONCE per card (the alertedAt stamp + the durable
  // row claim keep a re-run tick silent).
  await alertDeadRuns(env, await listRunRows(env));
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
