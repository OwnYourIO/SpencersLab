// C12 acceptance checks (2026/2026-11-cf-140-feat-agent-card-reconcile): the
// card-runner CARD-CHANGE DETECTION + BOUNDED FORWARDING leg — ONE detection
// design (RESEARCH §4.1/§6.10: snapshot-diff floor + scoped-activity
// classifier + timestamp hint, one apply function). card-runner keeps the
// per-card store .pipeline/cards/<cardId>.json, hashes a canonical projection
// per tick, classifies human-vs-agent, and forwards changes as a CARD.yaml
// REWRITE + ONE bounded line (synthetic + queue, idempotent inbox id) —
// never a payload paste, never the new context injector (M6).
//
// Run from the repo root: node --test tests/opencode/card-runner-detect.test.ts
// (Node v26 type-strips the .ts directly; no build step, no npm deps, no
// external network — the fakes below are the only collaborators; the store
// legs run against real tmp dirs, the two-instance arm is the two-env shape).
//
// Red before C12: the card-runner detection leg does not exist yet, so the
// import below fails the whole file with ERR_MODULE_NOT_FOUND — an honest
// structural red naming the missing implementation, never a broken harness.
//
// SEAM CONTRACT (what dev must export from .opencode/plugin/card-runner/
// index.ts — the C03 core + C04 hook surface + C08 question leg + C10
// clearQuestionRecord are additive; C12 adds the detection leg):
//   projectCard(card) -> object — the canonical projection (R4 Rank-1 field
//     law, VERBATIM discipline): title, description, listId, swimlaneId,
//     checklist (title, finished) pairs in STORED ORDER, custom-field values
//     NAME-KEYED (Sessions, PRs — order-independent), labelIds as a SORTED
//     SET, archived, the comment ID-SET + newest id (the lexicographic max —
//     comment timestamps are unreliable, the created_at: null live fact; the
//     ids are read id-first `x.id ?? x._id` from the camel comments array or,
//     since cf-169, from the tool block's items),
//     parent_id + the dependency-edge SET (order-independent), and
//     modifiedAt/dateLastActivity carried as the SEPARATE timestamp hint
//     (Rank 3 — a bump with no agent action = a human was in the UI; label
//     it in code, the inversion trap). EXCLUDE `sort` ENTIRELY (it churns
//     when other cards insert — X7). There is NO `updatedAt` field on the
//     card document (X7) — any code naming it is wrong (AC2 negative grep).
//   hashCardProjection(projection) -> string — deterministic hash of the
//     CONTENT projection; the timestamp hint is hashed SEPARATELY, so a
//     modifiedAt/dateLastActivity bump alone never churns the content hash
//     (the inversion trap: a bump with no agent action must not read as a
//     content change; the classifier reads the hint from the projection
//     field, not a hash delta).
//   readCardStore(env, cardId) -> Promise<object|null> — tolerant decode of
//     <runtimeDir>/.pipeline/cards/<cardId>.json (missing/malformed => null;
//     NEVER throws).
//   writeCardStore(env, record) -> Promise<void> — tmp-sibling + rename
//     atomic (an injected rename/write failure leaves ANY prior row intact
//     and leaves no .tmp behind; degrades with a line, never throws).
//   retireCardStore(env, cardId) -> Promise<void> — idempotent (a missing
//     row is a no-op), never throws.
//   applyCardTick(env, ctx, opts) -> Promise<void> — THE ONE apply function
//     (kubernetes-controller discipline: detection, classification and
//     forwarding funnel through a single idempotent pass; a clean tick
//     writes NOTHING — no store churn, no forwards, no audit rows beyond
//     the throttled heartbeat-of-the-loop line).
//     opts = { boardId, tracked: [ { cardId, slug, sessionID, planDir } ] }
//     — the tracked set is Executing + Awaiting Answers membership; ONE
//     get_card_details per tracked card per tick (the board-wide
//     preload_board is the reconciler AGENT's read, never duplicated here).
//     env extensions (over the C08 makeEnv shape): mcp?: {
//     getCardDetails(boardId, cardId), whoami?(),
//     listCardActivities?(boardId, cardId), addComment?(boardId, cardId,
//     text) } — the capability-gated surface (the family law: probe the
//     tool catalog, degrade, RESULT-note, never fail).
//     ctx extensions: session.synthetic(input) — the forward leg is ONE
//     INPUT OBJECT (the verified @opencode/client@2.3.2 SessionApi
//     contract — SessionSyntheticInput = { sessionID: string (REQUIRED —
//     the target session), text: string (REQUIRED — the one-line forward),
//     id? (the caller-supplied idempotent inbox id), delivery? ("queue"),
//     resume?, metadata?, description? }; the HTTP route
//     POST /api/session/{id}/synthetic is session-scoped by construction,
//     and the repo's own proven live call shape is the same object form —
//     pipeline-locks' wake ctx.session.prompt({ sessionID, text, … })).
//     The call is syn({ sessionID: <target>, text: <line>, delivery:
//     "queue", id: <inbox id> }). A bare-string call (or an input missing
//     sessionID/text) names no target and the host's admission REJECTS it
//     (the catch degrades with a line; the notice is not delivered, the
//     row persists it undelivered) — an unaddressed forward is not a
//     forward. The harness fake mirrors that admission (a non-object
//     input, or a missing/empty sessionID or text, throws — the
//     admission-reject shape) and records EVERY attempt (admitted or
//     rejected) so an arm can separate the delivery DECISION (a call was
//     made) from the admitted TRANSPORT (the call carried the shape and
//     named the target); every forward-asserting arm asserts the admitted
//     call's sessionID (the routing law). Inbox list/update/cancel are
//     HTTP-only and never needed.
//     getSession?(sessionID) — the run-state delivery-table lookup (the
//     C08 seam; the C07 table, THREE rows — the distinction is a property
//     of the env itself (typeof + the call's result), never inferred from
//     arm order): (1) ABSENT from the env (the harness supplied no lookup)
//     or the lookup THROWS -> the state is unknown -> DELIVER (fail-open:
//     a misclassification costs exactly one deduped forward); (2) PRESENT
//     and returns undefined -> the session is gone/archived -> persist
//     undelivered in the store row (never lost, never re-woken); (3)
//     PRESENT and returns a state object -> running/idle -> deliver; no-op
//     ended (openchamber.kind==="scheduled" AND pipelineNoop.reason
//     non-empty) -> NEVER wake; successor -> deliver to the successor once.
//     The SELF-CHANGE FILTER (R4 §3 — mandatory or the loop oscillates),
//     three layers in order: backstop = agent-published hash (the run's
//     own writes publish their post-write hash into agentPublishedHashes[]
//     — a match is a self-change that writes NOTHING; a MISSING key
//     degrades to the empty set — fail-open, the delta falls through);
//     primary = FIELD-SCOPED + WATERMARKED attribution (R4 §3's
//     "explain a delta with who+when+old→new" — the "when" is the B3
//     watermark): a self-authored activity explains the delta ONLY when it
//     sits on the field that changed — moveCard/moveCardBoard against
//     listId/swimlaneId, archivedCard/restoredCard against archived,
//     addComment against commentIds/newestComment,
//     setCustomField/unsetCustomField against customFields (the
//     ACTIVITY_FIELD_SCOPE table, keys the pinned v12.99 activityType
//     vocabulary — a deletion explains NO projection field: it surfaces as
//     a read failure, not a content delta) — AND its server-time
//     (createdAt, the tool's 7-field slim carries it) is strictly AFTER
//     the row's lastActivitySeen watermark (the max self-activity server
//     time observed at the row's last write: a same-clock sequence
//     ordering — the guaranteed stale claim move/comment must not explain
//     a later human delta; NEVER a local-now subtraction, the clock law;
//     an absent watermark explains nothing — fail-open human, one
//     deduped forward; an activityType in neither the table nor the
//     pinned vocabulary — a newer server's type — explains nothing, the
//     fail-open direction holds absolutely). Any self-authored activity
//     ANYWHERE in the card's history (the tool answers history, not the
//     tick's delta window — and every claimed card carries self-authored
//     rows from its own run) explains no delta by presence alone: the
//     CO-OCCURRENCE case (self activity present + an unexplained field
//     changed) classifies HUMAN => one deduped forward, and the
//     B3 SWALLOW case (a stale self move in the card's history + a
//     LATER human list move) must classify HUMAN too — the pre-watermark
//     self activity cannot explain the post-watermark delta (red on the
//     round-2 presence-match shape, green on this watermarked gate — the
//     B3 pair pin). A hook-blind delta (title/description/checklists/
//     custom-fields/labels) is never explained by an activity at all —
//     sound ONLY while agent writes keep using the REST .direct path
//     (REST writes bypass the activity hooks; name the mechanism in a
//     code comment) — the backstop is their only agent channel. Free pass
//     (the whoami/activities capability absent or raised) = the whole
//     delta human. Rejected paths stay rejected (body authorId dead;
//     time-window ignores drop genuine edits). Fail-open on ambiguity
//     (treat as human) — the dedupe makes a misclassification cost exactly
//     one forward.
//     The FORWARD leg (M6 bounds, the RV ruling verbatim): on a human delta
//     — (1) REWRITE <planDir>/CARD.yaml stamping the new snapshot header;
//     (2) forward ONE line: synthetic + delivery:"queue" + idempotent inbox
//     id DERIVED FROM (cardId, hash) — a replayed tick reuses the id,
//     "first admission wins, retried payload/metadata/delivery ignored" is
//     the upstream contract; target <300 chars (the 240-char
//     MAX_OUTBOUND_MESSAGE precedent), template "card updated (<changed
//     field names>, by <actor class>) — re-read CARD.yaml" (by the owner /
//     by a run — the filter's output is a class, not an identity claim);
//     (3) dedupe by content (hash !== lastForwardedHash); (4) COALESCE
//     multiple edits into one forward per tick; (5) CAP: forwardCap
//     (default 5 per card per run, the C03 readConfig seam) then STOP +
//     human-visible flag (card comment ONCE + card_forward_capped audit
//     row — silent stop is the silent-drift failure class this repo
//     forbids). A change notice NEVER uses the question path and never
//     pastes card payloads into prompts.
//     BOUNDED LIFE: a card that LEAVES the tracked set retires its record
//     on a later tick (the timeouts-hoard lesson).
//     Audit rows (events.log vocabulary, localIso stamps): card_changed
//     {cardId, fields[], actor, classified}; card_forwarded {cardId,
//     sessionID, inboxId, chars}; card_forward_capped {cardId, count}.
//   Zero ctx.storage anywhere in the new legs (M1 grep arm holds).

import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { readFileSync, readdirSync } from "node:fs";
import * as fs from "node:fs/promises";
import * as os from "node:os";
import * as path from "node:path";

import * as plugin from "../../.opencode/plugin/card-runner/index.ts";

// cf-140 C21 re-scope (2026-11-26, pre-move): the plugin is being split
// into a module set under .opencode/plugin/card-runner/ (the C21 probe
// proved plugin discovery is dir-index-only — a nested .ts is never a
// plugin entry, so the split is safe). The claims below are about the
// plugin as a whole, so the read is the concatenation of every .ts in
// the directory (sorted, newline-joined). Pre-move the set is {index.ts}
// — byte-identical to the old single-file read; post-move it covers every
// leg module without a re-pin. Only the read's scope changed; every
// assertion is verbatim (change SCOPE, never the CLAIM).
function pluginSource(): string {
  const dir = ".opencode/plugin/card-runner";
  return readdirSync(dir)
    .filter((f: string) => f.endsWith(".ts"))
    .sort()
    .map((f: string) => readFileSync(path.join(dir, f), "utf8"))
    .join("\n");
}

const mod = plugin as Record<string, any>;

function seam(name: string): (...args: any[]) => any {
  const fn = typeof mod[name] === "function" ? mod[name] : mod.default?.[name];
  if (typeof fn !== "function") {
    throw new Error(
      `plugin seam "${name}" is not exported (see the SEAM CONTRACT header — dev must export it from .opencode/plugin/card-runner/index.ts)`,
    );
  }
  return fn;
}

