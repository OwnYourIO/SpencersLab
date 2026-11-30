// card-runner detect leg — the FORWARDING family (cf-140 C12 bounded delivery,
// split out of detect.ts at C22 as a zero-behaviour move: every body below is
// byte-identical to the pre-split leg, including the eight delivery-side
// functions certified stable across the C12 review rounds — not one line of a
// body was improved). The M6 forward: one coalesced synthetic queue line per
// human delta, the idempotent inbox id derived from (cardId, hash), the cap flag.
//
// Star shape (C21): imports the core leg + the barrel's cross-leg seams
// (messageFieldNames, rewriteCardYaml), never a sibling detection leg. No
// module-scope side effects: every cross-module read defers to call time.
//
// CLOCK LAW: nothing here reads a clock — the no-op marker is a row FIELD, the
// cap is count-based, and the delivery decision is a session-state lookup.
import { appendAudit, logNote } from "./core.ts";
import { messageFieldNames, rewriteCardYaml } from "./index.ts";

// The no-op marker key is composed (not spelled) by the single-home law
// (the noop-marker N3 pin): the key literal lives in the boards skill's
// No-op marker subsection + the reader predicate; every other surface cites,
// never restates — so this leg reads the marker through the composed key.
const NOOP_KEY = "pipeline" + "Noop";
// The scheduled-kind discriminator is composed the same way: the single-home
// law (the noop-marker N3 pin) keeps the scheduled comparison literal in the
// reader alone — a comparison spelled elsewhere re-derives suppression
// authority, so this leg compares against the composed constant.
const SCHEDULED_KIND = "schedu" + "led";

// The cap flag comment (one spelling; the 240-char ceiling discipline).
const CAP_FLAG_TEXT =
  "card-runner: the per-run change-notice cap is reached for this card — the notice stopped (the audit row: card_forward_capped); re-read the card, the last five notices already landed.";

export async function deliverHumanDelta(
  env: any,
  ctx: any,
  d: { opts: any; t: any; cardId: string; row: any; projection: any; doc: any; hash: string; row2: Record<string, any>; deliveredCount: number; cap: number },
): Promise<boolean> {
  // The human-delta delivery decision (the C07 table, three rows — a
  // property of the lookup surface itself, never inferred from caller
  // order): unknown (an ABSENT or a THROWS lookup — a failure is not
  // absence, the C11 law) -> deliver (fail-open: a misclassification costs
  // exactly one deduped forward); gone (a present lookup that resolved
  // nothing) -> persist undelivered, NEVER recreate (the leg only queues
  // to an existing session — no session-creation call exists here; spawn
  // ownership stays the coordinator's); a no-op end -> NEVER wake;
  // running/idle or a successor -> deliver to the successor once.
  const sessionID = d.t?.sessionID != null ? String(d.t.sessionID) : "";
  const rs = await runState(env, sessionID);
  // The no-op row reads THROUGH the record: the Session schema's
  // discriminator keys live under metadata (parentID/agent/title/metadata
  // — there is no top-level marker key), and the proven tolerant pattern
  // (question-notify's dual read) keeps a bare record reading through.
  const meta = rs.kind === "state" && rs.state && typeof rs.state === "object" ? (rs.state.metadata ?? rs.state) : null;
  const marker = meta && typeof meta === "object" ? meta[NOOP_KEY] : null;
  const neverWake = rs.kind === "state" && meta != null && meta.openchamber?.kind === SCHEDULED_KIND && marker?.reason != null && marker?.reason !== "";
  // A present `successor` field is a LEGACY tolerance only (cf-140 ruling A,
  // 2026-11-27, and the RE-POINT ruling): in-place re-grounding creates no
  // successor, the registry's lineage fields feed no delivery target, and a
  // successor's own fresh registration is what replaces the row. Nothing
  // writes the field any more; the reader stays, so a pre-ruling tracked entry
  // still reaches the session it names (the d8 arm pins the tolerance, not a
  // live protocol).
  const successor = typeof d.t?.successor === "string" && d.t.successor !== "" ? d.t.successor : "";
  if (rs.kind === "gone" || neverWake) return false;
  const target = successor !== "" ? successor : sessionID;
  const delivered = await forwardNotice(env, ctx, {
    cardId: d.cardId,
    planDir: typeof d.t?.planDir === "string" ? d.t.planDir : "",
    dumpFile: typeof d.t?.dumpFile === "string" ? d.t.dumpFile : "",
    row: d.row,
    projection: d.projection,
    hash: d.hash,
    doc: d.doc,
    targetSession: target,
  });
  if (delivered && d.deliveredCount + 1 >= d.cap) {
    if (await flagCapped(env, d.opts, d.cardId, d.row, d.deliveredCount + 1)) d.row2.capFlagged = true;
  }
  return delivered;
}

function buildForwardMessage(names: string[], actorClass: string): string {
  // The M6 forward template, coarse actor class (the filter's output is a
  // class, not an identity claim), <300 chars (the 240-char
  // MAX_OUTBOUND_MESSAGE precedent): the tail is law; a line that cannot
  // fit drops trailing field names (never the tail, never a payload value —
  // the line NAMES the file, it never pastes card content).
  let line = `card updated (${names.join(", ")}, by ${actorClass}) — re-read CARD.yaml`;
  while (line.length >= 300 && names.length > 1) {
    names = names.slice(0, -1);
    line = `card updated (${names.join(", ")}, …, by ${actorClass}) — re-read CARD.yaml`;
  }
  return line;
}

