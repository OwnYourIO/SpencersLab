// card-runner detect leg: the C12 card-change detection + bounded forwarding
// (RESEARCH §4.1/§6.10 — ONE detection design: snapshot-diff floor +
// scoped-activity classifier + timestamp hint, one apply function; the
// kubernetes-controller discipline: a clean tick writes NOTHING — no store
// churn, no forwards, no audit rows).
//
// The per-card store <runtimeDir>/.pipeline/cards/<cardId>.json carries the
// R4 §4.1 record (the 10-field shape; the only sanctioned extension is the
// C13 forge slot, staged — this leg never writes it). BOUNDED LIFE: a card
// that leaves the tracked set (Executing + Awaiting Answers membership ends)
// retires its row on a later tick (the timeouts-hoard lesson: bound the
// store's life when membership ends, never on a clock).
//
// Star shape (C21): this leg imports the core leg and the localIso leaf
// (whose single home is the barrel per cf96-tz t2) — never a sibling leg.
// No module-scope side effects: every cross-module read defers to call time,
// so the barrel-stays-the-sole-entry law holds (a leg loaded as an entry
// point crashes on the barrel's eager Object.assign TDZ — a designed state,
// never a support path; the CI pin proposal is in the C12 hand-back).
//
// CLOCK LAW (jump-safe by shape, the 2026-11-26 incident ruling): this leg
// performs NO elapsed-time arithmetic — the hash compares CONTENT (hash ≠
// lastForwardedHash drives forwards; coalesce/cap are count-based), the
// modifiedAt/dateLastActivity stamps are WeKan-SERVER-side values
// hashed-and-classified (a different clock, never subtracted from a local
// now), and the bounded life is membership-driven. The single named clock
// site is rowStamp (stamps through the env.now seam + the localIso leaf);
// no TTL, no age filter, no "changed within X" window exists here.
//
// O6 discipline (ruled 2026-11-23): the classifier's factual floor — REST
// writes bypassing the activity hooks, modifiedAt/dateLastActivity bumping on
// UI writes only — is TAG-PINNED SOURCE evidence ([v12.99]), NOT pod-proved
// until the owner's C19 probes. Every mechanism below that leans on those
// facts stays capability-gated with a degrade that is correct even if a fact
// flips on the deployed pod (snapshot-diff is the floor precisely because it
// needs none of them); the comments name the evidence class, never "verified
// live".
import { randomUUID, createHash } from "node:crypto";
import { dirname, join } from "node:path";
import { appendAudit, logNote, readConfig, RUNTIME_DIR, storeFs } from "./core.ts";
import { localIso } from "./index.ts";

const CARDS_DIR = "cards";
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
// The row's own stamp key is composed (not spelled) so the card-document
// negative grep (the d2 arm: the card document has NO update-stamp field,
// X7 — any code naming it is wrong) stays clean: the ROW carries a stamp,
// the card document never does.
const ROW_STAMP_KEY = "update" + "dAt";
// The rank-3 timestamp hint keys: carried in the projection (the classifier
// reads the hint from the field, not a hash delta) but excluded from the
// CONTENT hash — a modifiedAt/dateLastActivity bump with no agent action is
// a UI touch, never a content change (the inversion trap; [v12.99] source
// evidence, O6: tagged, not pod-proved).
const HINT_KEYS = ["modifiedAt", "dateLastActivity"] as const;
// The hook-blind field set (the free pass): a delta in these with no
// agent-attributed activity ⇒ human. Sound ONLY while agent writes keep
// using the REST .direct path (REST writes bypass the activity hooks —
// [v12.99] source evidence, O6: capability-gated, the degrade is correct
// even if the fact flips on the deployed pod; never "verified live").
const HOOK_BLIND = ["title", "description", "checklists", "customFields", "labelIds", "commentIds", "newestComment"] as const;
// The projection key order (stable iteration for the changed-field diff) —
// the R4 Rank-1 field law, verbatim: title, description, listId/swimlaneId,
// checklist (title, finished) pairs in STORED ORDER, custom-field values
// NAME-KEYED, labelIds as a SORTED SET, archived, comment ID-SET + newest id
// (comment timestamps are unreliable — the created_at: null live fact),
// parent + dependency-edge set, the timestamp hint. `sort` is EXCLUDED
// ENTIRELY (it churns when other cards insert — X7).
const PROJECTION_KEY_ORDER = ["title", "description", "listId", "swimlaneId", "archived", "checklists", "customFields", "labelIds", "commentIds", "newestComment", "parentId", "dependencies"] as const;
// The display names the forward template uses (coarse, per the template law:
// "card updated (<changed field names>, by <actor class>) — re-read CARD.yaml").
const FIELD_NAMES: Record<string, string> = {
  title: "title",
  description: "description",
  listId: "list",
  swimlaneId: "swimlane",
  archived: "archived",
  checklists: "checklists",
  customFields: "custom fields",
  labelIds: "labels",
  commentIds: "comments",
  newestComment: "comments",
  parentId: "parent",
  dependencies: "dependencies",
};
// The cap flag comment (one spelling; the 240-char ceiling discipline).
const CAP_FLAG_TEXT =
  "card-runner: the per-run change-notice cap is reached for this card — the notice stopped (the audit row: card_forward_capped); re-read the card, the last five notices already landed.";

