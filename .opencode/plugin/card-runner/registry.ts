// card-runner registry leg: the pipeline_* verb specs and their action dispatch,
// the three registration verbs (cf-140 C14), the re-point engine (AD-351 C01 —
// the reconcile verb's session-override write), the join the question and
// forwarding legs share, and the agentPublishedHashes publisher. The reconcile
// verb's own legs (the cf-164 C01 session-state read and the C02/C03 write
// actions) live in reconcile.ts; this leg reaches that dispatcher through the
// barrel.
// Tool NAMES are kept: a rename would re-pin permission rows, skill
// call strings, and agent bodies for zero functional gain (the minimize-blast-
// radius ruling). The contract carries no lease vocabulary by design — one row
// per card, newest registration wins, posture "register / inform / retire /
// read".
//
// One card per session is checked against the registry AND the in-process
// view because a restart empties the cache and a disk-only check would
// admit a second claim the row already denies (and vice versa). A live
// foreign holder of the same card answers already_registered NAMING the
// holder — informative, not a refusal class the doctrine escalates: the
// row records the newest registration regardless (the re-point law —
// refusing the write would leave the registry answering "which session
// runs this card" with stale data, the split-brain class this ticket
// hunts), and the card-level ownership test stays the board's **Executing**
// membership. The retired vocabulary must not come back: the suite's g10
// negative greps bind every file in the set, comments included.
import { randomUUID } from "node:crypto";
import { logNote } from "./core.ts";
import { appendRunAudit, getSessionSafe, listRunRows, localIso, nowOf, readRowSync, reconcileAction, registryView, wakeOnRelease, writeRunRow } from "./index.ts";

// The release vocabulary is kept verbatim (the pre-written arms pin all
// three); "handoff" is DEPRECATED per ruling A — accepted and audited for
// pre-ruling callers, never produced by new runs (in-place re-grounding
// keeps the card and the row).
export const RUN_RELEASE_OUTCOMES = ["done", "abandoned", "handoff"];
// The published-hash backstop bound (the classifier consumes; FIFO so an old
// generation can only age out, never crowd a fresh one).
const PUBLISHED_CAP = 8;

export function callingSession(context: any): string {
  // Both host shapes: the documented tool context carries { session: { id } };
  // the lease era read a flat sessionID — the tolerant pair costs nothing
  // and a miss fails closed to invalid_input, never to acting as someone else.
  const id = context?.session?.id ?? context?.sessionID;
  return typeof id === "string" ? id : "";
}

async function heldCardOf(env: any, sessionID: string): Promise<string> {
  // The one-card-per-session source: the in-process view first, CONFIRMED
  // against a disk row naming the session as a non-ended holder — a map hit
  // the registry does not confirm is the displaced-session state (MAJOR-2's
  // self-heal belt), so it is dropped, never enforced. The disk rows behind
  // it carry the cross-process truth the restart rebuild repopulates.
  const view = registryView(env);
  const mapped = view.sets.get(sessionID)?.cardId ?? "";
  if (mapped !== "") {
    const row = await readRowSync(env, mapped);
    if (row && row.sessionID === sessionID && row.status !== "ended") return mapped;
    view.sets.delete(sessionID);
  }
  const rows = await listRunRows(env);
  const row = rows.find((r: any) => r.sessionID === sessionID && r.status !== "ended");
  return row ? String(row.cardId) : "";
}

async function buildNextRow(env: any, row: any, displaced: boolean, sessionID: string, now: number, cardId: string): Promise<Record<string, any>> {
  // The row ALWAYS states the CURRENT occupant truthfully (repair round,
  // MAJOR-1): status "live" is the running generation's label, whatever it
  // displaced — the tick refreshes it, pipeline_status reports it, and the
  // next claimant's informative answer keys on it. Supersession is NOT a
  // label on the occupant; it is expressed by the lineage fields naming the
  // DISPLACED party (the firewall's verdict keys on identity against these,
  // never on a status word), and it is audited as its own row. A predecessor
  // that already ENDED (own re-claim after release, or a re-pick over a
  // retired run) displaced nothing: the row lands clean, no lineage.
  return {
    cardId,
    cardNumber: typeof row?.cardNumber === "number" ? row.cardNumber : null,
    slug: typeof row?.slug === "string" ? row.slug : "",
    sessionID,
    location: (await getSessionSafe(env, sessionID))?.location?.directory ?? String(env?.runtimeDir ?? ""),
    setId: randomUUID(),
    registeredAt: now,
    lastSeenAt: now,
    status: "live",
    at: localIso(now),
    ...(displaced
      ? {
          // Forensics only (ruling A): the forward path never consumes
          // these; no delivery target is ever derived from the row. The
          // successor pointer was dropped at the repair round — on a row
          // that names the occupant it is self-referential, and "who was
          // displaced" is the fact worth keeping.
          supersededSessionID: String(row.sessionID ?? ""),
          supersededSetId: String(row.setId ?? ""),
          supersededAt: now,
          ...(typeof row.seeded === "string" ? { seeded: row.seeded } : {}),
        }
      : {}),
  };
}

