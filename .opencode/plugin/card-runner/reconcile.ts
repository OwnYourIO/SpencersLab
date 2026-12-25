// card-runner reconcile leg: the pipeline_reconcile_state surface — the ONE-call
// session-state read the Reconcile walk makes (cf-164 C01) and the reconciler-side
// write actions that follow it (C02 record-awaiting / clear-question / settle-form,
// C03 rename). The registry leg keeps the verb specs and the registration verbs and
// reaches this leg's dispatcher through the barrel, which re-exports both
// readReconcileState and reconcileAction.
//
// Star shape (C21): imports the core leg and the barrel's cross-leg seams (the
// registry leg's callingSession, the store's row readers, the jump-checked clock
// helper, the question and alerts writers), never a sibling leg. No module-scope
// side effects: only local consts, types and hoisted function declarations, so
// every cross-module read defers to call time and the barrel stays the sole entry.
import { homedir } from "node:os";
import { join } from "node:path";
import { DEFAULT_RECONCILE_BYTE_CAP, logNote, readConfig, storeFs } from "./core.ts";
import { callingSession, clearQuestionRecord, elapsedJumpChecked, listRunRows, lookupForgePr, readQuestionRecord, recordAwaitingAnswer, recordTerminal, recordTimeUpdated, repointRun, RUN_STALE_MS } from "./index.ts";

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
  // The gone floor's terminal-record read. C10 folded the archived stamp into
  // recordTerminal itself, so this reads the same positive evidence the
  // classifier writes its dead verdict on; the explicit archived re-check
  // stays because this floor stands for human board action and names its own
  // evidence rather than inheriting the write-side predicate's shape.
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
    // Only an ARCHIVED record skips the read. An `outcome` stamp or the
    // archived stamp is terminal EVIDENCE for the gone floor but says nothing
    // about a Form: the parked-and-idle session is exactly the row the
    // Awaiting Answers branch acts on, so skipping on those fields would hide
    // the one answer that keeps it alive.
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
  // Null until `board.baseUrl` config supplies it; cardLink answers null
  // on a null rather than minting a link against an unconfigured host.
  boardBaseUrl: string | null;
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
  // AD-296 C13: the merge verdict rides the same gate as prUrl — null when the
  // forge leg is off or no PR answered, the observation's verdict (never
  // fabricated) when an OPEN PR answered; a landed PR carries none.
  let merge_state: string | null = null;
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
    if (observed.state === "pending") merge_state = observed.merge_state ?? null;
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
    // Both halves are config-supplied: a missing id or host answers null
    // (announced in readReconcileState) — never a link minted against a
    // host nothing configured.
    cardLink: state.boardId === null || state.boardBaseUrl === null ? null : `${state.boardBaseUrl}/b/${state.boardId}/${state.boardSlug}/${String(row?.cardId ?? "")}`,
    branch,
    remote: location === null ? null : parseGitRemote(await gitRead(env, location, "config")),
    prUrl,
    merge_state,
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
  // silent) while the rest of the read stands. The baseUrl is the same law: it
  // comes from `board.baseUrl` config only (null by default), so an unconfigured
  // host answers null too, announced — never a link minted against a host
  // nothing configured.
  const boardId = selected.length > 0 ? shortStr(env?.boardId) ?? shortStr(cfg.board.boardId) : null;
  if (selected.length > 0 && boardId === null) logNote(env, "reconcile read: no board id (neither env.boardId nor board.boardId) — cardLink answers null for every row, the read still answers");
  if (selected.length > 0 && cfg.board.baseUrl === null) logNote(env, "reconcile read: no board baseUrl (board.baseUrl unset) — cardLink answers null for every row, the read still answers");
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
  // what to shed, never about dressing up a complete answer. A skipped Form read is
  // disclosed on the fitting answer too: a session outside the touched set answers
  // hasForm:false UNMEASURED, and silence would read as "looked, found no Form" on
  // a session that may be parked — the answer the Awaiting Answers row turns on.
  // The fit is measured on the answer the caller receives, so the disclosure cannot
  // push a payload past the cap; a body that leaves no room for its own note takes
  // the ladder, whose notes name the same count.
  const full = rungs[0].body;
  const fitted = formsSkipped > 0 ? { ...full, notes: [`formsSkipped=${formsSkipped} Form reads hit the bound — sessions outside the touched set answer hasForm:false unmeasured, not "no Form"`] } : full;
  if (JSON.stringify(fitted).length <= cap && !truncated) return fitted;
  // A truncated answer can still fit at rung 0, and rung 0's notes ARE baseNotes —
  // the `rung=` suffix starts at the next rung — so the skipped tail is named here too.
  return overflowRung(
    rungs,
    overflowCounts(allRows, selected, formOf, records, cards),
    cap,
    truncated ? [`a list hit its bound (rows cap ${RECONCILE_ROW_CAP}, session cap ${RECONCILE_SESSION_CAP})`, ...(formsSkipped > 0 ? [`formsSkipped=${formsSkipped} Form reads hit the bound — sessions outside the touched set answer hasForm:false unmeasured, not "no Form"`] : [])] : [],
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
// one session title plus its worktree branch title through the rename surfaces,
// or — re-point only (AD-351 C01) — the card's own run row through
// repointRun's supersession write: the reconciler's session-override leg, still
// never a claim — never the board (board moves are the reconciler's, never a
// verb write's). An action this verb does not implement is refused BY NAME:
// answering the read payload to a write request would read to the caller as
// success.
export async function reconcileAction(env: any, args: any, context: any): Promise<any> {
  const action = shortStr(args?.action) ?? "read";
  if (action === "read") return readReconcileState(env, args, context);
  if (action === "record-awaiting") return recordAwaitingAction(env, args);
  if (action === "clear-question") return clearQuestionAction(env, args);
  if (action === "settle-form") return settleFormAction(env, args);
  if (action === "rename") return renameAction(env, args);
  if (action === "re-point") return repointRun(env, args);
  return { ok: false, reason: "unsupported_action", error: `action "${action}" is not implemented; pipeline_reconcile_state ships read|record-awaiting|clear-question|settle-form|rename|re-point` };
}
