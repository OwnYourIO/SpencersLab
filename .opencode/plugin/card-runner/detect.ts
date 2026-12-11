// card-runner detect leg — the STORE + PROJECTION + ORCHESTRATION core (the C12
// detection leg, split out by family at C22: the classification, forwarding and
// rendering families now live in the sibling detect-*.ts sub-legs reached
// through the barrel; every body here stays byte-identical to the pre-split leg).
//
// The per-card store <runtimeDir>/.pipeline/cards/<cardId>.json carries the
// R4 §4.1 record (the 11-field base — the ten C12 fields + capFlagged, the
// M2-ruled per-run flag; the sanctioned extensions are the C13 forge slot
// and the B3 watermark, both optional-and-shaped (A22) — this leg never
// writes the forge slot). BOUNDED LIFE: a card that leaves the tracked set
// (Executing + Awaiting Answers membership ends) retires its row on a later
// tick (the timeouts-hoard lesson: bound the store's life when membership
// ends, never on a clock).
//
// THE ONE apply function (the kubernetes-controller discipline): detection,
// classification and forwarding funnel through a single idempotent pass — a
// clean tick writes NOTHING (no store churn, no forwards, no audit rows). The
// canonical projection law (R4 Rank-1) is projectCard below; the classifier
// and the forward leg reach their seams through the barrel.
//
// Star shape (C21): this leg imports the core leg and the barrel's cross-leg
// seams (classifyChange, changedFields, deliverHumanDelta, flagCapped, inboxId)
// plus the localIso leaf (whose single home is the barrel per cf96-tz t2) —
// never a sibling detection leg. No module-scope side effects: every
// cross-module read defers to call time, so the barrel-stays-the-sole-entry law
// holds (a leg loaded as an entry point crashes on the barrel's eager
// Object.assign TDZ — a designed state, never a support path).
//
// CLOCK LAW (jump-safe by shape, the 2026-11-26 incident ruling): this leg
// performs NO elapsed-time arithmetic — the hash compares CONTENT (hash ≠
// lastForwardedHash drives forwards; coalesce/cap are count-based), the
// modifiedAt/dateLastActivity stamps are WeKan-SERVER-side values
// hashed-and-classified (a different clock, never subtracted from a local now),
// and the bounded life is membership-driven. The single named clock site is
// rowStamp (stamps through the env.now seam + the localIso leaf, re-exported by
// the barrel for the render leg); no TTL, no age filter, no "changed within X"
// window exists here.
//
// O6 discipline (ruled 2026-11-23): the classifier's factual floor — REST
// writes bypassing the activity hooks, modifiedAt/dateLastActivity bumping on
// UI writes only — is TAG-PINNED SOURCE evidence ([v12.99]), NOT pod-proved
// until the owner's C19 probes. Every mechanism that leans on those facts stays
// capability-gated with a degrade that is correct even if a fact flips on the
// deployed pod (snapshot-diff is the floor precisely because it needs none of
// them); the comments name the evidence class, never "verified live".
import { randomUUID, createHash } from "node:crypto";
import { join } from "node:path";
import { appendAudit, logNote, readConfig, RUNTIME_DIR, storeFs } from "./core.ts";
import { classifyChange, changedFields, deliverHumanDelta, flagCapped, inboxId, localIso } from "./index.ts";

const CARDS_DIR = "cards";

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

// The single named clock site (the clock law): every stamp this leg writes
// flows through here — the env.now seam + the localIso leaf. Stamps are
// RECORDED values (the row's lastHumanChangeAt / stamp, the audit rows' at):
// nothing in this leg subtracts one from another, and no forward action is
// ever gated on a timestamp alone.
export function rowStamp(env: any): string {
  return localIso(typeof env?.now === "function" ? env.now() : undefined);
}

// The comment ID-SET (cf-169 D5a): the ids ride two host shapes — the 17-key
// tool payload's capped BLOCK (`comments.items`) and the older REST document's
// flat array (Mongo `_id`). Stringifying an object item whole, the pre-D5
// fall-through, churned the content hash on comment COUNT — the run's own claim
// comment included — so the classifier read the agent's own write as a
// human-changed-the-card signal (EXPLORE §5). Ids only enter: comment text and
// the block's own metadata (total/overflow/timestamps) are read answers, not
// card edits.
function commentIdSet(card: any): string[] {
  const source: any[] = Array.isArray(card.comments)
    ? card.comments
    : card.comments && typeof card.comments === "object" && Array.isArray(card.comments.items)
      ? card.comments.items
      : [];
  return [...new Set(source.map((x: any) => (x && typeof x === "object" ? x.id ?? x._id : x)).filter((id: any) => id != null).map((id: any) => String(id)))].sort();
}

export function projectCard(card: any): Record<string, any> {
  // The canonical projection (R4 Rank-1 field law, VERBATIM discipline).
  // Order-independence where the law says: custom fields NAME-KEYED (sorted
  // names), labelIds a SORTED SET, the comment ID-SET + newest id
  // (the lexicographic max — comment timestamps are unreliable; the ids read
  // from the tool's capped block or the REST document's array, id-first), the
  // dependency-edge SET (sorted). Order where the law says it matters:
  // checklist (title, finished) pairs in STORED ORDER (a reorder is a real
  // change). `sort` is excluded entirely (X7 churn). M7: the read source
  // is the tool's snake_case payload or the v12.99 REST document — every
  // case-variant key reads a tolerant pair, deterministically first-non-
  // null camel-then-snake (the `??` chain: an unset camel key falls to the
  // snake twin; BOTH present answers the camel one — the C13-pinned shape;
  // absent falls to the unset shape, never a throw). Canonical form is the
  // TOOL payload (snake_case, the live get_card_details home) — the REST
  // camel twin is tolerated on read, never rewritten. The NULL case is
  // ruled (C14): a present-null answer equals an absent one — an unset
  // value must not hash differently by host shape, so custom-field
  // entries with a null value drop from the projection exactly as missing
  // ones do (the `??` chains already agree). The field set is the
  // documented 17-key schema-home, never narrowed (the single-home law and
  // the sibling-dump isolation ride on it).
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
      if (entry && typeof entry === "object" && entry.name != null && entry.value != null) customFields[String(entry.name)] = entry.value;
    }
  } else if (c.custom_fields && typeof c.custom_fields === "object") {
    // The tool payload's name-keyed dict: insert in sorted-name order
    // (the hash is key-order-sensitive — the same law as the camel branch).
    // Present-null values drop with the camel branch's law: unset is unset.
    for (const [name, value] of Object.entries(c.custom_fields).sort((a: [string, unknown], b: [string, unknown]) => (a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : 0))) if (value != null) customFields[name] = value;
  }
  const labelSource = Array.isArray(c.labelIds) ? c.labelIds : Array.isArray(c.label_ids) ? c.label_ids : [];
  const labelIds = [...new Set(labelSource.map((v: any) => String(v)))].sort();
  const commentIds = commentIdSet(c);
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