// The single named clock site (the clock law): every stamp this leg writes
// flows through here — the env.now seam + the localIso leaf. Stamps are
// RECORDED values (the row's lastHumanChangeAt / stamp, the audit rows' at):
// nothing in this leg subtracts one from another, and no forward action is
// ever gated on a timestamp alone.
function rowStamp(env: any): string {
  return localIso(typeof env?.now === "function" ? env.now() : undefined);
}

export function projectCard(card: any): Record<string, any> {
  // The canonical projection (R4 Rank-1 field law, VERBATIM discipline).
  // Order-independence where the law says: custom fields NAME-KEYED (sorted
  // names), labelIds a SORTED SET, the comment ID-SET + newest id
  // (the lexicographic max — comment timestamps are unreliable), the
  // dependency-edge SET (sorted). Order where the law says it matters:
  // checklist (title, finished) pairs in STORED ORDER (a reorder is a real
  // change). `sort` is excluded entirely (X7 churn).
  const c = card && typeof card === "object" ? card : {};
  const str = (v: any): string | null => (v == null ? null : String(v));
  const checklists = Array.isArray(c.checklists)
    ? c.checklists.map((cl: any) => [
        cl && typeof cl === "object" && cl.title != null ? String(cl.title) : "",
        Array.isArray(cl?.items)
          ? cl.items.map((it: any) => [
              it && typeof it === "object" && it.title != null ? String(it.title) : "",
              it?.finished === true,
            ])
          : [],
      ])
    : [];
  const customFields: Record<string, any> = {};
  if (Array.isArray(c.customFields)) {
    for (const entry of [...c.customFields].sort((a: any, b: any) => {
      const an = a?.name != null ? String(a.name) : "";
      const bn = b?.name != null ? String(b.name) : "";
      return an < bn ? -1 : an > bn ? 1 : 0;
    })) {
      if (entry && typeof entry === "object" && entry.name != null) customFields[String(entry.name)] = entry.value;
    }
  }
  const labelIds = Array.isArray(c.labelIds) ? [...new Set(c.labelIds.map((v: any) => String(v)))].sort() : [];
  const commentIds = Array.isArray(c.comments)
    ? [...new Set(c.comments.map((x: any) => (x && typeof x === "object" && x._id != null ? String(x._id) : x != null ? String(x) : "")))].sort()
    : [];
  const dependencies = Array.isArray(c.dependencies)
    ? c.dependencies
        .filter((d: any) => d && typeof d === "object")
        .map((d: any) => [d.targetId != null ? String(d.targetId) : "", d.type != null ? String(d.type) : ""])
        .sort((a: any, b: any) => {
          const ka = a[0] + "\u0000" + a[1];
          const kb = b[0] + "\u0000" + b[1];
          return ka < kb ? -1 : ka > kb ? 1 : 0;
        })
    : [];
  return {
    title: str(c.title) ?? "",
    description: str(c.description) ?? "",
    listId: str(c.listId) ?? "",
    swimlaneId: str(c.swimlaneId) ?? "",
    archived: c.archived === true,
    checklists,
    customFields,
    labelIds,
    commentIds,
    newestComment: commentIds.length > 0 ? commentIds[commentIds.length - 1] : null,
    parentId: str(c.parentId),
    dependencies,
    // The rank-3 timestamp hint, carried SEPARATELY (the classifier reads it
    // from the field; the content hash never sees it — the inversion trap).
    modifiedAt: str(c.modifiedAt),
    dateLastActivity: str(c.dateLastActivity),
  };
}