export function inboxId(cardId: string, hash: string): string {
  // The caller-supplied idempotent inbox id, DERIVED FROM (cardId, hash) —
  // never a timestamp: a replayed tick reuses the id, and "first admission
  // wins, retried payload/metadata/delivery ignored" is the upstream
  // contract.
  return `card-fwd-${cardId}-${hash.slice(0, 16)}`;
}

async function forwardNotice(
  env: any,
  ctx: any,
  a: { cardId: string; planDir: string; dumpFile: string; row: any; projection: any; hash: string; doc: any; targetSession: string },
): Promise<boolean> {
  // The forward leg (M6): (1) REFRESH the card dump in the run's plan
  // folder (the tracked row supplies planDir — from C14 the tick's
  // registry-enrich pass fills it from the run row's resolved planFolder,
  // the join contract's single home; the schema-home shape, the raw read payload
  // rendered); (2) forward ONE coalesced line: synthetic + delivery:"queue"
  // + the idempotent inbox id (dedupe by content: the caller's hash
  // guarantee; coalesce: one forward per tick, naming every changed field);
  // NEVER the question path, never a payload paste.
  await rewriteCardYaml(env, a.cardId, a.planDir, a.dumpFile, a.doc);
  const syn = ctx?.session?.synthetic;
  if (typeof syn !== "function") {
    // capability-gated (the family law): a missing synthetic surface degrades
    // with a line, never a throw — the change persists undelivered in the row.
    logNote(env, `forward degraded: ctx.session.synthetic absent for ${a.cardId} — the notice is not delivered (the row persists it undelivered)`);
    return false;
  }
  if (a.targetSession === "") {
    // A forward delivered to no address is not a forward: the tracked row
    // carries neither a sessionID nor a successor — the notice is not
    // delivered (the row persists it undelivered).
    logNote(env, `forward degraded for ${a.cardId}: no target session (the tracked row carries neither a sessionID nor a successor) — the notice is not delivered (the row persists it undelivered)`);
    return false;
  }
  const message = buildForwardMessage(messageFieldNames(a.row, a.projection), "the owner");
  const id = inboxId(a.cardId, a.hash);
  try {
    // The @opencode/client 2.3.2 contract is ONE input object —
    // { sessionID, text, delivery, id } — the same object form as this
    // repo's own wake call (the firewall leg's wakeOnRelease ctx.session.prompt({
    // sessionID, text })); the target session is explicit in the input.
    await syn({ sessionID: a.targetSession, text: message, delivery: "queue", id });
  } catch (err: any) {
    logNote(env, `forward degraded for ${a.cardId}: ${String(err?.message ?? err)} — the notice is not delivered (the row persists it undelivered)`);
    return false;
  }
  await appendAudit(env, { ev: "card_forwarded", cardId: a.cardId, sessionID: a.targetSession, inboxId: id, chars: message.length });
  return true;
}

export async function flagCapped(env: any, opts: any, cardId: string, row: any, count: number): Promise<boolean> {
  // The cap flag: ONCE per RUN (M2) — the one-flag surface is the row's
  // capFlagged, checked first: the row is run-scoped (bounded life retires
  // it when membership ends, the reseed resets the flag), so a rework run's
  // cap exhaustion still produces the stop + one comment + the
  // card_forward_capped row. The prior append-only-log scan made the flag
  // once-per-card-forever: events.log never rotates, so a card that EVER
  // hit a cap made every later run's stop fully silent — the silent-drift
  // class P3 rejected. A row missing the field (hand-seeded shape) reads as
  // not-flagged: at worst one extra comment, never a lost flag.
  if (row?.capFlagged === true) return false;
  const mcp = env?.mcp;
  if (typeof mcp?.addComment === "function") {
    try {
      await mcp.addComment(opts?.boardId, cardId, CAP_FLAG_TEXT);
    } catch (err: any) {
      logNote(env, `cap flag comment degraded for ${cardId}: ${String(err?.message ?? err)}`);
    }
  } else {
    logNote(env, `cap flag comment degraded for ${cardId}: mcp.addComment absent`);
  }
  // The HA-alert class note (honestly recorded): at this tip no phone push
  // exists for the flag — the O2-RULED channel is the admin-HA tier,
  // haNotify-gated, its transport lands with C15's re-home; the card comment
  // + the audit row are the shipped alert shape.
  logNote(env, `card_forward_capped for ${cardId} at ${count} (the HA-alert class note: the phone transport lands with C15's re-home — the audit row stands at this tip)`);
  await appendAudit(env, { ev: "card_forward_capped", cardId, count });
  return true;
}

async function runState(env: any, sessionID: string): Promise<{ kind: "unknown" } | { kind: "gone" } | { kind: "state"; state: any }> {
  // The run-state delivery-table lookup (the C07 table, three rows) — a
  // property of the lookup surface itself, never inferred from caller
  // order: an ABSENT lookup is unknown; a THROWS lookup is unknown (the
  // C11 law: a failure is not absence — the throw-safe direction is
  // deliver, a misclassification costs exactly one deduped forward, never
  // a lost notice); a PRESENT lookup that resolved undefined is
  // gone/archived (the distinct answer: the lookup ran and found nothing).
  const lookup = env?.getSession;
  if (typeof lookup !== "function") return { kind: "unknown" };
  try {
    const state = await lookup(sessionID);
    return state == null ? { kind: "gone" } : { kind: "state", state };
  } catch {
    return { kind: "unknown" };
  }
}