// The injected env (the C08 makeEnv shape + the C12 surfaces): a
// node:fs/promises subset backed by a real tmp dir, single fs members
// overridable for failure injection, an overridable now(), the session-state
// lookup as a WORLD CARRIER (the re-pin ruling — the C07 table's rows are a
// property of the env itself, never inferred from arm order): NO override
// leaves the env WITHOUT a getSession at all (the "lookup absent" world,
// row 1: unknown state -> deliver, fail-open); an override supplies the
// lookup function and its RETURN is the lookup's answer — a lookup that
// returns undefined is the distinct "present but found nothing" world (row 2:
// gone/archived -> persist undelivered); the discriminator is
// `typeof env.getSession === "function"`, asserted per arm below. Plus the
// optional mcp capability surface and the C03 config seam (forwardCap default
// 5). The runtimeDir override is the two-instance shape: a FRESH env object
// sharing the directory is a reader with empty in-memory state.
async function makeEnv(overrides: Record<string, any> = {}) {
  const real = {
    mkdir: fs.mkdir,
    writeFile: fs.writeFile,
    rename: fs.rename,
    rm: fs.rm,
    readdir: fs.readdir,
    stat: fs.stat,
    readFile: fs.readFile,
    appendFile: fs.appendFile,
  };
  let now = Date.parse("2026-11-24T12:00:00Z");
  const logLines: string[] = [];
  const runtimeDir = overrides.runtimeDir ?? (await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-detect-")));
  const env: Record<string, any> = {
    runtimeDir,
    fs: { ...real, ...overrides.fs },
    now: () => now,
    log: (msg: string) => {
      logLines.push(String(msg));
    },
    eventsPath: path.join(runtimeDir, ".pipeline", "events.log"),
    locksDir: path.join(runtimeDir, ".pipeline", "locks"),
    // The world carrier (the re-pin ruling): the lookup's ABSENCE is a world,
    // never a default. No override leaves the env without a getSession (the
    // "lookup absent" world — row 1: unknown state -> deliver); an override
    // supplies the lookup function whose undefined return is the DISTINCT
    // "present but found nothing" world (row 2: gone/archived -> persist
    // undelivered). Before the re-pin the `?? (async () => undefined)`
    // fallback made both worlds observationally identical on the env.
    ...(overrides.getSession
      ? { getSession: overrides.getSession }
      : {}),
    mcp: overrides.mcp,
    config: overrides.config ?? {},
  };
  return {
    env,
    setNow: (n: number) => {
      now = n;
    },
    logLines,
    cleanup: () => fs.rm(runtimeDir, { recursive: true, force: true }),
  };
}

// The tick ctx: mirrors the host's admission on the forward leg (the
// @opencode/client@2.3.2 SessionSyntheticInput contract — ONE input
// object { sessionID, text, id?, delivery?, … }; a bare-string call, or a
// missing/empty sessionID or text, names no target and is REJECTED with
// a throw — the admission-reject shape; an unaddressed forward is not a
// forward). `attempts` records every call (admitted or rejected) so an
// arm can separate the delivery DECISION (a call was made) from the
// admitted TRANSPORT (the call carried the shape and named the target);
// `forwards` captures the admitted calls with their target session. A
// missing session surface is the degrade arm's subject; a supplied
// over.session (the raised-syn arm) stands in for the whole surface.
function fakeTickCtx(over: Record<string, any> = {}) {
  const attempts: Array<{ admitted: boolean; rejectedReason?: string; arg: any }> = [];
  const forwards: Array<{ input: any; sessionID: string; text: string; delivery?: string; id?: string }> = [];
  const ctx: Record<string, any> = {
    ...over,
    session: over.session ?? {
      synthetic: (input: any) => {
        const ok =
          input !== null &&
          typeof input === "object" &&
          typeof (input as any).sessionID === "string" &&
          (input as any).sessionID !== "" &&
          typeof (input as any).text === "string";
        if (!ok) {
          attempts.push({
            admitted: false,
            arg: input,
            rejectedReason: "admission rejected: the synthetic input is not one { sessionID, text, … } object naming a target session — a bare-string call names no target (the @opencode/client@2.3.2 contract; an unaddressed forward is not a forward)",
          });
          throw new Error("synthetic admission rejected: the input is not one { sessionID, text, … } object naming a target session");
        }
        attempts.push({ admitted: true, arg: input });
        forwards.push({
          input,
          sessionID: (input as any).sessionID,
          text: (input as any).text,
          delivery: (input as any).delivery,
          id: (input as any).id,
        });
      },
    },
    log: (m: string) => {
      (ctx.__logs ??= []).push(String(m));
    },
  };
  return { ctx, forwards, attempts };
}

// A mutable card reader: the tick's get_card_details source. nextCard lets
// a test advance the card between ticks; failNext/failAlways are the
// degrade battery's injections.
function cardMcp(initial: any, over: Record<string, any> = {}) {
  let current = initial;
  let calls = 0;
  const m: any = {
    getCardDetails: async (_boardId: string, _cardId: string) => {
      calls += 1;
      if (m.failAlways || m.failNext) {
        m.failNext = false;
        throw new Error("mcp boom");
      }
      return m.nextCard ?? current;
    },
    setCard: (c: any) => {
      current = c;
    },
    reset: () => {
      m.nextCard = undefined;
    },
    calls: () => calls,
    ...over,
  };
  return m;
}

// A v12.99-shaped card document — the fields the projection law consumes
// (the field names are the document's own vocabulary, X7: no updatedAt).
const card = (over: Record<string, any> = {}): any => ({
  _id: "card-1",
  title: "Title",
  description: "desc",
  listId: "list-1",
  swimlaneId: "lane-1",
  checklists: [{ title: "Checklist", items: [{ title: "item", finished: false }] }],
  customFields: [
    { name: "Sessions", value: "cf-140" },
    { name: "PRs", value: 3 },
  ],
  labelIds: ["lb-b", "lb-a"],
  archived: false,
  comments: [{ _id: "cm-1" }, { _id: "cm-2" }],
  parentId: null,
  dependencies: [{ targetId: "card-2", type: "blocks" }],
  modifiedAt: "2026-11-24T10:00:00Z",
  dateLastActivity: "2026-11-24T10:00:00Z",
  sort: 1000,
  ...over,
});

// The TOOL's snake_case payload — the 17-key get_card_details shape, VERBATIM
// from the wekan-mcp server (server.py: the card-details tool builds exactly
// these keys, in stored order; single-word keys are case-identical, the
// multi-word keys are snake, custom_fields is a NAME-KEYED MAP not the
// camel array, dependencies ride {to_id, type, color}, and since cf-169 the
// 17th key is the comments BLOCK {items, total, overflow, timestamps} with
// items {id, comment, author_id, author_name, created_at, modified_at},
// stored after dependencies). The field set is never narrowed below this
// 17-key schema home — all 17 keys ride the fixture (the ones the projection
// does not consume, like labels and sessions_stack, ride too: a narrowed fixture
// would let a narrowed reader pass). The comments arm reads the ID-SET from
// the block's items on this shape and from the camel array on the REST shape
// — the two vocabularies are ADDITIVE: this fixture family never replaces
// the camel `card()` one, both shapes stay exercised.
const cardTool = (over: Record<string, any> = {}): any => ({
  id: "card-1",
  card_number: 140,
  title: "Title",
  description: "desc",
  list_id: "list-1",
  swimlane_id: "lane-1",
  archived: false,
  sort: 1000,
  parent_id: null,
  label_ids: ["lb-b", "lb-a"],
  labels: { "lb-a": "Label A", "lb-b": "Label B" },
  custom_fields: { Sessions: "cf-140", PRs: 3 },
  sessions_stack: ["cf-140"],
  current_session: "cf-140",
  checklists: [{ id: "cl-1", title: "Checklist", items: [{ title: "item", finished: false }] }],
  dependencies: [{ to_id: "card-2", type: "blocks", color: "#ff0000" }],
  comments: {
    items: [
      { id: "cm-a", comment: "first", author_id: "u-1", author_name: "alice", created_at: "2026-12-08T09:00:00Z", modified_at: null },
      { id: "cm-b", comment: "second", author_id: "u-2", author_name: null, created_at: "2026-12-09T10:00:00Z", modified_at: "2026-12-09T11:00:00Z" },
      { id: "cm-c", comment: "third", author_id: "u-1", author_name: "alice", created_at: null, modified_at: null },
    ],
    total: 3,
    overflow: 0,
    timestamps: "export",
  },
  ...over,
});

// One tracked run: the C05 plan-folder resolution interim (the lock-file
// join) is dev's leg; the test supplies planDir directly.
const tracked = (over: Record<string, any> = {}) => [
  { cardId: "AD-140", slug: "cf-140-x", sessionID: "ses_1", planDir: over.planDir ?? "", ...over.row },
];

// A store row in the 11-field base shape (the R4 §4.1 record + capFlagged,
// the M2-ruled per-run flag — seedRow's base; the chunk's 10-field line is
// stale, listed in the round-3 hand-back). Two optional-and-shaped (A22)
// extensions are NOT part of the base fixture: the C13 forge slot (staged —
// a written row may or may not carry it, the d1 arm validates its shape
// when present) and lastActivitySeen (the B3 watermark — a number, the
// server-epoch-ms rank of a server ISO stamp; the field appears on a row
// ONLY after the leg has observed a self-activity — the d1 arm validates
// its shape when present, the absent-watermark arm pins its absence on the
// freshly seeded row, and a fresh seed never carries it).
const row = (over: Record<string, any> = {}) => ({
  cardId: "AD-140",
  slug: "cf-140-x",
  sessionID: "ses_1",
  hash: "hash-a",
  projection: { title: "Title" },
  lastHumanChangeAt: null,
  lastForwardedHash: null,
  forwardedIds: [] as string[],
  agentPublishedHashes: [] as string[],
  capFlagged: false,
  updatedAt: "2026-11-24T12:00:00Z",
  ...over,
});

async function readRawRow(env: any, cardId: string): Promise<any> {
  const p = path.join(env.runtimeDir, ".pipeline", "cards", `${cardId}.json`);
  try {
    return JSON.parse(await env.fs.readFile(p, "utf8"));
  } catch {
    return null;
  }
}

async function auditRows(env: any): Promise<any[]> {
  const raw = await env.fs.readFile(env.eventsPath, "utf8").catch(() => "");
  return raw
    .split("\n")
    .filter((l: string) => l.trim())
    .map((l: string) => JSON.parse(l));
}

// --- d1: the store row shape + atomic write + torn protection ---------------
describe("d1: the store row shape, the atomic write, and torn-write protection (C12 task, AC3)", () => {
  it("writeCardStore lands the full row: the 11-field base always (capFlagged, M2-ruled), the C13 forge slot and the B3 watermark optional-and-shaped (staged, the A22 pattern — lastActivitySeen appears on a row only after a self-activity observation)", async () => {
    const o = await makeEnv();
    await seam("writeCardStore")(o.env, row());
    const back = await seam("readCardStore")(o.env, "AD-140");
    assert.ok(back, "the row file must exist after a write");
    const base = ["agentPublishedHashes", "cardId", "capFlagged", "forwardedIds", "hash", "lastForwardedHash", "lastHumanChangeAt", "projection", "sessionID", "slug", "updatedAt"];
    const keys = Object.keys(back);
    const missing = base.filter((k) => !keys.includes(k));
    assert.deepEqual(missing, [], "the R4 §4.1 record shape: all eleven base fields present (the ten C12 base + capFlagged, the M2-ruled per-run flag)");
    assert.equal(back.capFlagged, false, "the seeded base carries capFlagged false (the per-run flag: the bounded life retires the row, the reseed resets it)");
    const extra = keys.filter((k) => !base.includes(k));
    const unsanctioned = extra.filter((k) => k !== "forge" && k !== "lastActivitySeen");
    assert.deepEqual(unsanctioned, [], `the only sanctioned extensions are the C13 forge slot and the B3 watermark (both A22: optional-and-shaped), got unsanctioned extras: ${unsanctioned}`);
    if (back.lastActivitySeen !== undefined) {
      assert.equal(typeof back.lastActivitySeen, "number", "lastActivitySeen when present is shaped (a number — the server-epoch-ms rank of a server ISO stamp; the row stores the rank, never the string)");
    }
    if (back.forge !== undefined) {
      const FORGE_STATES = ["landed", "pending", "none", "unknown"];
      assert.ok(FORGE_STATES.includes(back.forge.state), `forge.state ${back.forge.state} is outside the ${FORGE_STATES} vocabulary (P7: ONE record, plugin-owned)`);
      const fkeys = Object.keys(back.forge).sort();
      const fmissing = ["checked_at", "state"].filter((k) => !fkeys.includes(k));
      assert.deepEqual(fmissing, [], "the forge slot carries state + checked_at (the TTL staleness clock)");
      const fextra = fkeys.filter((k) => !["state", "checked_at", "pr_number", "pr_url", "head_sha", "merged_sha"].includes(k));
      assert.deepEqual(fextra, [], `no unsanctioned forge fields: ${fextra}`);
    }
    assert.equal(back.hash, "hash-a");
    assert.deepEqual(back.agentPublishedHashes, []);
    await o.cleanup();
  });
  it("a torn write (injected rename failure) leaves the PRIOR row intact, leaves no .tmp behind, and degrades without throwing", async () => {
    const o = await makeEnv();
    await seam("writeCardStore")(o.env, row());
    o.env.fs.rename = async () => {
      throw new Error("rename boom");
    };
    await assert.doesNotReject(() => seam("writeCardStore")(o.env, row({ hash: "hash-b" })), "an fs failure must not escape the store write (never-throw law)");
    const back = await seam("readCardStore")(o.env, "AD-140");
    assert.equal(back?.hash, "hash-a", "the torn write must leave the prior row intact");
    const dir = path.join(o.env.runtimeDir, ".pipeline", "cards");
    const entries = await o.env.fs.readdir(dir);
    assert.ok(!entries.some((e: string) => e.includes(".tmp")), "no .tmp file survives a torn write");
    assert.ok(o.logLines.length >= 1, "a degrade line names the failure");
    await o.cleanup();
  });
  it("readCardStore degrades tolerantly: a malformed row reads as null, never throws", async () => {
    const o = await makeEnv();
    const dir = path.join(o.env.runtimeDir, ".pipeline", "cards");
    await o.env.fs.mkdir(dir, { recursive: true });
    await o.env.fs.writeFile(path.join(dir, "AD-140.json"), "{ not json");
    await assert.doesNotReject(async () => {
      assert.equal(await seam("readCardStore")(o.env, "AD-140"), null, "malformed => null");
    });
    await o.cleanup();
  });
});

// --- d2: the projection field law (AC2 arms, quoted against R4) --------------
describe("d2: the canonical projection follows the R4 Rank-1 field law (AC2)", () => {
  it("carries the Rank-1 fields (title, description, listId, swimlaneId, archived)", async () => {
    const o = await makeEnv();
    const p = seam("projectCard")(card());
    const s = JSON.stringify(p);
    for (const v of ["Title", "desc", "list-1", "lane-1"]) {
      assert.ok(s.includes(v), `the projection is missing the ${v} value (the R4 Rank-1 field law)`);
    }
    assert.ok(/archived/i.test(s) || p.archived === false, "archived is in the projection (a both-path row's discriminator)");
    await o.cleanup();
  });
  it("custom fields are NAME-KEYED and order-independent", async () => {
    const o = await makeEnv();
    const a = seam("projectCard")(card());
    const b = seam("projectCard")(card({ customFields: [{ name: "PRs", value: 3 }, { name: "Sessions", value: "cf-140" }] }));
    assert.equal(JSON.stringify(a), JSON.stringify(b), "swapping the customFields array order must not change the projection (name-keyed map)");
    assert.ok(JSON.stringify(a).includes("cf-140"), "the slug value is present");
    await o.cleanup();
  });
  it("checklist pairs are (title, finished) in STORED ORDER — a reorder is a real change", async () => {
    const o = await makeEnv();
    const base = card();
    const reordered = card({
      checklists: [{ title: "Checklist", items: [{ title: "item-b", finished: true }, { title: "item", finished: false }] }],
    });
    const pa = seam("projectCard")(base);
    const pb = seam("projectCard")(reordered);
    assert.notEqual(JSON.stringify(pa), JSON.stringify(pb), "a checklist (title, finished) sequence change is a content change (stored order is the law)");
    await o.cleanup();
  });
  it("the comment representation is the ID-SET + newest id (the lexicographic max), order-independent", async () => {
    const o = await makeEnv();
    const a = seam("projectCard")(card({ comments: [{ _id: "cm-2" }, { _id: "cm-1" }] }));
    const b = seam("projectCard")(card());
    assert.equal(JSON.stringify(a), JSON.stringify(b), "reordering the comments array must not change the projection (ID-SET, not an ordered list — timestamps are unreliable, the created_at: null live fact)");
    const s = JSON.stringify(a);
    assert.ok(s.includes("cm-1") && s.includes("cm-2"), "both comment ids are in the set");
    assert.ok(s.includes("cm-2"), "the newest id (the lexicographic max) is carried");
    await o.cleanup();
  });
  it("the dependency edge set is order-independent", async () => {
    const o = await makeEnv();
    const a = seam("projectCard")(card());
    const b = seam("projectCard")(card({ dependencies: [{ targetId: "card-3", type: "fixes" }, { targetId: "card-2", type: "blocks" }] }));
    const a2 = seam("projectCard")(card({ dependencies: [{ targetId: "card-3", type: "fixes" }, { targetId: "card-2", type: "blocks" }] }));
    assert.equal(JSON.stringify(b), JSON.stringify(a2), "a dependency reorder (same edge set) must not change the projection");
    assert.notEqual(JSON.stringify(a), JSON.stringify(b), "a NEW edge is a content change");
    await o.cleanup();
  });
  it("NEGATIVE: sort is EXCLUDED entirely (X7 churn); the card document names no updatedAt (X7, the projection leg); a wall-clock delta against an updatedAt is compared NOWHERE (the comparison-semantics leg — the C04 LIVE-ITEM-1 re-scope: the over-broad source-token grep is fixed; a plain updatedAt used for stamping-and-excluding is permitted, a now-source-vs-updatedAt subtraction is caught)", async () => {
    const o = await makeEnv();
    const p = seam("projectCard")(card());
    const keys = JSON.stringify(Object.keys(p));
    assert.ok(!keys.includes("sort"), "sort must not be a projection key — it churns when other cards insert (X7)");
    assert.ok(!JSON.stringify(p).includes("1000"), "the sort VALUE must not leak into the projection");
    assert.ok(!keys.includes("updatedAt"), "the card document has NO updatedAt field (X7) — the projection must not name one (it would be reading a field that does not exist on the document)");
    // The comparison-semantics pin (the correctly-scoped negative): a
    // timestamp is a carried-and-excluded hint, never compared — a
    // subtraction of a now-source against an updatedAt reference (either
    // order, through Date.parse / new Date() alike) is the wall-clock
    // delta the inversion trap forbids. A plain updatedAt used for
    // stamping-and-excluding (the row's own stamp) sits on no minus
    // against a now-source and stays permitted — the C04 LIVE-ITEM-1
    // ruling: the plain literal is required, the over-broad grep was the
    // defect (the split-string key it produced is disguise debt, routed
    // for revert).
    const stripped = pluginSource()
      .split("\n")
      .map((l: string) => {
        const i = l.indexOf("//");
        return i >= 0 ? l.slice(0, i) : l;
      })
      .join("\n");
    const NOW_MINUS_STAMP = [
      /Date\.now\(\)\s*-\s*[^,;{}]{0,160}?[uU]pdatedAt\b/,
      /\b\w+\.now\(\)\s*-\s*[^,;{}]{0,160}?[uU]pdatedAt\b/,
      /[uU]pdatedAt\b[^,;{}]{0,160}?-\s*Date\.now\(\)/,
      /[uU]pdatedAt\b[^,;{}]{0,160}?-\s*\w+\.now\(\)/,
    ];
    const hit = NOW_MINUS_STAMP.find((re: RegExp) => re.test(stripped));
    assert.ok(
      !hit,
      `a wall-clock delta is compared against an updatedAt reference somewhere in the plugin (pattern ${hit?.source}) — timestamps are carried and excluded, never subtracted from a now-source (the inversion trap: a bump with no agent action must not read as a content change)`,
    );
    await o.cleanup();
  });
  it("the timestamp hint is carried SEPARATELY in the projection (Rank 3, the inversion trap)", async () => {
    const o = await makeEnv();
    const s = JSON.stringify(seam("projectCard")(card()));
    assert.ok(s.includes("2026-11-24T10:00:00Z"), "modifiedAt/dateLastActivity are carried in the projection (the classifier reads the hint from the field, not a hash delta)");
    await o.cleanup();
  });
});

// --- d3: hash stability (the inversion trap + the sorted-set law) -----------
describe("d3: hashCardProjection — deterministic, sort-blind, order-blind where the law says (AC2)", () => {
  const h = (c: any) => seam("hashCardProjection")(seam("projectCard")(c));
  it("identical card -> identical hash (deterministic)", () => {
    assert.equal(h(card()), h(card()), "the hash is deterministic");
  });
  it("a sort-only change leaves the hash UNCHANGED (X7)", () => {
    assert.equal(h(card()), h(card({ sort: 1001 })), "sort churns when other cards insert — it must never reach the hash (X7)");
  });
  it("a labelIds REORDER leaves the hash unchanged (sorted set)", () => {
    assert.equal(h(card()), h(card({ labelIds: ["lb-a", "lb-b"] })), "labelIds are a SORTED SET — array order is not content");
  });
  it("a NEW label changes the hash (the set itself is content)", () => {
    assert.notEqual(h(card()), h(card({ labelIds: ["lb-b", "lb-a", "lb-c"] })), "a set change is a content change");
  });
  it("a checklist tick changes the hash", () => {
    assert.notEqual(h(card()), h(card({ checklists: [{ title: "Checklist", items: [{ title: "item", finished: true }] }] })), "a (title, finished) change is a content change");
  });
  it("a TIMESTAMP-ONLY bump leaves the hash unchanged (the inversion trap: a bump with no agent action is not a content change)", () => {
    assert.equal(
      h(card()),
      h(card({ modifiedAt: "2026-11-24T11:00:00Z", dateLastActivity: "2026-11-24T11:00:00Z" })),
      "modifiedAt/dateLastActivity bump alone must not churn the content hash — the hint is hashed separately and classified, never read as a delta (Rank 3)",
    );
  });
  it("a comment reorder leaves the hash unchanged; a new comment changes it", () => {
    assert.equal(h(card()), h(card({ comments: [{ _id: "cm-2" }, { _id: "cm-1" }] })), "the comment ID-SET is order-blind");
    assert.notEqual(h(card()), h(card({ comments: [{ _id: "cm-1" }, { _id: "cm-2" }, { _id: "cm-3" }] })), "a new comment is a content change (the both-path rows' discriminator)");
  });
  it("M7 (additive — the camel leg above stays as-is, both shapes exercised): the TOOL's snake_case 17-key payload — a slug edit (the custom_fields name-keyed map), a move (list_id) and a label edit (label_ids) EACH change the projection hash (the camel-only reader freezes all three — the M7 blind fields; the tolerant case-pair reader is the fix). The comments block is ON the payload (cf-169 re-pin of the former no-comments out-of-surface assertion) — its hash arms run below", () => {
    assert.ok("comments" in cardTool(), "17-key law (cf-169 D2): the get_card_details payload carries the comments block — a comment id-set change IS a payload case variant (the block's hash arms are pinned below, the camel array leg above stays)");
    const before = cardTool();
    assert.notEqual(h(before), h(cardTool({ custom_fields: { Sessions: "cf-140-y", Priority: 3 } })), "M7 slug bite: a slug edit (the custom_fields name-keyed MAP — not the camel array) is a content change — the hash must move (the camel-only reader ignores the map and freezes it: designed red on the shipped tip)");
    assert.notEqual(h(before), h(cardTool({ list_id: "list-2" })), "M7 move bite: a move (list_id) is a content change — the hash must move (the camel-only reader reads listId only and freezes it: designed red on the shipped tip)");
    assert.notEqual(h(before), h(cardTool({ label_ids: ["lb-b", "lb-a", "lb-c"] })), "M7 label bite: a label edit (the label_ids SET) is a content change — the hash must move (the camel-only reader reads labelIds only and freezes it: designed red on the shipped tip)");
  });
  // cf-169 C01/C03: the comments block on the snake tool payload feeds the
  // comment-ID arm. The arm reads the block's items and each item id with
  // x.id ?? x._id (the snake tool payload is canonical, the camel REST
  // document stays tolerated). DESIGNED RED until C03 lands the arm: while
  // projectCard treats the whole block as a non-array (commentIds [], every
  // comment invisible), the bite arms below stand still.
  const cblock = (items: any[], total: number = items.length, overflow: number = 0, timestamps: string = "export") => ({ items, total, overflow, timestamps });
  const cit = (id: string, text: string = "text") => ({ id, comment: text, author_id: "u-1", author_name: "alice", created_at: "2026-12-08T09:00:00Z", modified_at: null });
  it("cf-169 C03 AC4 (designed red until the arm reads the block): the comments block is ON the tool payload — a comment id ENTERING or LEAVING comments.items MOVES the content hash; ids are SORTED LEXICALLY so newestComment is the max id-string (unchanged semantics); the [object Object] fall-through AND the block-blind read are both gone", () => {
    const p = seam("projectCard")(cardTool());
    assert.deepEqual(p.commentIds, ["cm-a", "cm-b", "cm-c"], "the block's item ids enter the sorted ID-SET (the block-blind reader answers []: designed red until C03)");
    assert.equal(p.newestComment, "cm-c", "newestComment follows the sorted ID-SET (the lexicographic max — unchanged semantics, now readable from the tool shape too)");
    assert.ok(!JSON.stringify(p).includes("[object Object]"), "the [object Object] fall-through is gone: a slim {id,...} item never stringifies to a constant (D5a, EXPLORE §5 — the churn the reconciler must not eat)");
    assert.notEqual(h(cardTool()), h(cardTool({ comments: cblock([cit("cm-a"), cit("cm-b"), cit("cm-c"), cit("cm-d")]) })), "C03(i) entering bite: a comment id joining the block is a content change — the hash must move (the reconciler must see a new comment on the tool payload)");
    assert.notEqual(h(cardTool()), h(cardTool({ comments: cblock([cit("cm-a"), cit("cm-b")]) })), "C03(i) leaving bite: a comment id leaving the block is a content change");
  });
  it("cf-169 C03 AC4 pinned law: the comment arm keys the ID-SET, NOT the text or the block metadata — editing a comment's TEXT with the same id set leaves the hash UNMOVED, and a timestamps-arm flip / overflow recount with the same id set moves nothing (the control proves the arm cannot pass vacuously)", () => {
    assert.equal(
      h(cardTool()),
      h(cardTool({ comments: cblock([cit("cm-a", "EDITED FIRST"), cit("cm-b", "EDITED SECOND"), cit("cm-c", "EDITED THIRD")]) })),
      "C03(ii) text-stillness: same id set ⇒ same hash (a comment text edit must not churn the content hash — the whole point of the id-first fix)",
    );
    assert.equal(
      h(cardTool()),
      h(cardTool({ comments: cblock([cit("cm-a"), cit("cm-b"), cit("cm-c")], 9, 6, "per-comment") })),
      "the block's own metadata is not the card's content for the hash: total/overflow/timestamps ride answers, not card edits — the arm keys ids only",
    );
    assert.notEqual(h(cardTool()), h(cardTool({ comments: cblock([cit("cm-a"), cit("cm-b"), cit("cm-c"), cit("cm-d")], 4) })), "control: the id-set still moves the hash — the arm cannot pass vacuously (designed red until C03)");
  });
  it("cf-169 C03 AC4/AC5 tolerant pair: the comment ids read IDENTICALLY from the tool block ({items:[{id}]}) and from the camel REST array ([{_id}]) — same id set ⇒ same hash; the camel leg stays green (back-compat, both spellings exercised)", () => {
    assert.equal(
      h({ comments: [{ _id: "cm-1" }, { _id: "cm-2" }] }),
      h({ comments: cblock([{ id: "cm-1" }, { id: "cm-2" }]) }),
      "same id set, either host shape, identical hash (snake canonical, camel tolerated; the block metadata never participates — D2)",
    );
    assert.notEqual(h({ comments: [] }), h({ comments: [{ _id: "cm-9" }] }), "the camel leg still bites (the existing discriminator is untouched)");
  });
  it("cf-169 AC3 protection pin (GREEN at base, must STAY green through C03 and after): a payload WITHOUT a comments key — the shipped 16-key tool payload and every v12.99 camel REST document — hashes EXACTLY at its pre-cf-169 literal (every stored published hash survives the patch, no mass re-attribution), and the camel document WITH its [{_id}] array keeps its own literal (the id-first pair is invisible to items that carry no id twin)", () => {
    const { comments: _dropCamel, ...camelNoComments } = card();
    const { comments: _dropTool, ...tool16 } = cardTool();
    assert.equal(h(camelNoComments), "2ff7c3ab4322a0aa4e74320990f870c43e4d9ec5ce9e5305cde7742588404025", "the comment-free camel REST document hash is frozen at the pre-cf-169 literal");
    assert.equal(h(tool16), "2ff7c3ab4322a0aa4e74320990f870c43e4d9ec5ce9e5305cde7742588404025", "the 16-key tool payload without the comments key hashes the SAME literal — and the same as the camel twin (the tolerant-decode law's cross-shape consequence, J3)");
    assert.equal(h(card()), "81629078ab1c5fafffb39135d0f2ac76abf7ddf24f22f6d8302c3813707052b1", "the camel document with its [{_id}] array keeps its pre-patch hash too — x.id ?? x._id answers _id for id-less items, so the both-path rows' discriminator is untouched");
  });
  it("J2 precedence (pinned, NO flip this round — the canonical-vocabulary decision is C14's): with BOTH spellings present with different values, the CAMEL value wins on every tolerant pair — the read is a first-non-null ?? chain (listId ?? list_id, swimlaneId ?? swimlane_id, parentId ?? parent_id, targetId ?? to_id per dependency edge), an Array.isArray ladder (labelIds over label_ids; the customFields array over the custom_fields map), or an OR (checklist finished || isFinished). The source comment (projectCard's M7 note) claims 'snake preferred' — FALSE: the deterministic precedence is camel first, and this pin records the code's actual behaviour, not a semantic choice. FLAG for C14: the precedence is 'first non-NULL', not 'camel unconditionally' — a present-NULL camel value defers to the snake spelling (asserted below), so a C14 ruling that canonicalizes the snake tool payload would also have to rule the null case; pinning camel-first now cements an ordering the host's own 17-key tool payload would contradict if C14 goes snake-canonical. Both single-vocabulary legs stay exercised (the camel card() leg above, the snake cardTool() leg above) — neither spelling becomes vestigial", () => {
    // listId: camel present-non-null + a different snake value
    assert.equal(h(card({ listId: "list-c", list_id: "list-s" })), h(card({ listId: "list-c" })), "listId: camel present-non-null wins — the different snake value changes nothing");
    assert.notEqual(h(card({ listId: "list-c", list_id: "list-s" })), h(card({ listId: "list-s" })), "the camel value governs — the projection is not the snake value");
    // present-null camel + snake value present → the snake governs (the ?? fall-through: first non-null) — a minimal object: card() would keep its non-null listId default in the comparison operand
    assert.equal(h({ listId: null, list_id: "list-s" }), h({ list_id: "list-s" }), "listId: a PRESENT-NULL camel value defers to the snake spelling (the ?? chain — first non-null, not 'camel unconditionally')");
    // swimlaneId
    assert.equal(h(card({ swimlaneId: "lane-c", swimlane_id: "lane-s" })), h(card({ swimlaneId: "lane-c" })), "swimlaneId: camel present-non-null wins");
    // parentId (card() carries parentId: null — the present-null camel default)
    assert.equal(h(card({ parentId: "parent-c", parent_id: "parent-s" })), h(card({ parentId: "parent-c" })), "parentId: camel present-non-null wins over a different snake value");
    assert.equal(h({ parentId: null, parent_id: "parent-s" }), h({ parent_id: "parent-s" }), "parentId: a PRESENT-NULL camel value defers to the snake value (the ?? chain — first non-null; card()'s own parentId default is a present null, so the fixture carries the same shape)");
    // dependency-edge targetId ?? to_id
    assert.equal(
      h(card({ dependencies: [{ targetId: "t-c", type: "x" }, { targetId: "t-c2", to_id: "t-s2", type: "y" }] })),
      h(card({ dependencies: [{ targetId: "t-c", type: "x" }, { targetId: "t-c2", type: "y" }] })),
      "dependency edge: camel targetId wins — the different snake to_id is ignored while the camel is present-non-null",
    );
    assert.equal(
      h(card({ dependencies: [{ targetId: null, to_id: "t-s", type: "y" }] })),
      h(card({ dependencies: [{ to_id: "t-s", type: "y" }] })),
      "dependency edge: a present-null targetId defers to to_id (the per-edge ?? fall-through)",
    );
    // labelIds: the Array.isArray ladder — the first non-null ARRAY wins
    assert.equal(h(card({ labelIds: ["lb-c"], label_ids: ["lb-s"] })), h(card({ labelIds: ["lb-c"] })), "labels: the camel array wins over a different snake array");
    assert.equal(h({ labelIds: null, label_ids: ["lb-s"] }), h({ label_ids: ["lb-s"] }), "labels: a present-null camel array defers to the snake array (the ladder is first non-null array, not 'camel unconditionally')");
    // customFields: the camel array branch over the snake name-keyed map
    assert.equal(
      h(card({ customFields: [{ name: "n", value: "vc" }], custom_fields: { n: "vs" } })),
      h(card({ customFields: [{ name: "n", value: "vc" }] })),
      "custom fields: the camel array wins over a different snake map",
    );
    assert.equal(
      h({ customFields: null, custom_fields: { n: "vs" } }),
      h({ custom_fields: { n: "vs" } }),
      "custom fields: a present-null camel array defers to the snake map (the object-guarded branch — a minimal object: card() would keep its default camel array in the comparison operand)",
    );
    // checklist items: OR semantics (not a pair) — either flag true sets the pair
    assert.equal(
      h(card({ checklists: [{ title: "cl", items: [{ title: "i", finished: true, isFinished: false }] }] })),
      h(card({ checklists: [{ title: "cl", items: [{ title: "i", finished: true }] }] })),
      "checklist: finished true + isFinished false == finished true only (the OR — both spellings true-side equal)",
    );
    assert.equal(
      h(card({ checklists: [{ title: "cl", items: [{ title: "i", finished: false, isFinished: true }] }] })),
      h(card({ checklists: [{ title: "cl", items: [{ title: "i", isFinished: true }] }] })),
      "checklist: isFinished true alone == finished true (the OR)",
    );
    // non-vacuity control: a value still moves the hash (the arm cannot pass by making everything equal)
    assert.notEqual(h(card({ listId: "list-c", list_id: "list-s" })), h(card()), "control: the camel-governed value still differs from the baseline — the precedence is doing work");
  });
  it("J3 null vs absent (decided and stated, not observed): a key PRESENT-BUT-NULL degrades to the SAME unset shape as a fully ABSENT key — and this is the CORRECT behaviour, pinned as the decode law. In the 17-key tool payload every unset field serializes as null (server.py builds it with .get(): list_id, parent_id, sort all null when unset), and in the REST camel document the unset key is omitted — the SAME logical state in two host shapes. A reader that distinguished present-null from absent would make the same logical card hash differently by host shape, breaking the tolerant decode law (absent → the unset shape, never a re-derivation from another field, never a throw). The reader's mechanism (the ?? chain, the Array.isArray ladder, the object guard, the === true OR) treats present-null as absent by construction; the pin is the law, the mechanism is its evidence. The one cross-shape consequence is pinned explicitly: a present-null camel value defers to a present snake value (first non-null) — flagged for C14 alongside the J2 precedence pin", () => {
    // present-null ≡ absent, per mechanism (fresh minimal objects — no fixture shadowing)
    assert.equal(h({ listId: null }), h({}), "listId present-null hashes like absent (str(null ?? undefined) → the unset shape)");
    assert.equal(h({ list_id: null }), h({}), "list_id present-null hashes like absent");
    assert.equal(h({ swimlaneId: null }), h({}), "swimlaneId present-null ≡ absent");
    assert.equal(h({ swimlane_id: null }), h({}), "swimlane_id present-null ≡ absent");
    assert.equal(h({ parentId: null, parent_id: null }), h({}), "both spellings present-null ≡ both absent");
    assert.equal(h({ labelIds: null }), h({}), "labelIds present-null: the Array.isArray ladder skips it → the empty set, same as absent");
    assert.equal(h({ label_ids: null }), h({}), "label_ids present-null ≡ absent");
    assert.equal(h({ customFields: null }), h({}), "customFields present-null: not an array → the map branch, absent → {} — same as absent");
    assert.equal(h({ custom_fields: null }), h({}), "custom_fields present-null: the object guard (falsy null) skips it → {} — same as absent");
    assert.equal(h({ comments: null }), h({}), "comments present-null: no source shape matches (neither the camel array nor the cf-169 block) → the empty ID-SET — same as absent");
    assert.equal(h({ checklists: null }), h({}), "checklists present-null: not an array → [] — same as absent");
    assert.equal(h({ dependencies: null }), h({}), "dependencies present-null: not an array → [] — same as absent");
    // the cross-shape consequence (flagged for C14 with J2)
    assert.equal(h({ listId: null, list_id: "ls" }), h({ list_id: "ls" }), "present-null camel + present snake → the snake governs (first non-null — the decode law's cross-shape consequence)");
    // non-vacuity control: a real value still moves the hash
    assert.notEqual(h({ listId: "x" }), h({}), "control: a value-present key still moves the hash — the arm cannot pass vacuously");
  });
});

// --- d4: cross-instance durability (AC3, the two-process simulation) --------
describe("d4: cross-instance durability — a row written by one instance reads back from a fresh one (AC3)", () => {
  it("a store row written by one env reads back from a FRESH env sharing the directory", async () => {
    const o1 = await makeEnv();
    const rec = row({ hash: "hash-x" });
    await seam("writeCardStore")(o1.env, rec);
    const o2 = await makeEnv({ runtimeDir: o1.env.runtimeDir });
    const back = await seam("readCardStore")(o2.env, "AD-140");
    assert.deepEqual(back, rec, "the row is durable across instances — the store file is the only shared memory");
    await o1.cleanup();
  });
});

// --- d5: the self-change filter (R4 §3 — mandatory or the loop oscillates) --
describe("d5: the self-change filter — published-hash clean pass, hook-blind free pass, whoami-gated actor, fail-open dedupe (AC4)", () => {
  it("an agent-published hash matching the new state => a clean pass writes NOTHING (the controller discipline)", async () => {
    const o = await makeEnv();
    const before = card();
    const after = card({ title: "Run-published title" });
    const rec = row({ hash: seam("hashCardProjection")(seam("projectCard")(before)), agentPublishedHashes: [seam("hashCardProjection")(seam("projectCard")(after))] });
    await seam("writeCardStore")(o.env, rec);
    const bytesBefore = await o.env.fs.readFile(path.join(o.env.runtimeDir, ".pipeline", "cards", "AD-140.json"), "utf8");
    const c = fakeTickCtx();
    const mcp = cardMcp(after);
    o.env.mcp = mcp;
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) });
    assert.equal(c.forwards.length, 0, "an agent-published hash match must not forward — the run's own write is not a human change");
    const rows = (await auditRows(o.env)).filter((l: any) => l.ev === "card_changed");
    assert.equal(rows.length, 0, "a clean pass writes no card_changed row (no store churn, no forwards, no audit rows)");
    const bytesAfter = await o.env.fs.readFile(path.join(o.env.runtimeDir, ".pipeline", "cards", "AD-140.json"), "utf8");
    assert.equal(bytesAfter, bytesBefore, "a clean tick writes NOTHING — the store row is byte-identical (the controller discipline: detection/classification/forwarding funnel through one idempotent pass)");
    await o.cleanup();
  });
  it("M8: the published-hash backstop with an ABSENT agentPublishedHashes key (the publisher home is C14's registry leg — nothing appends it here yet) degrades to the empty set: the backstop never matches, the delta falls to the actor layer, fails open human, at most one deduplicated forward. NO publisher-existence assertion: the contract is the degrade, not a publisher", async () => {
    const o = await makeEnv();
    assert.notEqual(typeof o.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    const rec: Record<string, any> = { ...row() };
    delete rec.agentPublishedHashes; // the absent key — the hand-seeded shape (the C14 publisher home appends nothing yet)
    rec.hash = seam("hashCardProjection")(seam("projectCard")(card()));
    rec.projection = seam("projectCard")(card());
    await seam("writeCardStore")(o.env, rec);
    const c = fakeTickCtx();
    o.env.mcp = cardMcp(card({ title: "published-pin" }), {
      whoami: async () => ({ user_id: "svc-1", username: "svc" }),
      listCardActivities: async () => [], // the actor layer RUNS: identity resolved, zero self activities — nothing explains
    });
    const opts = { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) };
    await seam("applyCardTick")(o.env, c.ctx, opts);
    assert.equal(c.attempts.length, 1, "M8 publisher pin: an absent key must degrade to the empty set — the backstop never matches, the delta FALLS THROUGH to the actor layer, and the unexplained residual makes the delivery decision (one attempt, not a muted channel)");
    assert.equal(c.forwards.length, 1, "M8 publisher pin: the actor layer finds no explaining self activity — fail-open human, exactly one forward (the transport leg is the B1 contract shape)");
    assert.equal(c.forwards[0].sessionID, "ses_1", "the forward is delivered to the tracked row's session — an unaddressed forward is not a forward");
    assert.equal((await auditRows(o.env)).filter((l: any) => l.ev === "card_forwarded").length, 1, "exactly one card_forwarded row — the undelivered-by-absence path never lands a row of its own");
    await seam("applyCardTick")(o.env, c.ctx, opts); // the replayed tick (identical state)
    assert.equal(c.forwards.length, 1, "at most ONE deduplicated forward — the replayed tick reuses the content hash (first admission wins; the absent backstop costs no second forward)");
    await o.cleanup();
  });
  it("a hook-blind-field delta with no agent attribution => classified human, EXACTLY one forward; the replayed tick is a no-op (fail-open + dedupe)", async () => {
    const o = await makeEnv();
    assert.notEqual(typeof o.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    const rec = row({ hash: seam("hashCardProjection")(seam("projectCard")(card())) });
    await seam("writeCardStore")(o.env, rec);
    const c = fakeTickCtx();
    // whoami + listCardActivities ABSENT: the free pass is the only filter.
    o.env.mcp = cardMcp(card({ title: "Human edit" }));
    const opts = { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) };
    await seam("applyCardTick")(o.env, c.ctx, opts);
    assert.equal(c.attempts.length, 1, "fail-open on ambiguity: a hook-blind delta with no agent attribution makes the delivery decision — one attempt");
    assert.equal(c.forwards.length, 1, "fail-open on ambiguity: a hook-blind delta with no agent attribution classifies human and forwards exactly once (the transport leg is the B1 contract shape)");
    assert.equal(c.forwards[0].sessionID, "ses_1", "the forward is delivered to the tracked row's session — an unaddressed forward is not a forward");
    const rows = (await auditRows(o.env)).filter((l: any) => l.ev === "card_changed");
    assert.equal(rows.length, 1);
    assert.equal(rows[0].classified, true, "the card_changed row carries classified (the filter's verdict is recorded, not just acted on)");
    assert.deepEqual(rows[0].fields, ["title"], "the card_changed row names the changed fields");
    // The replayed tick (identical state) must be a no-op: the dedupe makes a
    // misclassification cost exactly one forward.
    await seam("applyCardTick")(o.env, c.ctx, opts);
    assert.equal(c.forwards.length, 1, "a replayed tick with the same state forwards nothing (hash === lastForwardedHash — first admission wins)");
    assert.equal((await auditRows(o.env)).filter((l: any) => l.ev === "card_forwarded").length, 1, "exactly one card_forwarded row across the replay");
    await o.cleanup();
  });
  it("B3 (the round-3 re-pin, both faces, one fixture family, the fixture clock law — both server stamps come from the fixture, never a server-stamp-minus-local-clock subtraction): the row's lastActivitySeen watermark — a self-authored activity explains a delta ONLY on the field it sits on AND strictly after the watermark. SUPPRESSION face: a self move STRICTLY after the watermark => agent => zero forwards, no audit row (suppression survives the fix; the observed max advances the watermark, the baseline follows the run's own write). NON-SUPPRESSION face: the claim move's own time IS the watermark (a stale self move AT it) + a LATER human list move => human => one forward (designed red on the shipped tip: its pre-watermark gate explains by field presence alone — the guaranteed stale claim move swallows the later human delta, the B3 mute). The fixtures carry BOTH the pre-alignment (tip-table) spelling and the pinned v12.99 spelling: each state is pinned by the spelling its table knows — the tip by presence, the fixed gate by the watermark.", async () => {
    // Fixture-sequenced server stamps (the clock law: no local clock is read
    // here — the constants are the fixture's own, the ordering is sequenced
    // in the fixture: T_WM < T_AFTER, T_LATER > T_WM).
    const T_WM = Date.parse("2026-11-24T10:30:00Z");
    const T_AFTER_ISO = "2026-11-24T10:45:00Z"; // strictly after the watermark
    const T_LATER_ISO = "2026-11-24T11:30:00Z"; // the later human list move
    // --- SUPPRESSION face ------------------------------------------------
    const o = await makeEnv();
    const before = card();
    const after = card({ listId: "list-2" });
    const rec = row({ hash: seam("hashCardProjection")(seam("projectCard")(before)), projection: seam("projectCard")(before), lastActivitySeen: T_WM });
    await seam("writeCardStore")(o.env, rec);
    const c = fakeTickCtx();
    o.env.mcp = cardMcp(after, {
      whoami: async () => ({ user_id: "svc-1", username: "svc" }),
      listCardActivities: async () => [
        { id: "act-move", activityType: "move", userId: "svc-1" }, // the tip-table spelling — the shipped tip's gate explains through this one (presence, no time check)
        { id: "act-move-card", activityType: "moveCard", userId: "svc-1", createdAt: T_AFTER_ISO }, // the pinned v12.99 spelling — the fixed gate explains through this one, gated on the watermark
      ],
    });
    const opts = { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) };
    await seam("applyCardTick")(o.env, c.ctx, opts);
    assert.equal(c.forwards.length, 0, "B3 suppression face: a self move STRICTLY AFTER the row's watermark, sitting on the changed field (listId), explains the delta — agent, clean pass, ZERO forwards (suppression survives the fix: the watermark neither mutes a genuine later agent write nor hands the field to the stale claim move)");
    assert.equal((await auditRows(o.env)).filter((l: any) => l.ev === "card_changed").length, 0, "B3 suppression face: the clean agent pass writes NO card_changed row (the controller discipline — no store churn beyond the baseline advance, no audit rows)");
    const back = await readRawRow(o.env, "AD-140");
    assert.equal(back.hash, seam("hashCardProjection")(seam("projectCard")(after)), "B3 suppression face: the agent-advance write follows the run's own both-path write — the baseline is the new state (a later human delta does not name agent-changed fields off a stale baseline)");
    assert.equal(typeof back.lastActivitySeen, "number", "B3 suppression face: the written row carries the watermark field shaped (a number — the server-epoch-ms rank; present on both states: the tip via the row's seeded value, the fix via the max-observed merge)");
    assert.equal(back.lastActivitySeen, Date.parse(T_AFTER_ISO), "B3 suppression face: the watermark ADVANCES to the max self-activity server time observed at this write (the seenMax merge — max-only, same-clock ranking, never a local-now comparison). DESIGNED RED on the shipped tip: its agent-advance write predates the watermark persistence (the field stays at the seeded value); the merge is the fix");
    await o.cleanup();
    // --- NON-SUPPRESSION face (the B3 swallow) ---------------------------
    const o2 = await makeEnv();
    assert.notEqual(typeof o2.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    const before2 = card();
    const after2 = card({ listId: "list-3" }); // the LATER human list move
    const rec2 = row({ hash: seam("hashCardProjection")(seam("projectCard")(before2)), projection: seam("projectCard")(before2), lastActivitySeen: T_WM });
    await seam("writeCardStore")(o2.env, rec2);
    const c2 = fakeTickCtx();
    o2.env.mcp = cardMcp(after2, {
      whoami: async () => ({ user_id: "svc-1", username: "svc" }),
      listCardActivities: async () => [
        { id: "act-claim", activityType: "move", userId: "svc-1", createdAt: "2026-11-24T10:30:00Z" }, // the guaranteed stale claim move — its time IS the watermark (AT it; the strict > gate excludes the tie)
        { id: "act-claim-card", activityType: "moveCard", userId: "svc-1", createdAt: "2026-11-24T10:30:00Z" }, // the pinned spelling, at the watermark — the same-second tie fails open to human by design
        { id: "act-human", activityType: "moveCard", userId: "human-9", createdAt: T_LATER_ISO }, // the later human list move
      ],
    });
    const opts2 = { boardId: "board-1", tracked: tracked({ planDir: path.join(o2.env.runtimeDir, "plan") }) };
    await seam("applyCardTick")(o2.env, c2.ctx, opts2);
    assert.equal(c2.attempts.length, 1, "B3 non-suppression face: the stale self move (AT the watermark — the strict > gate excludes the tie) must NOT explain the later human list move — the unexplained residual makes the delivery decision as HUMAN. DESIGNED RED on the shipped tip: its pre-watermark gate explains by field presence alone — the guaranteed stale claim move swallows the human delta (the B3 mute: the human channel dead on every claimed card)");
    assert.equal(c2.forwards.length, 1, "B3 non-suppression face: exactly one forward (the transport leg is the B1 contract shape: one { sessionID, text, … } object)");
    assert.equal(c2.forwards[0].sessionID, "ses_1", "the forward is delivered to the tracked row's session — an unaddressed forward is not a forward");
    const back2 = await readRawRow(o2.env, "AD-140");
    assert.equal(back2.lastActivitySeen, T_WM, "B3 non-suppression face: the watermark does NOT advance on a stale observation (the seenMax merge is max-only: the observed max equals the recorded value — the claim move's own time stays the watermark)");
    await o2.cleanup();
  });
  it("CO-OCCURRENCE (the B2 case that was missing entirely): self-authored comment+move in the card's history + a hook-blind title delta they cannot explain => HUMAN => one forward (designed red on the PRE-B2 any-activity shipped gate — the human channel muted on every claimed card; the tip's field-scoped gate and the watermarked gate both classify it human already: title is hook-blind in every table spelling — no activity type maps to it, so the residual stands unexplained. The stored row carries the FULL projection — a hand-seeded row lacking the changed key's baseline would fall to the keys-empty fail-open guard, a different documented path)", async () => {
    const o = await makeEnv();
    assert.notEqual(typeof o.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    const before = card();
    const rec = row({ hash: seam("hashCardProjection")(seam("projectCard")(before)), projection: seam("projectCard")(before) });
    await seam("writeCardStore")(o.env, rec);
    const c = fakeTickCtx();
    // Every claimed card carries self-authored rows from its own run (the
    // claim comment + the Executing move): the dominant board state.
    o.env.mcp = cardMcp(card({ title: "Co-occurrence" }), {
      whoami: async () => ({ user_id: "svc-1", username: "svc" }),
      listCardActivities: async () => [
        { id: "act-c", activityType: "comment", userId: "svc-1" },
        { id: "act-m", activityType: "move", userId: "svc-1" },
      ],
    });
    const opts = { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) };
    await seam("applyCardTick")(o.env, c.ctx, opts);
    assert.equal(c.attempts.length, 1, "B2 co-occurrence: self-authored activity present in history + a delta the self-activity CANNOT explain (title is hook-blind — the REST-write premise: no activity explains it) must make the delivery decision as HUMAN. The PRE-B2 shipped gate (any self-authored activity anywhere in the card's history explains any delta) swallows this — every claimed card carries self rows from its own run, so the human channel is permanently muted on the dominant board state");
    assert.equal(c.forwards.length, 1, "B2 co-occurrence: the unexplained residual classifies human — exactly one forward (the transport leg is the B1 contract shape; the shipped 2-arg call is rejected by the host admission)");
    assert.equal(c.forwards[0].sessionID, "ses_1", "the forward is delivered to the tracked row's session — an unaddressed forward is not a forward");
    const rows = (await auditRows(o.env)).filter((l: any) => l.ev === "card_changed");
    assert.equal(rows.length, 1, "the co-occurrence delta lands a card_changed row");
    assert.ok(rows[0].fields.includes("title"), "the card_changed row names the (unexplained) changed field");
    await o.cleanup();
  });
  it("B3 operator pin: the SAME-SECOND TIE — a self move whose createdAt IS the row's watermark — fails open to HUMAN (the strict > gate; a future edit flipping > to >= would let the tie explain the human delta — the exact B3 mute class, arriving by operator instead of by design. The fixture carries both table spellings: the tip's spelling explains by presence (the tip has no time check at all — the pin's designed red is the >= MUTANT, clause iii: the mutant reddens here, the strict gate passes)", async () => {
    const T_WM_ISO = "2026-11-24T10:30:00Z"; // the watermark — the fixture's own constant
    const o = await makeEnv();
    assert.notEqual(typeof o.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    const before = card();
    const after = card({ listId: "list-9" }); // a human list move, stamped LATER (the card's own state)
    const rec = row({ hash: seam("hashCardProjection")(seam("projectCard")(before)), projection: seam("projectCard")(before), lastActivitySeen: Date.parse(T_WM_ISO) });
    await seam("writeCardStore")(o.env, rec);
    const c = fakeTickCtx();
    o.env.mcp = cardMcp(after, {
      whoami: async () => ({ user_id: "svc-1", username: "svc" }),
      listCardActivities: async () => [
        { id: "act-tie-card", activityType: "moveCard", userId: "svc-1", createdAt: T_WM_ISO }, // the pinned spelling — AT the watermark: the tie
        { id: "act-tie", activityType: "move", userId: "svc-1" }, // the tip-table spelling (no createdAt — the tip's gate has no time check: presence explains)
      ],
    });
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) });
    assert.equal(c.attempts.length, 1, "B3 tie pin: a same-second tie must make the delivery decision — one attempt, the channel is not muted");
    assert.equal(c.forwards.length, 1, "B3 tie pin: createdAt === lastActivitySeen classifies HUMAN — the strict > gate fails open to one deduped forward; a >= flip would let the self move explain the human delta (designed red on the >= mutant; the shipped tip — no time check at all — explains via the presence spelling, so it is red there too)");
    assert.equal(c.forwards[0].sessionID, "ses_1", "the forward is delivered to the tracked row's session — an unaddressed forward is not a forward");
    await o.cleanup();
  });
  it("B3 clean-tick non-advance: an UNCHANGED card writes NOTHING — the watermark does not move, even though a NEWER self activity sits in the card's history (the no-advance-on-clean-tick property is what makes stale-watermark bugs detectable: a watermark that advanced on a clean tick would let a later stale self move explain a genuine human delta)", async () => {
    const T_WM_ISO = "2026-11-24T10:30:00Z";
    const T_NEWER_ISO = "2026-11-24T11:00:00Z"; // the tempting newer self activity (history only — the card itself is unchanged)
    const o = await makeEnv();
    const before = card();
    const rec = row({ hash: seam("hashCardProjection")(seam("projectCard")(before)), projection: seam("projectCard")(before), lastActivitySeen: Date.parse(T_WM_ISO) });
    await seam("writeCardStore")(o.env, rec);
    const rowPath = path.join(o.env.runtimeDir, ".pipeline", "cards", "AD-140.json");
    const bytesBefore = await o.env.fs.readFile(rowPath, "utf8");
    const c = fakeTickCtx();
    o.env.mcp = cardMcp(before, {
      whoami: async () => ({ user_id: "svc-1", username: "svc" }),
      listCardActivities: async () => [
        { id: "act-clean", activityType: "moveCard", userId: "svc-1", createdAt: T_NEWER_ISO }, // strictly newer than the watermark — the temptation a buggy advance would pick up
      ],
    });
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) });
    assert.equal(c.forwards.length, 0, "a clean tick (hash === row.hash) writes nothing — no forward");
    const bytesAfter = await o.env.fs.readFile(rowPath, "utf8");
    assert.equal(bytesAfter, bytesBefore, "a clean tick writes NOTHING — the store row is byte-identical (the controller discipline: the tick's single idempotent pass returns before any write)");
    assert.equal((await readRawRow(o.env, "AD-140")).lastActivitySeen, Date.parse(T_WM_ISO), "the watermark did NOT move: a clean tick does not observe-and-advance the history's newer self activity — advancing on an unchanged card is the stale-watermark bug this pin closes");
    assert.equal((await auditRows(o.env)).length, 0, "a clean tick writes NO audit row");
    await o.cleanup();
  });
  it("B3 first-observation doctrine: an ABSENT watermark explains NOTHING — fail-open human, at most one deduplicated forward ('no observation history' is a capability-degrade state, and a degrade must stay distinguishable from a real answer: the row with no observation history classifies, it does not suppress). The A22 shape is pinned in the same arm: the freshly seeded row carries NO lastActivitySeen key — the field appears only after the leg has observed a self-activity (the human-delta write is an observation: the key lands shaped, and the next tick's gate has a finite watermark)", async () => {
    const T_VALID_ISO = "2026-11-24T10:45:00Z";
    const o = await makeEnv();
    assert.notEqual(typeof o.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    const before = card();
    // First sighting: the card is tracked, no row yet — the seed.
    const c0 = fakeTickCtx();
    o.env.mcp = cardMcp(before);
    await seam("applyCardTick")(o.env, c0.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) });
    const seeded = await readRawRow(o.env, "AD-140");
    assert.ok(seeded, "the first-sighting seed lands (there is no prior state to diff — no forward)");
    assert.ok(!("lastActivitySeen" in seeded), "A22 shape: the freshly seeded row carries NO lastActivitySeen key (optional-and-shaped — the field appears ONLY after the leg has observed a self-activity; a seeded constant would collapse the first-observation degrade into a real answer)");
    // The delta: a self activity with a valid server time, on the field — but the row has no watermark.
    const after = card({ listId: "list-2" });
    const c = fakeTickCtx();
    o.env.mcp = cardMcp(after, {
      whoami: async () => ({ user_id: "svc-1", username: "svc" }),
      listCardActivities: async () => [
        { id: "act-absent-card", activityType: "moveCard", userId: "svc-1", createdAt: T_VALID_ISO }, // valid server time, on the field — the full explaining shape
        { id: "act-absent", activityType: "move", userId: "svc-1" }, // the tip-table spelling
      ],
    });
    const opts = { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) };
    await seam("applyCardTick")(o.env, c.ctx, opts);
    assert.equal(c.attempts.length, 1, "B3 first-observation: the no-watermark row must make the delivery decision (one attempt — the degrade is not a muted channel)");
    assert.equal(c.forwards.length, 1, "B3 first-observation: with NO watermark recorded, a self activity — valid server time, on the field — explains NOTHING: the gate fails open to HUMAN, one deduped forward. DESIGNED RED on the shipped tip: its gate has no watermark at all — presence on the field explains (the tip-table spelling swallows the delta, the B3 mute)");
    assert.equal(c.forwards[0].sessionID, "ses_1", "the forward is delivered to the tracked row's session — an unaddressed forward is not a forward");
    const observed = await readRawRow(o.env, "AD-140");
    assert.equal(observed.lastActivitySeen, Date.parse(T_VALID_ISO), "the FIRST observation — even on the human-delta write — advances the watermark (seenMax on both row-writing paths): the key now exists, shaped (a number), and the next tick's gate has a finite watermark");
    await seam("applyCardTick")(o.env, c.ctx, opts); // the replayed tick (identical state)
    assert.equal(c.forwards.length, 1, "at most ONE deduplicated forward — the replayed tick reuses the content hash (first admission wins)");
    await o.cleanup();
  });
});

