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
//     NAME-KEYED (slug, Priority — order-independent), labelIds as a SORTED
//     SET, archived, the comment ID-SET + newest id (the lexicographic max —
//     comment timestamps are unreliable, the created_at: null live fact),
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
//     primary = FIELD-SCOPED attribution (R4 §3's "explain a delta with
//     who+when+old→new"): a self-authored activity explains the delta ONLY
//     when it sits on the field that changed — move against
//     listId/swimlaneId, archive against archived, comment against
//     commentIds/newestComment, customField against customFields (the
//     ACTIVITY_FIELD_SCOPE table; a delete activity explains NO projection
//     field — a deletion surfaces as a read failure, not a content delta).
//     Any self-authored activity ANYWHERE in the card's history (the tool
//     answers history, not the tick's delta window — and every claimed
//     card carries self-authored rows from its own run) explains no delta
//     by presence alone: the CO-OCCURRENCE case (self activity present +
//     an unexplained field changed) classifies HUMAN => one deduped
//     forward. A hook-blind delta (title/description/checklists/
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
    { name: "slug", value: "cf-140" },
    { name: "Priority", value: 3 },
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

// One tracked run: the C05 plan-folder resolution interim (the lock-file
// join) is dev's leg; the test supplies planDir directly.
const tracked = (over: Record<string, any> = {}) => [
  { cardId: "AD-140", slug: "cf-140-x", sessionID: "ses_1", planDir: over.planDir ?? "", ...over.row },
];

