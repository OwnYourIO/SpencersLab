// card-runner registry leg: the pipeline_* tools as registration verbs
// (cf-140 C14) plus the reconcile session-state verb — the C01 read and the C02
// write legs, the join
// the question and forwarding legs share, and the agentPublishedHashes
// publisher. Tool NAMES are kept: a rename would re-pin permission rows, skill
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
import { homedir } from "node:os";
import { join } from "node:path";
import { DEFAULT_RECONCILE_BYTE_CAP, logNote, readConfig, storeFs } from "./core.ts";
import { appendRunAudit, clearQuestionRecord, elapsedJumpChecked, getSessionSafe, listRunRows, localIso, lookupForgePr, nowOf, readQuestionRecord, readRowSync, recordAwaitingAnswer, recordTerminal, recordTimeUpdated, registryView, RUN_STALE_MS, wakeOnRelease, writeRunRow } from "./index.ts";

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

// ── The reconcile session-state read (cf-164 C01) ─────────────────────────
//
// ONE call answers the Reconcile leg's session question: the registry rows, the
// slim records the matrix decides on, and liveness derived under a floor that
// fails toward ALIVE. The read is PURE — no row write, no audit row, no cache
// file — so a tick or a claim-time pre-check can call it as often as it likes.
//
// Why the floor is shaped like this: the session records read here live in the
// one db every server process reads, so the record-based derivation is
// cross-process by construction and needs no port at all. A sibling server's
// active map is only an ACCELERATOR — reading it can confirm a session is live,
// it can never make one gone. Absence
// from every reachable map is not evidence of death, it is the ordinary shape of
// a tick that landed on the other process, and reading that as death is the
// false-zombie class this registry exists to kill. `gone` therefore needs the
// full conjunction — a terminal record field ∧ a terminal registry row ∧ no
// fresher generation on the card — with staleness measured through the
// jump-checked clock helper, and a detected jump withholds the verdict outright.

// The card link's path is fixed doctrine — /b/<board_id>/<board_slug>/<card_id>,
// composed from the config's board block — and the short /cards/<number> form is
// banned (it only ever resolved through the instance redirector), so nothing here
// composes one. The host itself is config (`board.baseUrl` in core.ts), which is
// why no host literal appears in this behaviour file.
// The per-process active map, probed GET-only over the two ports this host can
// name: the service file's own url and the init script's fixed 4096 (the port an
// OpenChamber-bound UI binds). The service file also carries the service
// password, which this leg never reads — the probe is credential-free, so a host
// that demands auth just answers unreachable and the timestamps carry on.
const ACTIVE_MAP_PATH = "/api/session/active";
const ACTIVE_MAP_FALLBACK_PORT = 4096;
const SERVICE_FILE_RELPATH = ".local/state/opencode/service.json";
// The work bounds: the byte cap is the contract the caller sees in its own
// answer, these bound the work the read does before it measures.
const SESSION_LIST_LIMIT = 200;
const SESSION_LIST_PAGE_CAP = 5;
const RECONCILE_ROW_CAP = 200;
const RECONCILE_SESSION_CAP = 300;
// One PR lookup is one GET per run: a wide registry must not turn a reconcile
// tick into a fan-out, and a row past the bound simply answers prUrl null.
const RECONCILE_PR_LOOKUP_CAP = 12;
// A Form read is one host call, and the aggregate scope would otherwise pay one
// per listed session (RECONCILE_SESSION_CAP deep). The bound bites only OUTSIDE
// the touched set — a row's holder, its coord session and the marked reconciler
// are always read, because the `gone` floor reads the holder's Form and a skipped
// read there could fake a dead run — so it caps inventory, never a verdict.
const RECONCILE_FORM_READ_CAP = 40;
// The ONE sanctioned stop message, byte-equal to the single spelling in
// .rulesync/skills/boards/SKILL.md — its normative home is the "Sanctioned stop
// (the reconciler's Form cancel)" paragraph, quoted identically in "The breach
// procedure" step (3). The g17 guard reads the skill file and compares against
// this constant, so a re-word in either home without the other reddens the
// suite; never paraphrase here.
const SANCTIONED_STOP_TEXT = "card-runner: question unanswered >15 min; recorded on the card and moved to Awaiting Answers; make plan-folder state current and stop cleanly; a user answer lands as a card change and wakes this session.";
// The fixed target of the settle/rename HTTP legs: the port the OpenChamber UI
// binds (host fact, DECISIONS 2026-12-03 F: 127.0.0.1:4096 here). The
// service.json url names the CLI service's own process (measured 49374 on this
// host) and its stream never fans out to the UI, so the legs take the fixed
// port and never the service file. Same physical process as
// ACTIVE_MAP_FALLBACK_PORT, different meaning: a probe candidate there, a
// write target here.
const OPENCHAMBER_BOUND_PORT = 4096;
// The OpenChamber SERVER's own port — the target of the worktree task-title leg
// only. C03 probe (live 2026-12-06): `openchamber serve --port 3000` runs with
// OPENCODE_HOST=http://127.0.0.1:4096, and /api/git/* is OpenChamber's own
// surface (absent from the opencode OpenAPI), so the git-config title store has
// no 4096 form. Reachable credential-free from localhost, unlike the session
// routes.
const OPENCHAMBER_SERVER_PORT = 3000;

function finiteNum(value: unknown): number {
  return typeof value === "number" && Number.isFinite(value) ? value : 0;
}

function shortStr(value: unknown): string | null {
  return typeof value === "string" && value !== "" ? value : null;
}

function rowTerminal(row: any): boolean {
  // The registry half of the gone conjunction, read off the fields the release
  // and the dead classification actually write. A row that carries none of them
  // is a live occupant whatever its timestamps look like.
  if (row?.status === "ended" || row?.status === "dead") return true;
  if (row?.endedAt != null || row?.abandonedAt != null || row?.releasedAt != null || row?.handoffAt != null) return true;
  return ["abandoned", "released", "ended", "handoff"].includes(String(row?.lastEvent ?? ""));
}

function rowGeneration(row: any): number {
  // The newest stamp a row carries: the generation the no-fresher-generation leg
  // of the gone conjunction compares. Rows are one-per-card FILE, so a card can
  // be named by several files across generations (the resume case).
  return Math.max(finiteNum(row?.lastHeartbeat), finiteNum(row?.lastSeenAt), finiteNum(row?.registeredAt), finiteNum(row?.startedAt), finiteNum(row?.endedAt), finiteNum(row?.abandonedAt), finiteNum(row?.releasedAt));
}