// --- d14: the B4 interleave window (the last-writer conjunct — three
// families x three named faces; the stopgap arms the B4 ruling requires) ----
// The reviewer proved all 51 existing arms survive the last-writer fix, so
// B4 is UNPINNED rather than pinned-wrong: these nine arms are what stop
// the class coming back. The clock law: every server stamp below is the
// fixture's own constant, sequenced in the fixture (T_WM < T1 < T2) — no
// server stamp is ever subtracted from a local clock. The three faces
// (named, per the round-4 correction — both orders are separate arms, not
// one fixture read two ways):
//   A self-then-human:  self@T1, human@T2 (T2 > T1 > watermark) ⇒ 1 forward, human.
//   B human-then-self:  human@T1, self@T2 (T2 > watermark) ⇒ 1 forward, human.
//                       THE face the insufficient last-writer conjunct passes
//                       to silence (the self write is the field's last writer,
//                       post-watermark — its shape still classifies it agent:
//                       0 forwards), and the one that tells whether the landed
//                       fix is actually right.
//   C suppression-survives: a pure self activity last, strictly after the
//                       watermark, nothing after it ⇒ 0 forwards. A fix that
//                       greens A and B by over-escalating reddens C.
// Clause (iii) at three states (throwaway copies, never the live plugin):
//   state 1 — the shipped existential gate (0e052e978; A and B red, C green);
//   state 2 — the insufficient self-stamp last-writer conjunct (reconstructed;
//             A green, B red — the mute, C green);
//   state 3 — the watermark-floor form (a post-watermark HUMAN activity on the
//             field unmutes in either order; A/B/C all green).
describe("d14: the B4 interleave window — co-occurrence on one field within one tick window: A/B => one forward human, C => zero forwards (the last-writer conjunct's stopgap arms)", () => {
  const T_WM_ISO = "2026-11-24T10:30:00Z"; // the seeded watermark (the fixture constant)
  const T_SELF_A_ISO = "2026-11-24T10:45:00Z"; // face A: the self write (T1)
  const T_HUMAN_A_ISO = "2026-11-24T11:30:00Z"; // face A: the later human write (T2 > T1 > wm)
  const T_HUMAN_B_ISO = "2026-11-24T10:40:00Z"; // face B: the human write (T1)
  const T_SELF_B_ISO = "2026-11-24T11:00:00Z"; // face B/C: the self write (T2 > wm)

  // One interleave tick: the watermarked row seeded at `before`, the `after`
  // card delivered, the activity list as given. World: the lookup ABSENT
  // (C07 row 1 — unknown state delivers; the world lives in the env, never
  // inferred from arm order).
  async function tick(before: any, after: any, acts: any[]) {
    const o = await makeEnv();
    assert.notEqual(typeof o.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    const rec = row({
      hash: seam("hashCardProjection")(seam("projectCard")(before)),
      projection: seam("projectCard")(before),
      lastActivitySeen: Date.parse(T_WM_ISO),
    });
    await seam("writeCardStore")(o.env, rec);
    const c = fakeTickCtx();
    o.env.mcp = {
      getCardDetails: async () => after,
      whoami: async () => ({ user_id: "svc-1", username: "svc" }),
      listCardActivities: async () => acts,
      addComment: async () => {},
    };
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) });
    return { o, c };
  }

  // The human-face contract (A and B): the delivery decision made (one attempt
  // — the channel is not muted), one deduped forward to the tracked session,
  // the card_changed row naming the changed field, the baseline following the
  // DELIVERED observation (the human state becomes the new baseline — not
  // lost; the B4 mute instead advances the baseline WITHOUT the forward and
  // loses the human half permanently), and the watermark advancing to the max
  // SELF stamp observed (the human stamp never pushes it — the seenMax self
  // filter).
  async function assertHumanFace(o: any, c: any, after: any, field: string, selfMax: number, name: string) {
    assert.equal(c.attempts.length, 1, `${name}: the human half must make the delivery decision — one attempt (the channel is not muted)`);
    assert.equal(c.forwards.length, 1, `${name}: exactly one deduplicated forward`);
    assert.equal(c.forwards[0].sessionID, "ses_1", `${name}: the forward is delivered to the tracked row's session — an unaddressed forward is not a forward`);
    const rows = (await auditRows(o.env)).filter((l: any) => l.ev === "card_changed");
    assert.equal(rows.length, 1, `${name}: the human delta lands a card_changed row`);
    assert.ok(rows[0].fields.includes(field), `${name}: the card_changed row names the changed field (${field})`);
    const back = await readRawRow(o.env, "AD-140");
    assert.equal(back.hash, seam("hashCardProjection")(seam("projectCard")(after)), `${name}: the baseline follows the DELIVERED observation — the B4 mute instead advances the baseline without the forward and loses the human half permanently`);
    assert.equal(back.lastActivitySeen, selfMax, `${name}: the watermark advances to the max SELF-activity stamp observed (the human stamp never pushes it)`);
    await o.cleanup();
  }

  // The agent-face contract (C): zero attempts, zero forwards, no
  // card_changed row, the baseline following the run's own write, the
  // watermark advanced to the observed self stamp. A fix that greens A and B
  // by over-escalating (classifying the run's own write human) reddens here.
  async function assertAgentFace(o: any, c: any, after: any, selfStamp: number, name: string) {
    assert.equal(c.attempts.length, 0, `${name}: a clean agent pass makes NO delivery attempt`);
    assert.equal(c.forwards.length, 0, `${name}: ZERO forwards — a fix that over-escalates to green A/B reddens this face`);
    assert.equal((await auditRows(o.env)).filter((l: any) => l.ev === "card_changed").length, 0, `${name}: the clean agent pass writes NO card_changed row`);
    const back = await readRawRow(o.env, "AD-140");
    assert.equal(back.hash, seam("hashCardProjection")(seam("projectCard")(after)), `${name}: the agent-advance write follows the run's own both-path write`);
    assert.equal(back.lastActivitySeen, selfStamp, `${name}: the watermark advances to the observed self stamp (max-only)`);
    await o.cleanup();
  }

  const STATE_MATRIX = "STATE MATRIX — face A: DESIGNED RED at the shipped existential gate (0e052e978: a post-watermark self activity PRESENT on the field explains, order-blind — the B4 mute, 0 forwards); GREEN under both last-writer conjuncts (the self write is not the field's last writer — the human answer is later). Face B: DESIGNED RED at the shipped existential gate AND at the insufficient self-stamp last-writer conjunct (the self write IS the field's last writer, post-watermark — it still mutes: 0 forwards); GREEN only at the watermark-floor form (a post-watermark HUMAN activity on the field unmutes regardless of order). Face C: GREEN in all three states — it is the over-escalation detector.";

  it(`B4 P1 face A (self-then-human, comment): the run's own question comment (self addComment @${T_SELF_A_ISO}) then the HUMAN's answer (addComment @${T_HUMAN_A_ISO}, T2 > T1 > watermark) on the same field, one tick window ⇒ exactly one forward, classified HUMAN, baseline follows the delivered observation. ${STATE_MATRIX}`, async () => {
    const before = card();
    const after = card({ comments: [{ _id: "cm-1" }, { _id: "cm-2" }, { _id: "cm-3" }, { _id: "cm-4" }] }); // cm-3 the run's question, cm-4 the human's answer
    const { o, c } = await tick(before, after, [
      { id: "act-self", activityType: "addComment", userId: "svc-1", createdAt: T_SELF_A_ISO },
      { id: "act-human", activityType: "addComment", userId: "human-9", createdAt: T_HUMAN_A_ISO },
    ]);
    await assertHumanFace(o, c, after, "comments", Date.parse(T_SELF_A_ISO), "B4 P1 face A (self-then-human, comment)");
  });
  it(`B4 P1 face B (human-then-self, comment) — THE DISCRIMINATOR: the HUMAN's answer (addComment @${T_HUMAN_B_ISO}) then the run's own question comment (addComment @${T_SELF_B_ISO}, T2 > watermark) on the same field, one tick window ⇒ exactly one forward, classified HUMAN. This is the face the insufficient self-stamp last-writer conjunct passes to silence (the self write is the field's last writer, post-watermark — 0 forwards under it) and the one that tells whether the landed fix is actually right. ${STATE_MATRIX}`, async () => {
    const before = card();
    const after = card({ comments: [{ _id: "cm-1" }, { _id: "cm-2" }, { _id: "cm-4" }, { _id: "cm-3" }] }); // cm-4 the human's answer (arrived first), cm-3 the run's question (arrived later)
    const { o, c } = await tick(before, after, [
      { id: "act-human", activityType: "addComment", userId: "human-9", createdAt: T_HUMAN_B_ISO },
      { id: "act-self", activityType: "addComment", userId: "svc-1", createdAt: T_SELF_B_ISO },
    ]);
    await assertHumanFace(o, c, after, "comments", Date.parse(T_SELF_B_ISO), "B4 P1 face B (human-then-self, comment)");
  });
  it(`B4 P1 face C (suppression-survives, comment): a pure self activity last — the run's own question comment (addComment @${T_SELF_B_ISO}, strictly after the watermark), nothing after it ⇒ ZERO forwards, no card_changed row, baseline follows the run's own write. ${STATE_MATRIX}`, async () => {
    const before = card();
    const after = card({ comments: [{ _id: "cm-1" }, { _id: "cm-2" }, { _id: "cm-3" }] }); // cm-3 the run's question only
    const { o, c } = await tick(before, after, [
      { id: "act-self", activityType: "addComment", userId: "svc-1", createdAt: T_SELF_B_ISO },
    ]);
    await assertAgentFace(o, c, after, Date.parse(T_SELF_B_ISO), "B4 P1 face C (suppression-survives, comment)");
  });

  it(`B4 P2 face A (self-then-human, move): the run's move (self moveCard @${T_SELF_A_ISO}, to the run's list) then the HUMAN's counter-move (moveCard @${T_HUMAN_A_ISO}, T2 > T1 > watermark) on the same field — the card's final state (the human's list) is a live listId delta ⇒ exactly one forward, classified HUMAN. ${STATE_MATRIX}`, async () => {
    const before = card(); // listId "list-1"
    const after = card({ listId: "list-3" }); // the human's counter-move target
    const { o, c } = await tick(before, after, [
      { id: "act-self", activityType: "moveCard", userId: "svc-1", createdAt: T_SELF_A_ISO },
      { id: "act-human", activityType: "moveCard", userId: "human-9", createdAt: T_HUMAN_A_ISO },
    ]);
    await assertHumanFace(o, c, after, "list", Date.parse(T_SELF_A_ISO), "B4 P2 face A (self-then-human, move)");
  });
  it(`B4 P2 face B (human-then-self, move) — THE DISCRIMINATOR: the human's counter-move (moveCard @${T_HUMAN_B_ISO}) then the run's move-back (moveCard @${T_SELF_B_ISO}, T2 > watermark) — the card's final state (the run's list, ≠ the baseline) is a live listId delta ⇒ exactly one forward, classified HUMAN. ${STATE_MATRIX}`, async () => {
    const before = card(); // listId "list-1"
    const after = card({ listId: "list-2" }); // the run's move-back target (≠ the baseline — the delta is live)
    const { o, c } = await tick(before, after, [
      { id: "act-human", activityType: "moveCard", userId: "human-9", createdAt: T_HUMAN_B_ISO },
      { id: "act-self", activityType: "moveCard", userId: "svc-1", createdAt: T_SELF_B_ISO },
    ]);
    await assertHumanFace(o, c, after, "list", Date.parse(T_SELF_B_ISO), "B4 P2 face B (human-then-self, move)");
  });
  it(`B4 P2 face C (suppression-survives, move): a pure self activity last — the run's move (moveCard @${T_SELF_B_ISO}, strictly after the watermark), nothing after it ⇒ ZERO forwards, no card_changed row, baseline follows the run's own write. ${STATE_MATRIX}`, async () => {
    const before = card(); // listId "list-1"
    const after = card({ listId: "list-2" }); // the run's move target only
    const { o, c } = await tick(before, after, [
      { id: "act-self", activityType: "moveCard", userId: "svc-1", createdAt: T_SELF_B_ISO },
    ]);
    await assertAgentFace(o, c, after, Date.parse(T_SELF_B_ISO), "B4 P2 face C (suppression-survives, move)");
  });

  it(`B4 P8 face A (self-then-human, custom-field): the agent's slug write (self setCustomField @${T_SELF_A_ISO}) swallowing the HUMAN's Priority write (setCustomField @${T_HUMAN_A_ISO}, T2 > T1 > watermark) — both writes land on the one shared projection key customFields ⇒ exactly one forward, classified HUMAN. This is the face the C14-DEFERRED value-equality conjunct was supposed to cover: with the last-writer conjunct landed, the deferral is tolerable — the field's latest-writer order + the time floor gate the suppression, and a name-agnostic value-equality conjunct would be weak anyway (the 7-field slim drops the field NAME). ${STATE_MATRIX}`, async () => {
    const before = card(); // customFields: slug "cf-140", Priority 3
    const after = card({ customFields: [{ name: "Sessions", value: "cf-140-a" }, { name: "PRs", value: 5 }] }); // the agent's slug write + the human's Priority write
    const { o, c } = await tick(before, after, [
      { id: "act-self", activityType: "setCustomField", userId: "svc-1", createdAt: T_SELF_A_ISO },
      { id: "act-human", activityType: "setCustomField", userId: "human-9", createdAt: T_HUMAN_A_ISO },
    ]);
    await assertHumanFace(o, c, after, "custom fields", Date.parse(T_SELF_A_ISO), "B4 P8 face A (self-then-human, custom-field)");
  });
  it(`B4 P8 face B (human-then-self, custom-field) — THE DISCRIMINATOR: the HUMAN's Priority write (setCustomField @${T_HUMAN_B_ISO}) then the agent's slug write (setCustomField @${T_SELF_B_ISO}, T2 > watermark) on the one shared projection key customFields ⇒ exactly one forward, classified HUMAN. ${STATE_MATRIX}`, async () => {
    const before = card(); // customFields: slug "cf-140", Priority 3
    const after = card({ customFields: [{ name: "Sessions", value: "cf-140-a" }, { name: "PRs", value: 5 }] });
    const { o, c } = await tick(before, after, [
      { id: "act-human", activityType: "setCustomField", userId: "human-9", createdAt: T_HUMAN_B_ISO },
      { id: "act-self", activityType: "setCustomField", userId: "svc-1", createdAt: T_SELF_B_ISO },
    ]);
    await assertHumanFace(o, c, after, "custom fields", Date.parse(T_SELF_B_ISO), "B4 P8 face B (human-then-self, custom-field)");
  });
  it(`B4 P8 face C (suppression-survives, custom-field): a pure self activity last — the agent's slug write (setCustomField @${T_SELF_B_ISO}, strictly after the watermark), nothing after it ⇒ ZERO forwards (the suppression gate is the time floor + last-writer order; the value-equality conjunct remains C14's surface-widening revisit). ${STATE_MATRIX}`, async () => {
    const before = card(); // customFields: slug "cf-140", Priority 3
    const after = card({ customFields: [{ name: "Sessions", value: "cf-140-a" }, { name: "PRs", value: 3 }] }); // the agent's slug write only
    const { o, c } = await tick(before, after, [
      { id: "act-self", activityType: "setCustomField", userId: "svc-1", createdAt: T_SELF_B_ISO },
    ]);
    await assertAgentFace(o, c, after, Date.parse(T_SELF_B_ISO), "B4 P8 face C (suppression-survives, custom-field)");
  });
});

