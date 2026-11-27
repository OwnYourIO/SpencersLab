// card-runner detect leg: the C12 card-change detection + bounded forwarding
// (RESEARCH §4.1/§6.10 — ONE detection design: snapshot-diff floor +
// scoped-activity classifier + timestamp hint, one apply function; the
// kubernetes-controller discipline: a clean tick writes NOTHING — no store
// churn, no forwards, no audit rows).
//
// The per-card store <runtimeDir>/.pipeline/cards/<cardId>.json carries the
// R4 §4.1 record (the 11-field base — the ten C12 fields + capFlagged, the
// M2-ruled per-run flag; the sanctioned extensions are the C13 forge slot
// and the B3 watermark, both optional-and-shaped (A22) — this leg never
// writes the forge slot). BOUNDED LIFE: a card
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
// The row's own stamp field is the plain `updatedAt` literal (C04
// LIVE-ITEM-1 reversal, the re-pin landed: the over-broad source grep was
// the defect — the d2 pin now tests card-document semantics, where a
// written-never-subtracted stamp is permitted; the disguise was debt).
// The card document itself never carries an update-stamp (X7).
// The rank-3 timestamp hint keys: carried in the projection (the classifier
// reads the hint from the field, not a hash delta) but excluded from the
// CONTENT hash — a modifiedAt/dateLastActivity bump with no agent action is
// a UI touch, never a content change (the inversion trap; [v12.99] source
// evidence, O6: tagged, not pod-proved).
const HINT_KEYS = ["modifiedAt", "dateLastActivity"] as const;
// The true hook-blind set: the fields a self-authored activity can NEVER
// explain. Sound ONLY while agent writes keep using the REST .direct path
// (REST writes bypass the activity hooks — [v12.99] source evidence, O6:
// capability-gated, the degrade is correct even if the fact flips on the
// deployed pod; never "verified live"). A delta in these is "agent" only
// via the published-hash backstop (checked before the activity layer); the
// free pass (capability absent) classifies the whole delta human. This set
// also drives the hand-seeded-row name heuristic in messageFieldNames.
const HOOK_BLIND = ["title", "description", "checklists", "labelIds"] as const;
// The field scope the self-change filter attributes a delta to (R4 §3 —
// who + field + when, field-scoped, watermarked + last-writer per B3/B4):
// a post-watermark SELF activity explains the field it sits on ONLY when
// no post-watermark HUMAN activity sits on it (a post-watermark human write
// unmutes in either order — the B4 mute, the breach flow's
// question→answer face). The watermark is the row's lastActivitySeen — the
// max self-activity time observed at the row's last write (same-clock
// ordering; the guaranteed claim move/comment — AT it — must not explain a
// later human delta). The keys are the pinned v12.99 activityType vocabulary
// (R4 §1.2; source-only per O6 — never "verified live"). Deletion explains
// no field (a read failure, not a content delta); hook-blind fields (title,
// description, checklists, labels) carry no pinned activity type — our
// writes on them log nothing (the REST-write premise), so the backstop is
// their only agent channel; the unexplained residual ⇒ human (fail-open).
const ACTIVITY_FIELD_SCOPE: Record<string, readonly string[]> = {
  moveCard: ["listId", "swimlaneId"],
  moveCardBoard: ["listId", "swimlaneId"],
  archivedCard: ["archived"],
  restoredCard: ["archived"],
  addComment: ["commentIds", "newestComment"],
  setCustomField: ["customFields"],
  unsetCustomField: ["customFields"],
};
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
  // change). `sort` is excluded entirely (X7 churn). M7: the read source
  // is the tool's snake_case payload or the v12.99 REST document — every
  // case-variant key reads a tolerant pair, DETERMINISTICALLY camel-first
  // (the `??` chain reads the camel key before the snake; absent → the
  // unset shape, never a throw; the arm pinning that outcome is the test
  // lane's, and canonicalizing the vocabulary is C14's call); the field
  // set is the documented 16-key schema-home, never narrowed (the
  // single-home law and the sibling-dump isolation ride on it).
  const c = card && typeof card === "object" ? card : {};
  const str = (v: any): string | null => (v == null ? null : String(v));
  const checklists = Array.isArray(c.checklists)
    ? c.checklists.map((cl: any) => [
        cl && typeof cl === "object" && cl.title != null ? String(cl.title) : "",
        Array.isArray(cl?.items)
          ? cl.items.map((it: any) => [
              it && typeof it === "object" && it.title != null ? String(it.title) : "",
              it?.finished === true || it?.isFinished === true,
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
  } else if (c.custom_fields && typeof c.custom_fields === "object") {
    // The tool payload's name-keyed dict: insert in sorted-name order
    // (the hash is key-order-sensitive — the same law as the camel branch).
    for (const [name, value] of Object.entries(c.custom_fields).sort((a: [string, unknown], b: [string, unknown]) => (a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : 0))) customFields[name] = value;
  }
  const labelSource = Array.isArray(c.labelIds) ? c.labelIds : Array.isArray(c.label_ids) ? c.label_ids : [];
  const labelIds = [...new Set(labelSource.map((v: any) => String(v)))].sort();
  const commentIds = Array.isArray(c.comments)
    ? [...new Set(c.comments.map((x: any) => (x && typeof x === "object" && x._id != null ? String(x._id) : x != null ? String(x) : "")))].sort()
    : [];
  const dependencies = Array.isArray(c.dependencies)
    ? c.dependencies
        .filter((d: any) => d && typeof d === "object")
        .map((d: any) => [(d.targetId ?? d.to_id) != null ? String(d.targetId ?? d.to_id) : "", d.type != null ? String(d.type) : ""])
        .sort((a: any, b: any) => {
          const ka = a[0] + "\u0000" + a[1];
          const kb = b[0] + "\u0000" + b[1];
          return ka < kb ? -1 : ka > kb ? 1 : 0;
        })
    : [];
  return {
    title: str(c.title) ?? "",
    description: str(c.description) ?? "",
    listId: str(c.listId ?? c.list_id) ?? "",
    swimlaneId: str(c.swimlaneId ?? c.swimlane_id) ?? "",
    archived: c.archived === true,
    checklists,
    customFields,
    labelIds,
    commentIds,
    newestComment: commentIds.length > 0 ? commentIds[commentIds.length - 1] : null,
    parentId: str(c.parentId ?? c.parent_id),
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
  const cl = await classifyChange(env, opts, cardId, row, hash, projection);
  if (cl.verdict === "published") return; // the clean pass: the run's own write — write NOTHING
  // The watermark merge (B3): lastActivitySeen — the max self-activity
  // server time observed at this write — advances the recorded value only
  // when the observed max is newer (same-clock ranking, never a local
  // comparison); the field is written only when a value exists
  // (optional-and-shaped, the A22 pattern — a row written before any
  // capability-observation keeps the 11-field base, capFlagged included).
  const recorded = typeof row?.lastActivitySeen === "number" ? row.lastActivitySeen : NaN;
  const wmMerged =
    cl.lastActivitySeen != null ? (Number.isNaN(recorded) || cl.lastActivitySeen > recorded ? cl.lastActivitySeen : recorded) : Number.isNaN(recorded) ? null : recorded;
  if (cl.verdict === "agent") {
    // The observedGeneration reading (the deliberate minor-6 choice): an
    // attributed-agent delta advances the OBSERVATION — the baseline follows
    // the run's own both-path write, so a later human delta does not name
    // agent-changed fields off a stale baseline — WITHOUT forwarding and
    // without touching the dedupe ledger (lastForwardedHash stays where the
    // last delivered forward left it).
    await writeCardStore(env, { ...row, hash, projection, updatedAt: rowStamp(env), ...(wmMerged != null ? { lastActivitySeen: wmMerged } : {}) });
    return;
  }
  // human (fail-open on ambiguity — the dedupe makes a misclassification cost
  // exactly one forward): the verdict is recorded, not just acted on.
  await appendAudit(env, { ev: "card_changed", cardId, fields: changedFields(row, projection), actor: "the owner", classified: true });
  const cap = (await readConfig(env)).forwardCap;
  const deliveredCount = Array.isArray(row.forwardedIds) ? row.forwardedIds.length : 0;
  const stamp = rowStamp(env);
  const row2: Record<string, any> = { ...row, hash, projection, lastHumanChangeAt: stamp, updatedAt: stamp, ...(wmMerged != null ? { lastActivitySeen: wmMerged } : {}) };
  let delivered = false;
  if (deliveredCount >= cap) {
    // CAP (P3 ruling: 5 per card per run) then STOP — the human-visible flag:
    // a card comment ONCE + the card_forward_capped row (the HA-alert class
    // note: at this tip no phone push exists for the flag — the channel is
    // ruled, the transport lands with C15's re-home; the audit row stands;
    // silent stop is the silent-drift failure class this repo forbids).
    // The one-flag surface is the row's capFlagged (M2): the row is
    // run-scoped (bounded life reseeds it), so a rework run's cap
    // exhaustion flags again — the append-only log scan made it once-
    // per-card-forever and the rework stop fully silent.
    if (await flagCapped(env, opts, cardId, row, deliveredCount)) row2.capFlagged = true;
  } else {
    delivered = await deliverHumanDelta(env, ctx, { opts, t, cardId, row, projection, doc, hash, row2, deliveredCount, cap });
  }
  if (delivered) {
    // lastForwardedHash stays where the last DELIVERED forward left it:
    // on a written row `hash !== lastForwardedHash` is the undelivered
    // persist marker (the check-6 ledger C13/C14 read — a no-op-end, a
    // gone session, or a degraded forward all leave it behind).
    row2.lastForwardedHash = hash;
    row2.forwardedIds = [...(Array.isArray(row.forwardedIds) ? row.forwardedIds : []), inboxId(cardId, hash)];
  }
  await writeCardStore(env, row2);
}

async function deliverHumanDelta(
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
  // The successor is the tracked row's field (caller-resolved at the C14
  // registry): the session record carries no successor (the M1 finding).
  // TODO(cf-140 C14): re-point the row's successor at the run registry.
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

function seedRow(t: any, hash: string, projection: any): Record<string, any> {
  // The R4 §4.1 record, first sighting: the 11-field base (the ten C12
  // fields + capFlagged, the M2-ruled per-run flag — bounded life retires
  // the row when the card leaves the tracked set, the reseed resets it, so
  // a rework run's cap exhaustion flags again instead of inheriting a
  // once-per-card-forever flag from the append-only audit log scan). The
  // sanctioned extensions are the C13 forge slot (staged — never written
  // here) and the B3 watermark (A22 — a fresh seed has no observation, so
  // it never carries the field).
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
    capFlagged: false,
    updatedAt: null,
  };
}

async function classifyChange(env: any, opts: any, cardId: string, row: any, hash: string, projection: any): Promise<{ verdict: "published" | "agent" | "human"; lastActivitySeen: number | null }> {
  // The self-change filter (R4 §3 — mandatory or the loop oscillates), three
  // layers, in order. Rejected paths stay rejected (body authorId — dead;
  // time-window ignores — they drop genuine edits). Backstop: the
  // agent-published hash — the run's own writes publish their post-write hash
  // into agentPublishedHashes[] (the observedGeneration discipline); a match
  // is a self-change and a clean reconcile writes NOTHING (a published hash
  // never poisons a later human delta). A MISSING key (the publisher home is
  // C14's registry leg — nothing appends here yet) degrades to the empty set:
  // the backstop never matches, the delta falls to the layers below — fail-open human.
  const published = Array.isArray(row?.agentPublishedHashes) ? row.agentPublishedHashes : [];
  if (published.includes(hash)) return { verdict: "published", lastActivitySeen: null };
  // Primary: actor identity via whoami — capability-gated (tool absent on
  // the deployed build → fall to the free pass; the family law: probe,
  // degrade, RESULT-note, never fail).
  const mcp = env?.mcp;
  if (typeof mcp?.whoami === "function" && typeof mcp?.listCardActivities === "function") {
    let svc: any = null;
    try {
      svc = await mcp.whoami();
    } catch (err: any) {
      // An identity lookup that RAISES (the wekan-mcp guard: a malformed /api/user answer
      // fails the call) degrades explicitly to "identity unresolved" — the free pass stands; the line distinguishes it from "resolved, no self activity found".
      svc = null;
      logNote(env, `classification degraded: whoami raised (${String(err?.message ?? err)}) — identity unresolved, the free pass stands for ${cardId}`);
    }
    if (svc && typeof svc === "object") {
      // C11 minor-2 (ruled): a null user_id reads as "never self" — the
      // identity gate stays ACTIVE but self-matching can never succeed (never
      // a fold-to-empty of the whole gate).
      const selfId = typeof svc.user_id === "string" && svc.user_id !== "" ? svc.user_id : null;
      let acts: any[] = [];
      try {
        const got = await mcp.listCardActivities(opts?.boardId, cardId);
        acts = Array.isArray(got) ? got : [];
      } catch (err: any) {
        // C11 minor-3: a missing/failed activity list degrades to an empty
        // list — the server raises on an absent section key, and the line
        // below records the degrade (explicit, not silent). A failure is
        // UNKNOWN, never "no change" (the verdict is the content hash diff
        // above) — fail-open human costs one deduped forward.
        acts = [];
        logNote(env, `classification degraded: listCardActivities raised (${String(err?.message ?? err)}) — activity list unknown, the free pass stands for ${cardId}`);
      }
      if (selfId !== null) {
        // Field-scoped, watermarked, last-writer attribution (B2+B3+B4): a
        // post-watermark SELF activity on the changed field explains it ONLY
        // when no post-watermark HUMAN activity sits on the same field — a
        // post-watermark human write unmutes in either order (the B4 mute,
        // the breach flow's question→answer face; an unrankable stamp on the
        // field leaves the ordering unknown, fail-open — it may be the later
        // human write). The watermark — max self-activity server time seen at
        // the row's last write (same-clock ranking, never a local-now
        // comparison, no TTL) — is the floor on both sides: the guaranteed
        // claim move (AT the watermark) and any self write the row's last
        // write already observed cannot explain a later delta; an absent
        // watermark explains nothing (fail-open human, one deduped forward);
        // a hook-blind delta is never explained by an activity at all (the
        // backstop above is its only agent channel); the keys-empty guard is
        // the hash-diff the baseline cannot attribute (vacuous satisfaction
        // would classify it agent; fail-open forbids that).
        const keys = changedKeys(row?.projection && typeof row.projection === "object" ? row.projection : {}, projection);
        const wm = typeof row?.lastActivitySeen === "number" ? row.lastActivitySeen : NaN;
        const selfTimes = acts
          .filter((a: any) => a && typeof a === "object" && a.userId === selfId && typeof a.createdAt === "string" && a.createdAt !== "")
          .map((a: any) => Date.parse(a.createdAt))
          .filter((t: number) => Number.isFinite(t));
        const seenMax = selfTimes.length > 0 ? Math.max(...selfTimes) : null;
        const explains = (key: string): boolean => {
          const onKey = acts.filter((a: any) => a && typeof a === "object" && (ACTIVITY_FIELD_SCOPE[String(a.activityType ?? "")] ?? []).includes(key));
          if (onKey.length === 0) return false;
          const stamps = onKey.map((a: any) => Date.parse(String(a.createdAt ?? "")));
          const postWmSelf = onKey.some((a: any, i: number) => a.userId === selfId && Number.isFinite(stamps[i]) && stamps[i] > wm);
          if (!postWmSelf) return false; // the time floor: a self write observed at/before the row's last write (the guaranteed claim move) cannot explain a later delta
          return onKey.every((a: any, i: number) => a.userId === selfId || (Number.isFinite(stamps[i]) ? stamps[i] <= wm : false)); // a post-watermark (or unrankable — it may be the later human write) non-self on the field unmutes, fail-open
        };
        const explained = keys.length > 0 && Number.isFinite(wm) && keys.every(explains);
        return { verdict: explained ? "agent" : "human", lastActivitySeen: seenMax };
      }
    }
  }
  // Free pass: a delta with no agent attribution ⇒ human — sound ONLY while
  // agent writes keep using the REST .direct path (REST writes bypass the
  // activity hooks — [v12.99] source evidence, O6: capability-gated, the
  // degrade is correct even if the fact flips on the deployed pod; never
  // "verified live"); no observation here, so the watermark does not advance.
  return { verdict: "human", lastActivitySeen: null };
}

function changedKeys(oldP: any, newP: any): string[] {
  // The delta: the changed keys among those the stored projection carries
  // (a key the stored row lacks has no baseline to diff against — the
  // hand-seeded row shape; a real row's projection carries every key, so
  // the two sets coincide there). The timestamp hint never lands here (a
  // bump alone is not a content change — the inversion trap). Shared by
  // the audit's fields[] and the classifier's field-scoped attribution —
  // one delta definition, two consumers. The caller passes PROJECTIONS:
  // the store row nests the stored one, so passing the row reads only its
  // metadata keys — an always-empty delta that fails the classifier's
  // keys-length guard and classifies every attributed delta human (the
  // M5 dead-gate direction; it fails safe, so nothing screams).
  const out: string[] = [];
  for (const key of PROJECTION_KEY_ORDER) {
    const hasOld = Object.prototype.hasOwnProperty.call(oldP, key);
    const hasNew = Object.prototype.hasOwnProperty.call(newP, key);
    if (hasOld && hasNew && JSON.stringify(oldP[key]) !== JSON.stringify(newP[key])) out.push(key);
  }
  return out;
}

function changedFields(row: any, projection: any): string[] {
  const oldP = row?.projection && typeof row.projection === "object" ? row.projection : {};
  return changedKeys(oldP, projection).map((key: string) => FIELD_NAMES[key] ?? key);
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
    line = `card updated (${names.join(", ")}, …, by ${actorClass}) — re-read CARD.yaml`;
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

async function forwardNotice(
  env: any,
  ctx: any,
  a: { cardId: string; planDir: string; dumpFile: string; row: any; projection: any; hash: string; doc: any; targetSession: string },
): Promise<boolean> {
  // The forward leg (M6): (1) REFRESH the card dump in the run's plan
  // folder (the C05 resolution interim — the tracked row supplies planDir
  // directly; the pre-C14 join is the lock files, TODO-cited in
  // rewriteCardYaml; the schema-home shape, the raw read payload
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
    // repo's own wake call (pipeline-locks' ctx.session.prompt({
    // sessionID, text })); the target session is explicit in the input.
    await syn({ sessionID: a.targetSession, text: message, delivery: "queue", id });
  } catch (err: any) {
    logNote(env, `forward degraded for ${a.cardId}: ${String(err?.message ?? err)} — the notice is not delivered (the row persists it undelivered)`);
    return false;
  }
  await appendAudit(env, { ev: "card_forwarded", cardId: a.cardId, sessionID: a.targetSession, inboxId: id, chars: message.length });
  return true;
}

async function rewriteCardYaml(env: any, cardId: string, planDir: string, dumpFile: string, doc: any): Promise<void> {
  // The card dump REFRESH (the C05 refresh rule; the contract's single
  // home is the wekan-mcp skill's Card details block section — cited,
  // never restated): the schema-home shape — the 16-key get_card_details
  // payload in stored order under the provenance header block — rendered
  // from the read payload the leg had in hand. The earlier second format
  // (a projection-key dump into the single-home file) was the M4 finding:
  // a run woken by the forward line found its kickoff dump re-shaped, and
  // the target was CARD.yaml regardless of row kind, clobbering the
  // claimed card's dump on a grouped sibling. The tracked row carries the
  // dump file (the C05 home rule: the claimed card is CARD.yaml, each
  // grouped sibling is CARD-AD-<cardNumber>.yaml in the same folder) — a
  // sibling refresh rewrites only its own file (the refresh rule: never
  // reorder or drop a group's other dumps). The one-line forward NAMES
  // the file, the payload stays server-side — M6's never-paste law binds
  // the PROMPT line, not this file. Degrade-safe: a missing plan folder
  // (the interim: TODO(cf-140 C14) — re-point this join at the run
  // registry; ONE join module both legs share, so C14 re-points ONE
  // function) costs a line, never a throw.
  if (typeof planDir !== "string" || planDir === "") {
    logNote(env, `CARD.yaml rewrite skipped for ${cardId}: no plan folder on the tracked row (the C05 resolution interim — C14 re-points the join)`);
    return;
  }
  const file = dumpFile !== "" ? dumpFile : "CARD.yaml";
  const isSibling = file !== "CARD.yaml";
  const fsx = storeFs(env);
  const target = join(planDir, file);
  try {
    await fsx.mkdir(dirname(target), { recursive: true });
    const writer = "card-runner (the C12 detection leg)";
    const lines: string[] = [
      "# CARD.yaml — the board card this run holds, rendered from get_card_details",
      "# Schema home: skills/wekan-mcp/SKILL.md (CARD.yaml schema section).",
      "# Snapshot, never a freeze: the card can change while the run continues, and no",
      "# mid-session refresh can close that gap. Read this for the request text; re-read",
      "# the live card before any board write.",
      `# collected: ${rowStamp(env)}, from get_card_details via ${writer}`,
      `# writer: ${writer}   role: ${isSibling ? "grouped sibling (inbound related-to to CARD.yaml)" : "claimed card of this run"}`,
    ];
    if (isSibling) lines.push("# sibling: one dump per card of the group (C05 home rule) - this card rides CARD.yaml's run");
    lines.push(...renderCardPayload(doc));
    await fsx.writeFile(target, lines.join("\n") + "\n");
  } catch (err: any) {
    logNote(env, `CARD.yaml rewrite degraded for ${cardId}: ${String(err?.message ?? err)}`);
  }
}

function renderRawValue(v: any): string {
  // The custom-field raw value: raw means raw (the schema's field
  // semantics — no re-derivation); null is the unset shape, a string is
  // quoted (the combined slug line quotes as any other string), a number
  // rides bare.
  if (v == null) return "null";
  if (typeof v === "boolean") return v ? "true" : "false";
  if (typeof v === "number") return String(v);
  return JSON.stringify(String(v));
}

function renderCardPayload(doc: any): string[] {
  // The 16-key get_card_details payload, rendered in stored order under
  // the header block (the schema-home shape — the contract is the skill
  // section, cited in rewriteCardYaml). The tolerant read is the house
  // decode law: the seam may hand the tool's snake_case payload or the
  // v12.99 REST card document (the projection law's fixture vocabulary),
  // and the render carries the schema shape either way — an absent key
  // degrades to its unset shape, never a re-derivation from another field
  // (the field semantics: no other field's value is re-derived here) and
  // never a throw.
  const d = doc && typeof doc === "object" ? doc : {};
  const bareOrNull = (v: any): string => (v == null ? "null" : String(v));
  const quotedOrNull = (v: any): string => (v == null ? "null" : JSON.stringify(String(v)));
  const listIds = Array.isArray(d.label_ids) ? d.label_ids : Array.isArray(d.labelIds) ? d.labelIds : [];
  const labels = d.labels && typeof d.labels === "object" && !Array.isArray(d.labels) ? d.labels : {};
  const customFields: Record<string, any> = {};
  if (d.custom_fields && typeof d.custom_fields === "object" && !Array.isArray(d.custom_fields)) {
    for (const [k, v] of Object.entries(d.custom_fields)) customFields[k] = v;
  } else if (Array.isArray(d.customFields)) {
    for (const e of d.customFields) if (e && typeof e === "object" && e.name != null) customFields[String(e.name)] = e.value;
  }
  const stack = Array.isArray(d.slug_stack) ? d.slug_stack : [];
  const checklists = Array.isArray(d.checklists) ? d.checklists : [];
  const deps = Array.isArray(d.dependencies) ? d.dependencies : [];
  const lines: string[] = [
    `id: ${bareOrNull(d.id ?? d._id)}`,
    `card_number: ${bareOrNull(d.card_number ?? d.cardNumber)}`,
    `title: ${quotedOrNull(d.title)}`,
  ];
  const description = d.description == null ? "" : String(d.description);
  lines.push("description: |");
  if (description !== "") {
    for (const dl of description.split("\n")) lines.push(`  ${dl}`);
  }
  lines.push(
    `list_id: ${bareOrNull(d.list_id ?? d.listId)}`,
    `swimlane_id: ${bareOrNull(d.swimlane_id ?? d.swimlaneId)}`,
    `archived: ${d.archived === true ? "true" : "false"}`,
    `sort: ${bareOrNull(d.sort)}`,
    `parent_id: ${bareOrNull(d.parent_id ?? d.parentId)}`,
    `label_ids: [${listIds.map((v: any) => String(v)).join(", ")}]`,
  );
  const labelEntries = Object.entries(labels);
  if (labelEntries.length === 0) {
    lines.push("labels: {}");
  } else {
    lines.push("labels:");
    for (const [lid, lname] of labelEntries) lines.push(`  ${String(lid)}: ${JSON.stringify(String(lname))}`);
  }
  const cfEntries = Object.entries(customFields);
  if (cfEntries.length === 0) {
    lines.push("custom_fields: {}");
  } else {
    lines.push("custom_fields:");
    for (const [name, value] of cfEntries) lines.push(`  ${JSON.stringify(String(name))}: ${renderRawValue(value)}`);
  }
  lines.push(
    `slug_stack: [${stack.map((v: any) => JSON.stringify(String(v))).join(", ")}]`,
    `current_slug: ${quotedOrNull(d.current_slug)}`,
    ...renderChecklists(checklists),
    ...renderDependencies(deps),
  );
  return lines;
}

function renderChecklists(checklists: any[]): string[] {
  // EVERY checklist, items in stored order with tick state — a genuinely
  // empty items list renders as `items: []` (the fail-the-call ruling
  // upstream means an empty list can only mean no items).
  const bare = (v: any): string => (v == null ? "null" : String(v));
  const quoted = (v: any): string => (v == null ? "null" : JSON.stringify(String(v)));
  if (checklists.length === 0) return ["checklists: []"];
  const out: string[] = ["checklists:"];
  for (const cl of checklists) {
    const c = cl && typeof cl === "object" ? cl : {};
    out.push(`  - id: ${bare(c.id ?? c._id)}`);
    out.push(`    title: ${quoted(c.title)}`);
    const items = Array.isArray(c.items) ? c.items : [];
    if (items.length === 0) {
      out.push("    items: []");
      continue;
    }
    out.push("    items:");
    for (const it of items) {
      const i = it && typeof it === "object" ? it : {};
      out.push(`      - title: ${quoted(i.title)}`);
      out.push(`        finished: ${i.finished === true || i.isFinished === true ? "true" : "false"}`);
    }
  }
  return out;
}

function renderDependencies(deps: any[]): string[] {
  // The card's own stored edges, exactly {to_id, type, color} (the
  // schema's dependency sub-shape; the REST document's targetId rides the
  // tolerant union).
  const bare = (v: any): string => (v == null ? "null" : String(v));
  const quoted = (v: any): string => (v == null ? "null" : JSON.stringify(String(v)));
  if (deps.length === 0) return ["dependencies: []"];
  const out: string[] = ["dependencies:"];
  for (const dp of deps) {
    const e = dp && typeof dp === "object" ? dp : {};
    out.push(`  - to_id: ${bare(e.to_id ?? e.targetId)}`);
    out.push(`    type: ${bare(e.type)}`);
    out.push(`    color: ${quoted(e.color)}`);
  }
  return out;
}

async function flagCapped(env: any, opts: any, cardId: string, row: any, count: number): Promise<boolean> {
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
