// card-runner firewall leg: the ZOMBIE FIREWALL (B2), the durable wake-
// address tracking, and the registry's event pump (cf-140 C14). The firewall
// re-keys the lease era's stop onto the RUN REGISTRY: a session writing
// through edit/write/bash while its card's row names a DIFFERENT run as the
// current occupant (or a dead verdict sits on its own row) is a zombie — its
// successor already owns the tree, and its writes would land in that
// successor's work.
//
// The storm class is DESIGNED OUT (RV §2b.5): the stop state is a registry
// READ verdict, not an accumulated marker — every blocked call re-throws the
// SAME single literal, and the pin (the row's stoppedSets entry + the one
// firewall_stop audit line) lands at most ONCE per supersession event, keyed
// (cardId, blockedSetId), through the globalThis view + the row itself.
// Nothing re-fires it because there is nothing to beat. Read-side tools are
// never blocked (the proven set below).
//
// The throw IS the signal on the shipping hosts: the after-hook never runs
// for a before-blocked call (the v2.1.4 fact), so the stop text reaching the
// model is the whole notification — the resume posture rides inside it.
//
// The compaction wedge listener lives in the compaction leg (its body, the
// C15 re-home); this pump routes session.compaction.failed to it — record-
// only, the repeat IS the wedge signal (the relaunch decision stays the
// coord's doctrine).
import { randomUUID } from "node:crypto";
import { join } from "node:path";
import { RUNTIME_DIR, logNote, storeFs } from "./core.ts";
import { appendRunAudit, elapsedJumpChecked, getSessionSafe, localIso, listRunRows, nowOf, readRowSync, recordTerminal, recordTimeUpdated, registryView, refreshAndClassify, RUN_STALE_MS, safeName, writeRunRow, recordCompactionFailure } from "./index.ts";

const TRACKED_DIR = "tracked";
const CHILDREN_DIR = "children";

// The proven guarded set (the lease era's own list — the class it stops is
// the class writes to a successor's tree happen through).
export const GUARDED_TOOLS = ["edit", "write", "bash"];
// The wake roster, named WAKE_AGENTS (the C15 parity naming — the same word
// the whole doctrine, the suites and r5's parity arm cite; the interim
// alias C14 shipped for is retired with this change). The boards skill's
// Reconcile loop is the contract home: every non-empty release wakes these
// agents' tracked sessions, outcome-blind.
export const WAKE_AGENTS = ["agent-card-reconcile"];
// The single stop literal (the suites pin its two substrings; j3's plugin
// leg greps it; C17 normalizes the doctrine copies to this exact text).
export const RUN_SUPERSEDED_STOP =
  "RUN SUPERSEDED — stop the step: no commit, no card move; ask the user exactly once whether to continue anyway — the sanctioned question is: may I continue anyway? — a later user continuation prompt is the owner's answer and a continuation carrying no answer is silence; on yes, re-register under this card with a fresh setId and record the takeover on the row and in the run's STATE alongside the claim record; on no or silence, take the blocked/abandoned exit; NEVER a silent resume, NEVER a second question";

async function writeTwin(env: any, dir: string, target: string, value: any): Promise<void> {
  const fsx = storeFs(env);
  const tmp = `${target}.${randomUUID()}.tmp`;
  try {
    await fsx.mkdir(dir, { recursive: true });
    await fsx.writeFile(tmp, JSON.stringify(value, null, 2));
    await fsx.rename(tmp, target);
  } catch (err: any) {
    try {
      await fsx.rm(tmp, { force: true });
    } catch {
      // a tmp that never landed needs no cleanup
    }
    logNote(env, `registry twin write degraded: ${String(err?.message ?? err)}`);
  }
}

async function trackWakeAddress(env: any, sessionID: string, agent: string): Promise<void> {
  // Both legs or nothing (the marker alone is a renamed session, the
  // roster alone is any coord-shaped agent): the durable row is the
  // cross-process answer to "who do releases wake", so the tracking
  // survives a restart and serves both server processes.
  const dir = join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, TRACKED_DIR);
  await writeTwin(env, dir, join(dir, `${safeName(sessionID)}.json`), { sessionID, agent, at: localIso(nowOf(env)) });
}