function recordTerminalFields(record: any): boolean {
  // The classifier's field-PRESENCE half plus the archived stamp: an archived
  // record is the same class of terminal field evidence, and recordTerminal
  // predates it (that predicate gates a dead WRITE, so it stays as written).
  if (recordTerminal(record)) return true;
  return recordArchived(record);
}

function recordArchived(record: any): boolean {
  return record?.time != null && record.time.archived != null;
}

async function probeActiveMaps(env: any): Promise<{ ids: Set<string>; count: number; reachable: boolean }> {
  // Best effort by design: any leg that fails is simply a port that did not
  // answer. The caller turns "nothing answered" into activeMapSource
  // "unreachable" and keeps deriving liveness from the records.
  const ids = new Set<string>();
  if (typeof env?.fetch !== "function") return { ids, count: 0, reachable: false };
  const ports: number[] = [];
  try {
    const raw = String(await storeFs(env).readFile(join(homedir(), SERVICE_FILE_RELPATH), "utf8"));
    const host = /^https?:\/\/127\.0\.0\.1:(\d+)/.exec(String(JSON.parse(raw)?.url ?? ""))?.[1];
    if (host) ports.push(Number(host));
  } catch {
    // no service file (or an unreadable one): the fixed port is still a candidate
  }
  if (!ports.includes(ACTIVE_MAP_FALLBACK_PORT)) ports.push(ACTIVE_MAP_FALLBACK_PORT);
  let reachable = false;
  for (const port of ports) {
    if (!Number.isFinite(port) || port <= 0) continue;
    try {
      const res = await env.fetch(`http://127.0.0.1:${port}${ACTIVE_MAP_PATH}`, { method: "GET", headers: { accept: "application/json" } });
      if (Number(res?.status) !== 200) continue;
      reachable = true;
      const entries = (await res.json())?.data;
      if (!entries || typeof entries !== "object") continue;
      for (const [id, entry] of Object.entries(entries)) {
        if (entry && typeof entry === "object") ids.add(id);
      }
    } catch {
      // this port did not answer; the next one may
    }
  }
  return { ids, count: ids.size, reachable };
}

async function collectSessionRecords(env: any): Promise<{ records: any[]; available: boolean; truncated: boolean }> {
  // One paged pass with a page bound and an id-set guard: a host that ignores
  // its cursor must not be able to spin this read.
  if (typeof env?.sessionList !== "function") return { records: [], available: false, truncated: false };
  const records: any[] = [];
  const seen = new Set<string>();
  let cursor = "";
  let overflowed = false;
  for (let page = 0; page < SESSION_LIST_PAGE_CAP; page++) {
    let res: any;
    try {
      res = cursor === "" ? await env.sessionList({ limit: SESSION_LIST_LIMIT }) : await env.sessionList({ limit: SESSION_LIST_LIMIT, cursor });
    } catch {
      break; // a failed page is a short record set, never a failed read
    }
    const data = Array.isArray(res?.data) ? res.data : Array.isArray(res) ? res : [];
    for (const record of data) {
      const id = shortStr(record?.id);
      if (id === null || seen.has(id)) continue;
      if (records.length >= RECONCILE_SESSION_CAP) {
        overflowed = true;
        break;
      }
      seen.add(id);
      records.push(record);
    }
    const next = shortStr(res?.cursor) ?? shortStr(res?.nextCursor) ?? "";
    if (overflowed || next === "" || next === cursor) break;
    cursor = next;
  }
  return { records, available: true, truncated: overflowed };
}

type PendingForm = { id: string | null; kind: string | null; askedAt: number | null };
type FormInfo = { hasForm: boolean; pendingForm: PendingForm | null };
const NO_FORM: FormInfo = { hasForm: false, pendingForm: null };

async function matchPendingForm(env: any, sessionID: string): Promise<any | null> {
  // At most one sessionForms call per session (the documented call budget). This
  // is deliberately looser than the classifier's twin predicate in
  // registry-store.ts (`metadata.kind === "question"` ∧ pending status), which
  // gates a dead WRITE: reporting a Form here only says a session is parked on
  // one, and an unrecognised-but-unsettled shape must still be REPORTED —
  // answering "no Form" on a shape the plugin does not know is the failure
  // direction the floor forbids.
  if (typeof env?.sessionForms !== "function" || sessionID === "") return null;
  try {
    const res = await env.sessionForms(sessionID);
    const forms = Array.isArray(res) ? res : Array.isArray(res?.data) ? res.data : Array.isArray(res?.forms) ? res.forms : [];
    return forms.find((form: any) => {
      const status = String(form?.state?.status ?? form?.status ?? "");
      if (status !== "" && status !== "pending") return false;
      const kind = String(form?.metadata?.kind ?? "");
      return kind === "" || kind === "question";
    }) ?? null;
  } catch {
    return null; // an unreadable Form surface is absence, never a verdict
  }
}

async function askedAtOf(env: any, sessionID: string, form: any, record: any): Promise<number | null> {
  // The breach clock's stamp, in the order the boards Awaiting Answers chain
  // fixes it: the durable C08 question record (the plugin's own, which is why the
  // walk never has to read .pipeline itself) → the Form's own creation → the
  // session's last busy stamp. Consulted only when a Form matched, so the bulk of
  // a session set costs no extra read at all.
  try {
    const durable = await readQuestionRecord(env, sessionID);
    const stamped = finiteNum(durable?.askedAt);
    if (stamped > 0) return stamped;
  } catch {
    // one rung of the chain failing is not a reason to lose the others
  }
  const created = finiteNum(Date.parse(String(form?.created ?? form?.createdAt ?? "")));
  if (created > 0) return created;
  const numeric = finiteNum(form?.created ?? form?.createdAt);
  if (numeric > 0) return numeric;
  const busy = finiteNum(record?.time?.busy);
  return busy > 0 ? busy : null;
}

