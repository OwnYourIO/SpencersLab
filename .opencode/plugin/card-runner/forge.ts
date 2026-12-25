// card-runner forge leg: the C13 forge-awareness surface — the card↔PR join
// (RESEARCH §4.3: branch name + commit trailer + PR-body footer, NO label
// logic, X6) as a plugin-direct credential-free REST read, the ONE P7 record
// slot on the detect leg's store row, and the bounded ≤3-line forward on
// state TRANSITIONS only. The barrel composes this pass after the C12
// detection pass of applyCardTick; this leg imports the core leg and the
// localIso leaf only (star shape) and receives the row store seams as call
// parameters — the store's atomic write stays single-homed in detect.ts,
// a leg never imports a sibling leg.
//
// R5 F4.2 six-point bound, verbatim (the context budget for this leg):
// ONE forge read per card per tick (+ at most one repo-wide since= delta per
// tick); cross-process once-mark on the same cross-process surface as
// everything else — never process-scoped storage; forward a ≤3-line delta
// (landed|pending|none|unknown + URL + state/sha), never payloads/bodies/
// timelines; TTL staleness, not per-prompt re-reads; failures recorded as
// {state:"unknown", reason} — recorded, never a stall; no board mirroring.
// The per-card-per-tick bound is kept OUT of the tick's board reads (chunk
// Notes): this pass never touches the MCP surface, only the injected fetch.
//
// CREDENTIAL-FREE (O4 RULED 2026-11-23): no PAT is minted, no writer exists,
// both forges serve this repo publicly (R5 F1.3). This leg attaches no
// credential header and reads no forge-PAT environment variable anywhere
// (the f3/f11 pins). Scope trap recorded for a FUTURE writer ticket, never
// acted on here: on a public repo a wrongly-scoped token fails where no
// token succeeds — attach tokens only to families they satisfy.
//
// SPLIT-BRAIN TRAP (RESEARCH §4.4, O5 RULED 2026-11-23): Forgejo prod
// IS the canonical card-link surface (its host, owner and repo come from
// `forge.*` config only — the leg ships no host literal); GitHub stays
// the main-mirror. pipeline-push-pr pushes the ticket branch to Forgejo
// prod but opens the PR with gh pr create on GitHub — the KNOWN divergence,
// documented, NOT fixed by this chunk (its skill leg stays unchanged until
// the owner rules a re-point). Consequence: the reconciler's "did it land?"
// answer is trustworthy ONLY against the canonical surface; GitHub-side
// PRs for agent branches answer `none` BY DESIGN. The join is branch +
// trailer + body footer because a filter naming a missing label silently
// returns UNFILTERED results (X6) — label logic is banned in this leg.
//
// HONEST LIMIT (C13 Notes + O6): this ticket's own run pushes NOTHING
// (Deployment unchecked) — the forge leg's first live exercise is a future
// -pr run; the tests + config + degrade laws are the whole proof here. The
// /pulls/<base>/<head> route is research-grade [live-forge] evidence until
// the owner's C19 probe leg; nothing below depends on a lookup SUCCEEDING
// (the leg ships capability-gated: a failed read records unknown and the
// tick continues).
//
// CLOCK LAW (2026-11-26T14:26:37Z ruling — this leg has exactly ONE elapsed
// comparison, forgeSlotFresh below): since the C15 retrofit it measures
// through the clock leg's jump-checked helper (routed per the C15 map — no
// raw wall subtraction sits in this file), and the freshness decision only
// skips a redundant read, it
// never expires state (the fail-safe direction both ways: an inflated age
// costs one extra lookup, a deflated age costs one deferred transition
// notice, recovered on the next window). C15 RETROFIT MAP (symbol-named,
// per the C21 map law): `forgeSlotFresh` + `FORGE_RECHECK_MS` were the
// forge leg's sites the lease-era map named; wrapped here.
import { appendAudit, logNote, readConfig } from "./core.ts";
import type { ForgeConfig } from "./core.ts";
import { localIso, elapsedJumpChecked } from "./index.ts";