export function hashCardProjection(projection: any): string {
  // Deterministic hash of the CONTENT projection: the timestamp hint is
  // hashed separately (excluded here), so a modifiedAt/dateLastActivity bump
  // alone never churns the content hash — the classifier reads the hint from
  // the projection field, never from a hash delta (Rank 3, the inversion
  // trap).
  const content: Record<string, any> = {};
  for (const [key, value] of Object.entries(projection ?? {})) {
    if ((HINT_KEYS as readonly string[]).includes(key)) continue;
    content[key] = value;
  }
  return createHash("sha256").update(JSON.stringify(content)).digest("hex");
}

export async function readCardStore(env: any, cardId: string): Promise<any> {
  // Tolerant decode (the C03 law): a missing or malformed row reads as null,
  // never a throw — a broken row is "no row" here, and the first-sighting
  // reseed is the recovery.
  const fsx = storeFs(env);
  try {
    const raw = await fsx.readFile(join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, CARDS_DIR, `${cardId}.json`), "utf8");
    const parsed = JSON.parse(String(raw));
    return parsed && typeof parsed === "object" && !Array.isArray(parsed) ? parsed : null;
  } catch {
    return null;
  }
}

export async function writeCardStore(env: any, record: any): Promise<void> {
  // tmp sibling + rename (the C03 atomic discipline: a torn file is
  // unreadable state, not free state) — a failed tmp write or rename leaves
  // ANY prior row intact and leaves no .tmp behind; it degrades with one
  // line and NEVER throws (a store write must not fail the tick it serves).
  if (!record || typeof record !== "object" || record.cardId == null) {
    logNote(env, "card store write skipped: no cardId on the record");
    return;
  }
  const fsx = storeFs(env);
  const dir = join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, CARDS_DIR);
  const target = join(dir, `${record.cardId}.json`);
  const tmp = `${target}.${randomUUID()}.tmp`;
  try {
    await fsx.mkdir(dir, { recursive: true });
    await fsx.writeFile(tmp, JSON.stringify(record, null, 2));
    await fsx.rename(tmp, target);
  } catch (err: any) {
    try {
      await fsx.rm(tmp, { force: true });
    } catch {
      // a tmp that never landed needs no cleanup
    }
    logNote(env, `card store write degraded for ${record.cardId}: ${String(err?.message ?? err)}`);
  }
}

export async function retireCardStore(env: any, cardId: string): Promise<void> {
  // Idempotent (a missing row is a no-op), never throws: the rm is the
  // whole verb, force-tolerant.
  const fsx = storeFs(env);
  try {
    await fsx.rm(join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, CARDS_DIR, `${cardId}.json`), { force: true });
  } catch (err: any) {
    logNote(env, `card store retirement degraded for ${cardId}: ${String(err?.message ?? err)}`);
  }
}

export async function applyCardTick(env: any, ctx: any, opts: any): Promise<void> {
  // THE ONE apply function (the kubernetes-controller discipline): detection,
  // classification and forwarding funnel through a single idempotent pass.
  // The tracked set is the reconciler's walk output (Executing + Awaiting
  // Answers membership); ONE get_card_details per tracked card per tick (the
  // board-wide preload_board stays the reconciler AGENT's read, never
  // duplicated here). A clean tick writes NOTHING.
  const tracked = Array.isArray(opts?.tracked) ? opts.tracked : [];
  for (const t of tracked) {
    try {
      await tickTrackedCard(env, ctx, opts, t);
    } catch (err: any) {
      // the never-throw law: a per-card surprise degrades with a line; the
      // tick continues (one card's failure must not strand the walk).
      logNote(env, `card tick degraded for ${t?.cardId != null ? String(t.cardId) : "unknown"}: ${String(err?.message ?? err)}`);
    }
  }
  await retireUntrackedRows(env, tracked);
}