async function readSessionForm(env: any, record: any): Promise<FormInfo> {
  const sessionID = shortStr(record?.id) ?? "";
  const form = await matchPendingForm(env, sessionID);
  if (form === null) return { hasForm: false, pendingForm: null };
  return {
    hasForm: true,
    pendingForm: {
      // C02's settle-form takes the id as its operand, and the excerpt/kind rides
      // so the walk can post the question before it moves the card.
      id: shortStr(form?.id ?? form?.formID) ?? null,
      kind: shortStr(form?.metadata?.kind) ?? "question",
      askedAt: await askedAtOf(env, sessionID, form, record),
    },
  };
}

const SLIM_METADATA_KEYS = ["card", "cardNumber", "slug", "variant", "provider", "pipelineDispatcher", "pipelineNoop"] as const;

function slimSession(record: any, childCounts: Map<string, number>, form: FormInfo): any {
  // The hard-bounded projection: the fields the Reconcile matrix decides on and
  // nothing else. A full Session.Info record costs the walk its context window for
  // data no matrix row reads, so this is a projection the tool owns — not
  // something the API hides. `directory` is flattened because the worktree
  // directory is the run join key, and `metadata` is the closed seven-key subset
  // (never whole-record metadata; no token/cost/cache surface exists here).
  // Children are COUNTED (subagentCount), never enumerated.
  const id = String(record?.id ?? "");
  const time: Record<string, any> = {};
  for (const key of ["created", "updated", "busy", "idle"] as const) {
    if (record?.time?.[key] != null) time[key] = record.time[key];
  }
  const metadata: Record<string, any> = {};
  for (const key of SLIM_METADATA_KEYS) metadata[key] = record?.metadata?.[key] ?? null;
  return {
    id,
    title: shortStr(record?.title) ?? null,
    agent: shortStr(record?.agent) ?? null,
    parentID: shortStr(record?.parentID) ?? null,
    subagentCount: childCounts.get(id) ?? 0,
    directory: shortStr(record?.location?.directory) ?? null,
    metadata,
    time,
    outcome: shortStr(record?.outcome) ?? null,
    hasForm: form.hasForm,
    pendingForm: form.pendingForm,
  };
}

const RECONCILER_AGENT = "agent-card-reconcile";

function isMarkedReconciler(record: any): boolean {
  // The one spelling of the marker (the same metadata flag the release wake and
  // the gate's reconciler lookup read).
  return record?.agent === RECONCILER_AGENT && record?.metadata?.pipelineDispatcher === true;
}

async function gitFileAt(env: any, location: string, ...tail: string[]): Promise<string | null> {
  try {
    return String(await storeFs(env).readFile(join(location, ...tail), "utf8"));
  } catch {
    return null;
  }
}

async function gitRead(env: any, location: string, name: string): Promise<string | null> {
  // Reads through the injected fs seams only (star shape, zero new capability).
  // A linked worktree keeps its HEAD/config under the gitdir the .git FILE
  // points at, and the common config one level above it via commondir — the
  // plain-repo path is tried first because it is the common case.
  const direct = await gitFileAt(env, location, ".git", name);
  if (direct !== null) return direct;
  const pointer = await gitFileAt(env, location, ".git");
  const gitdir = pointer === null ? null : /^gitdir:\s*(.+?)\s*$/m.exec(pointer)?.[1];
  if (!gitdir) return null;
  const own = await gitFileAt(env, gitdir, name);
  if (own !== null) return own;
  const common = await gitFileAt(env, gitdir, "commondir");
  const base = shortStr(common?.trim() !== "" ? join(gitdir, String(common).trim()) : null);
  return base === null ? null : await gitFileAt(env, base, name);
}

function parseGitBranch(head: string | null): string | null {
  const line = shortStr(head?.split("\n").map((l: string) => l.trim()).find((l: string) => l.startsWith("ref: ")));
  const ref = line === null ? null : /^ref:\s*refs\/heads\/(.+)$/.exec(line)?.[1];
  return shortStr(ref);
}

function parseGitRemote(config: string | null): string | null {
  if (config === null) return null;
  let inOrigin = false;
  for (const rawLine of config.split("\n")) {
    const line = rawLine.trim();
    if (line.startsWith("[")) {
      inOrigin = /^\[remote "origin"\]$/.test(line);
      continue;
    }
    if (inOrigin && /^url\s*=/.test(line)) return shortStr(line.slice(line.indexOf("=") + 1).trim());
  }
  return null;
}

// The answer's config view: the bounds that shaped THIS answer — the board
// identity its links are built from, the clock tolerance the elapsed reads ran
// under, the forge gate prUrl came through, the question windows, and the byte
// cap the payload was measured against. forwardCap governs the forwarding pass,
// not a session-state read, so it stays out of this payload; readConfig itself
// keeps the full closed shape for its own consumers.
function reconcileConfigView(cfg: any): any {
  return {
    board: cfg.board,
    clockJumpToleranceMs: cfg.clockJumpToleranceMs,
    forge: cfg.forge,
    haNotify: cfg.haNotify,
    questionDedupeWindowMs: cfg.questionDedupeWindowMs,
    questionWindowMs: cfg.questionWindowMs,
    reconcileByteCap: cfg.reconcileByteCap,
  };
}

function overflowAnswer(base: any, counts: Record<string, number>, cap: number, notes: string[]): any {
  // Overflow is answered as COUNTS plus a note that names the measured size and
  // the cap: a truncated transcript is the failure the whole verb exists to avoid,
  // and a bound the caller cannot reconcile against a number is useless. The note
  // carries the answer's own serialized length, so the measurement is iterated to
  // its fixed point (it settles as soon as the digit count stops changing).
  const withNote = (measured: number) => ({ ...base, ...counts, overflow: true, notes: [...notes, `measured ${measured} bytes against reconcileByteCap ${cap} — sections drop whole, records never truncate`] });
  let answer = withNote(0);
  let measured = -1;
  for (let pass = 0; pass < 12 && JSON.stringify(answer).length !== measured; pass++) {
    measured = JSON.stringify(answer).length;
    answer = withNote(measured);
  }
  return answer;
}

function overflowCounts(allRows: any[], selected: any[], formOf: Map<string, FormInfo>, records: any[], cards: any[]): Record<string, number> {
  // The numbers an overflow answer stands on: what the registry holds, how much of
  // it runs, how many selected rows are parked on a Form, and how much was measured
  // — enough for the caller to re-ask narrowly instead of guessing.
  return {
    registryCount: allRows.length,
    runningCount: allRows.filter((row: any) => !rowTerminal(row)).length,
    awaitingCount: selected.filter((row: any) => formOf.get(shortStr(row?.sessionID) ?? "")?.hasForm === true).length,
    sessionsCount: records.length,
    cardsCount: cards.length,
  };
}