export async function wakeOnRelease(env: any, cardId: string, outcome: string): Promise<void> {
  // The release wake (the W1/X5 contract, re-homed verbatim): outcome-
  // blind, self-healing. A wake that cannot be addressed costs only the
  // wake; the miss lands exactly one fail-loud line and the hourly tick
  // recovers. This roster is the wake's only home — the lease-era
  // plugin's parallel wake died with its file — and each wake is
  // idempotent through the tracked-session lookup, so a re-walk that
  // finds nothing is the accepted no-op.
  const what = `card=${cardId} outcome=${outcome}`;
  const fsx = storeFs(env);
  const dir = join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, TRACKED_DIR);
  let addresses: any[] = [];
  try {
    const entries = await fsx.readdir(dir);
    for (const name of entries) {
      const file = String(name);
      if (!file.endsWith(".json")) continue;
      try {
        const rec = JSON.parse(await fsx.readFile(join(dir, file), "utf8"));
        if (rec && typeof rec.sessionID === "string" && rec.sessionID && WAKE_AGENTS.includes(String(rec.agent ?? ""))) addresses.push(rec);
      } catch {
        // a torn track row addresses nobody (frozen state, not an input)
      }
    }
  } catch {
    addresses = []; // a missing dir is the un-tracked root (the designed miss)
  }
  if (addresses.length === 0) {
    logNote(env, `release wake skipped (${what}): no tracked wake session — the hourly tick self-heals`);
    return;
  }
  if (typeof env?.sessionPrompt !== "function") {
    logNote(env, `release wake undeliverable (${what}): ${addresses.map((a: any) => a.sessionID).join(",")} tracked but this host exposes no session-prompt seam — the hourly tick self-heals`);
    return;
  }
  for (const a of addresses) {
    try {
      await env.sessionPrompt({
        sessionID: a.sessionID,
        text: `card-runner: a run was released (${what}). Check for the next pickable card and spawn a coord session if one is eligible (boards skill, Reconcile loop) — if there is another process, might as well check and start it up.`,
      });
    } catch (err: any) {
      logNote(env, `release wake failed (${what}): prompt to ${a.sessionID}: ${String(err?.message ?? err)} — the hourly tick self-heals`);
    }
  }
}

async function readChildTwin(env: any, sessionID: string): Promise<{ parentID: string; cardId: string } | null> {
  // The pump's durable child row (children/<session>.json): parentID plus the
  // parent's row mapping at write time. Absent/unreadable answers null — an
  // unmapped session binds nothing, which is the fail-open direction the
  // never-throw law requires (a bad read must not stop normal work).
  try {
    const raw = await storeFs(env).readFile(join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, CHILDREN_DIR, `${safeName(sessionID)}.json`), "utf8");
    const parsed = JSON.parse(raw);
    const parentID = String(parsed?.parentID ?? "");
    if (parentID === "" || parentID === sessionID) return null;
    return { parentID, cardId: String(parsed?.cardId ?? "") };
  } catch {
    return null;
  }
}

export async function listMappedChildIDs(env: any, parentID: string): Promise<string[]> {
  // The reverse read of the same durable child map, for the classification
  // pass's live-children leg: which sessions the pump mapped UNDER this
  // parent. Never throws — a missing dir or a torn twin maps nobody, the same
  // fail-open direction as readChildTwin (unknown, never death).
  if (parentID === "") return [];
  const dir = join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, CHILDREN_DIR);
  let names: string[] = [];
  try {
    names = await storeFs(env).readdir(dir);
  } catch {
    return [];
  }
  const out: string[] = [];
  for (const name of names) {
    const file = String(name);
    if (!file.endsWith(".json")) continue;
    try {
      const parsed = JSON.parse(await storeFs(env).readFile(join(dir, file), "utf8"));
      const childID = String(parsed?.sessionID ?? "");
      if (childID !== "" && childID !== parentID && String(parsed?.parentID ?? "") === parentID) out.push(childID);
    } catch {
      // a torn twin maps nobody
    }
  }
  return out;
}

