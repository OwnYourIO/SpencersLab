// card-runner registry leg: the pipeline_* tools as registration verbs
// (cf-140 C14), the join the question and forwarding legs share, and the
// agentPublishedHashes publisher. Tool NAMES are kept: a rename would
// re-pin permission rows, skill call strings, and agent bodies for zero
// functional gain (the minimize-blast-radius ruling). The contract carries
// no lease vocabulary by design — one row per card, newest registration
// wins, posture "register / inform / retire / read".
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
import { appendRunAudit, getSessionSafe, listRunRows, localIso, nowOf, readRowSync, registryView, wakeOnRelease, writeRunRow } from "./index.ts";

// The release vocabulary is kept verbatim (the pre-written arms pin all
// three); "handoff" is DEPRECATED per ruling A — accepted and audited for
// pre-ruling callers, never produced by new runs (in-place re-grounding
// keeps the card and the row).
export const RUN_RELEASE_OUTCOMES = ["done", "abandoned", "handoff"];
// The published-hash backstop bound (the classifier consumes; FIFO so an old
// generation can only age out, never crowd a fresh one).
const PUBLISHED_CAP = 8;

function callingSession(context: any): string {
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

// The tool surface: THREE registration verbs (names kept; the pulse verb is
// retired — liveness derives from session records). Descriptions are the
// model-facing contract: the Code-Mode catalog shows them and the boards
// skill's Transport citation tracks them, so they must be true as shipped.
export function buildVerbSpecs(env: any): any[] {
  const definitions = [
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
  return definitions.map((d) => {
    const spec = {
      name: d.name,
      description: `${d.blurb} On OpenCode v2.1.4+ plugin tools are reachable ONLY through Code Mode: call tools.${d.name} from inside the execute tool (probe fact, D29) — never as a native provider tool.`,
      inputSchema: d.schema,
      execute: async (args: any, context: any) => {
        let result: any;
        try {
          result = d.name === "pipeline_claim" ? await claimRun(env, args, context) : d.name === "pipeline_release" ? await releaseRun(env, args, context) : await registryStatus(env, args, context);
        } catch (err: any) {
          result = { ok: false, reason: "error", error: String(err?.code ?? err?.message ?? err) };
        }
        return { ...result, content: JSON.stringify(result) };
      },
    };
    // The lease era's contract carried the schema under both field names
    // (the docs' add() example and the pinned seam key): one object, two
    // keys, so the registry read and the pinned contract cannot drift apart.
    return { ...spec, input: spec.inputSchema };
  });
}
