// card-runner question-detection leg: the C08 record-only ask hook, the
// form.created accelerator and the record module — the two ask seams
// co-reside here by the q10 ordering law. Star shape: this leg imports
// the core leg and the barrel's localIso leaf only, never a sibling
// leg.
import { randomUUID } from "node:crypto";
import { join } from "node:path";
import { localIso, joinRun, elapsedJumpChecked } from "./index.ts";
import { DEFAULT_QUESTION_DEDUPE_WINDOW_MS, RUNTIME_DIR, appendAudit, logNote, readConfig, storeFs } from "./core.ts";

// The C08 question-detection leg (O2 = ABSORB, ruled 2026-11-23): the
// detection half of the disabled question-notify plugin lives here; that
// plugin stays disabled and byte-untouched (its T15 no-compaction-leg pin
// included). The leg only RECORDS: the durable pending-question record at
// <root>/.pipeline/questions/<sessionID>.json — the cardId join + the
// askedAt accelerator the volatile Form read lacks. NO push, NO cooldown:
// alerting is the reconciler's C10 breach procedure, and the 15-minute
// CLOCK is enforced reconciler-side against askedAt with the R3 fallback
// chain (event created -> time.busy); this leg guarantees the stamp exists
// whenever the hook saw the ask — that split is the law, not an
// implementation detail. The M1 law holds with the new legs: the claim
// rides the filesystem + a globalThis map, never a process-scoped store
// binding.
//
// Consume-once fan-out guard (#56290/R-3): the hook may fire N× per event
// (multi-instance setup() fan-out — every instance subscribes the whole
// stream). The guard decides RE-DELIVERY vs a GENUINE NEW ASK by the
// ask-identity ladder (the 2026-11-26 ruling — the two conflated windows
// SPLIT: questionDedupeWindowMs, seconds-class fan-out swallow, default
// 30 s; questionWindowMs, the card's 15-min BREACH window, C10's clock —
// one constant serving both let a genuine second ask minutes old stay
// suppressed, and a stale stamp breach the live question up to ~15 min
// early):
//   1. the same callId -> the same delivery, swallow (any age — the id
//      IS the delivery's identity);
//   2. a different callId carrying the SAME first-question text within
//      the dedupe window -> the R-3 mixed outer/nested shapes of ONE ask
//      (since 2.3.1 nested Code-Mode calls carry their OWN call id),
//      swallow with the first-arriving id standing (the tolerance
//      survives by identity, not by window conflation);
//   3. different text, or any delivery outside the dedupe window ->
//      GENUINE NEW ASK -> re-stamp the record (askedAt/text/callId +
//      audit) — one pending question per session is the tool's own shape
//      (a batched round is ONE call, so the first question's text is the
//      record's);
//   4. no-id degenerate deliveries keep the window-only fallback and stay
//      loud: within the window the earlier record stands, outside it the
//      delivery re-stamps — never silently dropped. The hook-missed-new-
//      ask residual stays covered by the R3 fallback chain (event created
//      -> time.busy), documented, not pinned. The in-process globalThis
//      map is the fast path; the durable record itself is the cross-
//      process claim (write-before-return: a second instance's read of an
//      existing fresh record for the same session skips the rewrite).
//
// Staleness is tolerated on read exactly like the slug-stack's
// frozen-history law: a stale record still reads; the sweep
// (terminal-outcome / answered-Form removal) is the reconciler's/tick's
// leg (C10 doctrine), never the reader's.

const QUESTIONS_DIR = "questions";

// The in-process claim surfaces. The map bounds itself (the host runs
// long-lived server processes); a passed window means the ask is stale and
// a later delivery is a NEW ask, so pruning loses nothing. The form
// created-claims are permanent (consume-once per event id) and FIFO-pruned
// past a large bound — a pruned id re-applies at most one accelerator row,
// which the reconciler's durable Form read resolves. The map is
// process-scoped (globalThis) while instances are per-location: on the
// proven topology every location canonicalises to one root, so the first
// hook to fire records into that root and the map only
// short-circuits re-deliveries — a two-project host would need location
// scoping; it belongs on the R-2 re-prove checklist (fan-out factor +
// location scoping) before the reconciler relies on record presence.
const askClaims: Map<string, { askedAt: number; windowMs: number; callId: unknown; text: string }> = (
  (globalThis as Record<string, any>).__cardRunnerQuestionClaims ??= new Map()
);
const formCreatedClaims: Map<string, number> = (
  (globalThis as Record<string, any>).__cardRunnerFormCreatedClaims ??= new Map()
);