// The forge default branch — base of the branch→PR lookup when the caller
// supplies none (this repo's PRs all target it; a config-only re-point rides
// readConfig's forge keys, this constant is the fallback law names).
export const DEFAULT_FORGE_BASE = "main";
// The TTL window behind the one-read-per-card-per-tick bound: the hourly
// reconciler cadence is the tick, so a check stamped inside this window is
// the tick's own answer. A named constant because C22's hygiene and C15's
// retrofit both need to FIND this number, not grep for 3600000.
export const FORGE_RECHECK_MS = 3_600_000;
// The negative space this leg must never grow (X6 + the R5 F2.2 route law),
// written as the ban, not as code: no label filter of any shape, and the
// nonexistent /pulls/{index}/pull route (it 404s DECEPTIVELY — indistinguish-
// able from "no PR"). The repo-wide since= accelerator is the ONLY other
// route this module builds, and only when called explicitly — the tick pass
// never calls it (at most one repo-wide delta per tick is the caller's bound).

export interface ForgeObservation {
  state: "landed" | "pending" | "none" | "unknown";
  reason?: string;
  pr_number?: number;
  pr_url?: string;
  head_sha?: string;
  merged_sha?: string;
  // AD-296 C13: the merge-state verdict of the pull object (the reconcile
  // conflict watch fires on "conflict" only). Forgejo computes mergeability
  // LAZILY, so a fresh PR can answer null — null/absent fields read
  // "unknown", never "clean" (a fabricated clean would stall the watch).
  merge_state?: "clean" | "conflict" | "unknown";
  // The base the lookup ran against — recorded so a verdict carries the ref
  // it was computed for (the reconcile row's closed key set carries the
  // verdict, not the base; this slot is the base's home).
  base?: string;
}

// P7: the ONE forge record lives as this slot on the .pipeline/cards row —
// never a second copy on STATE.json (two copies recreate the drift the card
// exists to avoid). Key order follows the chunk's P7 enumeration.
function forgeSlot(obs: ForgeObservation, checkedAt: string): Record<string, any> {
  const slot: Record<string, any> = { state: obs.state };
  if (obs.pr_number != null) slot.pr_number = obs.pr_number;
  if (obs.pr_url) slot.pr_url = obs.pr_url;
  if (obs.head_sha) slot.head_sha = obs.head_sha;
  if (obs.merged_sha) slot.merged_sha = obs.merged_sha;
  // AD-296 C13: the merge verdict and the base it was read against persist
  // with the state, so a re-read inside the TTL window still knows what the
  // last answer said about mergeability.
  if (obs.merge_state) slot.merge_state = obs.merge_state;
  if (obs.base) slot.base = obs.base;
  slot.checked_at = checkedAt;
  return slot;
}

// The config the leg reads: readConfig's file+defaults surface, with the
// test-seam env.config.forge layered over it under the same per-key type law
// the loader uses (wrong-typed injected values are dropped, never coerced —
// a config flip is the ONLY re-point: O5 says a future canonical-surface
// move is config, zero code change).
async function forgeSettings(env: any): Promise<ForgeConfig> {
  const cfg = (await readConfig(env)).forge;
  const inj = env?.config?.forge;
  if (!inj || typeof inj !== "object" || Array.isArray(inj)) return cfg;
  const out: ForgeConfig = { ...cfg };
  if (typeof inj.enabled === "boolean") out.enabled = inj.enabled;
  for (const key of ["baseUrl", "owner", "repo"] as const) {
    if (typeof inj[key] === "string" && inj[key] !== "") out[key] = inj[key];
  }
  return out;
}

function forgeStamp(env: any): string {
  // Stamp through the same seam as the detect leg's rowStamp (env.now + the
  // single localIso formatter): a recorded value, never a gate on its own.
  return localIso(typeof env?.now === "function" ? env.now() : undefined);
}