function overflowRung(rungs: { name: string; body: any }[], counts: Record<string, number>, cap: number, baseNotes: string[], formsSkipped: number): any {
  // The ladder drops WHOLE sections, never part of a record, and sheds the least
  // decision-critical data first: the rows' sessions survive until after the parked
  // ones have been kept alone (row 1's operands are what a tick cannot re-derive),
  // and only then does the session set go, then the rows. Every rung carries the
  // same counts and names the rung it stands on, so an answer that fits is never a
  // silently cut one and the caller always knows which sections it lost.
  let answer = overflowAnswer(rungs[0].body, counts, cap, baseNotes);
  for (const rung of rungs.slice(1)) {
    if (JSON.stringify(answer).length <= cap) return answer;
    answer = overflowAnswer(rung.body, counts, cap, [...baseNotes, `rung=${rung.name} formsSkipped=${formsSkipped}`]);
  }
  return answer;
}

function indexRecords(records: any[]): { byId: Map<string, any>; childCounts: Map<string, number> } {
  // One pass builds both indexes the read needs: the record index behind the holder
  // join, and the per-parent child COUNT (children are counted, never enumerated).
  const byId = new Map<string, any>();
  const childCounts = new Map<string, number>();
  for (const record of records) {
    byId.set(String(record?.id ?? ""), record);
    const parent = shortStr(record?.parentID);
    if (parent !== null) childCounts.set(parent, (childCounts.get(parent) ?? 0) + 1);
  }
  return { byId, childCounts };
}

function touchedSessionIds(rows: any[], records: any[], byId: Map<string, any>, caller: string, includeSubagents: boolean): Set<string> {
  // The sessions the Reconcile matrix actually decides on: the caller, every
  // selected row's holder, the marked reconciler, and each holder's top-level coord
  // session — the last joined three ways (card id/number, slug, worktree
  // directory), because a coord's record is the only one that carries all three and
  // a row's holder may be a subagent of it.
  const ids = new Set<string>(caller === "" ? [] : [caller]);
  const cardKeys = new Set<string>();
  const slugs = new Set<string>();
  const directories = new Set<string>();
  for (const row of rows) {
    for (const field of ["cardId", "cardNumber"]) {
      const value = shortStr(row?.[field]);
      if (value !== null) cardKeys.add(value);
    }
    const slug = shortStr(row?.slug);
    if (slug !== null) slugs.add(slug);
    const directory = shortStr(row?.location);
    if (directory !== null) directories.add(directory);
    const holder = shortStr(row?.sessionID);
    if (holder !== null) ids.add(holder);
  }
  for (const record of records) {
    const id = shortStr(record?.id);
    if (id === null) continue;
    // The join keys find the TOP-LEVEL coord session of a run. Workers in the same
    // worktree are counted on their parent (`subagentCount`), not pulled into the
    // touched set — otherwise the default answer carries every child on the board
    // and the byte bound answers counts instead of the runs the walk acts on.
    const topLevel = shortStr(record?.parentID) === null;
    const meta = record?.metadata ?? {};
    const metaCard = shortStr(meta.card) ?? shortStr(meta.cardNumber);
    const metaSlug = shortStr(meta.slug);
    const directory = shortStr(record?.location?.directory);
    if (
      isMarkedReconciler(record) ||
      (topLevel && ((metaCard !== null && cardKeys.has(metaCard)) || (metaSlug !== null && slugs.has(metaSlug)) || (directory !== null && directories.has(directory))))
    ) ids.add(id);
  }
  for (const holder of Array.from(ids)) {
    const parent = shortStr(byId.get(holder)?.parentID);
    if (parent !== null) ids.add(parent);
  }
  if (includeSubagents) {
    for (const record of records) {
      const parent = shortStr(record?.parentID);
      if (parent !== null && ids.has(parent)) ids.add(String(record?.id ?? ""));
    }
  }
  return ids;
}

async function readSelectedForms(env: any, ids: Set<string>, byId: Map<string, any>, always: Set<string>): Promise<{ formOf: Map<string, FormInfo>; formsSkipped: number }> {
  const formOf = new Map<string, FormInfo>();
  let formsRead = 0;
  let formsSkipped = 0;
  for (const id of ids) {
    const record = byId.get(id);
    // Only an ARCHIVED record skips the read. An `outcome` stamp or a `time.idle`
    // is terminal EVIDENCE for the gone floor but says nothing about a Form: the
    // parked-and-idle session is exactly the row the Awaiting Answers branch acts
    // on, so skipping on those fields would hide the one answer that keeps it alive.
    if (record !== undefined && recordArchived(record)) {
      formOf.set(id, NO_FORM);
      continue;
    }
    // `always` is the touched set: its reads are what the gone floor and the
    // Awaiting Answers row stand on, so they are never bounded. Past the bound the
    // remaining reads are the aggregate scope's inventory, and the skip is counted
    // for the answer's notes rather than passing silently as "no Form".
    if (!always.has(id) && formsRead >= RECONCILE_FORM_READ_CAP) {
      formOf.set(id, NO_FORM);
      formsSkipped += 1;
      continue;
    }
    formsRead += 1;
    formOf.set(id, await readSessionForm(env, record ?? { id }));
  }
  return { formOf, formsSkipped };
}

type ReconcileState = {
  allRows: any[];
  byId: Map<string, any>;
  formOf: Map<string, FormInfo>;
  activeIds: Set<string>;
  server: { activeMapSource: string; activeMapCount: number; activeHere: boolean };
  boardId: string | null;
  boardSlug: string;
  boardBaseUrl: string;
  forgeEnabled: boolean;
  prBudget: { left: number };
};