function firstQuestion(input: any): string {
  // The question-notify firstQuestion shape, ported (not imported — the
  // leaf-import law and the O2 separation: the detection half moves here
  // self-contained): the first question's `question ?? header`, the
  // "question pending" floor.
  const questions = input?.questions;
  if (Array.isArray(questions) && questions.length > 0) {
    const head = questions[0];
    return String(head?.question ?? head?.header ?? "question pending");
  }
  return "question pending";
}

function degradeNote(env: any, line: string): void {
  // Throw-safe degrade line: a logger that throws cannot escape a leg (the
  // never-throw law extends to the degrade line itself — the tool
  // execution must not fail because of a note about a failure).
  try {
    logNote(env, line);
  } catch {
    // a broken logger cannot break the leg — the throw cannot escape
  }
}

async function writeQuestionRecord(env: any, record: any): Promise<void> {
  // tmp sibling + rename (the writeOnceMark discipline: a torn file is
  // unreadable state, not free state) — a failed write leaves ANY prior
  // record intact and leaves no .tmp behind (the failed tmp is cleaned
  // before the error rethrows to the caller's degrade arm).
  const fsx = storeFs(env);
  const dir = join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, QUESTIONS_DIR);
  const target = join(dir, `${record.sessionID}.json`);
  await fsx.mkdir(dir, { recursive: true });
  const tmp = `${target}.${randomUUID()}.tmp`;
  try {
    await fsx.writeFile(tmp, JSON.stringify(record, null, 2));
    await fsx.rename(tmp, target);
  } catch (err: any) {
    try {
      await fsx.rm(tmp, { force: true });
    } catch {
      // a tmp that never landed needs no cleanup
    }
    throw err;
  }
}

async function joinCardId(env: any, sessionID: string): Promise<string | null> {
  // The run-registry join (C14 re-point of the C08-C13 interim): the row
  // whose CURRENT holder is this session names the card (joinRun is the ONE
  // join module both legs share). The holder files are frozen forensics —
  // read only by the cutover seed — and a lock-only fixture no longer joins.
  // No row for the session => null — the reconciler joins via slug-stack/
  // board instead; the degrade is recorded in the row, never a failure. Any
  // read failure degrades to null the same way (plugin-side reads of
  // plugin-owned files are sanctioned — the agent-never-read law binds
  // AGENTS, not plugins).
  const run = await joinRun(env, sessionID);
  return run ? run.cardId : null;
}

async function dedupeWindowMs(env: any): Promise<number> {
  // The FAN-OUT DEDUPE window (seconds-class — #56290 re-deliveries
  // spread over seconds), the config key questionDedupeWindowMs, read
  // here through the C03 readConfig seam (per-key fallback without
  // coercion already stands on a wrong type). SPLIT from
  // questionWindowMs (the card's 15-min BREACH window, C10's clock) by
  // the 2026-11-26 ruling: one constant serving both let a genuine
  // second ask minutes old stay suppressed and a stale stamp breach the
  // live question up to ~15 min early.
  const cfg = await readConfig(env);
  const value = cfg.questionDedupeWindowMs;
  return typeof value === "number" && Number.isFinite(value) && value > 0
    ? value
    : DEFAULT_QUESTION_DEDUPE_WINDOW_MS;
}

// The ask-identity ladder (the 2026-11-26 ruling), one predicate for both rungs:
// ref is a map claim ({askedAt, windowMs, callId, text}) or a durable
// record ({askedAt, callId, questionText}) — the two rungs differ only
// in where the reference row lives. `within` arrives precomputed from
// windowWithin (the CLOCK LAW: the window comparison measures through the
// ONE jump-checked helper, this predicate holds no arithmetic). The ladder:
//   1. the same callId -> the same delivery, swallow (any age — the id
//      IS the delivery's identity);
//   2. a different callId, the SAME first-question text, within the
//      dedupe window -> the R-3 mixed outer/nested shapes of ONE ask,
//      swallow (the first-arriving id stands — the tolerance survives by
//      identity, not by window conflation);
//   4. a no-id delivery (either side id-less) -> the window-only
//      fallback, within the window — such deliveries stay loud, never
//      silently dropped (outside the window they re-stamp below).
// Everything else is a GENUINE NEW ASK (3): different text, or any
// delivery outside the dedupe window -> the caller re-stamps.
function isAskRedelivery(
  ref: { callId?: unknown; text?: unknown; questionText?: unknown },
  callId: unknown,
  text: string,
  within: boolean,
): boolean {
  const hasId = (v: unknown): boolean => typeof v === "string" && v !== "";
  const refId = ref?.callId;
  const refText = ref?.text !== undefined ? ref?.text : ref?.questionText;
  const sameId = hasId(callId) && hasId(refId) && callId === refId;
  const eitherNoId = !hasId(callId) || !hasId(refId);
  const sameText = text === refText;
  return sameId || (within && sameText && !eitherNoId) || (within && eitherNoId);
}