// --- d6: the degrade arms (capability-gated, family law, never a failure) ---
describe("d6: degrade arms — tool-absent classification, both-path rows, MCP failure (AC6)", () => {
  it("list_card_activities ABSENT: snapshot-only classification still classifies the hook-blind delta, never fails", async () => {
    const o = await makeEnv();
    assert.notEqual(typeof o.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    const rec = row({ hash: seam("hashCardProjection")(seam("projectCard")(card())) });
    await seam("writeCardStore")(o.env, rec);
    const c = fakeTickCtx();
    o.env.mcp = cardMcp(card({ description: "edited" })); // whoami + activities both absent
    await assert.doesNotReject(
      () => seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) }),
      "an absent capability must degrade, never fail",
    );
    assert.equal(c.attempts.length, 1, "an absent capability still makes the delivery decision — one attempt (the degrade never mutes the channel)");
    assert.equal(c.forwards.length, 1, "the free pass (hook-blind field, no agent attribution) still classifies human and forwards — the degrade is correct, the forward is not lost (the transport leg is the B1 contract shape)");
    assert.equal(c.forwards[0].sessionID, "ses_1", "the forward is delivered to the tracked row's session — an unaddressed forward is not a forward");
    await o.cleanup();
  });
  it("the both-path rows (move/archive/comment) go through the FULL filter, delta-scoped + watermarked — B3 re-pin, both faces, one fixture family, both table spellings (the tip by presence, the fixed gate by the watermark; the fixture clock law: every server stamp is the fixture's own constant, sequenced in the fixture, never a server-stamp-minus-local-clock subtraction). SUPPRESSION face: a self-authored one STRICTLY AFTER the row's watermark, sitting on the field it changed => clean (zero forwards). NON-SUPPRESSION face: the stale self one AT the watermark (the claim write's own time) + the same-field delta a LATER human action produced => human (one forward — designed red on the shipped tip, whose pre-watermark gate swallows it, the B3 mute). Delete explains NO projection field (a deletion surfaces as a read failure, not a content delta) => human in every state", async () => {
    const T_WM_ISO = "2026-11-24T10:30:00Z"; // the watermark (the fixture constant)
    const T_AFTER_ISO = "2026-11-24T10:45:00Z"; // strictly after
    const T_LATER_ISO = "2026-11-24T11:30:00Z"; // the later human action
    const TYPES: Array<[string, string, string, Record<string, any>]> = [
      ["move", "moveCard", "listId", { listId: "list-2" }],
      ["archive", "archivedCard", "archived", { archived: true }],
      ["comment", "addComment", "comments", { comments: [{ _id: "cm-1" }, { _id: "cm-2" }, { _id: "cm-3" }] }],
    ];
    for (const [oldType, newType, field, delta] of TYPES) {
      // --- SUPPRESSION face (green on both states) ----------------------
      const o = await makeEnv();
      const before = card();
      const after = card(delta);
      const rec = row({ hash: seam("hashCardProjection")(seam("projectCard")(before)), projection: seam("projectCard")(before), lastActivitySeen: Date.parse(T_WM_ISO) });
      await seam("writeCardStore")(o.env, rec);
      const c = fakeTickCtx();
      o.env.mcp = cardMcp(after, {
        whoami: async () => ({ user_id: "svc-1", username: "svc" }),
        listCardActivities: async () => [
          { id: `act-${oldType}`, activityType: oldType, userId: "svc-1" }, // the tip-table spelling — the shipped tip's gate explains through this one (presence, no time check)
          { id: `act-${newType}`, activityType: newType, userId: "svc-1", createdAt: T_AFTER_ISO }, // the pinned v12.99 spelling — the fixed gate explains through this one, gated on the watermark
        ],
      });
      await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) });
      assert.equal(c.forwards.length, 0, `B3 suppression face (${oldType}/${newType}): the self-authored ${newType} STRICTLY AFTER the row's watermark, sitting on the changed field (${field}), explains the delta — clean pass, ZERO forwards, not skipped (suppression survives the fix for every both-path type)`);
      await o.cleanup();
      // --- NON-SUPPRESSION face (designed red on the shipped tip) ------
      const o2 = await makeEnv();
      assert.notEqual(typeof o2.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
      const before2 = card();
      const after2 = card(delta); // the same-field delta the LATER human action produced
      const rec2 = row({ hash: seam("hashCardProjection")(seam("projectCard")(before2)), projection: seam("projectCard")(before2), lastActivitySeen: Date.parse(T_WM_ISO) });
      await seam("writeCardStore")(o2.env, rec2);
      const c2 = fakeTickCtx();
      o2.env.mcp = cardMcp(after2, {
        whoami: async () => ({ user_id: "svc-1", username: "svc" }),
        listCardActivities: async () => [
          { id: `act-stale-${oldType}`, activityType: oldType, userId: "svc-1", createdAt: T_WM_ISO }, // the stale self one AT the watermark (the tip-table spelling — the shipped tip's gate swallows through it)
          { id: `act-stale-${newType}`, activityType: newType, userId: "svc-1", createdAt: T_WM_ISO }, // the pinned spelling, at the watermark — the same-second tie fails open to human by design (the strict > gate)
          { id: `act-human-${newType}`, activityType: newType, userId: "human-9", createdAt: T_LATER_ISO }, // the later human action
        ],
      });
      await seam("applyCardTick")(o2.env, c2.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o2.env.runtimeDir, "plan") }) });
      assert.equal(c2.attempts.length, 1, `B3 non-suppression face (${oldType}/${newType}): the stale self one (AT the watermark) must NOT explain the later human ${field} delta — the unexplained residual makes the delivery decision as HUMAN. DESIGNED RED on the shipped tip: its pre-watermark gate explains by field presence alone — the stale self one swallows the human delta (the B3 mute, the ${oldType} face)`);
      assert.equal(c2.forwards.length, 1, `B3 non-suppression face (${oldType}/${newType}): exactly one forward (the transport leg is the B1 contract shape)`);
      assert.equal(c2.forwards[0].sessionID, "ses_1", "the forward is delivered to the tracked row's session — an unaddressed forward is not a forward");
      await o2.cleanup();
    }
    // delete: a self-authored delete activity explains NO projection field
    // (a deletion surfaces as a read failure, not a content delta) — an
    // unexplained residual classifies human. Green on the tip's field-scoped
    // gate and the watermarked gate alike (delete is in no table spelling —
    // a read failure, not a content delta); designed red on the PRE-B2
    // any-activity shipped gate (which swallows it — the same B2 death, the
    // delete face).
    const od = await makeEnv();
    const beforeD = card();
    const afterD = card({ title: "Post-delete" });
    const recD = row({ hash: seam("hashCardProjection")(seam("projectCard")(beforeD)), projection: seam("projectCard")(beforeD) });
    await seam("writeCardStore")(od.env, recD);
    const cd = fakeTickCtx();
    od.env.mcp = cardMcp(afterD, {
      whoami: async () => ({ user_id: "svc-1", username: "svc" }),
      listCardActivities: async () => [{ id: "act-delete", activityType: "delete", userId: "svc-1" }],
    });
    await seam("applyCardTick")(od.env, cd.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(od.env.runtimeDir, "plan") }) });
    assert.equal(cd.attempts.length, 1, "B2 (delete face): a self-authored delete activity explains NO projection field (a deletion surfaces as a read failure, not a content delta) — the unexplained residual must make the delivery decision as HUMAN (designed red on the PRE-B2 any-activity shipped gate — the same B2 death, the delete face)");
    assert.equal(cd.forwards.length, 1, "B2 (delete face): the unexplained residual classifies human — exactly one forward (the transport leg is the B1 contract shape)");
    assert.equal(cd.forwards[0].sessionID, "ses_1", "the forward is delivered to the tracked row's session — an unaddressed forward is not a forward");
    await od.cleanup();
  });
  it("an MCP getCardDetails failure: ONE retry, then the tick's detection skips — never throws, no detection rows", async () => {
    const o = await makeEnv();
    const rec = row();
    await seam("writeCardStore")(o.env, rec);
    const c = fakeTickCtx();
    const mcp = cardMcp(card());
    o.env.mcp = mcp;
    mcp.failAlways = true;
    await assert.doesNotReject(
      () => seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) }),
      "an MCP failure must not escape the tick (never-throw law)",
    );
    assert.equal(mcp.calls(), 2, "exactly one retry — the failed read is retried once, then the tick's detection skips");
    assert.equal(c.forwards.length, 0, "a failed read detects nothing — no forward, no misclassification");
    assert.equal((await auditRows(o.env)).filter((l: any) => l.ev === "card_changed").length, 0, "no detection rows from a failed read");
    await o.cleanup();
  });
  it("RAISED whoami: identity unresolved — the degrade line fires, the free pass stands, the hook-blind delta still classifies human (the logged distinction: identity UNRESOLVED vs identity RESOLVED with no self-authored activity — different code paths; collapsing them is how the B2 death stays invisible)", async () => {
    const o = await makeEnv();
    assert.notEqual(typeof o.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    const rec = row({ hash: seam("hashCardProjection")(seam("projectCard")(card())) });
    await seam("writeCardStore")(o.env, rec);
    const c = fakeTickCtx();
    o.env.mcp = cardMcp(card({ title: "raised whoami" }), {
      whoami: async () => {
        throw new Error("whoami boom");
      },
      listCardActivities: async () => [],
    });
    await assert.doesNotReject(
      () => seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) }),
      "a raised identity lookup must degrade, never fail the tick (never-throw law)",
    );
    assert.ok(o.logLines.some((l: string) => l.includes("identity unresolved, the free pass stands")), "the whoami-raise degrade line must fire (the logged distinction: identity UNRESOLVED)");
    assert.ok(!o.logLines.some((l: string) => l.includes("activity list unknown, the free pass stands")), "the whoami-raise path must NOT log the activities-raise line — the two degrade truths stay distinguishable (collapsing them is how the B2 death stays invisible)");
    assert.equal(c.attempts.length, 1, "the raised-whoami degrade still makes the delivery decision (free pass -> human) — one attempt, not a muted channel");
    assert.equal(c.forwards.length, 1, "the free pass stands against a raised identity lookup — the hook-blind delta classifies human and forwards (the transport leg is the B1 contract shape)");
    assert.equal(c.forwards[0].sessionID, "ses_1", "the forward is delivered to the tracked row's session — an unaddressed forward is not a forward");
    await o.cleanup();
  });
  it("RAISED listCardActivities (identity RESOLVED): activity list unknown — the DISTINCT degrade line fires, the free pass stands, the delta still classifies human", async () => {
    const o = await makeEnv();
    assert.notEqual(typeof o.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    const rec = row({ hash: seam("hashCardProjection")(seam("projectCard")(card())) });
    await seam("writeCardStore")(o.env, rec);
    const c = fakeTickCtx();
    o.env.mcp = cardMcp(card({ title: "raised activities" }), {
      whoami: async () => ({ user_id: "svc-1", username: "svc" }),
      listCardActivities: async () => {
        throw new Error("activities boom");
      },
    });
    await assert.doesNotReject(
      () => seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) }),
      "a raised activity lookup must degrade, never fail the tick (never-throw law)",
    );
    assert.ok(o.logLines.some((l: string) => l.includes("activity list unknown, the free pass stands")), "the activities-raise degrade line must fire (the logged distinction: identity RESOLVED, activity list UNKNOWN)");
    assert.ok(!o.logLines.some((l: string) => l.includes("identity unresolved, the free pass stands")), "the activities-raise path must NOT log the whoami-raise line — the two degrade truths stay distinguishable (collapsing them is how the B2 death stays invisible)");
    assert.equal(c.attempts.length, 1, "the raised-activities degrade still makes the delivery decision (free pass -> human) — one attempt, not a muted channel");
    assert.equal(c.forwards.length, 1, "the free pass stands against a raised activity lookup — the hook-blind delta classifies human and forwards (the transport leg is the B1 contract shape)");
    assert.equal(c.forwards[0].sessionID, "ses_1", "the forward is delivered to the tracked row's session — an unaddressed forward is not a forward");
    await o.cleanup();
  });
  it("RAISED addComment (the cap-flag comment fails): the flag degrades with its own line, the cap row still lands, the stop stays sticky (never-throw)", async () => {
    const o = await makeEnv();
    assert.notEqual(typeof o.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    const c = fakeTickCtx();
    let commentAttempts = 0;
    o.env.mcp = {
      getCardDetails: async () => card({ title: "t0" }),
      addComment: async () => {
        commentAttempts += 1;
        throw new Error("comment boom");
      },
    };
    const opts = { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) };
    for (let i = 1; i <= 6; i += 1) {
      o.env.mcp.getCardDetails = async () => card({ title: `t${i}` });
      await assert.doesNotReject(() => seam("applyCardTick")(o.env, c.ctx, opts), "a raised cap-flag comment must not escape the tick (never-throw law)");
    }
    assert.equal(c.forwards.length, 5, "the first five human deltas forward (the cap is reached on the 6th; the transport leg is the B1 contract shape)");
    assert.equal(commentAttempts, 1, "the cap flag comment is attempted ONCE even when it raises — the flag does not retry");
    assert.ok(o.logLines.some((l: string) => l.includes("cap flag comment degraded")), "the cap-flag comment raise must degrade with its own line (the flag's own degrade path fires)");
    const capped = (await auditRows(o.env)).filter((l: any) => l.ev === "card_forward_capped");
    assert.equal(capped.length, 1, "the card_forward_capped row still lands when the flag comment raises — the human-visible stop is the audit row, not the comment");
    // A 7th tick in the capped state: still no forward, still one comment attempt.
    o.env.mcp.getCardDetails = async () => card({ title: "t7" });
    await assert.doesNotReject(() => seam("applyCardTick")(o.env, c.ctx, opts), "the capped-state tick must not throw");
    assert.equal(c.forwards.length, 5, "the stop is sticky — a later tick in the capped state does not forward");
    assert.equal(commentAttempts, 1, "the flag comment does not repeat (the row's capFlagged surface)");
    await o.cleanup();
  });
  it("RAISED syn (the admitted transport raises): the forward leg degrades with its own line, the tick survives, no card_forwarded row, the row persists the undelivered state (hash != lastForwardedHash)", async () => {
    const o = await makeEnv();
    assert.notEqual(typeof o.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    const rec = row({ hash: seam("hashCardProjection")(seam("projectCard")(card())) });
    await seam("writeCardStore")(o.env, rec);
    const c = fakeTickCtx({
      session: {
        synthetic: async () => {
          throw new Error("syn boom");
        },
      },
    });
    o.env.mcp = cardMcp(card({ title: "raised syn" }));
    await assert.doesNotReject(
      () => seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) }),
      "a raised delivery (synthetic admission) must degrade, never fail the tick (never-throw law)",
    );
    assert.ok(o.logLines.some((l: string) => l.includes("forward degraded for") && l.includes("syn boom")), "the raised-syn degrade line must fire with the injected error named");
    const fwd = (await auditRows(o.env)).filter((l: any) => l.ev === "card_forwarded");
    assert.equal(fwd.length, 0, "a raised delivery writes NO card_forwarded row — the undelivered notice is not a delivered one");
    const back = await seam("readCardStore")(o.env, "AD-140");
    assert.ok(back, "the store row still lands — the undelivered change PERSISTS (never lost)");
    assert.equal(back.lastForwardedHash, null, "the undelivered persist marker: hash advanced, lastForwardedHash untouched (hash !== lastForwardedHash)");
    await o.cleanup();
  });
});