async function reconcileCard(env: any, row: any, state: ReconcileState): Promise<any> {
  const holder = shortStr(row?.sessionID) ?? "";
  const record = holder === "" ? null : state.byId.get(holder) ?? null;
  const terminalRecord = recordTerminalFields(record);
  const holderForm = state.formOf.get(holder)?.hasForm === true;
  const inActiveMap = holder !== "" && state.activeIds.has(holder);
  const generation = rowGeneration(row);
  // The fresher-generation leg runs over EVERY row of this card: the resume case
  // leaves a second file naming the same cardId, so a scope-filtered set cannot
  // answer it, and a predecessor with a live successor is never gone.
  const supersededBy =
    state.allRows.find(
      (other: any) =>
        other !== row &&
        String(other?.cardId ?? "") === String(row?.cardId ?? "") &&
        !rowTerminal(other) &&
        rowGeneration(other) > generation,
    )?.sessionID ?? null;
  const stamp = Math.max(generation, finiteNum(recordTimeUpdated(record)));
  // `corroborated` is always a boolean here on purpose: left undefined, the clock
  // helper falls back to a per-session GET — the call shape this read exists to
  // remove.
  const clk = stamp > 0 ? await elapsedJumpChecked(env, stamp, { sessionID: holder, corroborated: terminalRecord || inActiveMap }) : null;
  const withHeld = clk?.withHeld ?? true;
  // The floor, exact: absence from the active maps is not in this conjunction.
  const gone = terminalRecord && rowTerminal(row) && supersededBy === null && !holderForm && !inActiveMap && !withHeld;
  const location = shortStr(row?.location);
  const branch = parseGitBranch(location === null ? null : await gitRead(env, location, "HEAD")) ?? shortStr(row?.slug);
  let prUrl: string | null = null;
  // A host that switched the forge leg off must not pay for lookups its own config
  // refused; and one transport failure ends the pass instead of burning the rest of
  // the budget one blackholed GET at a time.
  if (branch !== null && state.forgeEnabled && state.prBudget.left > 0) {
    state.prBudget.left -= 1;
    const observed = await lookupForgePr(env, branch);
    if (String(observed?.reason ?? "").startsWith("fetch failed")) state.prBudget.left = 0;
    // Only a genuine pending/landed observation with a url carries the field:
    // an absent PR is the honest answer, a fabricated link is not.
    if ((observed.state === "pending" || observed.state === "landed") && shortStr(observed.pr_url) !== null) prUrl = observed.pr_url ?? null;
  }
  return {
    cardId: String(row?.cardId ?? ""),
    run: {
      sessionID: holder,
      slug: shortStr(row?.slug) ?? "",
      variant: shortStr(row?.variant),
      status: shortStr(row?.status),
      stage: shortStr(row?.stage),
      stageStatus: shortStr(row?.stageStatus),
      lastEvent: shortStr(row?.lastEvent),
      alive: !gone,
      gone,
      stale: clk != null && !withHeld && clk.elapsedMs > RUN_STALE_MS,
      hasForm: holderForm,
      serverUnreachable: state.server.activeMapSource !== "corroborated-list",
      activeMapSource: state.server.activeMapSource,
      secondsSinceLastHeartbeat: clk != null && Number.isFinite(clk.elapsedMs) ? Math.max(0, Math.round(clk.elapsedMs / 1000)) : null,
      clockDirection: clk?.direction ?? "clean",
      clockWithheld: withHeld,
      ...(typeof supersededBy === "string" && supersededBy !== "" ? { supersededBy } : {}),
      // A parked holder carries its Form operands on the run itself: the record-only
      // degrade has no sessions to slim, and the parked session is precisely the one
      // a degraded tick must still be able to settle.
      ...(holderForm ? { pendingForm: state.formOf.get(holder)?.pendingForm ?? null } : {}),
    },
    cardLink: state.boardId === null ? null : `${state.boardBaseUrl}/b/${state.boardId}/${state.boardSlug}/${String(row?.cardId ?? "")}`,
    branch,
    remote: location === null ? null : parseGitRemote(await gitRead(env, location, "config")),
    prUrl,
    location,
  };
}

function serverView(maps: { reachable: boolean; ids: Set<string>; count: number }, caller: string, byId: Map<string, any>): { activeMapSource: string; activeMapCount: number; activeHere: boolean } {
  // "corroborated-list" only when the map demonstrably covers the session asking:
  // its membership is then proven to be this process's reality. A map that answered
  // without the caller, or that could not be reached at all, leaves the verdict to
  // the records — flagged either way.
  return {
    activeMapSource: !maps.reachable ? "unreachable" : caller !== "" && maps.ids.has(caller) ? "corroborated-list" : "inferred-unavailable",
    activeMapCount: maps.count,
    // PRESENCE, not liveness: the asking session appears in a reachable active map
    // or in the listed records. Nothing in the `gone` conjunction reads this field
    // (a RUN's liveness is per-row, off that row's own record and registry row),
    // and `activeMapSource` is what says how far to trust the map at all.
    activeHere: caller !== "" && (maps.ids.has(caller) || byId.has(caller)),
  };
}

function reconcileRungs(scope: string, server: any, configView: any, cards: any[], sessions: any[]): { name: string; body: any }[] {
  // The rung order is the order of decision-cost: a parked session IS the row a
  // tick acts on, so the parked set survives one rung longer than the full session
  // set, and the rows outlive both. The aggregate scope carries no such subject —
  // "which sessions exist" has no parked priority inside it — so there the
  // inventory drops whole, and a rung naming nothing parked would only mislabel
  // the next one. A shed section drops its KEY whole: an empty array would read as
  // "looked, found none", which is a different claim than "not shipped".
  const rungs: { name: string; body: any }[] = [{ name: "full", body: { scope, server, config: configView, cards, sessions } }];
  const parked = sessions.filter((session: any) => session?.hasForm === true);
  if (scope !== "all" && parked.length > 0) rungs.push({ name: "parkedOnly", body: { scope, server, config: configView, cards, sessions: parked } });
  rungs.push({ name: "cardsOnly", body: { scope, server, config: configView, cards } });
  return rungs.concat({ name: "counts", body: { scope, server, config: configView } });
}