async function windowWithin(env: any, sessionID: string, refAt: unknown, windowMs: unknown): Promise<boolean> {
  // The CLOCK-LAW home of both dedupe rungs: an unparseable/NaN reference
  // stamp never satisfies a window claim (C14 residual — the within-side
  // corollary of "staleness needs a real stamp"). A withheld clock (jump or
  // unconfirmed restart gap) keeps the RECORD STANDING — the fail-safe
  // "alive, do not act": a re-delivery treated as within swallows, and a
  // swallowed re-delivery costs one deferred re-stamp, recovered on the
  // next clean read; acting on dirty arithmetic would rewrite the current
  // ask's identity.
  if (typeof refAt !== "number" || !Number.isFinite(refAt)) return false;
  if (typeof windowMs !== "number" || !Number.isFinite(windowMs) || windowMs <= 0) return false;
  const clk = await elapsedJumpChecked(env, refAt, { sessionID, corroborated: true });
  if (clk.withHeld) return true;
  return clk.elapsedMs < windowMs;
}

async function pruneAskClaims(env: any): Promise<void> {
  // Bounded growth of the in-process map (see the section header): drop
  // entries whose own window has passed — only on the size trigger, so a
  // busy hook path pays no per-call walk. The pass is CLOCK-LAW bound: an
  // entry prunes only on a measured, un-held elapsed; a withheld read
  // keeps the entry (an unpruned claim costs bounded memory, never a
  // decision).
  if (askClaims.size <= 512) return;
  for (const [key, entry] of askClaims) {
    const clk = await elapsedJumpChecked(env, entry.askedAt, { sessionID: key.split("\0")[0], corroborated: true });
    if (clk.withHeld) continue;
    if (clk.elapsedMs >= entry.windowMs) askClaims.delete(key);
  }
}

export async function recordQuestionAsk(env: any, event: any): Promise<void> {
  // The hook body (the seam): the filter order is the question-notify
  // proven order, ported — tool first; sessionID from the event with the
  // session-record fallback; agent from the event with the throw-safe
  // session-record fallback (a throwing lookup reads as undefined); the
  // "agent-" prefix gate; then the record. NO agent => no record, no log
  // (the gate is silent — a non-record is not a degrade).
  try {
    if (event?.tool !== "question") return;
    const sessionID: unknown = event.sessionID ?? event.context?.sessionID;
    if (typeof sessionID !== "string" || sessionID === "") return;
    let agent: unknown = event.agent;
    if (typeof agent !== "string" && typeof env?.getSession === "function") {
      try {
        agent = (await env.getSession(sessionID))?.agent;
      } catch {
        agent = undefined; // a throwing lookup reads as undefined (throw-safe)
      }
    }
    if (typeof agent !== "string" || !agent.startsWith("agent-")) return;

    const now = typeof env?.now === "function" ? env.now() : Date.now();
    const key = `${sessionID}\0question`;
    const callId: unknown = event.id ?? event.messageID;
    const text = firstQuestion(event.input);
    // The consume-once fan-out guard, both rungs (the in-process map
    // fast path, then the durable record as the cross-process claim —
    // write-before-return), each deciding re-delivery vs a genuine new
    // ask with the ask-identity ladder (the 2026-11-26 ruling, see
    // isAskRedelivery). A re-stamp below is rung 3: a genuine new ask
    // overwrites (askedAt/text/callId + audit) — the record's stamp
    // stays the CURRENT ask's, which C10's breach clock keys on.
    const windowMs = await dedupeWindowMs(env);
    const claim = askClaims.get(key);
    if (claim && isAskRedelivery(claim, callId, text, await windowWithin(env, sessionID, claim.askedAt, claim.windowMs))) return;
    const existing = await readQuestionRecord(env, sessionID);
    if (existing && isAskRedelivery(existing, callId, text, await windowWithin(env, sessionID, Number(existing.askedAt), windowMs))) {
      return; // a fresh record for this session: the rewrite is skipped
    }
    const record = {
      sessionID,
      cardId: await joinCardId(env, sessionID),
      askedAt: now,
      questionText: text,
      callId,
      at: localIso(now),
      source: "hook",
    };
    await writeQuestionRecord(env, record); // write BEFORE return: the file is the claim
    askClaims.set(key, { askedAt: now, windowMs, callId, text });
    await pruneAskClaims(env);
    await appendAudit(env, {
      ev: "question_recorded",
      sessionID,
      cardId: record.cardId,
      askedAt: now,
      source: "hook",
    });
  } catch (err: any) {
    degradeNote(env, `question record degraded: ${String(err?.message ?? err)}`);
  }
}