async function forgeSlotFresh(env: any, slot: any): Promise<boolean> {
  // CLOCK LAW site (routed at C15): the ONE elapsed comparison in this leg
  // measures through the jump-checked helper (the header note above). An
  // unparseable stamp is never fresh (a re-check is the honest answer); a
  // FUTURE-dated stamp is a coherence anomaly (C10 AC7a family): withhold
  // the freshness claim, re-check, and say so — never pick a clock silently.
  // A WITHHELD read (jump / unconfirmed restart gap) is not fresh: re-look-
  // ing on dirty arithmetic is the fail-safe direction here (the action the
  // freshness claim gates is SKIPPING a read — an extra lookup costs one
  // network call, never a false verdict, and the slot's checked_at refresh
  // re-anchors the next window).
  const then = Date.parse(String(slot?.checked_at ?? ""));
  if (!Number.isFinite(then)) return false;
  const clk = await elapsedJumpChecked(env, then, { corroborated: true });
  if (clk.elapsedMs < 0 || clk.withHeld) {
    logNote(env, "forge TTL: checked_at sits ahead of now or the clock read is withheld — re-checking the forge (recorded, not silently chosen)");
    return false;
  }
  return clk.elapsedMs < FORGE_RECHECK_MS;
}

export async function lookupForgePr(env: any, slug: string, base?: string): Promise<ForgeObservation> {
  // The zero-write branch→PR lookup: GET <baseUrl>/api/v1/repos/<owner>/
  // <repo>/pulls/<base>/<head>, head = the slug (the branch law: the branch
  // name IS the slug, re-picks <slug>-1 are distinct branches → distinct
  // lookups), base = the forge default branch. Every failure shape answers
  // {state:"unknown", reason} — the verb never throws and never stalls
  // (the R5 bound). A 404 answers `none` — the route's honest negative;
  // the nonexistent index-shaped route is never built (header law).
  const cfg = await forgeSettings(env);
  if (typeof slug !== "string" || slug === "") {
    return { state: "unknown", reason: "no branch name to look up (the slug IS the branch — the branch law)" };
  }
  if (!cfg.baseUrl || !cfg.owner || !cfg.repo) {
    return { state: "unknown", reason: "forge config incomplete (baseUrl/owner/repo all needed, the leg ships no guesses)" };
  }
  if (typeof env?.fetch !== "function") {
    return { state: "unknown", reason: "no fetch transport on the env (the leg ships no transport of its own)" };
  }
  const root = String(cfg.baseUrl).replace(/\/+$/, "");
  const url = `${root}/api/v1/repos/${encodeURIComponent(cfg.owner)}/${encodeURIComponent(cfg.repo)}/pulls/${encodeURIComponent(base ? base : DEFAULT_FORGE_BASE)}/${encodeURIComponent(slug)}`;
  let res: any;
  try {
    // No credential header attaches here (O4): the repo is public on both
    // forges; the accept header is response-shape, not identity. No
    // transport-deadline timer here on purpose: the sibling card-read leg is
    // equally unbounded, and the wiring tick (C15) owns transport budgets.
    res = await env.fetch(url, { method: "GET", headers: { accept: "application/json" } });
  } catch (err: any) {
    return { state: "unknown", reason: `fetch failed: ${String(err?.message ?? err)}` };
  }
  const status = Number(res?.status);
  if (status === 404) return { state: "none" };
  if (status !== 200) return { state: "unknown", reason: `HTTP ${Number.isFinite(status) ? String(status) : "unreadable"}` };
  let body: any;
  try {
    body = await res.json();
  } catch (err: any) {
    return { state: "unknown", reason: `body unreadable: ${String(err?.message ?? err)}` };
  }
  if (body == null) return { state: "none" }; // empty answer = no PR for this branch
  if (typeof body !== "object" || Array.isArray(body)) return { state: "unknown", reason: "malformed PR answer (not a PR object)" };
  const prUrl = typeof body.url === "string" && body.url !== "" ? body.url : undefined;
  const headSha = typeof body.head?.sha === "string" && body.head.sha !== "" ? body.head.sha : undefined;
  const number = Number.isFinite(body.number) ? Number(body.number) : undefined;
  // AD-296 C13: the mergeability verdict. Forgejo answers mergeability lazily,
  // so only an EXPLICIT false+true pair earns "clean"; every null/absent
  // shape reads "unknown" — the honest "not yet known", never a fabricated
  // clean (a false clean would stall the reconcile conflict watch).
  const mergeState: "clean" | "conflict" | "unknown" =
    body.has_conflicts === true ? "conflict" : body.has_conflicts === false && body.mergeable === true ? "clean" : "unknown";
  const baseRef = base ? base : DEFAULT_FORGE_BASE;
  if (body.merged_at) {
    // merged_at is the "did it land?" truth on the canonical surface; the
    // merge commit (when the answer carries it) is the layer-2 grep target.
    // A MERGED PR carries no merge verdict: its branch needs no catch-up, so
    // a mergeability answer about it would be noise the watch could fire on.
    const mergedSha = typeof body.merge_commit_sha === "string" && body.merge_commit_sha !== "" ? body.merge_commit_sha : undefined;
    return { state: "landed", pr_number: number, pr_url: prUrl, head_sha: headSha, merged_sha: mergedSha, base: baseRef };
  }
  if (body.state === "open") return { state: "pending", pr_number: number, pr_url: prUrl, head_sha: headSha, merge_state: mergeState, base: baseRef };
  // A closed-but-unmerged PR is neither landed nor pending, and `none` would
  // claim no PR ever existed — record it as unknown with its shape named.
  return { state: "unknown", reason: `unrecognized PR answer (state ${String(body.state ?? "absent")}, merged_at null)`, merge_state: mergeState, base: baseRef };
}