export async function readReconcileState(env: any, args: any, context: any): Promise<any> {
  const cfg = await readConfig(env);
  const cap = finiteNum(cfg.reconcileByteCap) > 0 ? cfg.reconcileByteCap : DEFAULT_RECONCILE_BYTE_CAP;
  // The default is the set the Reconcile walk acts on, not the whole aggregate: an
  // aggregate of a populated board costs more than the byte cap and would come back
  // as counts, which is a wasted round trip in the one call a tick always makes.
  const scope = args?.scope === "all" || args?.scope === "cards" ? String(args.scope) : "running";
  const caller = callingSession(context);
  const wanted = new Set<string>([
    ...(Array.isArray(args?.cards) ? args.cards.map((id: any) => String(id)) : []),
    ...(shortStr(args?.cardId) !== null ? [String(args.cardId)] : []),
  ]);
  const includeSubagents = args?.includeSubagents === true;

  const allRows = await listRunRows(env);
  const rows = allRows.filter((row: any) => {
    if (scope === "cards") return wanted.has(String(row?.cardId ?? ""));
    if (scope === "running") return !rowTerminal(row);
    return true;
  });
  const selected = rows.slice(0, RECONCILE_ROW_CAP);

  const maps = await probeActiveMaps(env);
  const listing = await collectSessionRecords(env);
  if (!listing.available) logNote(env, "reconcile read degraded: no ctx.session.list mount — registry rows answer, the session set stays empty (never a guess)");
  const records = listing.records;
  const { byId, childCounts } = indexRecords(records);

  // The touched set is computed for every scope: under `all` it is not the answer's
  // session set, it is the set whose Form reads the verdicts stand on and therefore
  // never fall under RECONCILE_FORM_READ_CAP.
  const touched = touchedSessionIds(selected, records, byId, caller, includeSubagents);
  const selectedIds = scope === "all" ? new Set<string>(byId.keys()) : touched;
  const { formOf, formsSkipped } = await readSelectedForms(env, selectedIds, byId, touched);
  const server = serverView(maps, caller, byId);
  // The board id is never resolved here — a read that opens the board transport
  // would make network calls the doctrine assigns to the board legs. The mounted
  // board client caches the id it resolved for its own legs, and the config carries
  // one for a cold location; neither, and `cardLink` answers null (announced, never
  // silent) while the rest of the read stands.
  const boardId = selected.length > 0 ? shortStr(env?.boardId) ?? shortStr(cfg.board.boardId) : null;
  if (selected.length > 0 && boardId === null) logNote(env, "reconcile read: no board id (neither env.boardId nor board.boardId) — cardLink answers null for every row, the read still answers");
  const state: ReconcileState = {
    allRows,
    byId,
    formOf,
    activeIds: maps.ids,
    server,
    boardId,
    boardSlug: cfg.board.boardSlug,
    boardBaseUrl: cfg.board.baseUrl,
    forgeEnabled: cfg.forge.enabled === true,
    prBudget: { left: RECONCILE_PR_LOOKUP_CAP },
  };
  const cards: any[] = [];
  for (const row of selected) cards.push(await reconcileCard(env, row, state));

  const sessions = records
    .filter((record: any) => selectedIds.has(String(record?.id ?? "")))
    .map((record: any) => slimSession(record, childCounts, formOf.get(String(record?.id ?? "")) ?? NO_FORM));

  const configView = reconcileConfigView(cfg);

  const rungs = reconcileRungs(scope, server, configView, cards, sessions);
  const truncated = listing.truncated || allRows.length > RECONCILE_ROW_CAP;
  // The full rung is the answer whenever it fits: the ladder is only ever about
  // what to shed, never about dressing up a complete answer.
  if (JSON.stringify(rungs[0].body).length <= cap && !truncated) return rungs[0].body;
  return overflowRung(
    rungs,
    overflowCounts(allRows, selected, formOf, records, cards),
    cap,
    truncated ? [`a list hit its bound (rows cap ${RECONCILE_ROW_CAP}, session cap ${RECONCILE_SESSION_CAP})`] : [],
    formsSkipped,
  );
}

async function recordAwaitingAction(env: any, args: any): Promise<any> {
  // The Awaiting Answers row, through the alerts leg's ONE writer (a
  // reimplementation here would fork the row shape the walk reads back). The
  // writer never throws — a failed append leaves its degrade line in the event
  // log — so no append failure is observable here; wrote:true states the writer
  // ran, and events.log is the forensic. The `at` stamp is the writer's own
  // nowOf/localIso — this action compares no times, so a suspect host clock can
  // cost accuracy of one stamp, never a wrong verdict (the 15-min breach window
  // is the caller's elapsedJumpChecked read, never a time test in here).
  const cardId = shortStr(args?.cardId);
  const sessionID = shortStr(args?.sessionID);
  if (cardId === null || sessionID === null) return { ok: false, reason: "invalid_input", error: "record-awaiting needs cardId and sessionID (the row's join keys)" };
  await recordAwaitingAnswer(env, { cardId, sessionID, questionExcerpt: args?.questionExcerpt ?? null, reason: args?.reason });
  return { ok: true, wrote: true };
}

async function clearQuestionAction(env: any, args: any): Promise<any> {
  // Breach step (5) as a callable action, through the question leg's ONE remove
  // verb: a force removal, so a re-clear of an already-cleared record is the
  // designed no-op success (the retry path), and a failed removal degrades with
  // a line there rather than throwing here.
  const sessionID = shortStr(args?.sessionID);
  if (sessionID === null) return { ok: false, reason: "invalid_input", error: "clear-question needs sessionID" };
  await clearQuestionRecord(env, sessionID);
  return { ok: true };
}