// A store row in the chunk's 10-field shape (the R4 §4.1 record). The C13
// forge slot (staged, the A22 pattern) is NOT part of the C12 base fixture:
// a written row may or may not carry it, and the d1 arm validates its shape
// when present.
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
  it("writeCardStore lands the full row: the C12 10-field base always, the C13 forge slot optional-and-shaped (staged, the A22 pattern)", async () => {
    const o = await makeEnv();
    await seam("writeCardStore")(o.env, row());
    const back = await seam("readCardStore")(o.env, "AD-140");
    assert.ok(back, "the row file must exist after a write");
    const base = ["agentPublishedHashes", "cardId", "forwardedIds", "hash", "lastForwardedHash", "lastHumanChangeAt", "projection", "sessionID", "slug", "updatedAt"];
    const keys = Object.keys(back);
    const missing = base.filter((k) => !keys.includes(k));
    assert.deepEqual(missing, [], "the R4 §4.1 record shape: all ten C12 base fields present");
    const extra = keys.filter((k) => !base.includes(k));
    assert.ok(extra.length === 0 || (extra.length === 1 && extra[0] === "forge"), `the only sanctioned extension is the C13 forge slot, got extras: ${extra}`);
    if (back.forge !== undefined) {
      const FORGE_STATES = ["landed", "pending", "none", "unknown"];
      assert.ok(FORGE_STATES.includes(back.forge.state), `forge.state ${back.forge.state} is outside the ${FORGE_STATES} vocabulary (P7: ONE record, plugin-owned)`);
      const fkeys = Object.keys(back.forge).sort();
      const fmissing = ["checked_at", "state"].filter((k) => !fkeys.includes(k));
      assert.deepEqual(fmissing, [], "the forge slot carries state + checked_at (the TTL staleness clock)");
      const fextra = fkeys.filter((k) => !["pr_number", "pr_url", "head_sha", "merged_sha"].includes(k));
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
    const b = seam("projectCard")(card({ customFields: [{ name: "Priority", value: 3 }, { name: "slug", value: "cf-140" }] }));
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
  it("whoami-gated, delta-scoped: a self-authored move activity sitting on the changed field (listId) explains the delta => clean; a foreign userId => human (the B2 re-pin: the fixture distinguishes the explained FIELD from the delta's FIELD — the old title-delta + self-activity fixture conflated them and pinned the any-activity gate's death as correct; the stored row carries the FULL projection — a hand-seeded row lacking the changed key's baseline would fall to the keys-empty fail-open guard, a different documented path)", async () => {
    const o = await makeEnv();
    const before = card();
    const after = card({ listId: "list-2" });
    const rec = row({ hash: seam("hashCardProjection")(seam("projectCard")(before)), projection: seam("projectCard")(before) });
    await seam("writeCardStore")(o.env, rec);
    const c = fakeTickCtx();
    o.env.mcp = cardMcp(after, {
      whoami: async () => ({ user_id: "svc-1", username: "svc" }),
      listCardActivities: async () => [{ id: "act-1", activityType: "move", userId: "svc-1" }],
    });
    const opts = { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) };
    await seam("applyCardTick")(o.env, c.ctx, opts);
    assert.equal(c.forwards.length, 0, "the field-scoped filter: a self-authored move activity sitting on the changed field (listId) explains the delta — clean pass, no forward");
    // A foreign actor on the SAME field: the delta is a human change.
    const o2 = await makeEnv();
    assert.notEqual(typeof o2.env.getSession, "function", "world: the lookup is ABSENT from the env (C07 row 1 — unknown state delivers; the world lives in the env, never inferred from arm order)");
    await seam("writeCardStore")(o2.env, rec);
    const c2 = fakeTickCtx();
    o2.env.mcp = cardMcp(after, {
      whoami: async () => ({ user_id: "svc-1", username: "svc" }),
      listCardActivities: async () => [{ id: "act-2", activityType: "move", userId: "human-9" }],
    });
    await seam("applyCardTick")(o2.env, c2.ctx, opts);
    assert.equal(c2.attempts.length, 1, "a foreign-actor delta makes the delivery decision (one attempt) — classified human, not muted");
    assert.equal(c2.forwards.length, 1, "a foreign-actor activity is a human change — one forward (the transport leg is the B1 contract shape: one { sessionID, text, … } object)");
    assert.equal(c2.forwards[0].sessionID, "ses_1", "the forward is delivered to the tracked row's session — an unaddressed forward is not a forward");
    await o.cleanup();
    await o2.cleanup();
  });
  it("CO-OCCURRENCE (the B2 case that was missing entirely): self-authored comment+move in the card's history + a hook-blind title delta they cannot explain => HUMAN => one forward (the shipped any-activity gate swallows this — the human channel muted on every claimed card; designed red on the shipped gate, green under the field-scoped rule; the stored row carries the FULL projection — a hand-seeded row lacking the changed key's baseline would fall to the keys-empty fail-open guard, a different documented path)", async () => {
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
    assert.equal(c.attempts.length, 1, "B2 co-occurrence: self-authored activity present in history + a delta the self-activity CANNOT explain (title is hook-blind — the REST-write premise: no activity explains it) must make the delivery decision as HUMAN. The shipped gate (any self-authored activity anywhere in the card's history explains any delta) swallows this — every claimed card carries self rows from its own run, so the human channel is permanently muted on the dominant board state");
    assert.equal(c.forwards.length, 1, "B2 co-occurrence: the unexplained residual classifies human — exactly one forward (the transport leg is the B1 contract shape; the shipped 2-arg call is rejected by the host admission)");
    assert.equal(c.forwards[0].sessionID, "ses_1", "the forward is delivered to the tracked row's session — an unaddressed forward is not a forward");
    const rows = (await auditRows(o.env)).filter((l: any) => l.ev === "card_changed");
    assert.equal(rows.length, 1, "the co-occurrence delta lands a card_changed row");
    assert.ok(rows[0].fields.includes("title"), "the card_changed row names the (unexplained) changed field");
    await o.cleanup();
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
  it("the four both-path rows (move/archive/delete/comment) go through the FULL filter, delta-scoped — a self-authored one sitting on the changed field is clean; delete explains NO projection field (a deletion surfaces as a read failure, not a content delta) => human (B2 re-pin: the old fixture put a title delta against all four types, conflating the explained field with the delta's field)", async () => {
    for (const [type, delta] of [
      ["move", { listId: "list-2" }],
      ["archive", { archived: true }],
      ["comment", { comments: [{ _id: "cm-1" }, { _id: "cm-2" }, { _id: "cm-3" }] }],
    ] as Array<[string, Record<string, any>]>) {
      const o = await makeEnv();
      const before = card();
      const after = card(delta);
      const rec = row({ hash: seam("hashCardProjection")(seam("projectCard")(before)), projection: seam("projectCard")(before) });
      await seam("writeCardStore")(o.env, rec);
      const c = fakeTickCtx();
      o.env.mcp = cardMcp(after, {
        whoami: async () => ({ user_id: "svc-1", username: "svc" }),
        listCardActivities: async () => [{ id: `act-${type}`, activityType: type, userId: "svc-1" }],
      });
      await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: tracked({ planDir: path.join(o.env.runtimeDir, "plan") }) });
      assert.equal(c.forwards.length, 0, `the ${type} activity row must go through the full filter delta-scoped (a self-authored ${type} sitting on the field it changed => clean), not be skipped`);
      await o.cleanup();
    }
    // delete: a self-authored delete activity explains NO projection field
    // (a deletion surfaces as a read failure, not a content delta) — an
    // unexplained residual classifies human. Green under the field-scoped
    // rule; on the shipped any-activity gate this half is designed red
    // (the gate swallows it — the same B2 death, the delete face).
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
    assert.equal(cd.attempts.length, 1, "B2 (delete face): a self-authored delete activity explains NO projection field (a deletion surfaces as a read failure, not a content delta) — the unexplained residual must make the delivery decision as HUMAN. The shipped any-activity gate swallows it (designed red on the shipped gate).");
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