// --- d7: the forward bounds battery (M6, the RV ruling verbatim) -----------
describe("d7: the forward leg's M6 bounds — chars, queue+id idempotence, coalesce, cap (AC5)", () => {
  async function oneForward(o: Awaited<ReturnType<typeof makeEnv>>, c: ReturnType<typeof fakeTickCtx>, changed: Record<string, any>) {
    const rec = row({ hash: seam("hashCardProjection")(seam("projectCard")(card())) });
    await seam("writeCardStore")(o.env, rec);
    o.env.mcp = cardMcp(card(changed));
    const opts = { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) };
    await seam("applyCardTick")(o.env, c.ctx, opts);
    return opts;
  }
  it("the forward line is <300 chars, names the changed fields, and carries the coarse actor class", async () => {
    const o = await makeEnv();
    assert.notEqual(typeof o.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    const c = fakeTickCtx();
    await oneForward(o, c, { title: "A very long human-edited title that must still fit the bound" });
    assert.equal(c.forwards.length, 1);
    const f = c.forwards[0];
    assert.ok(f.text.length > 0 && f.text.length < 300, `the forward line is ${f.text.length} chars — the bound is <300 (the 240-char MAX_OUTBOUND_MESSAGE precedent)`);
    assert.ok(f.text.includes("title"), "the template names the changed field");
    assert.ok(/re-read card\.yaml/i.test(f.text), "the template is 'card updated (<fields>, by <class>) — re-read CARD.yaml'");
    assert.ok(/by (the owner|a run)/.test(f.text), "the actor class wording is coarse: by the owner / by a run (the filter's output is a class, not an identity claim)");
    assert.equal(f.sessionID, "ses_1", "the forward is delivered to the tracked row's session — an unaddressed forward is not a forward");
    await o.cleanup();
  });
  it("delivery is 'queue' with a non-empty idempotent inbox id; a replayed tick forwards nothing", async () => {
    const o = await makeEnv();
    assert.notEqual(typeof o.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    const c = fakeTickCtx();
    const opts = await oneForward(o, c, { title: "One" });
    assert.equal(c.forwards[0].delivery, "queue", "the forward leg is synthetic + delivery:'queue' (inbox list/update/cancel are HTTP-only and never needed) — the delivery rides INSIDE the input object (the B1 contract)");
    assert.ok(typeof c.forwards[0].id === "string" && c.forwards[0].id.length > 0, "the inbox id is caller-supplied and non-empty — derived from (cardId, hash), never a timestamp");
    assert.equal(c.forwards[0].sessionID, "ses_1", "the forward is delivered to the tracked row's session — an unaddressed forward is not a forward");
    o.env.mcp = cardMcp(card({ title: "One" })); // same state: the replay
    await seam("applyCardTick")(o.env, c.ctx, opts);
    assert.equal(c.forwards.length, 1, "a replayed tick with the same id/state forwards nothing — first admission wins, retried payload/metadata/delivery ignored (the upstream contract)");
    await o.cleanup();
  });
  it("COALESCE: two deltas in one tick => ONE forward naming both fields", async () => {
    const o = await makeEnv();
    assert.notEqual(typeof o.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    const c = fakeTickCtx();
    await oneForward(o, c, { title: "T2", description: "D2" });
    assert.equal(c.forwards.length, 1, "multiple edits in one tick coalesce into ONE forward (the per-tick bound)");
    const m = c.forwards[0].text;
    assert.ok(m.includes("title") && m.includes("description"), "the coalesced line names BOTH changed fields");
    assert.equal(c.forwards[0].sessionID, "ses_1", "the forward is delivered to the tracked row's session — an unaddressed forward is not a forward");
    await o.cleanup();
  });
  it("CAP: 5 forwards per card per run (forwardCap default), the 6th => STOP + comment ONCE + card_forward_capped row", async () => {
    const o = await makeEnv();
    assert.notEqual(typeof o.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    const c = fakeTickCtx();
    let comments = 0;
    o.env.mcp = {
      getCardDetails: async () => card({ title: "t0" }),
      addComment: async () => {
        comments += 1;
      },
    };
    const opts = { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) };
    for (let i = 1; i <= 6; i += 1) {
      o.env.mcp.getCardDetails = async () => card({ title: `t${i}` });
      await seam("applyCardTick")(o.env, c.ctx, opts);
    }
    assert.equal(c.forwards.length, 5, `forwardCap 5 (default, the C03 readConfig seam): the 6th human delta must NOT forward — ${c.forwards.length} forwards landed`);
    assert.equal(comments, 1, "the cap flag is a card comment ONCE (human-visible — silent stop is the silent-drift failure class this repo forbids; the flag does not repeat)");
    const capped = (await auditRows(o.env)).filter((l: any) => l.ev === "card_forward_capped");
    assert.equal(capped.length, 1, "exactly one card_forward_capped row");
    assert.equal(capped[0].cardId, "AD-140");
    assert.ok(Number.isFinite(capped[0].count) && capped[0].count >= 1, "the capped row carries its count");
    // A 7th tick in the capped state: still no forward, still one comment.
    o.env.mcp.getCardDetails = async () => card({ title: "t7" });
    await seam("applyCardTick")(o.env, c.ctx, opts);
    assert.equal(c.forwards.length, 5, "the stop is sticky — a later tick in the capped state does not forward");
    assert.equal(comments, 1, "the comment does not repeat");
    await o.cleanup();
  });
  it("M8: the cap flag is PER-RUN on the row — run1 caps (the comment ONCE + the card_forward_capped row + capFlagged sticky within the run), the row RETIRES when membership ends, the reseed RESETS the flag, run2 caps AGAIN (a 2nd comment + a 2nd capped row; the rework run's cap exhaustion must flag again — the append-only-log scan made it once-per-card-forever and the rework stop fully silent, the M2 death)", async () => {
    const o = await makeEnv();
    assert.notEqual(typeof o.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    const c = fakeTickCtx();
    let comments = 0;
    o.env.mcp = {
      getCardDetails: async () => card({ title: "t0" }),
      addComment: async () => {
        comments += 1;
      },
    };
    const opts = { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) };
    // RUN 1: the seed tick (first sighting, no forward) + five human deltas
    // (the 5th delivers and flags) + a 6th delta in the capped state (no
    // forward, no repeat comment — the within-run stickiness).
    for (let i = 1; i <= 6; i += 1) {
      o.env.mcp.getCardDetails = async () => card({ title: `t${i}` });
      await seam("applyCardTick")(o.env, c.ctx, opts);
    }
    assert.equal(c.forwards.length, 5, "M8 run1: forwardCap 5 — the 6th human delta must NOT forward (the cap stop)");
    assert.equal(comments, 1, "M8 run1: the cap flag is a card comment ONCE (the row's capFlagged surface makes the stop sticky within the run — the flag does not repeat)");
    const capped1 = (await auditRows(o.env)).filter((l: any) => l.ev === "card_forward_capped");
    assert.equal(capped1.length, 1, "M8 run1: exactly one card_forward_capped row (the human-visible stop)");
    const row1 = await seam("readCardStore")(o.env, "AD-140");
    assert.equal(row1.capFlagged, true, "M8 run1: the row's capFlagged surface is true after the cap (the one-flag surface is the row, not the log)");
    // MEMBERSHIP ENDS: the card leaves the tracked set => the row retires
    // (the bounded life — the store must not hoard).
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: [] });
    assert.equal(await seam("readCardStore")(o.env, "AD-140"), null, "M8 retirement: a card that leaves the tracked set retires its record on a later tick (the bounded life — the cap flag's per-run scope rides on this)");
    // RUN 2: the reseed (a fresh row — capFlagged false, no forwarded ids)
    // + five human deltas (the 5th delivers and flags AGAIN) + a 6th in the
    // capped state (no forward, no 3rd comment — the new run's stickiness).
    o.env.mcp.getCardDetails = async () => card({ title: "r2-0" });
    await seam("applyCardTick")(o.env, c.ctx, opts); // the reseed tick (first sighting of run2)
    assert.equal(c.forwards.length, 5, "M8 run2: the reseed writes a baseline, not a forward (there is no prior state to diff)");
    for (let i = 1; i <= 6; i += 1) {
      o.env.mcp.getCardDetails = async () => card({ title: `r2-${i}` });
      await seam("applyCardTick")(o.env, c.ctx, opts);
    }
    assert.equal(c.forwards.length, 10, "M8 run2: five NEW forwards in the rework run (the row did not inherit run1's forwarded ledger — the reseed reset it)");
    assert.equal(comments, 2, "M8 run2: the rework run's cap exhaustion flags AGAIN — a 2nd comment (the M2 death: the append-only-log scan would have made this stop fully silent; the row's capFlagged, reset by the reseed, is the one-flag surface)");
    const capped2 = (await auditRows(o.env)).filter((l: any) => l.ev === "card_forward_capped");
    assert.equal(capped2.length, 2, "M8 run2: a 2nd card_forward_capped row (one per capped run — the human-visible stop is per-run, not once-per-card-forever)");
    const row2 = await seam("readCardStore")(o.env, "AD-140");
    assert.equal(row2.capFlagged, true, "M8 run2: the reseeded row's capFlagged is true after run2's cap (the flag reset by the reseed, set again by the exhaustion)");
    await o.cleanup();
  });
});