async function settleFormAction(env: any, args: any): Promise<any> {
  // The missing breach step (3) leg, in the order the plan fixed it: the mounted
  // host Form surface, else the OpenAPI DELETE on the OpenChamber-bound target,
  // else an honest settled:false — a settle reported on no reachable path would
  // strand the orphaned question on a run the walk believes stopped. No leg here
  // waits on a time comparison: the breach clock belongs to the read's askedAt
  // and the caller's elapsedJumpChecked, and a withheld (clock-jump) verdict is
  // the caller's reason not to call this at all, never something to act on in
  // here. The default message is the ONE sanctioned boards spelling
  // (SANCTIONED_STOP_TEXT — the g17 guard byte-checks it against the skill file).
  const sessionID = shortStr(args?.sessionID);
  const formId = shortStr(args?.formId);
  if (sessionID === null || formId === null) return { ok: false, settled: false, reason: "invalid_input", error: "settle-form needs sessionID and formId (the read's pendingForm.id)" };
  const message = shortStr(args?.message) ?? SANCTIONED_STOP_TEXT;
  if (typeof env?.sessionFormCancel === "function") {
    try {
      await env.sessionFormCancel({ sessionID, formId, message });
      // Branch (a) never interrupts: interrupt?resume=false is a second HTTP
      // call, so args.interrupt has no effect on this path and reporting a
      // defaulted `false` here is what keeps the operand's scope honest (the
      // schema says the leg fires only after an HTTP settle).
      return { ok: true, settled: true, via: "session.form.cancel", interrupted: false };
    } catch (err: any) {
      return { ok: false, settled: false, reason: `session.form.cancel failed: ${String(err?.message ?? err?.code ?? err)}` };
    }
  }
  if (typeof env?.fetch !== "function") return { ok: false, settled: false, reason: "form-settle surface absent" };
  const base = `http://127.0.0.1:${OPENCHAMBER_BOUND_PORT}`;
  const target = `${base}/api/session/${encodeURIComponent(sessionID)}/form/${encodeURIComponent(formId)}`;
  try {
    // Credential-free, the probeActiveMaps law: the fixed local target answers
    // without an auth header, and the service.json password is never read.
    const res = await env.fetch(`${target}?message=${encodeURIComponent(message)}`, { method: "DELETE", headers: { accept: "application/json" } });
    if (res?.ok !== true) return { ok: false, settled: false, reason: `DELETE ${target} answered ${String(res?.status ?? "no response")}` };
    let interrupted = false;
    if (args?.interrupt === true) {
      // resume=false only (the R3 door): the interrupt records without
      // scheduling a continuation — never resume:true.
      const ires = await env.fetch(`${base}/api/session/${encodeURIComponent(sessionID)}/interrupt?resume=false`, { method: "POST", headers: { accept: "application/json" } });
      interrupted = ires?.ok === true;
    }
    return { ok: true, settled: true, via: "http-delete", interrupted };
  } catch (err: any) {
    return { ok: false, settled: false, reason: `form DELETE transport failed: ${String(err?.message ?? err?.code ?? err)}` };
  }
}

// The rename leg (C03, criterion 8). The probe settled the mechanism on this
// host (opencode 2.4.4 + @openchamber/web 2.8.0, live 2026-12-06):
//  - `PATCH /api/session/{id} {title}` is the ONLY title route (the live OpenAPI
//    has no rename path; operationId session.update) and it is what OpenChamber's
//    own renameSession calls, so the ROUTE is not the bug — the PROCESS is. The
//    same PATCH on the CLI service (:49374) answered 204 and moved the record
//    (one session db, every server process reads it) while the OpenChamber-bound
//    stream carried ZERO session.renamed; on the OpenChamber-bound process
//    (:4096) it emitted exactly one durable session.renamed, the event the UI
//    list translates (record-new/list-old was the reported symptom).
//  - The worktree label is a SECOND, independent store: getWorktrees renders each
//    row's `title` from git config branch.<branch>.description, and
//    PUT /api/git/worktrees/title writes it beside an agent-authored shadow so a
//    user description is never overwritten. Probed: applied:true, and the same
//    read the UI consumes showed the new title at once.
async function renameAction(env: any, args: any): Promise<any> {
  const sessionID = shortStr(args?.sessionID);
  const title = shortStr(args?.title);
  if (sessionID === null || title === null) return { ok: false, renamed: false, reason: "invalid_input", error: "rename needs sessionID and title" };
  const stores: string[] = [];
  const notes: string[] = [];
  let via: string;
  if (typeof env?.sessionUpdate === "function") {
    // A mounted surface IS the process-correct leg (this plugin loads in every
    // server process, and the host it is mounted in serves the session), so its
    // failure is the verdict. Falling through to the HTTP port behind it would
    // write through a stream that may not fan out and still report success — the
    // exact false-positive this chunk exists to stop.
    try {
      await env.sessionUpdate({ sessionID, title });
    } catch (err: any) {
      return { ok: false, renamed: false, reason: `session.update failed: ${String(err?.message ?? err?.code ?? err)}` };
    }
    via = "session.update";
    stores.push("session.title");
  } else {
    // The fallback is the documented shape, not the working one on a host whose
    // session routes demand basic auth (measured 2026-12-06: credential-free GET
    // on :4096 answers 401). This leg never reads the service.json password —
    // the C02 credential law — so on such a host it answers renamed:false with
    // the status it saw, which is why the mounted seam above is load-bearing.
    if (typeof env?.fetch !== "function") return { ok: false, renamed: false, reason: "rename surface absent" };
    const target = `http://127.0.0.1:${OPENCHAMBER_BOUND_PORT}/api/session/${encodeURIComponent(sessionID)}`;
    try {
      const res = await env.fetch(target, { method: "PATCH", headers: { accept: "application/json", "content-type": "application/json" }, body: JSON.stringify({ title }) });
      if (res?.ok !== true) return { ok: false, renamed: false, reason: `PATCH ${target} answered ${String(res?.status ?? "no response")}` };
    } catch (err: any) {
      return { ok: false, renamed: false, reason: `rename transport failed: ${String(err?.message ?? err?.code ?? err)}` };
    }
    via = "http-patch";
    stores.push("session.title");
  }
  // Store 2 rides the session's own location, so the caller passes no third
  // operand; a leg that does not land is a NOTE, never a renamed:false — the
  // record rename already happened, and pretending otherwise would make the
  // caller rename a session that is already renamed.
  let directory: string | null = null;
  try {
    const record = await env?.getSession?.(sessionID);
    directory = shortStr(record?.location?.directory ?? record?.directory);
  } catch {
    directory = null; // a record read is optional here; the store is, too
  }
  if (directory === null) {
    notes.push("worktree task title not attempted (no directory on the session record)");
  } else if (typeof env?.fetch !== "function") {
    notes.push("worktree task title not attempted (no fetch transport)");
  } else {
    const target = `http://127.0.0.1:${OPENCHAMBER_SERVER_PORT}/api/git/worktrees/title?directory=${encodeURIComponent(directory)}`;
    try {
      const res = await env.fetch(target, { method: "PUT", headers: { accept: "application/json", "content-type": "application/json" }, body: JSON.stringify({ title, by: "agent" }) });
      const body = res?.ok === true ? await res.json().catch(() => null) : null;
      if (res?.ok === true && body?.applied === true) stores.push("branch.description");
      else if (body?.applied === false) notes.push("worktree task title left as-is: the branch carries a user-authored description");
      else notes.push(`worktree task title leg answered ${String(res?.status ?? "no response")}`);
    } catch (err: any) {
      notes.push(`worktree task title leg failed: ${String(err?.message ?? err?.code ?? err)}`);
    }
  }
  return { ok: true, renamed: true, via, stores, notes };
}