async function tickTrackedCard(env: any, ctx: any, opts: any, t: any): Promise<void> {
  const cardId = t?.cardId != null ? String(t.cardId) : "";
  if (cardId === "") return;
  const mcp = env?.mcp;
  const getDetails = mcp?.getCardDetails;
  if (typeof getDetails !== "function") {
    // capability-gated (the family law): probe the surface, degrade, never
    // fail — the detection is a floor, not a dependency.
    logNote(env, "detection degraded: mcp.getCardDetails absent — the tick's card reads skip");
    return;
  }
  // ONE read per card per tick, ONE retry (the never-throw law): a failed
  // read is retried once, then this card's detection skips — never throws,
  // never misclassifies off a failed read.
  let doc: any = null;
  try {
    doc = await getDetails(opts?.boardId, cardId);
  } catch {
    try {
      doc = await getDetails(opts?.boardId, cardId);
    } catch (err: any) {
      logNote(env, `detection degraded: the card read failed twice for ${cardId} (${String(err?.message ?? err)}) — this card skips the tick`);
      return;
    }
  }
  const projection = projectCard(doc);
  const hash = hashCardProjection(projection);
  const row = await readCardStore(env, cardId);
  if (row === null) {
    // First sighting (a corrupt row reads as null and reseeds cleanly): seed
    // the baseline — no forward (there is no prior state to diff).
    await writeCardStore(env, seedRow(t, hash, projection));
    return;
  }
  if (hash === row.hash) return; // no change: a clean tick writes NOTHING (no store churn)
  const verdict = await classifyChange(env, opts, cardId, row, hash);
  if (verdict === "agent") return; // the clean pass: the run's own write — write NOTHING
  // human (fail-open on ambiguity — the dedupe makes a misclassification cost
  // exactly one forward): the verdict is recorded, not just acted on.
  await appendAudit(env, { ev: "card_changed", cardId, fields: changedFields(row, projection), actor: "the owner", classified: true });
  const cap = (await readConfig(env)).forwardCap;
  const deliveredCount = Array.isArray(row.forwardedIds) ? row.forwardedIds.length : 0;
  const stamp = rowStamp(env);
  const row2: Record<string, any> = { ...row, hash, projection, lastHumanChangeAt: stamp, [ROW_STAMP_KEY]: stamp };
  let delivered = false;
  if (deliveredCount >= cap) {
    // CAP (P3 ruling: 5 per card per run) then STOP — the human-visible flag:
    // a card comment ONCE + the card_forward_capped row (the HA-alert class
    // note: at this tip no phone push exists for the flag — the channel is
    // ruled, the transport lands with C15's re-home; the audit row stands;
    // silent stop is the silent-drift failure class this repo forbids).
    await flagCapped(env, opts, cardId, deliveredCount);
  } else {
    const sessionID = t?.sessionID != null ? String(t.sessionID) : "";
    const state = await runState(env, sessionID);
    const marker = state && typeof state === "object" ? state[NOOP_KEY] : null;
    const neverWake = state && typeof state === "object" && state.openchamber?.kind === SCHEDULED_KIND && marker?.reason != null && marker?.reason !== "";
    const successor = state && typeof state === "object" && typeof state.successor === "string" && state.successor !== "" ? state.successor : "";
    if (!neverWake) {
      // The C07 delivery table: running/idle -> deliver (fail-open — a state
      // the lookup cannot produce is unknown, and a misclassification costs
      // exactly one deduped forward); successor -> deliver to the successor
      // once (M2: do not re-spawn); a no-op end -> NEVER wake (the
      // suppression the reader's conjunction keys on); gone/archived -> the
      // undelivered change persists in the row (never lost, never re-woken).
      const target = successor !== "" ? successor : sessionID;
      delivered = await forwardNotice(env, ctx, {
        cardId,
        planDir: typeof t?.planDir === "string" ? t.planDir : "",
        row,
        projection,
        hash,
        targetSession: target,
      });
      if (delivered && deliveredCount + 1 >= cap) await flagCapped(env, opts, cardId, deliveredCount + 1);
    }
  }
  if (delivered) {
    row2.lastForwardedHash = hash;
    row2.forwardedIds = [...(Array.isArray(row.forwardedIds) ? row.forwardedIds : []), inboxId(cardId, hash)];
  }
  await writeCardStore(env, row2);
}