// --- d8: the run-state delivery-table interop (the C07 table, R4 §4.4) -----
// The C07 table is THREE rows and the row is a property of the env (the
// re-pin ruling): (1) lookup ABSENT from the env (or the lookup throwing) ->
// unknown state -> DELIVER (fail-open — a misclassification costs exactly one
// deduped forward); (2) lookup PRESENT returning undefined -> gone/archived
// -> persist undelivered, never recreate; (3) lookup PRESENT returning a
// state object -> running/idle deliver / no-op ended NEVER wake / successor
// delivered once. The arms pin the DECISION, not the transport side-effect:
// a suppression row (no-op ended, gone) asserts NO delivery attempt at all —
// a rejected call is not a suppression (the undelivered-persisted state is
// the row's hash ≠ lastForwardedHash marker); a delivery row asserts the
// attempt AND the admitted target session (an unaddressed forward is not a
// forward).
describe("d8: the delivery table — never wake a no-op end, successor once, gone/archived persist undelivered (AC5, C07 table)", () => {
  async function deltaTick(getSession: any, cardDoc: any, tOver: Record<string, any> = {}) {
    const o = await makeEnv({ getSession });
    const rec = row({ hash: seam("hashCardProjection")(seam("projectCard")(card())) });
    await seam("writeCardStore")(o.env, rec);
    const c = fakeTickCtx();
    o.env.mcp = cardMcp(cardDoc);
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan"), ...tOver }) });
    return { o, c };
  }
  it("a no-op ended session (scheduled + non-empty reason) is NEVER woken — no delivery attempt at all; the undelivered change persists in the store row", async () => {
    const { o, c } = await deltaTick(
      async () => ({ openchamber: { kind: "scheduled" }, pipelineNoop: { reason: "no card" } }),
      card({ title: "no-op target" }),
    );
    assert.equal(typeof o.env.getSession, "function", "world: the lookup is PRESENT and returns a state object (C07 row 3 — the world lives in the env, never inferred from arm order)");
    assert.equal(c.attempts.length, 0, "a no-op ended session is NEVER woken — the suppression is BEFORE the transport (zero delivery attempts), not a rejected call (openchamber.kind==='scheduled' AND pipelineNoop.reason non-empty)");
    assert.equal(c.forwards.length, 0, "a no-op ended session is NEVER woken — no forward");
    const back = await seam("readCardStore")(o.env, "AD-140");
    assert.ok(back, "the store row still lands — the undelivered change PERSISTS in the row (never lost, never re-woken)");
    // The next tick (same no-op state) must not re-forward either.
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) });
    assert.equal(c.attempts.length, 0, "a later tick against the same no-op session stays silent — still zero delivery attempts");
    await o.cleanup();
  });
  it("M8: a no-op marker NESTED under metadata (the Session schema's actual home — the discriminator keys live under metadata; there is no top-level marker key on a real record) is NEVER woken — no delivery attempt at all (the dual read: metadata ?? the bare record — a flat-only read, which ignores the metadata home, would DELIVER into a marked no-op end: the regression this pin closes, clause iii: the flat-only mutant reddens here and passes under the dual read; the flat arm above pins the other side of the dual)", async () => {
    const { o, c } = await deltaTick(
      async () => ({ metadata: { openchamber: { kind: "scheduled" }, pipelineNoop: { reason: "no card" } } }),
      card({ title: "nested no-op target" }),
    );
    assert.equal(typeof o.env.getSession, "function", "world: the lookup is PRESENT and returns a state object (C07 row 3 — the world lives in the env, never inferred from arm order)");
    assert.equal(c.attempts.length, 0, "M8 nested-metadata: a no-op ended session with the marker NESTED under metadata is NEVER woken — the suppression is BEFORE the transport (zero delivery attempts), not a rejected call (openchamber.kind==='scheduled' AND pipelineNoop.reason non-empty, read THROUGH the record)");
    assert.equal(c.forwards.length, 0, "M8 nested-metadata: no forward — a flat-only read (metadata ignored) would deliver ONE attempt into the marked no-op end; the dual read stands");
    const back = await seam("readCardStore")(o.env, "AD-140");
    assert.ok(back, "the undelivered change PERSISTS in the row (never lost, never re-woken)");
    // The next tick (same nested no-op state) must not re-forward either.
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) });
    assert.equal(c.attempts.length, 0, "a later tick against the same nested no-op session stays silent — still zero delivery attempts");
    await o.cleanup();
  });
  it("a handoff successor is delivered to ONCE, addressed to the successor session (the tracked row's successor field — the session record carries none, the M1 finding)", async () => {
    const { o, c } = await deltaTick(async () => ({ successor: "ses_2" }), card({ title: "successor target" }), { row: { successor: "ses_2" } });
    assert.equal(typeof o.env.getSession, "function", "world: the lookup is PRESENT and returns a state object (C07 row 3 — the world lives in the env, never inferred from arm order)");
    assert.equal(c.attempts.length, 1, "the successor row makes the delivery decision — one attempt (not suppressed, not muted)");
    assert.equal(c.forwards.length, 1, "the successor is delivered to exactly once (the handoff row's M2 posture: deliver, do not re-spawn; the transport leg is the B1 contract shape)");
    assert.equal(c.forwards[0].sessionID, "ses_2", "the successor delivery is addressed to the SUCCESSOR session (ses_2), not the dead predecessor (ses_1) — the routing law: an unaddressed forward is not a forward");
    const back = await seam("readCardStore")(o.env, "AD-140");
    assert.ok(back, "the store row lands — the delivered change is ledgered");
  });
  it("gone/archived (no session state): persist undelivered, never recreate, NO delivery attempt", async () => {
    const { o, c } = await deltaTick(async () => undefined, card({ title: "gone target" }));
    assert.equal(typeof o.env.getSession, "function", "world: the lookup is PRESENT on the env and returned undefined — the gone/archived row (C07 row 2; the world lives in the env, never inferred from arm order)");
    assert.equal(c.attempts.length, 0, "§3.2 run-state table, gone row — gone/archived → never recreate, persist undelivered, spawn ownership stays the coordinator's: the row's delivery decision is NO ATTEMPT AT ALL (a rejected call is not a suppression; a transport failure masking the decision is the false-green this pin closes). DESIGNED RED on the shipped runState (absent/throws/ran-undefined collapsed into one null — the leg still delivers into a gone session); green under the three-line distinction (absent→deliver, throws→deliver, ran-undefined→gone→persist).");
    assert.equal(c.forwards.length, 0, "the gone row persists undelivered with NO forward");
    const back = await seam("readCardStore")(o.env, "AD-140");
    assert.ok(back, "the store row persists the undelivered state");
    await o.cleanup();
  });
});