export async function claimRun(env: any, args: any, context: any): Promise<any> {
  const cardId = typeof args?.cardId === "string" && args.cardId ? args.cardId : "";
  if (cardId === "") return { ok: false, reason: "invalid_input", error: "cardId is required" };
  const sessionID = callingSession(context);
  if (sessionID === "") return { ok: false, reason: "invalid_input", error: "no calling session identity — the registry keys the holder" };
  const view = registryView(env);
  const now = nowOf(env);
  const row = await readRowSync(env, cardId);

  // Own-row paths first: a re-claim of the same card REFRESHES (the already-
  // held posture kept, identity stable); a dead holder's OWN re-claim is the
  // sanctioned takeover — fresh setId, live again, the takeover recorded on
  // the row (the stop text's resume posture lands here, not silently).
  if (row && row.sessionID === sessionID && row.status !== "ended") {
    if (row.status === "dead") {
      const healed = { ...row, setId: randomUUID(), status: "live", registeredAt: now, lastSeenAt: now, takeover: true, takenOverAt: now, deadAt: null, stoppedSets: [], at: localIso(now) };
      if (await writeRunRow(env, healed)) {
        view.sets.set(sessionID, { cardId, setId: healed.setId });
        await appendRunAudit(env, { ev: "registered", cardId, sessionID, setId: healed.setId, takeover: true });
      }
      return { ok: true, cardId, setId: healed.setId, takeover: true };
    }
    const refreshed = { ...row, lastSeenAt: now, at: localIso(now) };
    if (await writeRunRow(env, refreshed)) view.sets.set(sessionID, { cardId, setId: String(row.setId ?? "") });
    return { ok: true, cardId, setId: row.setId, refreshed: true };
  }

  const held = await heldCardOf(env, sessionID);
  if (held !== "" && held !== cardId) {
    return { ok: false, reason: "already_held", cardId: held, error: "one card per session — release it first" };
  }

  const displaced = row != null && row.sessionID !== sessionID && row.status !== "ended";
  const foreignLive = row != null && row.sessionID !== sessionID && row.status === "live";
  const next = await buildNextRow(env, row, displaced, sessionID, now, cardId);
  if (await writeRunRow(env, next)) {
    view.sets.set(sessionID, { cardId, setId: next.setId });
    if (displaced) {
      await appendRunAudit(env, { ev: "superseded", cardId, sessionID: String(row.sessionID ?? ""), setId: String(row.setId ?? ""), by: sessionID, bySet: next.setId });
    }
    await appendRunAudit(env, { ev: "registered", cardId, sessionID, setId: next.setId });
  }
  if (foreignLive) {
    // Informative for EVERY living holder, not just a first-generation one
    // (the MAJOR-1 fix is what makes this branch reachable at generation
    // N): the answer NAMES the holder it is displacing; the row records the
    // newest registration regardless (the re-point law — refusing the WRITE
    // would leave the registry answering "who runs this card" with stale
    // data, the exact split-brain class this ticket hunts).
    return {
      ok: false,
      reason: "already_registered",
      holder: { cardId, sessionID: String(row?.sessionID ?? ""), setId: String(row?.setId ?? ""), status: row?.status ?? null, registeredAt: row?.registeredAt ?? null, lastSeenAt: row?.lastSeenAt ?? null },
    };
  }
  return { ok: true, cardId, setId: next.setId };
}