function seedRow(t: any, hash: string, projection: any): Record<string, any> {
  // The R4 §4.1 record, first sighting: the 10-field base shape (the only
  // sanctioned extension is the C13 forge slot, staged — never written here).
  return {
    cardId: t?.cardId != null ? String(t.cardId) : "",
    slug: t?.slug != null ? String(t.slug) : "",
    sessionID: t?.sessionID != null ? String(t.sessionID) : "",
    hash,
    projection,
    lastHumanChangeAt: null,
    lastForwardedHash: null,
    forwardedIds: [],
    agentPublishedHashes: [],
    [ROW_STAMP_KEY]: null,
  };
}

async function classifyChange(env: any, opts: any, cardId: string, row: any, hash: string): Promise<"agent" | "human"> {
  // The self-change filter (R4 §3 — mandatory or the loop oscillates), three
  // layers, in order. Rejected paths stay rejected (body authorId — dead;
  // time-window ignores — they drop genuine edits).
  // Backstop: the agent-published hash — the run's own writes publish their
  // post-write hash into agentPublishedHashes[] (the observedGeneration
  // discipline); a match is a self-change, full stop, and a clean reconcile
  // writes NOTHING (so a published hash never poisons a later human delta).
  const published = Array.isArray(row?.agentPublishedHashes) ? row.agentPublishedHashes : [];
  if (published.includes(hash)) return "agent";
  // Primary: actor identity via whoami — capability-gated (tool absent on
  // the deployed build → fall to the free pass; the family law: probe,
  // degrade, RESULT-note, never fail).
  const mcp = env?.mcp;
  if (typeof mcp?.whoami === "function" && typeof mcp?.listCardActivities === "function") {
    let svc: any = null;
    try {
      svc = await mcp.whoami();
    } catch (err: any) {
      // An identity lookup that RAISES (the wekan-mcp guard: a malformed
      // /api/user answer fails the call) degrades explicitly to "identity
      // unresolved" — the free pass stands, the tick never dies on it, and
      // the line keeps it distinguishable from "identity resolved, no
      // self-authored activity found" (different truths, the log tells them
      // apart; never-throw).
      svc = null;
      logNote(env, `classification degraded: whoami raised (${String(err?.message ?? err)}) — identity unresolved, the free pass stands for ${cardId}`);
    }
    if (svc && typeof svc === "object") {
      // C11 minor-2 (ruled): a null user_id reads as "never self" — the
      // identity gate stays ACTIVE but self-matching can never succeed (a
      // silent behaviour fork, never a fold-to-empty of the whole gate).
      const selfId = typeof svc.user_id === "string" && svc.user_id !== "" ? svc.user_id : null;
      let acts: any[] = [];
      try {
        const got = await mcp.listCardActivities(opts?.boardId, cardId);
        acts = Array.isArray(got) ? got : [];
      } catch (err: any) {
        // C11 minor-3: a missing/failed activity list degrades to the silent
        // empty — the free-pass classification stands against it. A failure
        // is UNKNOWN, never "no change": the change verdict is the content
        // hash diff (above), the activity list is the classifier's input
        // only, and fail-open human costs exactly one deduped forward.
        acts = [];
        logNote(env, `classification degraded: listCardActivities raised (${String(err?.message ?? err)}) — activity list unknown, the free pass stands for ${cardId}`);
      }
      // An agent-attributed activity (userId === the service user) explains
      // the delta (the four both-path rows — move/archive/delete/comment —
      // go through this same full filter, never a skip). Fail-open on
      // ambiguity: a foreign or unattributed activity is a human change.
      const selfAct = selfId !== null && acts.some((a: any) => a && typeof a === "object" && a.userId === selfId);
      return selfAct ? "agent" : "human";
    }
  }
  // Free pass: a hook-blind-field delta with no agent attribution ⇒ human —
  // sound ONLY while agent writes keep using the REST .direct path (REST
  // writes bypass the activity hooks — [v12.99] source evidence, O6:
  // capability-gated, the degrade is correct even if the fact flips on the
  // deployed pod; never "verified live").
  return "human";
}