export async function liveChildEvidence(env: any, holderID: string, lastSeen: number): Promise<{ alive: boolean; lastSeen: number }> {
  // cf-194 C10's live-children leg, reading the child layout this leg owns.
  // A mapped child whose own session record is non-terminal — or terminal
  // with a stamp this pass's clock calls fresh — is a parent waiting on
  // working children: ALIVE, whatever the parent's own idle record reads.
  // The child's record read is itself the non-timestamp corroborator for the
  // fresh rung, so a withheld clock simply answers "not fresh". Absence reads
  // unknown (no evidence either way). Record-derived end to end: no pulse.
  let out = { alive: false, lastSeen };
  for (const childID of await listMappedChildIDs(env, holderID)) {
    const kid = await getSessionSafe(env, childID);
    if (kid == null || typeof kid !== "object") continue;
    const kidSeen = recordTimeUpdated(kid);
    let holds = !recordTerminal(kid);
    if (!holds && kidSeen != null) {
      const kclk = await elapsedJumpChecked(env, kidSeen, { sessionID: childID, corroborated: true });
      holds = !kclk.withHeld && kclk.elapsedMs <= RUN_STALE_MS;
    }
    if (!holds) continue;
    out = { alive: true, lastSeen: kidSeen != null && kidSeen > out.lastSeen ? kidSeen : out.lastSeen };
  }
  return out;
}

export function makeFirewallGuard(env: any): (event: any) => Promise<void> {
  return async (event: any) => {
    try {
      const tool = String(event?.tool ?? "");
      if (!GUARDED_TOOLS.includes(tool)) return;
      const sessionID = String(event?.sessionID ?? event?.context?.sessionID ?? "");
      if (sessionID === "") return;
      const view = registryView(env);
      const own = view.sets.get(sessionID)?.setId ?? "";
      const heldCard = view.sets.get(sessionID)?.cardId ?? "";
      // G1 (owner ruling 2026-11-29): a mapped child inherits its root's
      // verdict, the way the lease era's root-resolution guard did. Without this
      // leg a subagent of a superseded run still writes into that run's tree.
      // Consulted only when the session binds nothing directly, so a live run's
      // own writes never pay the read.
      let rootID = sessionID;
      let cardHint = heldCard;
      if (own === "" && heldCard === "") {
        const twin = await readChildTwin(env, sessionID);
        if (twin) {
          rootID = twin.parentID;
          cardHint = twin.cardId;
        }
      }
      for (const row of await listRunRows(env)) {
        const current = String(row.sessionID ?? "");
        const bound = current === rootID || String(row.supersededSessionID ?? "") === rootID || (cardHint !== "" && cardHint === row.cardId);
        if (!bound) continue;
        if (row.status === "ended") continue;
        // The verdict keys on IDENTITY, not on a label (repair round,
        // MAJOR-1): the row names the CURRENT occupant with a live status,
        // so any OTHER session bound to it — by the in-process map, by a
        // lineage field naming it as displaced, or on the card it still
        // claims — is a superseded generation and blocked. "dead" blocks
        // even its own occupant (the record-derived verdict is the
        // firewall's local truth; the re-claim the stop text sanctions is
        // the fresh-identity exit); a released row blocks nobody.
        // Mapped-child inheritance is additionally gated on the row's own
        // positive dead evidence (cf-194 C10): a child inherits a CURRENT
        // occupant's dead verdict through deadAt, the stamp the
        // classification pass writes and the only writer of dead — so what
        // flows to the child is always a positively-evidenced verdict, never
        // a bare label. The identity branch and the occupant's own verdict
        // keep their exact strength.
        const zombie = current === rootID ? row.status === "dead" && (rootID === sessionID || row.deadAt != null) : true;
        if (!zombie) continue;
        const blockedSetId = own !== "" ? own : current === rootID ? String(row.setId ?? "") : String(row.supersededSetId ?? row.setId ?? "");
        const key = `${row.cardId}\u0000${blockedSetId}`;
        if (!view.stopped.has(key) && !(Array.isArray(row.stoppedSets) && row.stoppedSets.includes(blockedSetId))) {
          view.stopped.add(key);
          await writeRunRow(env, { ...row, stoppedSets: [...(Array.isArray(row.stoppedSets) ? row.stoppedSets : []), blockedSetId], firewallStopAt: nowOf(env), at: localIso(nowOf(env)) });
          await appendRunAudit(env, { ev: "firewall_stop", cardId: row.cardId, sessionID, ...(rootID !== sessionID ? { boundRoot: rootID } : {}), blockedSetId });
        }
        throw new Error(RUN_SUPERSEDED_STOP);
      }
    } catch (err: any) {
      if (err instanceof Error && err.message === RUN_SUPERSEDED_STOP) throw err;
      logNote(env, `firewall leg failed open: ${String(err?.message ?? err)}`);
    }
  };
}