// The re-point leg (AD-351 C01, batched-round ruling Q1 = (a)): the
// reconciler's session-override write — a row write under the RECONCILE verb,
// never a fifth verb and never a claim. The occupant the row names is the one
// the caller NAMES (args.sessionID), not the calling session's identity: the
// reconciler overrides tracking to the session that actually runs the card,
// so the never-claims law holds — the reconciler registers nothing for itself
// and the coord it spawns keeps performing pipeline_claim. The row shapes
// claimRun sanctions ride unchanged (own-live refresh, dead-row takeover,
// foreign supersession through buildNextRow's lineage fields); the one
// difference is the ANSWER: displacing a live holder reports success and
// NAMES the displaced holder, because this leg's whole purpose is to land the
// re-point (claimRun's already_registered refusal is the claim-path answer,
// not this one). No already_held check: one-card-per-session is the posture
// of a session registering ITSELF, and the reconciler registers no run.
export async function repointRun(env: any, args: any): Promise<any> {
  const cardId = typeof args?.cardId === "string" && args.cardId ? args.cardId : "";
  if (cardId === "") return { ok: false, reason: "invalid_input", error: "re-point needs cardId" };
  const sessionID = typeof args?.sessionID === "string" && args.sessionID ? args.sessionID : "";
  if (sessionID === "") return { ok: false, reason: "invalid_input", error: "re-point needs sessionID (the row's new occupant)" };
  const view = registryView(env);
  const now = nowOf(env);
  const row = await readRowSync(env, cardId);

  // Own-row paths first, exactly as claimRun sanctions them: an own-live row
  // REFRESHES (no lineage — nothing was displaced), an own-dead row is the
  // takeover shape (takeover recorded, live again).
  if (row && row.sessionID === sessionID && row.status !== "ended") {
    if (row.status === "dead") {
      const healed = { ...row, setId: randomUUID(), status: "live", registeredAt: now, lastSeenAt: now, takeover: true, takenOverAt: now, deadAt: null, stoppedSets: [], at: localIso(now) };
      if (await writeRunRow(env, healed)) {
        view.sets.set(sessionID, { cardId, setId: healed.setId });
        await appendRunAudit(env, { ev: "registered", cardId, sessionID, setId: healed.setId, takeover: true });
      }
      return { ok: true, cardId, setId: healed.setId, takeover: true };
    }
    const refreshed = { ...row, lastSeenAt: now, at: localIso(now) };
    if (await writeRunRow(env, refreshed)) view.sets.set(sessionID, { cardId, setId: String(row.setId ?? "") });
    return { ok: true, cardId, setId: row.setId, refreshed: true };
  }

  const displaced = row != null && row.sessionID !== sessionID && row.status !== "ended";
  const next = await buildNextRow(env, row, displaced, sessionID, now, cardId);
  if (await writeRunRow(env, next)) {
    view.sets.set(sessionID, { cardId, setId: next.setId });
    if (displaced) {
      await appendRunAudit(env, { ev: "superseded", cardId, sessionID: String(row.sessionID ?? ""), setId: String(row.setId ?? ""), by: sessionID, bySet: next.setId });
    }
    await appendRunAudit(env, { ev: "registered", cardId, sessionID, setId: next.setId });
  }
  if (displaced) {
    // The answer NAMES the displaced holder: a re-point that landed silently
    // would leave the caller unable to report WHO was overridden.
    return { ok: true, cardId, setId: next.setId, supersededSessionID: String(row.sessionID ?? ""), supersededSetId: String(row.setId ?? "") };
  }
  return { ok: true, cardId, setId: next.setId };
}