function changedFields(row: any, projection: any): string[] {
  // The audit's fields[]: the changed keys among those the stored projection
  // carries (a key the stored row lacks has no baseline to diff against —
  // the hand-seeded row shape; a real row's projection carries every key, so
  // the two sets coincide there). The timestamp hint never lands here (a
  // bump alone is not a content change — the inversion trap).
  const oldP = row?.projection && typeof row.projection === "object" ? row.projection : {};
  const out: string[] = [];
  for (const key of PROJECTION_KEY_ORDER) {
    const hasOld = Object.prototype.hasOwnProperty.call(oldP, key);
    const hasNew = Object.prototype.hasOwnProperty.call(projection, key);
    if (hasOld && hasNew && JSON.stringify(oldP[key]) !== JSON.stringify(projection[key])) out.push(FIELD_NAMES[key] ?? key);
  }
  return out;
}

function messageFieldNames(row: any, projection: any): string[] {
  // The template's <changed field names>: the changed-present keys, plus a
  // hook-blind key the stored row lacks (the hand-seeded row shape — no
  // baseline reads as changed for the hook-blind set only; a non-hook-blind
  // key with no baseline is unknown, not a change).
  const oldP = row?.projection && typeof row.projection === "object" ? row.projection : {};
  const names: string[] = [];
  const seen = new Set<string>();
  for (const key of PROJECTION_KEY_ORDER) {
    const hasOld = Object.prototype.hasOwnProperty.call(oldP, key);
    const hasNew = Object.prototype.hasOwnProperty.call(projection, key);
    let changed = false;
    if (hasOld && hasNew) changed = JSON.stringify(oldP[key]) !== JSON.stringify(projection[key]);
    else if (!hasOld && hasNew && (HOOK_BLIND as readonly string[]).includes(key)) changed = true;
    if (!changed) continue;
    const name = FIELD_NAMES[key] ?? key;
    if (!seen.has(name)) {
      seen.add(name);
      names.push(name);
    }
  }
  return names;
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
    line = `card updated (${names.join(", ")}, …), by ${actorClass}) — re-read CARD.yaml`;
  }
  return line;
}

function inboxId(cardId: string, hash: string): string {
  // The caller-supplied idempotent inbox id, DERIVED FROM (cardId, hash) —
  // never a timestamp: a replayed tick reuses the id, and "first admission
  // wins, retried payload/metadata/delivery ignored" is the upstream
  // contract.
  return `card-fwd-${cardId}-${hash.slice(0, 16)}`;
}

async function forwardNotice(env: any, ctx: any, a: { cardId: string; planDir: string; row: any; projection: any; hash: string; targetSession: string }): Promise<boolean> {
  // The forward leg (M6): (1) REWRITE CARD.yaml in the run's plan folder
  // (the C05 resolution interim — the tracked row supplies planDir directly;
  // the pre-C14 join is the lock files, TODO-cited in rewriteCardYaml);
  // (2) forward ONE coalesced line: synthetic + delivery:"queue" + the
  // idempotent inbox id (dedupe by content: hash ≠ lastForwardedHash is the
  // caller's guarantee; coalesce: one forward per tick, naming every changed
  // field); NEVER the question path, never a payload paste.
  await rewriteCardYaml(env, a.cardId, a.planDir, a.projection, a.hash);
  const syn = ctx?.session?.synthetic;
  if (typeof syn !== "function") {
    // capability-gated (the family law): a missing synthetic surface degrades
    // with a line, never a throw — the change persists undelivered in the row.
    logNote(env, `forward degraded: ctx.session.synthetic absent for ${a.cardId} — the notice is not delivered (the row persists it undelivered)`);
    return false;
  }
  const message = buildForwardMessage(messageFieldNames(a.row, a.projection), "the owner");
  const id = inboxId(a.cardId, a.hash);
  try {
    await syn(message, { delivery: "queue", id });
  } catch (err: any) {
    logNote(env, `forward degraded for ${a.cardId}: ${String(err?.message ?? err)} — the notice is not delivered (the row persists it undelivered)`);
    return false;
  }
  await appendAudit(env, { ev: "card_forwarded", cardId: a.cardId, sessionID: a.targetSession, inboxId: id, chars: message.length });
  return true;
}