export async function handleFormCreated(env: any, event: any): Promise<void> {
  // The form.created accelerator (capability-gated in setup; events are
  // volatile-by-contract — a missed event is a designed state the hook
  // record stands alone against). It only ENRICHES an existing record —
  // the hook's askedAt is preferred, so the enrichment is a no-op on a
  // complete hook record (a rewrite would re-stamp or double-audit, the
  // failure class this leg exists to avoid) — or creates a minimal one
  // flagged source: "event" (askedAt = the event `created` epoch-ms, the
  // R3 fallback chain's first rung). Consume-once per event id, the same
  // guard shape as the hook leg. Never throws: a shapeless or
  // created-less event is a designed miss, not a failure.
  // Dual read (the pipeline-locks handleEvent proven law, pinned by its
  // 84/84 engine suite feeding {type, data:{sessionID}}): the durable V2
  // envelope nests under `data`, the compat twin may deliver it flat,
  // and the session payload may nest under `info` on some emitters — both
  // shapes are the contract, not one or the other. created/id ride the
  // envelope top level (already envelope-correct). The execute.before
  // hook leg is NOT affected: its flat {tool, sessionID, agent,
  // messageID, id} shape is question-notify's live-proven surface.
  try {
    if (!event || typeof event !== "object") return;
    const id: unknown = event.id;
    if (typeof id === "string" && id !== "") {
      if (formCreatedClaims.has(id)) return; // consume-once per event id
      formCreatedClaims.set(id, typeof env?.now === "function" ? env.now() : Date.now());
      if (formCreatedClaims.size > 4096) {
        // FIFO prune past the bound: the oldest claim yields first (a
        // pruned id re-applies at most one accelerator row — the
        // reconciler's durable Form read is the truth).
        const oldest = formCreatedClaims.keys().next().value;
        if (oldest !== undefined) formCreatedClaims.delete(oldest);
      }
    }
    const data: any = event?.data ?? event;
    const sessionID: unknown = data?.sessionID ?? data?.info?.sessionID;
    if (typeof sessionID !== "string" || sessionID === "") return;
    const existing = await readQuestionRecord(env, sessionID);
    if (existing) return; // the hook record stands — enrich is a no-op, no re-stamp
    const created = event.created;
    if (typeof created !== "number" || !Number.isFinite(created)) return;
    const record = {
      sessionID,
      cardId: await joinCardId(env, sessionID),
      askedAt: created,
      questionText: "question pending",
      callId: null,
      at: localIso(created),
      source: "event",
    };
    await writeQuestionRecord(env, record);
    await appendAudit(env, {
      ev: "question_recorded",
      sessionID,
      cardId: record.cardId,
      askedAt: created,
      source: "event",
    });
  } catch (err: any) {
    degradeNote(env, `form.created handler degraded: ${String(err?.message ?? err)}`);
  }
}

export async function readQuestionRecord(env: any, sessionID: string): Promise<Record<string, any> | null> {
  // Tolerant decode (missing file, malformed JSON, wrong shape => null)
  // and NEVER a throw: a reader that throws would kill the tick leg. NO
  // TTL — a stale record (its session terminal, its Form answered) still
  // READS; the sweep is the reconciler's/tick's leg (C10 doctrine), never
  // the reader's.
  const fsx = storeFs(env);
  try {
    const raw = await fsx.readFile(
      join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, QUESTIONS_DIR, `${sessionID}.json`),
      "utf8",
    );
    const parsed = JSON.parse(String(raw));
    if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) return null;
    return parsed;
  } catch {
    return null;
  }
}

export async function clearQuestionRecord(env: any, sessionID: string): Promise<void> {
  // The C10 breach procedure's step (5) as a module verb: remove the
  // record file. Idempotent — a missing record is a no-op (force removal
  // swallows the absent path), never a throw (the breach procedure is one
  // pass; a re-clear of an already-cleared record is the retry path). A
  // failed removal degrades with a line, never throws (the tool execution
  // must not fail because of a clear).
  const fsx = storeFs(env);
  const target = join(
    String(env?.runtimeDir ?? ""),
    RUNTIME_DIR,
    QUESTIONS_DIR,
    `${sessionID}.json`,
  );
  try {
    await fsx.rm(target, { force: true });
  } catch (err: any) {
    degradeNote(env, `question record clear failed for ${sessionID}: ${String(err?.code ?? err)}`);
  }
}