export async function releaseRun(env: any, args: any, context: any): Promise<any> {
  const outcome = RUN_RELEASE_OUTCOMES.includes(args?.outcome) ? String(args.outcome) : "";
  if (outcome === "") return { ok: false, reason: "invalid_input", error: `outcome must be one of: ${RUN_RELEASE_OUTCOMES.join(", ")}` };
  const sessionID = callingSession(context);
  const view = registryView(env);
  const rows = await listRunRows(env);
  const mine = sessionID === "" ? [] : rows.filter((r: any) => r.sessionID === sessionID && r.status !== "ended");
  if (mine.length === 0) {
    // The release must DO what it reports (repair round, MAJOR-2). A
    // DISPLACED session owns no non-ended disk row — its card was taken by
    // a newer registration — but its in-process view can still map it to
    // that card, and a silent no-op left it refused `already_held` for a
    // card it no longer held, forever (refused → released → refused).
    // Decision, stated for the record: releasing a row you no longer own
    // SUCCEEDS and NAMES the clear — not a failure (the abandoned exit is
    // the sanctioned path a displaced run must be able to complete; the
    // tool may not order an operation it then refuses to satisfy), and not
    // a silent no-op (silence is the state where the caller believes
    // nothing happened while something still blocked it). A session with
    // neither a row nor a mapping keeps the unchanged quiet success — the
    // teardown legs fire idle releases and must wake/note nothing.
    const stale = sessionID !== "" ? view.sets.get(sessionID) : undefined;
    if (stale) {
      view.sets.delete(sessionID);
      await appendRunAudit(env, { ev: "stale_mapping_cleared", sessionID, cardId: String(stale.cardId ?? ""), setId: String(stale.setId ?? "") });
      logNote(env, `registry release cleared a stale mapping for ${sessionID} (the registry names no non-ended row for it — the session was displaced)`);
      return { ok: true, retired: [], staleMappingCleared: true };
    }
    return { ok: true, retired: [] };
  }
  const retired: string[] = [];
  for (const row of mine) {
    const ended = { ...row, status: "ended", outcome, endedAt: nowOf(env), at: localIso(nowOf(env)) };
    if (await writeRunRow(env, ended)) {
      retired.push(String(row.cardId));
      await appendRunAudit(env, { ev: "retired", cardId: row.cardId, sessionID, setId: row.setId, outcome });
    }
  }
  // The mapping goes on every retire attempt, not only a landed write: a
  // failed row write keeps the DISK saying held (and heldCardOf re-confirms
  // from disk), while the stale map alone must never be what refuses the
  // session's next claim.
  view.sets.delete(sessionID);
  // The wake runs only on a NON-EMPTY retirement, once per retired card,
  // and never changes the answer: a failed wake costs only the wake.
  for (const cardId of retired) await wakeOnRelease(env, cardId, outcome);
  return { ok: true, retired, outcome };
}

export async function registryStatus(env: any, args: any, context: any): Promise<any> {
  const sessionID = callingSession(context);
  const rows = await listRunRows(env);
  const self = rows.find((r: any) => r.sessionID === sessionID) ?? null;
  const named = typeof args?.cardId === "string" && args.cardId ? rows.find((r: any) => r.cardId === args.cardId) ?? null : null;
  // The lastReap-era meta is replaced by the dead-run forensics stamps (the
  // rows the plugin-side verdict classified, with the stamps the verdict
  // wrote — the reconciler's doctrine reads the same fields off the same rows).
  const dead = rows.filter((r: any) => r.status === "dead").map((r: any) => ({ cardId: r.cardId, sessionID: r.sessionID, setId: r.setId, deadAt: r.deadAt ?? null }));
  return { ok: true, sessionID, self, card: named, runs: rows.map((r: any) => ({ cardId: r.cardId, sessionID: r.sessionID, status: r.status, lastSeenAt: r.lastSeenAt })), dead };
}
export async function joinRun(env: any, sessionID: string): Promise<{ cardId: string; setId: string; planFolder: string; dumpFile: string } | null> {
  // The ONE join module both legs share (the C08/C12 interim read the
  // holder files; from C14 the registry is the source — those files are
  // frozen forensics read only by the cutover seed). An ended row is not a
  // join: a released run holds no card.
  if (typeof sessionID !== "string" || sessionID === "") return null;
  const rows = await listRunRows(env);
  const row = rows.find((r: any) => r.sessionID === sessionID && r.status !== "ended");
  if (!row) return null;
  return { cardId: String(row.cardId), setId: String(row.setId ?? ""), planFolder: String(row.planFolder ?? ""), dumpFile: String(row.dumpFile ?? "") };
}