// --- d9: the CARD.yaml rewrite + the one-line-names-file law (AC7) ---------
describe("d9: the forward leg rewrites CARD.yaml with the new snapshot stamp; the line names the file, never pastes content (AC7)", () => {
  it("a human delta rewrites CARD.yaml (new snapshot header) and the forward line names the file without pasting card content", async () => {
    const o = await makeEnv();
    assert.notEqual(typeof o.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    const planDir = path.join(o.env.runtimeDir, "plan");
    await o.env.fs.mkdir(planDir, { recursive: true });
    const before = "snapshot hash-0\ntitle: Title\n";
    await o.env.fs.writeFile(path.join(planDir, "CARD.yaml"), before);
    const rec = row({ hash: seam("hashCardProjection")(seam("projectCard")(card())) });
    await seam("writeCardStore")(o.env, rec);
    const c = fakeTickCtx();
    const marker = "card-payload-marker-xyz";
    o.env.mcp = cardMcp(card({ title: marker }));
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: tracked({ planDir }) });
    assert.equal(c.forwards.length, 1, "harness: the forward must land (admitted — the transport leg is the B1 contract shape)");
    const after = await o.env.fs.readFile(path.join(planDir, "CARD.yaml"), "utf8");
    assert.notEqual(after, before, "the forward leg REWRITES CARD.yaml in the run's plan folder");
    assert.ok(/snapshot/i.test(after), "the rewrite stamps the new snapshot header");
    const m = c.forwards[0].text;
    assert.ok(m.includes("CARD.yaml"), "the one-line forward NAMES the file (re-read CARD.yaml)");
    assert.ok(!m.includes(marker), "the forward NEVER pastes card content into the prompt (M6 — the payload stays server-side)");
    assert.equal(c.forwards[0].sessionID, "ses_1", "the forward is delivered to the tracked row's session — an unaddressed forward is not a forward");
    await o.cleanup();
  });
  it("M8: the sibling dump — a tracked row carrying dumpFile: 'CARD-AD-73.yaml' (the C05 home rule: the claimed card is CARD.yaml, each grouped sibling is CARD-AD-<cardNumber>.yaml in the same folder) refreshes ONLY its own file; CARD.yaml stays BYTE-UNTOUCHED (the M4 death: a run woken by a sibling's forward found its kickoff dump re-shaped — the target was CARD.yaml regardless of row kind, clobbering the claimed card's dump on a grouped sibling). Both files render the single 17-key schema-home shape (provenance header + the role line + the # sibling: line on the sibling) — one serialization per file, never a second", async () => {
    const o = await makeEnv();
    assert.notEqual(typeof o.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    const planDir = path.join(o.env.runtimeDir, "plan");
    await o.env.fs.mkdir(planDir, { recursive: true });
    const cardYamlPrior = "prior claimed dump\ntitle: Title\n";
    const sibYamlPrior = "prior sibling dump\ntitle: Sibling\n";
    await o.env.fs.writeFile(path.join(planDir, "CARD.yaml"), cardYamlPrior);
    await o.env.fs.writeFile(path.join(planDir, "CARD-AD-73.yaml"), sibYamlPrior);
    const claimBefore = card();
    const sibBefore = card({ _id: "card-73", title: "Sibling" });
    await seam("writeCardStore")(o.env, row({ hash: seam("hashCardProjection")(seam("projectCard")(claimBefore)), projection: seam("projectCard")(claimBefore) }));
    await seam("writeCardStore")(o.env, row({ cardId: "AD-73", slug: "cf-140-sib", sessionID: "ses_1", hash: seam("hashCardProjection")(seam("projectCard")(sibBefore)), projection: seam("projectCard")(sibBefore) }));
    const c = fakeTickCtx();
    const mcpState: Record<string, any> = { claim: claimBefore, sib: sibBefore };
    o.env.mcp = {
      getCardDetails: async (_b: string, cardId: string) => (cardId === "AD-73" ? mcpState.sib : mcpState.claim),
    };
    const two = [
      { cardId: "AD-140", slug: "cf-140-x", sessionID: "ses_1", planDir },
      { cardId: "AD-73", slug: "cf-140-sib", sessionID: "ses_1", planDir, dumpFile: "CARD-AD-73.yaml" },
    ];
    // Tick 1: ONLY the sibling changes (a human delta on the sibling row).
    mcpState.sib = card({ _id: "card-73", title: "Sibling edited" });
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: two });
    assert.equal(c.forwards.length, 1, "M8 sibling: the sibling's human delta forwards once (the sibling rides CARD.yaml's run — one bounded line, the B1 contract shape)");
    const sibAfter1 = await o.env.fs.readFile(path.join(planDir, "CARD-AD-73.yaml"), "utf8");
    assert.notEqual(sibAfter1, sibYamlPrior, "M8 sibling: the sibling refresh REWRITES its own file (CARD-AD-73.yaml)");
    const claimAfter1 = await o.env.fs.readFile(path.join(planDir, "CARD.yaml"), "utf8");
    assert.equal(claimAfter1, cardYamlPrior, "M8 sibling: the sibling refresh leaves CARD.yaml BYTE-UNTOUCHED (the M4 death: the target was CARD.yaml regardless of row kind, clobbering the claimed card's dump on a grouped sibling — the refresh rule: never clobber a group's other dumps)");
    assert.ok(sibAfter1.includes("# collected: ") && sibAfter1.includes("from get_card_details"), "M8 sibling: the sibling dump carries the provenance header block (the schema-home shape)");
    assert.ok(sibAfter1.includes("role: grouped sibling (inbound related-to to CARD.yaml)"), "M8 sibling: the sibling dump carries the sibling ROLE line (the single 17-key schema-home shape, the role line the discriminator)");
    assert.ok(sibAfter1.includes("# sibling: one dump per card of the group (C05 home rule)"), "M8 sibling: the sibling dump carries the # sibling: line (C05 home rule)");
    assert.equal(sibAfter1.split("# writer: ").length - 1, 1, "M8 sibling: no second serialization — exactly one header block + one payload per file");
    assert.ok(sibAfter1.includes("id: card-73") && sibAfter1.includes("card_number:") && sibAfter1.includes("list_id:") && sibAfter1.includes("custom_fields:") && sibAfter1.includes("dependencies:"), "M8 sibling: the dump renders the 17-key schema-home payload in stored order under the header (the raw read payload rendered — the tolerant read: the camel document degrades to the schema shape, an absent key to its unset shape)");
    // Tick 2: ONLY the claimed card changes — CARD.yaml refreshes, the
    // sibling file stays.
    mcpState.claim = card({ title: "Claim edited" });
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: two });
    assert.equal(c.forwards.length, 2, "M8 claimed: the claimed card's human delta forwards once (per card per tick — the sibling's earlier forward is not replayed)");
    assert.ok(c.forwards[1].text.includes("re-read CARD.yaml"), "M8 claimed: the claimed card's forward carries the template tail (the one-line-names-file law — the line names the run's primary dump; the sibling's file naming lives in its dump header, the C05 home rule makes the mapping discoverable)");
    const claimAfter2 = await o.env.fs.readFile(path.join(planDir, "CARD.yaml"), "utf8");
    assert.notEqual(claimAfter2, claimAfter1, "M8 claimed: the claimed card refresh REWRITES CARD.yaml");
    assert.ok(claimAfter2.includes("role: claimed card of this run"), "M8 claimed: the claimed dump carries the claimed ROLE line — both files render the single 17-key schema-home shape, the role line the only discriminator");
    assert.equal(claimAfter2.split("# writer: ").length - 1, 1, "M8 claimed: no second serialization on the claimed dump either");
    const sibAfter2 = await o.env.fs.readFile(path.join(planDir, "CARD-AD-73.yaml"), "utf8");
    assert.equal(sibAfter2, sibAfter1, "M8 sibling: the sibling file is UNTOUCHED by the claimed card's refresh (never reorder or drop a group's other dumps)");
    await o.cleanup();
  });
  // The dump-leg shape decision (cf-169 C03, D4/D5b): the comments block
  // renders NESTED after the dependencies lines — items as the list of the
  // six schema item keys, ids bare, strings quoted, nulls bare (the
  // renderChecklists idiom); empty items render `items: []`; a payload
  // without the key (a :v162-era read) renders NO comments lines at all —
  // never a fabricated block. C02's SKILL.md rendered example mirrors this
  // shape (one shape, one decision, D2/D4 govern).
  function yamlToJson(text: string): any {
    return JSON.parse(execFileSync("python3",
      ["-c", "import json, sys, yaml\nprint(json.dumps(yaml.safe_load(sys.stdin.read())))"],
      { input: text }).toString());
  }
  it("cf-169 C03 dump leg (AC5, designed red until renderComments lands): a refresh whose payload carries the comments block renders it AFTER the dependencies lines in the pinned shape; the same payload re-renders BYTE-IDENTICAL; a payload WITHOUT the key, a present-null and a malformed block all render the unset shape (no fabricated block, never a throw); the header block lines stay byte-unchanged; the body stays ONE strict-YAML document", async () => {
    const o = await makeEnv();
    const planDir = path.join(o.env.runtimeDir, "plan");
    await o.env.fs.mkdir(planDir, { recursive: true });
    await seam("rewriteCardYaml")(o.env, "AD-140", planDir, "CARD.yaml", cardTool());
    const dump = await o.env.fs.readFile(path.join(planDir, "CARD.yaml"), "utf8");
    assert.ok(dump.startsWith(
      "# CARD.yaml — the board card this run holds, rendered from get_card_details\n" +
      "# Schema home: skills/wekan/wekan-mcp/SKILL.md (CARD.yaml schema section).\n" +
      "# Snapshot, never a freeze: the card can change while the run continues, and no\n" +
      "# mid-session refresh can close that gap. Read this for the request text; re-read\n" +
      "# the live card before any board write.\n",
    ), "the fixed five-line provenance header is byte-unchanged (the schema-home shape survives the 17-key growth)");
    assert.ok(/^# collected: .+, from get_card_details via /m.test(dump), "the stamp line keeps its schema shape");
    const depIdx = dump.indexOf("\ndependencies:");
    const comIdx = dump.indexOf("\ncomments:");
    assert.ok(depIdx >= 0, "harness: the dependencies lines ride every dump (the 16-key base shape)");
    assert.ok(comIdx > depIdx, "cf-169 AC5: the comments block renders AFTER the dependencies lines, stored order = the payload key order (designed red until C03 — the shipped renderer has no comments leg)");
    for (const frag of ["  items:\n", "- id: cm-a", "comment: \"first\"", "author_id: u-1", "author_name: \"alice\"", "created_at: \"2026-12-08T09:00:00Z\"", "modified_at: null", "total: 3", "overflow: 0", "timestamps: \"export\""]) {
      assert.ok(dump.includes(frag), `the comments render lost ${frag} (ids bare, strings quoted, nulls bare, the timestamps vocabulary quoted — the renderChecklists idiom)`);
    }
    assert.ok(dump.includes("created_at: null"), "a null item stamp renders bare-null, never \"null\" (the strict-YAML law of the tracked dump round-trip)");
    const parsed = yamlToJson(dump);
    assert.deepEqual(Object.keys(parsed.comments), ["items", "total", "overflow", "timestamps"], "the dump re-parses as strict YAML with the block keys in schema order (the detect round-trip RE-READS tracked dumps)");
    assert.deepEqual(Object.keys(parsed.comments.items[0]), ["id", "comment", "author_id", "author_name", "created_at", "modified_at"], "items re-parse with the six schema keys");
    assert.equal(parsed.comments.total, 3);
    await seam("rewriteCardYaml")(o.env, "AD-140", planDir, "CARD.yaml", cardTool());
    const dump2 = await o.env.fs.readFile(path.join(planDir, "CARD.yaml"), "utf8");
    assert.equal(dump2, dump, "byte-stable: the same payload re-renders identically (env.now is fixed — the body must not churn between refreshes)");
    // camel-tolerant twins ride the schema keys (the renderer's house law).
    await seam("rewriteCardYaml")(o.env, "AD-140", planDir, "CARD-AD-99.yaml",
      cardTool({ comments: { items: [{ _id: "cm-x", comment: "camel text", author_id: "u-9", author_name: null, createdAt: "2026-12-01T00:00:00Z", modified_at: null }], total: 1, overflow: 0, timestamps: "per-comment" } }));
    const twin = await o.env.fs.readFile(path.join(planDir, "CARD-AD-99.yaml"), "utf8");
    assert.ok(twin.includes("- id: cm-x"), "the _id twin renders through the schema id key (camel-tolerant, like the rest of the renderer)");
    assert.ok(twin.includes("created_at: \"2026-12-01T00:00:00Z\""), "the createdAt twin renders through created_at");
    assert.ok(twin.includes("timestamps: \"per-comment\""), "the degrade arm name rides the dump verbatim (never-silent)");
    // The unset shape: absent key, present-null and malformed all render NO
    // comments lines (a :v162-era read never gains a fabricated block).
    const { comments: _dropTool, ...tool16 } = cardTool();
    await seam("rewriteCardYaml")(o.env, "AD-140", planDir, "CARD-AD-98.yaml", tool16);
    const noKey = await o.env.fs.readFile(path.join(planDir, "CARD-AD-98.yaml"), "utf8");
    assert.ok(!/^comments:/m.test(noKey), "a payload WITHOUT the comments key renders the unset shape — no comments line at all (a :v162-era camel/tool read never gains a fabricated block)");
    assert.ok(noKey.includes("id: card-1"), "the rest of the dump still renders (the unset arm is a degrade, not a failure)");
    await seam("rewriteCardYaml")(o.env, "AD-140", planDir, "CARD-AD-97.yaml", cardTool({ comments: null }));
    const nullKey = await o.env.fs.readFile(path.join(planDir, "CARD-AD-97.yaml"), "utf8");
    assert.ok(!/^comments:/m.test(nullKey), "comments present-null ≡ absent (the J3 decode law on the render side too)");
    await seam("rewriteCardYaml")(o.env, "AD-140", planDir, "CARD-AD-96.yaml", cardTool({ comments: "hostile" }));
    const mal = await o.env.fs.readFile(path.join(planDir, "CARD-AD-96.yaml"), "utf8");
    assert.ok(!/^comments:/m.test(mal), "a malformed block degrades to the unset shape and never throws (the render's house law)");
    assert.ok(mal.includes("id: card-1"), "the malformed arm still writes the full 16-base dump");
    // The empty thread is an answer: the block renders with items: [].
    await seam("rewriteCardYaml")(o.env, "AD-140", planDir, "CARD-AD-95.yaml",
      cardTool({ comments: { items: [], total: 0, overflow: 0, timestamps: "unavailable" } }));
    const empty = await o.env.fs.readFile(path.join(planDir, "CARD-AD-95.yaml"), "utf8");
    assert.ok(empty.includes("  items: []"), "an empty items list renders the flow-sequence idiom (the renderChecklists precedent), not a dropped block");
    assert.ok(empty.includes("timestamps: \"unavailable\""), "the unavailable arm name reaches the dump (never silent)");
    assert.equal(yamlToJson(empty).comments.overflow, 0, "the empty-thread dump re-parses as strict YAML");
    await o.cleanup();
  });
});