const CREATED_EVENTS = ["session.created", "session.updated"];
const EXEC_TERMINAL = ["session.execution.succeeded", "session.execution.failed", "session.execution.interrupted"];

// The MAJOR-C re-trigger (owner ruling 2026-11-28 "yes"): a terminal event
// re-runs the classification pass here, so a withheld or not-yet-stale verdict
// no longer waits for the next plugin load. Bounded deliberately:
//   - COALESCE, not a queue: one pass runs per env at a time; events arriving
//     mid-pass set a single trailing re-run. The pass re-derives the whole
//     store, so N events cost at most running+1 passes, never N.
//   - the same event id never starts a second pass: #56290's fan-out
//     re-delivers one event to every subscription in the process, so ids are
//     claimed in a process-scoped FIFO set (the question leg's
//     formCreatedClaims precedent, bound 4096). The claim bounds TRIGGERS
//     only — the pass is idempotent and the alert legs keep their durable
//     per-card claim (row alertedAt + the timeouts.jsonl line), so the second
//     server process converges without double-alerting.
//   - no timer: the trailing re-run is a promise continuation on the running
//     pass, not a schedule — the ticket's state stays filesystem/derivation,
//     never daemons, on a host already running two servers.
//   - clock-law bound: this only re-runs refreshAndClassify; every staleness
//     read still measures through the jump-checked helper, so a withheld
//     verdict withholds again on every pass, whatever triggered it.
// Synchronous, never throws (the pump must not await transport-bound work
// inline — #55318); a failed pass lands one log line and the next kick
// retries. Per-env state is a WeakMap (the clock leg's pattern): locations
// pump, and coalesce, independently.
type KickState = { running: boolean; rerun: boolean };
const kickStates = new WeakMap<object, KickState>();
const kickClaims: Set<string> = ((globalThis as Record<string, any>).__cardRunnerKickClaims ??= new Set());

export function kickClassifyPass(env: any, eventId?: unknown): void {
  try {
    const cacheable = env !== null && (typeof env === "object" || typeof env === "function");
    if (!cacheable) return; // no per-env state to coalesce on: the next real kick covers the store
    if (typeof eventId === "string" && eventId !== "") {
      const key = `${env.runtimeDir ?? ""}\u0000${eventId}`;
      if (kickClaims.has(key)) return; // the same delivery, kicked once (fan-out guard)
      kickClaims.add(key);
      if (kickClaims.size > 4096) {
        const oldest = kickClaims.values().next().value;
        if (oldest !== undefined) kickClaims.delete(oldest);
      }
    }
    const state: KickState = kickStates.get(env) ?? { running: false, rerun: false };
    kickStates.set(env, state);
    if (state.running) {
      state.rerun = true; // the trailing pass covers this event and any after it
      return;
    }
    state.running = true;
    void (async () => {
      for (;;) {
        try {
          await refreshAndClassify(env);
        } catch (err: any) {
          logNote(env, `kicked classify pass failed: ${String(err?.message ?? err)}`);
        }
        if (!state.rerun) break;
        state.rerun = false;
      }
      state.running = false;
    })();
  } catch (err: any) {
    logNote(env, `classify kick failed: ${String(err?.message ?? err)}`);
  }
}