// The verb's action dispatch. The read stays exactly what C01 defined — a pure
// read that writes nothing; the write legs mutate plugin-owned .pipeline files
// through the existing writers, or one session Form through a settle surface, or
// one session title plus its worktree branch title through the rename surfaces —
// never a run row, never the board (board moves are the reconciler's, never a
// verb write's). An action this verb does not implement is refused BY NAME:
// answering the read payload to a write request would read to the caller as
// success.
async function reconcileAction(env: any, args: any, context: any): Promise<any> {
  const action = shortStr(args?.action) ?? "read";
  if (action === "read") return readReconcileState(env, args, context);
  if (action === "record-awaiting") return recordAwaitingAction(env, args);
  if (action === "clear-question") return clearQuestionAction(env, args);
  if (action === "settle-form") return settleFormAction(env, args);
  if (action === "rename") return renameAction(env, args);
  return { ok: false, reason: "unsupported_action", error: `action "${action}" is not implemented; pipeline_reconcile_state ships read|record-awaiting|clear-question|settle-form|rename` };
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
          action: { type: "string", enum: ["read", "record-awaiting", "clear-question", "settle-form", "rename"], description: "read (the default when omitted) = the pure session-state read; record-awaiting = append one awaiting-answers.jsonl row through the alerts writer (cardId + sessionID required; questionExcerpt and reason pass through, reason defaulting to the writer's text); clear-question = remove the C08 question record for sessionID (idempotent: a re-clear of a cleared record is a no-op success); settle-form = settle sessionID's formId with the sanctioned stop message (see the verb description; optional interrupt:true adds the interrupt?resume=false leg of the HTTP fallback); rename = write sessionID's title (sessionID + title required). An unknown action is refused by name — a write request never receives the read payload as a fake success" },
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
        "Read the whole Reconcile session-state leg in ONE call: the registry rows, the slim session records the matrix decides on, each parked session's pending Form, and liveness DERIVED under a floor that fails toward ALIVE. Per run: {cardId, run, cardLink, branch, remote, prUrl, location} — cardLink is the canonical /b/<board_id>/<board_slug>/<card_id> form built from config (null when no board id is known: this read never calls the board), branch is the git branch when the row's location proves one and the slug otherwise (branch == slug), remote is read from that location's git config, and prUrl is present ONLY when the forge leg is enabled and genuinely answers. Liveness is never pulsed and never an enum: `alive` is the default, `gone` needs a terminal session field ∧ a terminal registry row ∧ no fresher generation on the card, measured through the jump-checked clock, and a detected clock jump WITHHOLDS the verdict. The per-process active map is a best-effort accelerator reported as activeMapSource (corroborated-list | inferred-unavailable | unreachable): absence from every reachable map is NEVER sufficient for gone, and server.activeHere only reports that the asking session was SEEN (in a reachable map or the record set) — never that it is live. Sessions come back hard-bounded and slim ({id, title, agent, parentID, subagentCount, directory, metadata:{card, cardNumber, slug, variant, provider, pipelineDispatcher, pipelineNoop}, time:{created, updated, busy, idle}, outcome, hasForm, pendingForm}) — subagents counted not enumerated, pendingForm carrying {id, kind, askedAt} so a parked session needs no second read, and no transcript/token/cost surface anywhere. The bound measures the PAYLOAD — the object the action produced, before the transport `content` key is attached — and an answer whose payload would exceed reconcileByteCap sheds WHOLE sections in decision-cost order and names the rung in its notes (rung=parkedOnly|cardsOnly|counts plus formsSkipped=<n>, alongside the measured size and the cap); a shed section drops its key whole, so a partial record set is never shipped. The parked sessions and their pendingForm operands survive longest, then the rows, and only then does the answer become counts; under scope:\"all\" the order is full → cardsOnly → counts. A parked holder also carries pendingForm on its run, so matrix row 1 stays settle-able on every rung and on the record-only degrade. A pure read: it writes no row and no audit event, so a claim-time pre-check and a tick call it the same way. The same verb carries the reconciler-side write legs the 2026-11-30 tick could not reach: record-awaiting appends exactly one awaiting-answers.jsonl row through the alerts leg's writer (cardId + sessionID; questionExcerpt/reason pass through), clear-question removes a session's C08 question record (idempotent — a re-clear is a no-op success), and settle-form settles sessionID's formId with the ONE sanctioned stop message byte-for-byte (or your explicit message), preferring the host's mounted Form-cancel surface and falling back to the DELETE /api/session/<id>/form/<formId> route on the fixed OpenChamber-bound target, with the interrupt?resume=false leg of that HTTP fallback ONLY when interrupt:true (the mounted surface is a single host call and answers interrupted:false). When no settle path is reachable the action answers {settled:false, reason} and never a fake settled:true — the reconciler's documented shell leg (opencode api delete /api/session*/form*) stays the sanctioned fallback for that tick. rename writes sessionID's title where the title actually lives: PATCH /api/session/<id> {title} is the ONLY title route (the host has no rename path) and it is what OpenChamber's own rename calls, so what decides whether the UI list moves is the PROCESS, not the route — a rename issued by the sibling server updates the record and emits no durable session.renamed, which is the record-new/list-old symptom this retires. The action therefore drives the mounted session.update (the plugin loads in every server process, so the rename goes out of the process serving that session) and falls back to the title route on the OpenChamber-bound target; where the session's location is a worktree-backed branch it also writes the worktree label's own store, branch.<branch>.description, through PUT /api/git/worktrees/title on the OpenChamber server, beside its agent-authored shadow so a user-authored description is never overwritten. Rename answers {renamed:true, via, stores:[session.title|branch.description], notes} naming what it touched, or {renamed:false, reason} — never a rename it did not perform. Whatever the action, the caller-visible answer is the `content` string every pipeline_* verb carries (the host delivers only that string), so read `content` and never a bare object field. The write legs touch plugin-owned .pipeline files through the existing writers, one session Form, and one session title with its worktree branch title — never a run row, never the board.",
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