export async function enrichTracked(env: any, tracked: any): Promise<any[]> {
  // The tick-side fill for the forwarding legs: a tracked entry without
  // sessionID/planDir/dumpFile gets the registry's resolved surfaces (the
  // M4 sibling-dump home). Callers keep their own arrays; entries are
  // shallow-copied on fill only.
  const list = Array.isArray(tracked) ? tracked : [];
  const out: any[] = [];
  for (const t of list) {
    if (!t || typeof t !== "object") {
      out.push(t);
      continue;
    }
    const row = t?.cardId != null ? await readRowSync(env, String(t.cardId)) : null;
    const fill: Record<string, any> = { ...t };
    if (typeof fill.sessionID !== "string" || fill.sessionID === "") {
      if (typeof row?.sessionID === "string") fill.sessionID = row.sessionID;
    }
    if (typeof fill.planDir !== "string" || fill.planDir === "") {
      if (typeof row?.planFolder === "string" && row.planFolder !== "") fill.planDir = row.planFolder;
    }
    if (typeof fill.dumpFile !== "string" || fill.dumpFile === "") {
      if (typeof row?.dumpFile === "string" && row.dumpFile !== "") fill.dumpFile = row.dumpFile;
    }
    out.push(fill);
  }
  return out;
}

export async function publishAgentHash(env: any, store: { read: (env: any, cardId: string) => Promise<any>; write: (env: any, record: any) => Promise<void> }, cardId: string, hash: string): Promise<void> {
  // The M3 publisher (the home C12/C13 ruled as this chunk's): the run's own
  // write generations land in agentPublishedHashes so a later tick — or a
  // degraded activity read — still recognizes them as self-published (the
  // observedGeneration discipline). The degrade stays honest in both
  // directions: a row that does not carry the key gains nothing (creating
  // the shape here would rewrite what the classifier suite pins), and a row
  // already carrying the hash is left untouched (a clean reconcile writes
  // nothing).
  try {
    if (!store || typeof store.read !== "function" || typeof store.write !== "function") return;
    if (typeof hash !== "string" || hash === "") return;
    const row = await store.read(env, cardId);
    if (!row || !Array.isArray(row.agentPublishedHashes) || row.agentPublishedHashes.includes(hash)) return;
    await store.write(env, { ...row, agentPublishedHashes: [...row.agentPublishedHashes, hash].slice(-PUBLISHED_CAP) });
  } catch (err: any) {
    logNote(env, `agent-hash publish degraded for ${cardId}: ${String(err?.message ?? err)}`);
  }
}

export async function snapshotRowHashes(env: any, store: { read: (env: any, cardId: string) => Promise<any> }, tracked: any): Promise<Map<string, string | null>> {
  // The pre-tick observation the publish pass diffs against (a read, never
  // a write — the clean-tick-writes-nothing law the detection suite pins
  // stays detection-pass-owned).
  const list = Array.isArray(tracked) ? tracked : [];
  const out = new Map<string, string | null>();
  for (const t of list) {
    const cardId = t?.cardId != null ? String(t.cardId) : "";
    if (cardId === "" || out.has(cardId)) continue;
    let hash: string | null = null;
    try {
      const row = await store.read(env, cardId);
      hash = row && typeof row.hash === "string" ? row.hash : null;
    } catch {
      hash = null; // an unreadable row is "no prior observation", not a hazard
    }
    out.set(cardId, hash);
  }
  return out;
}

export async function publishObservedHashes(env: any, store: { read: (env: any, cardId: string) => Promise<any>; write: (env: any, record: any) => Promise<void> }, tracked: any, before: Map<string, string | null>): Promise<void> {
  // The signature of THIS tick's agent-attributed write, read off the row
  // diff: the hash advanced during the tick (the snapshot above), and the
  // detection pass stamps lastHumanChangeAt ONLY on a human verdict and
  // lastForwardedHash ONLY on a delivered forward — so "advanced, not
  // human-stamped, not forwarded" names the run's own published generation.
  // A hand-seeded row (never ticked) hashes unchanged and is left alone.
  const list = Array.isArray(tracked) ? tracked : [];
  for (const t of list) {
    try {
      const cardId = t?.cardId != null ? String(t.cardId) : "";
      if (cardId === "") continue;
      const row = await store.read(env, cardId);
      if (!row || !Array.isArray(row.agentPublishedHashes)) continue;
      if (typeof row.hash !== "string" || row.hash === "") continue;
      if (row.hash === (before?.get?.(cardId) ?? null)) continue; // unchanged this tick
      if (row.updatedAt == null || row.lastHumanChangeAt === row.updatedAt) continue;
      if (row.lastForwardedHash === row.hash) continue;
      await publishAgentHash(env, store, cardId, row.hash);
    } catch (err: any) {
      logNote(env, `agent-hash pass degraded: ${String(err?.message ?? err)}`);
    }
  }
}