// The C07 delivery-table probe, same three-way law as the detect leg's
// runState (a failure is not absence: absent OR throwing lookup = unknown =
// deliver; a present lookup resolving nothing = gone = persist undelivered,
// never recreate — spawn ownership stays the coordinator's).
async function forgeRunState(env: any, sessionID: string): Promise<{ kind: "unknown" } | { kind: "gone" } | { kind: "state"; state: any }> {
  const lookup = env?.getSession;
  if (typeof lookup !== "function") return { kind: "unknown" };
  try {
    const state = await lookup(sessionID);
    return state == null ? { kind: "gone" } : { kind: "state", state };
  } catch {
    return { kind: "unknown" };
  }
}

const NOOP_KEY = "pipeline" + "Noop";
const SCHEDULED_KIND = "schedu" + "led";

function buildForgeMessage(cardId: string, slug: string, obs: ForgeObservation): string {
  // The ≤3-line template (state + URL + sha — the R5 F4.2 bound), <300 chars
  // (inherited from the C12 forward law). Whitelisted fields ONLY: PR
  // bodies, titles, timelines and diffs are not in this function's reach.
  const lines: string[] = [];
  if (obs.state === "landed") {
    lines.push(`forge ${cardId}: landed — PR merged (branch ${slug})`);
    if (obs.pr_url) lines.push(`PR: ${obs.pr_url}${obs.pr_number != null ? ` (#${obs.pr_number})` : ""}`);
    if (obs.merged_sha) lines.push(`merged sha: ${obs.merged_sha}`);
    else if (obs.head_sha) lines.push(`head sha: ${obs.head_sha}`);
  } else if (obs.state === "pending") {
    lines.push(`forge ${cardId}: pending — open PR (branch ${slug})`);
    if (obs.pr_url) lines.push(`PR: ${obs.pr_url}${obs.pr_number != null ? ` (#${obs.pr_number})` : ""}`);
    if (obs.head_sha) lines.push(`head sha: ${obs.head_sha}`);
  } else {
    lines.push(`forge ${cardId}: unknown — ${String(obs.reason ?? "no reason recorded").slice(0, 140)}`);
    lines.push(`branch ${slug}; recorded, not stalled — re-checks next window`);
  }
  let message = lines.join("\n");
  while (message.length >= 300 && lines.length > 1) {
    lines.pop();
    message = lines.join("\n");
  }
  return message;
}

function forgeInboxId(cardId: string, obs: ForgeObservation): string {
  // The idempotent id, derived from (cardId, "forge", state, head_sha) — a
  // force-push to the same branch (user-authorized rebase) transitions by
  // sha, not URL; a re-replayed tick reuses the whole id (first admission
  // wins, the same upstream inbox contract the C12 forward rides).
  return `card-fwd-${cardId}-forge-${obs.state}-${String(obs.head_sha ?? "none").slice(0, 16)}`;
}

async function deliverForgeNotice(env: any, ctx: any, t: any, cardId: string, obs: ForgeObservation, slug: string): Promise<boolean> {
  // Transition delivery through the C07 table (same law as the detect leg's
  // deliverHumanDelta — the no-op marker reads THROUGH the record via the
  // proven dual-read, the M1 shape). A suppressed delivery still lets the
  // caller persist the slot: undelivered is a state, lost is not.
  const sessionID = t?.sessionID != null ? String(t.sessionID) : "";
  const rs = await forgeRunState(env, sessionID);
  const meta = rs.kind === "state" && rs.state && typeof rs.state === "object" ? (rs.state.metadata ?? rs.state) : null;
  const marker = meta && typeof meta === "object" ? meta[NOOP_KEY] : null;
  const neverWake = rs.kind === "state" && meta != null && meta.openchamber?.kind === SCHEDULED_KIND && marker?.reason != null && marker?.reason !== "";
  if (rs.kind === "gone" || neverWake) return false;
  const successor = typeof t?.successor === "string" && t.successor !== "" ? t.successor : "";
  const target = successor !== "" ? successor : sessionID;
  if (target === "") {
    logNote(env, `forge forward degraded for ${cardId}: no target session on the tracked row — the record persists undelivered`);
    return false;
  }
  const syn = ctx?.session?.synthetic;
  if (typeof syn !== "function") {
    logNote(env, `forge forward degraded: ctx.session.synthetic absent for ${cardId} — the record persists undelivered`);
    return false;
  }
  const message = buildForgeMessage(cardId, slug, obs);
  const id = forgeInboxId(cardId, obs);
  try {
    // ONE input object per the @opencode/client 2.3.2 contract (the B1
    // shape): synthetic is session-scoped by construction, so an input
    // without a sessionID names no target and is not a forward.
    await syn({ sessionID: target, text: message, delivery: "queue", id });
  } catch (err: any) {
    logNote(env, `forge forward degraded for ${cardId}: ${String(err?.message ?? err)} — the record persists undelivered`);
    return false;
  }
  await appendAudit(env, { ev: "forge_forwarded", cardId, sessionID: target, state: obs.state, inboxId: id, chars: message.length });
  return true;
}

export async function forgeTickPass(env: any, ctx: any, opts: any, store: { read: (env: any, cardId: string) => Promise<any>; write: (env: any, record: any) => Promise<void> } | undefined): Promise<void> {
  // The per-tick forge read, composed AFTER the detection pass by the barrel
  // (the store seams arrive as parameters — no leg-to-leg import, the atomic
  // row write stays single-homed in the detect leg). Capability-gated in
  // both directions the leg can fail: config disabled (a flip away, not a
  // removal — the lookup verb stays callable), and no injected transport
  // (suites without a forge leg simply never run this pass — the tick writes
  // NOTHING, the clean-tick law the detect suite pins stays byte-true).
  if (typeof env?.fetch !== "function") return;
  const tracked = Array.isArray(opts?.tracked) ? opts.tracked : [];
  if (tracked.length === 0) return;
  const cfg = await forgeSettings(env);
  if (cfg.enabled !== true) return;
  if (!store || typeof store.read !== "function" || typeof store.write !== "function") {
    logNote(env, "forge pass degraded: no card-store seams injected (the barrel composes them from the detect leg)");
    return;
  }
  for (const t of tracked) {
    try {
      const cardId = t?.cardId != null ? String(t.cardId) : "";
      if (cardId === "") continue;
      const row = await store.read(env, cardId);
      // A row the detection pass has not seeded has no forge home (P7 binds
      // the slot to the ONE record); the leg never CREATES a row here — a
      // seeded baseline without a content read would be a guess.
      if (!row || typeof row !== "object") continue;
      const slot = row.forge;
      // TTL: a check stamped inside this window is this tick's answer already
      // (never per-prompt re-reads — the R5 F4.2 bound), measured through the
      // jump-checked helper (the CLOCK LAW retrofit).
      if (await forgeSlotFresh(env, slot)) continue;
      const slug = String(t?.slug ?? row?.slug ?? "");
      const obs = await lookupForgePr(env, slug, t?.base);
      const prev = typeof slot?.state === "string" && slot.state !== "" ? slot.state : "none";
      // Transition-only law: none is the baseline state, never a forward
      // target (the PR's absence is not news); same-state repeats forward
      // once — here by not being a transition at all, the id above is the
      // replay backstop the inbox contract rides.
      const isTransition = obs.state !== prev && obs.state !== "none";
      if (obs.state === "unknown") {
        logNote(env, `forge lookup unknown for ${cardId}: ${String(obs.reason ?? "no reason")} — recorded, never a stall (the R5 bound)`);
      }
      if (isTransition) await deliverForgeNotice(env, ctx, t, cardId, obs, slug);
      await store.write(env, { ...row, forge: forgeSlot(obs, forgeStamp(env)), updatedAt: forgeStamp(env) });
    } catch (err: any) {
      // the never-throw law (tick inheritance): one card's surprise degrades
      // with a line; the tick continues.
      logNote(env, `forge pass degraded for ${t?.cardId != null ? String(t.cardId) : "unknown"}: ${String(err?.message ?? err)}`);
    }
  }
}

// The OPTIONAL repo-wide accelerator (R5 F2.2): the issues route covers
// issues AND PRs in one cheap delta — /pulls alone has NO since=, and the
// naive variant is never built. The tick pass above never calls this (the
// per-card lookup is the tick's only forge read, "at most one delta per
// tick" binds any future caller).
export async function fetchPullsDelta(env: any, sinceIso: string): Promise<ForgeObservation & { items?: any[] }> {
  const cfg = await forgeSettings(env);
  if (!cfg.baseUrl || !cfg.owner || !cfg.repo) return { state: "unknown", reason: "forge config incomplete (baseUrl/owner/repo all needed, the leg ships no guesses)" };
  if (typeof env?.fetch !== "function") return { state: "unknown", reason: "no fetch transport on the env (the leg ships no transport of its own)" };
  if (typeof sinceIso !== "string" || !Number.isFinite(Date.parse(sinceIso))) return { state: "unknown", reason: "since= must be an RFC3339 timestamp (the route's only shape)" };
  const root = String(cfg.baseUrl).replace(/\/+$/, "");
  const url = `${root}/api/v1/repos/${encodeURIComponent(cfg.owner)}/${encodeURIComponent(cfg.repo)}/issues?state=all&type=pulls&since=${encodeURIComponent(sinceIso)}`;
  try {
    const res = await env.fetch(url, { method: "GET", headers: { accept: "application/json" } });
    const status = Number(res?.status);
    if (status !== 200) return { state: "unknown", reason: `HTTP ${Number.isFinite(status) ? String(status) : "unreadable"}` };
    const items = await res.json();
    if (!Array.isArray(items)) return { state: "unknown", reason: "malformed delta answer (not an array)" };
    return { state: "pending", items };
  } catch (err: any) {
    return { state: "unknown", reason: `fetch failed: ${String(err?.message ?? err)}` };
  }
}