export async function handleEvent(env: any, event: any): Promise<void> {
  // The registry's event pump (the R-2 legs, consume-once via globalThis
  // map + durable files — never a process-scoped store binding). Shapeless
  // records track nothing and never throw (the compat twin can deliver any
  // of these envelopes; the durable reads stay the truth).
  try {
    const type = String(event?.type ?? "");
    if (!type) return;
    // Dual read (the proven lease-era law): the durable V2 envelope nests
    // under data, the compat twin may deliver it flat or under properties,
    // and the session payload may nest under info on some emitters.
    const data: any = event?.data ?? event?.properties ?? event;
    const rec: any = data?.info ?? data;
    const sessionID = String(rec?.sessionID ?? rec?.id ?? "");
    const parentID = String(rec?.parentID ?? data?.parentID ?? "");

    if (type === "session.compaction.failed") {
      // The wedge listener (X4 re-home, verbatim contract): record-only,
      // no dedupe — the repeat IS the #56784 wedge signal. A shapeless
      // event records nothing (the hook's silent-degrade precedent).
      if (sessionID === "") return;
      await recordCompactionFailure(env, rec, sessionID);
      return;
    }

    if (CREATED_EVENTS.includes(type)) {
      const agent = String(rec?.agent ?? data?.agent ?? "");
      const meta: any = rec?.metadata ?? data?.metadata;
      if (sessionID !== "" && WAKE_AGENTS.includes(agent) && meta && typeof meta === "object" && meta.pipelineDispatcher === true) {
        await trackWakeAddress(env, sessionID, agent);
      }
      if (sessionID !== "" && parentID !== "") {
        // The child map — the durable kv row's filesystem twin, restart-
        // resume scanned, consume-once across instances (the existing file
        // is the claim: a re-delivery rewrites nothing).
        const dir = join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, CHILDREN_DIR);
        const target = join(dir, `${safeName(sessionID)}.json`);
        try {
          await storeFs(env).readFile(target, "utf8");
          return; // the claim already landed (this or the other process)
        } catch {
          // no claim yet — write it
        }
        const parentRow = await readRowSync(env, parentID);
        const rows = parentRow ? null : await listRunRows(env);
        const mapped = parentRow ?? (rows ?? []).find((r: any) => r.sessionID === parentID && r.status !== "ended") ?? null;
        const child = { sessionID, parentID, cardId: mapped?.cardId ?? null, setId: mapped?.setId ?? null, at: localIso(nowOf(env)) };
        await writeTwin(env, dir, target, child);
        await appendRunAudit(env, { ev: "child_mapped", sessionID, parentID, cardId: child.cardId, setId: child.setId });
      }
      return;
    }

    if (EXEC_TERMINAL.includes(type)) {
      // Status candidate, record-only for the VERDICT itself (the B.9 law: a
      // turn end is not an iteration end — the dead verdict stays the
      // classification pass's triple). Since the MAJOR-C ruling this leg also
      // KICKS that pass (bounded, coalesced, clock-law bound — see
      // kickClassifyPass), so the join this row names is acted on within the
      // same load instead of waiting for the next one.
      if (sessionID === "") return;
      const rows = await listRunRows(env);
      const row = rows.find((r: any) => r.sessionID === sessionID && r.status === "live");
      await appendRunAudit(env, { ev: "exec_terminal", sessionID, kind: type, cardId: row?.cardId ?? null, setId: row?.setId ?? null });
      kickClassifyPass(env, event?.id ?? event?.messageID);
    }
  } catch (err: any) {
    logNote(env, `registry event failed for ${String(event?.type ?? "?")}: ${String(err?.message ?? err)}`);
  }
}