// The tool surface: FOUR pipeline_* verbs — the three registration verbs (names
// kept; the pulse verb is retired, liveness derives from session records) plus
// the cf-164 reconcile verb (the session-state read and, from C02, the
// reconciler-side write legs). Descriptions are the model-facing contract: the
// Code-Mode catalog shows them and the boards skill's Transport citation tracks
// them, so they must be true as shipped.
// The four verb contracts are env-independent, so they read as one list here
// and buildVerbSpecs binds them to the mounted env's handlers.
function verbDefinitions(): any[] {
  return [
    {
      name: "pipeline_claim",
      schema: {
        type: "object",
        properties: {
          cardId: { type: "string", description: "WeKan card id this session registers as its run" },
          cardTitle: { type: "string", description: "Card title, recorded for status and alert text" },
        },
        required: ["cardId"],
        additionalProperties: false,
      },
      blurb:
        "Register THIS session as the run for a board card in the durable run registry (.pipeline/runs at the canonical root — restart-resume, visible to every server process of the repo). cardId required; cardTitle optional. One card per session: registering a SECOND card while holding one is refused (already_held); re-claiming your own card refreshes the row (ok); re-claiming your own dead row is the sanctioned takeover (fresh setId, the takeover recorded). A card whose row is held by another LIVE session answers ok:false reason:\"already_registered\" naming the holder — informative: the board's **Executing** membership is the doctrine's ownership test, and the row records the newest registration (the prior run turns superseded, which is what the write-guard stops). No pipeline set, no label inputs, no co-tenancy parameter, no holder files.",
    },
    {
      name: "pipeline_release",
      schema: {
        type: "object",
        properties: { outcome: { type: "string", enum: RUN_RELEASE_OUTCOMES, description: "done = the card reached Review (the hand-off IS the release point), abandoned = the run gave up, handoff = DEPRECATED legacy token" } },
        required: ["outcome"],
        additionalProperties: false,
      },
      blurb:
        "Retire this session's registered run. The outcome vocabulary is kept (done|abandoned|handoff) and the engine NEVER branches on the token; handoff is DEPRECATED per ruling A (2026-11-27): in-place re-grounding keeps the card and the row, so new runs never emit it — it stays accepted and audited verbatim for pre-ruling callers. Every non-empty release wakes the tracked session (outcome-blind, self-healing: a wake that cannot be addressed costs only the wake, the hourly tick recovers). Releasing while holding nothing succeeds quietly and wakes nothing.",
    },
    {
      name: "pipeline_reconcile_state",
      schema: {
        type: "object",
        properties: {
          action: { type: "string", enum: ["read", "record-awaiting", "clear-question", "settle-form", "rename", "re-point"], description: "read (the default when omitted) = the pure session-state read; record-awaiting = append one awaiting-answers.jsonl row through the alerts writer (cardId + sessionID required; questionExcerpt and reason pass through, reason defaulting to the writer's text); clear-question = remove the C08 question record for sessionID (idempotent: a re-clear of a cleared record is a no-op success); settle-form = settle sessionID's formId with the sanctioned stop message (see the verb description; optional interrupt:true adds the interrupt?resume=false leg of the HTTP fallback); rename = write sessionID's title (sessionID + title required); re-point = re-point the card's tracked session row at sessionID (cardId + sessionID required; supersession rides the row's lineage fields, never a status word). An unknown action is refused by name — a write request never receives the read payload as a fake success" },
          scope: { type: "string", enum: ["running", "all", "cards"], description: "read only: running (the default) = the set the Reconcile walk acts on: non-terminal rows plus the marked reconciler, each row's holder and its top-level coord session; all = the explicit aggregate of every row and every listed session (the widest read, the one that can answer counts-only under the byte bound, and the only one whose Form reads are bounded — past 40 reads the rest report hasForm:false and the answer's notes carry formsSkipped=<n>); cards = narrow to cards:[…] or cardId" },
          cards: { type: "array", items: { type: "string" }, description: "read only: card ids to narrow to (scope:\"cards\")" },
          cardId: { type: "string", description: "read: single-card shorthand for scope:\"cards\"; record-awaiting: the card the awaiting-answers row names (required there)" },
          includeSubagents: { type: "boolean", description: "read only: false (default) keeps subagents counted (subagentCount) and costs each child no Form read; true also selects each touched session's children, Forms included" },
          sessionID: { type: "string", description: "write actions: the session the leg acts on (the matrix row names it — it is not the calling session's identity)" },
          questionExcerpt: { type: "string", description: "record-awaiting: the row's question excerpt (the boards 240-char ceiling discipline belongs to the caller)" },
          reason: { type: "string", description: "record-awaiting: the row's reason; the writer's own default applies when omitted" },
          formId: { type: "string", description: "settle-form: the pending Form to settle — the pendingForm.id the read answers" },
          message: { type: "string", description: "settle-form: stop message override; omitted sends the ONE sanctioned boards spelling byte-for-byte" },
          interrupt: { type: "boolean", description: "settle-form only: true ONLY when the session may be mid-turn — after a successful settle on the HTTP fallback leg it also POSTs the interrupt leg with resume=false (never resume:true). The mounted session.form.cancel path is a single host call and never interrupts: interrupt has no effect there and the answer reports interrupted:false" },
          title: { type: "string", description: "rename: the new session title. The action writes the session record through the title route OpenChamber itself uses (so the durable session.renamed event reaches the UI list) and, where the session's location is a worktree-backed branch, the branch task title beside it; it never overwrites a user-authored branch description. Answers {renamed:true, stores:[…]} naming what it touched, or {renamed:false, reason}" },
        },
        additionalProperties: false,
      },
      blurb:
        "Read the whole Reconcile session-state leg in ONE call: the registry rows, the slim session records the matrix decides on, each parked session's pending Form, and liveness DERIVED under a floor that fails toward ALIVE. Per run: {cardId, run, cardLink, branch, remote, prUrl, merge_state, location} — cardLink is the canonical /b/<board_id>/<board_slug>/<card_id> form built from config (null when no board id is known: this read never calls the board), branch is the git branch when the row's location proves one and the slug otherwise (branch == slug), remote is read from that location's git config, and prUrl is present ONLY when the forge leg is enabled and genuinely answers. merge_state rides the same gate: the open PR's mergeability verdict as read off the pull object — clean | conflict | unknown, where unknown is the honest lazy-compute answer and never a fabricated clean — and null exactly when prUrl is null (no PR, disabled leg, or a withheld lookup); the reconcile conflict watch prompts a coordinator only on conflict, never on unknown. Liveness is never pulsed and never an enum: `alive` is the default, `gone` needs a terminal session field ∧ a terminal registry row ∧ no fresher generation on the card, measured through the jump-checked clock, and a detected clock jump WITHHOLDS the verdict. The per-process active map is a best-effort accelerator reported as activeMapSource (corroborated-list | inferred-unavailable | unreachable): absence from every reachable map is NEVER sufficient for gone, and server.activeHere only reports that the asking session was SEEN (in a reachable map or the record set) — never that it is live. Sessions come back hard-bounded and slim ({id, title, agent, parentID, subagentCount, directory, metadata:{card, cardNumber, slug, variant, provider, pipelineDispatcher, pipelineNoop}, time:{created, updated, busy, idle}, outcome, hasForm, pendingForm}) — subagents counted not enumerated, pendingForm carrying {id, kind, askedAt} so a parked session needs no second read, and no transcript/token/cost surface anywhere. The bound measures the PAYLOAD — the object the action produced, before the transport `content` key is attached — and an answer whose payload would exceed reconcileByteCap sheds WHOLE sections in decision-cost order and names the rung in its notes (rung=parkedOnly|cardsOnly|counts plus formsSkipped=<n>, alongside the measured size and the cap); a shed section drops its key whole, so a partial record set is never shipped. The parked sessions and their pendingForm operands survive longest, then the rows, and only then does the answer become counts; under scope:\"all\" the order is full → cardsOnly → counts. A parked holder also carries pendingForm on its run, so matrix row 1 stays settle-able on every rung and on the record-only degrade. A pure read: it writes no row and no audit event, so a claim-time pre-check and a tick call it the same way. The same verb carries the reconciler-side write legs the 2026-11-30 tick could not reach: record-awaiting appends exactly one awaiting-answers.jsonl row through the alerts leg's writer (cardId + sessionID; questionExcerpt/reason pass through), clear-question removes a session's C08 question record (idempotent — a re-clear is a no-op success), and settle-form settles sessionID's formId with the ONE sanctioned stop message byte-for-byte (or your explicit message), preferring the host's mounted Form-cancel surface and falling back to the DELETE /api/session/<id>/form/<formId> route on the fixed OpenChamber-bound target, with the interrupt?resume=false leg of that HTTP fallback ONLY when interrupt:true (the mounted surface is a single host call and answers interrupted:false). When no settle path is reachable the action answers {settled:false, reason} and never a fake settled:true — the reconciler's documented shell leg (opencode api delete /api/session*/form*) stays the sanctioned fallback for that tick. rename writes sessionID's title where the title actually lives: PATCH /api/session/<id> {title} is the ONLY title route (the host has no rename path) and it is what OpenChamber's own rename calls, so what decides whether the UI list moves is the PROCESS, not the route — a rename issued by a process the UI is not bound to updates the record and emits no durable session.renamed, so it is record-only until the UI refreshes and renamed:true there reports the record write, not a moved list — which is the record-new/list-old symptom this retires. The action therefore drives the mounted session.update (the plugin loads in every server process, so the rename goes out of the process serving that session) and falls back to the title route on the OpenChamber-bound target; where the session's location is a worktree-backed branch it also writes the worktree label's own store, branch.<branch>.description, through PUT /api/git/worktrees/title on the OpenChamber server, beside its agent-authored shadow so a user-authored description is never overwritten. Rename answers {renamed:true, via, stores:[session.title|branch.description], notes} naming what it touched, or {renamed:false, reason} — never a rename it did not perform. re-point (AD-351 C01, the reconciler's session-override leg) re-points a card's tracked session row at the named sessionID — the row always states the CURRENT occupant — with the supersession riding the lineage fields supersededSessionID/supersededSetId/supersededAt, never a status word: an own-live row refreshes, an own-dead row takes over, a foreign holder is displaced and the answer NAMES it. Re-pointing is not a claim — the reconciler registers nothing for itself, so the coord it spawns stays the registered holder. Whatever the action, the caller-visible answer is the `content` string every pipeline_* verb carries (the host delivers only that string), so read `content` and never a bare object field. The write legs touch plugin-owned .pipeline files through the existing writers, one session Form, one session title with its worktree branch title, and — re-point only — the card's own run row; never the board (board moves are the reconciler's board duties, never a verb write's).",
    },
    {
      name: "pipeline_status",
      schema: {
        type: "object",
        properties: { cardId: { type: "string", description: "Optional card whose row to read alongside this session's own" } },
        additionalProperties: false,
      },
      blurb:
        "Read the run registry: this session's row, an optional named card's row, the per-card run list, and the dead-run forensics stamps. The answer is the primary run-identity channel.",
    },
  ];
}