// --- d10: bounded life (AC8) -----------------------------------------------
describe("d10: bounded life — a card that leaves the tracked set retires its record (AC8)", () => {
  it("a later tick without the card in the tracked set retires the row; retireCardStore is idempotent and never throws", async () => {
    const o = await makeEnv();
    const rec = row();
    await seam("writeCardStore")(o.env, rec);
    const c = fakeTickCtx();
    const planDir = path.join(o.env.runtimeDir, "plan");
    // Tick 1: tracked, unchanged => the row stands.
    o.env.mcp = cardMcp(card());
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: tracked({ planDir }) });
    assert.ok(await seam("readCardStore")(o.env, "AD-140"), "the row stands while the card is tracked");
    // Tick 2: the card left the tracked set (membership ended) => retirement.
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: [] });
    assert.equal(await seam("readCardStore")(o.env, "AD-140"), null, "a card that leaves the tracked set retires its record on a later tick (the timeouts-hoard lesson — the store must not hoard)");
    await assert.doesNotReject(() => seam("retireCardStore")(o.env, "AD-140"), "retiring an already-gone row is a no-op, never a throw");
    await o.cleanup();
  });
});

// --- d11: the never-throw battery (the law extends to the detection leg) ----
describe("d11: never-throw battery — fs failures, hostile ctx, malformed state degrade (AC6)", () => {
  it("an fs failure mid-tick degrades with a line and never throws", async () => {
    const o = await makeEnv();
    const rec = row({ hash: seam("hashCardProjection")(seam("projectCard")(card())) });
    await seam("writeCardStore")(o.env, rec);
    o.env.fs.rename = async () => {
      throw new Error("rename boom");
    };
    const c = fakeTickCtx();
    o.env.mcp = cardMcp(card({ title: "edit" }));
    await assert.doesNotReject(
      () => seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) }),
      "an fs failure must not escape the tick (the tool execution must not fail because of a store write)",
    );
    assert.ok(o.logLines.length >= 1, "a degrade line names the failure");
    await o.cleanup();
  });
  it("a ctx without session.synthetic degrades without throwing (the forward leg is capability-gated)", async () => {
    const o = await makeEnv();
    const rec = row({ hash: seam("hashCardProjection")(seam("projectCard")(card())) });
    await seam("writeCardStore")(o.env, rec);
    const ctx: Record<string, any> = { log: () => undefined };
    o.env.mcp = cardMcp(card({ title: "edit" }));
    await assert.doesNotReject(
      () => seam("applyCardTick")(o.env, ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) }),
      "a missing synthetic surface must degrade, never throw",
    );
    await o.cleanup();
  });
  it("a pre-corrupted store row + a delta tick: tolerant decode, the tick still runs, never throws", async () => {
    const o = await makeEnv();
    const dir = path.join(o.env.runtimeDir, ".pipeline", "cards");
    await o.env.fs.mkdir(dir, { recursive: true });
    await o.env.fs.writeFile(path.join(dir, "AD-140.json"), "{ corrupt");
    const c = fakeTickCtx();
    o.env.mcp = cardMcp(card({ title: "edit" }));
    await assert.doesNotReject(
      () => seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) }),
      "a malformed row degrades tolerantly — the tick never throws",
    );
    await o.cleanup();
  });
});

// --- d12: the audit row vocabulary (localIso stamps, cf-96 instant law) -----
describe("d12: the audit rows land in events.log with their contract fields (C12 task)", () => {
  it("a human delta emits card_changed {cardId, fields[], actor, classified} and card_forwarded {cardId, sessionID, inboxId, chars} with a localIso at", async () => {
    const o = await makeEnv();
    assert.notEqual(typeof o.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    o.setNow(Date.parse("2026-11-24T14:00:00Z"));
    const rec = row({ hash: seam("hashCardProjection")(seam("projectCard")(card())) });
    await seam("writeCardStore")(o.env, rec);
    const c = fakeTickCtx();
    o.env.mcp = cardMcp(card({ title: "audit" }));
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) });
    const rows = await auditRows(o.env);
    const changed = rows.filter((l: any) => l.ev === "card_changed");
    assert.equal(changed.length, 1, "exactly one card_changed row");
    assert.equal(changed[0].cardId, "AD-140");
    assert.ok(Array.isArray(changed[0].fields) && changed[0].fields.includes("title"), "card_changed carries the changed fields array");
    assert.ok(typeof changed[0].actor === "string" && changed[0].actor.length > 0, "card_changed names the actor class (by the owner / by a run — coarse, not an identity claim)");
    assert.equal(typeof changed[0].classified, "boolean", "card_changed records the classified verdict");
    const fwd = rows.filter((l: any) => l.ev === "card_forwarded");
    assert.equal(c.attempts.length, 1, "the human delta makes the delivery decision — one attempt");
    assert.equal(fwd.length, 1, "exactly one card_forwarded row (a delivered forward — the transport leg is the B1 contract shape: the shipped 2-arg call is rejected by the host admission, so no card_forwarded row lands on the shipped shape)");
    assert.equal(fwd[0].cardId, "AD-140");
    assert.equal(fwd[0].sessionID, "ses_1", "the forwarded row names the target session");
    assert.equal(fwd[0].inboxId, c.forwards[0].id, "the row's inboxId is the forwarded inbox id (the idempotent dedupe key)");
    assert.equal(fwd[0].chars, c.forwards[0].text.length, "the row's chars is the forwarded line's length");
    assert.equal(c.forwards[0].sessionID, "ses_1", "the forward is delivered to the tracked row's session — an unaddressed forward is not a forward");
    for (const r of [changed[0], fwd[0]]) {
      assert.ok(typeof r.at === "string" && Number.isFinite(Date.parse(r.at)), "the row carries a localIso stamp");
      assert.equal(Date.parse(r.at), Date.parse("2026-11-24T14:00:00Z"), "at is the instant-preserving localIso stamp (cf-96 contract: Date.parse(at) === the instant)");
    }
    await o.cleanup();
  });
});

// --- d13: the M1 law holds with the new legs (AC8) ---------------------------
describe("d13: zero ctx.storage in the new legs (the M1 grep arm holds)", () => {
  it("the source never references ctx.storage (the record and the store ride the filesystem at the canonical root)", () => {
    const src = pluginSource();
    assert.ok(!src.includes("ctx.storage"), "ctx.storage must never appear anywhere in the plugin — the store rides <runtimeDir>/.pipeline/cards/ (M1)");
  });
});