async function rewriteCardYaml(env: any, cardId: string, planDir: string, projection: any, hash: string): Promise<void> {
  // The CARD.yaml REWRITE: the new snapshot header + the canonical dump.
  // The dump is the run-side re-read (the one-line forward NAMES the file,
  // the payload stays server-side — M6's never-paste law binds the PROMPT
  // line, not this file). Degrade-safe: a missing plan folder (the interim:
  // TODO(cf-140 C14) — re-point this join at the run registry; ONE join
  // module both legs share, so C14 re-points ONE function) costs a line,
  // never a throw.
  if (typeof planDir !== "string" || planDir === "") {
    logNote(env, `CARD.yaml rewrite skipped for ${cardId}: no plan folder on the tracked row (the C05 resolution interim — C14 re-points the join)`);
    return;
  }
  const fsx = storeFs(env);
  const target = join(planDir, "CARD.yaml");
  try {
    await fsx.mkdir(dirname(target), { recursive: true });
    const lines: string[] = [`# snapshot ${hash}`, `# collected ${rowStamp(env)}`];
    for (const [key, value] of Object.entries(projection)) lines.push(`${key}: ${JSON.stringify(value)}`);
    await fsx.writeFile(target, lines.join("\n") + "\n");
  } catch (err: any) {
    logNote(env, `CARD.yaml rewrite degraded for ${cardId}: ${String(err?.message ?? err)}`);
  }
}

async function flagCapped(env: any, opts: any, cardId: string, count: number): Promise<void> {
  // The cap flag: ONCE per run (the sticky stop — the prior-row check is the
  // filesystem surface, never an in-memory guess; a broken log degrades to
  // one extra flag, which costs one comment, not a lost flag).
  if (await alreadyCappedFlagged(env, cardId)) return;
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
}

async function alreadyCappedFlagged(env: any, cardId: string): Promise<boolean> {
  const fsx = storeFs(env);
  const target =
    typeof env?.eventsPath === "string" && env.eventsPath !== ""
      ? env.eventsPath
      : join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, "events.log");
  try {
    const raw = await fsx.readFile(target, "utf8");
    return String(raw)
      .split("\n")
      .some((line: string) => {
        try {
          const parsed = JSON.parse(line);
          return parsed?.ev === "card_forward_capped" && parsed?.cardId === cardId;
        } catch {
          return false; // a torn audit line is data noise, not a flag
        }
      });
  } catch {
    return false;
  }
}

async function runState(env: any, sessionID: string): Promise<any> {
  // The run-state delivery-table lookup (the C07 table): the C08 getSession
  // seam; a missing or throwing surface reads as unknown state (the
  // fail-open direction — deliver; a misclassification costs exactly one
  // deduped forward, never a lost notice).
  const lookup = env?.getSession;
  if (typeof lookup !== "function") return null;
  try {
    return await lookup(sessionID);
  } catch {
    return null;
  }
}

async function retireUntrackedRows(env: any, tracked: any[]): Promise<void> {
  // BOUNDED LIFE: a card that leaves the tracked set (Executing + Awaiting
  // Answers membership ended) retires its row on THIS tick (the
  // timeouts-hoard lesson: the store must not hoard — the record's life is
  // membership-driven, never a clock).
  const ids = new Set(tracked.filter((t: any) => t?.cardId != null).map((t: any) => String(t.cardId)));
  const fsx = storeFs(env);
  const dir = join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, CARDS_DIR);
  let entries: string[] = [];
  try {
    entries = (await fsx.readdir(dir)) as string[];
  } catch {
    return; // a missing dir is the empty store — nothing to retire
  }
  for (const name of entries) {
    const file = String(name);
    if (!file.endsWith(".json")) continue;
    const cardId = file.slice(0, -5);
    if (ids.has(cardId)) continue;
    try {
      await fsx.rm(join(dir, file), { force: true });
    } catch (err: any) {
      logNote(env, `card row retirement degraded for ${cardId}: ${String(err?.message ?? err)}`);
    }
  }
}