export function buildVerbSpecs(env: any): any[] {
  const handlers: Record<string, (args: any, context: any) => Promise<any>> = {
    pipeline_claim: (args, context) => claimRun(env, args, context),
    pipeline_release: (args, context) => releaseRun(env, args, context),
    pipeline_reconcile_state: (args, context) => reconcileAction(env, args, context),
    pipeline_status: (args, context) => registryStatus(env, args, context),
  };
  return verbDefinitions().map((d) => {
    const spec = {
      name: d.name,
      description: `${d.blurb} On OpenCode v2.1.4+ plugin tools are reachable ONLY through Code Mode: call tools.${d.name} from inside the execute tool (probe fact, D29) — never as a native provider tool.`,
      inputSchema: d.schema,
      execute: async (args: any, context: any) => {
        let result: any;
        try {
          result = handlers[d.name] ? await handlers[d.name](args, context) : { ok: false, reason: "unknown_verb", error: d.name };
        } catch (err: any) {
          result = { ok: false, reason: "error", error: String(err?.code ?? err?.message ?? err) };
        }
        // Uniform across every verb, no per-verb exception: the host hands the
        // caller ONLY this content string, so a verb that returned a bare object
        // delivered the literal "undefined" (measured live 2026-12-06, which is
        // what killed the flag). The spread copy stays in-process — only the
        // string crosses the boundary, so this is not a doubled payload.
        return { ...result, content: JSON.stringify(result) };
      },
    };
    // The lease era's contract carried the schema under both field names
    // (the docs' add() example and the pinned seam key): one object, two
    // keys, so the registry read and the pinned contract cannot drift apart.
    return { ...spec, input: spec.inputSchema };
  });
}
