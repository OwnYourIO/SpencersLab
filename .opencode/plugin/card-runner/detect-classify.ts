// card-runner detect leg — the CLASSIFICATION family (cf-140 C12 detection,
// split out of detect.ts at C22 as a zero-behaviour move: every body below is
// byte-identical to the pre-split leg, only the module home + the `export`
// keywords the barrel re-export needs changed). The self-change filter
// (R4 §3): who + field + when, field-scoped, watermarked + last-writer;
// rejected paths stay rejected (body authorId — dead; time-window ignores —
// they drop genuine edits).
//
// Star shape (C21): this sub-leg imports the core leg only — never a sibling
// detection leg; the barrel wires it to the others by re-export. No
// module-scope side effects: only local consts and function declarations, so
// every cross-module read defers to call time.
//
// CLOCK LAW (jump-safe by shape): the watermark ranks two WeKan-SERVER stamps
// (a parsed activity createdAt against the row's lastActivitySeen) — same-clock
// ranking, never a local-now subtraction. No Date.now() appears in this module.
import { logNote } from "./core.ts";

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

export async function classifyChange(env: any, opts: any, cardId: string, row: any, hash: string, projection: any): Promise<{ verdict: "published" | "agent" | "human"; lastActivitySeen: number | null }> {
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

export function changedFields(row: any, projection: any): string[] {
  const oldP = row?.projection && typeof row.projection === "object" ? row.projection : {};
  return changedKeys(oldP, projection).map((key: string) => FIELD_NAMES[key] ?? key);
}

export function messageFieldNames(row: any, projection: any): string[] {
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
