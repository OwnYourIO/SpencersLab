// card-runner compaction leg: the compaction contract re-homed VERBATIM from
// the lease-era plugin (cf-140 C15, the OQ3 repo-wide ruling — every agent
// in this repo is covered, and the accepted blast radius is that every
// session's summary is re-shaped). The pointer law (D9): the summary names
// what the successor must DO, never what was done — the recap would spend
// output budget to say nothing a re-read of the plan folder does not carry
// (and small summaries dodge the #59110 class). The keyed note
// (HANDOFF_ENTRY_KEY) lands via instructions.entry.put in the VERIFIED
// v2.3.0 shape {sessionID, key, value} — the legacy {key, text} input
// throws on the host, so sending it would lose the note (the binder in the
// barrel setup maps the seam; this leg sends `value` directly).
//
// The cardId weave reads the RUN REGISTRY (C14), not the lease claims map:
// a session whose row names it gets its card in the pointer; an unmapped
// session names nothing (never a leaked null). The session.compaction.failed
// listener is RECORD-ONLY (D32): no dedupe — the repeat IS the #56784 wedge
// signal; nothing branches on the record downstream; the relaunch decision
// stays the coord's (the boards skill's Subagent relaunch-FRESH doctrine).
// The hook REGISTRATION itself lands in the deletion cutover commit, not
// here: while the lease-era plugin still registers its own compaction hook,
// a second live hook would double-rewrite summaries on every hot-reloaded
// session (the double-hook window law, C15 Notes for dev). The seams below
// are the full contract; the barrel wires ctx.session.hook("compaction")
// in the same commit that deletes the old plugin.
import { join } from "node:path";
import { RUNTIME_DIR, logNote, storeFs } from "./core.ts";
import { appendAudit, joinRun, safeName } from "./index.ts";

export const HANDOFF_ENTRY_KEY = "pipeline-handoff";

// The FULL-leg roster: the four coord names and the reconciler. Membership is
// exact-value, so a name only selects this leg while an agent source answers to
// it: cf-140 C17 (Q-B = RETIRE, owner ruled) dropped the dispatcher with its
// agent, and cf-197 C10 (Q-A = RETIRE the alias twins, owner ruled 2026-12-11)
// drops `agent-coord` and `agent-board-coord` the same way — C05 deleted both
// alias sources, so no loadable agent can ever select the FULL leg under those
// names and a kept entry would be dead weight in a live roster.
const HANDOFF_FULL_AGENTS = [
  "agent-coord-local",
  "agent-coord-pr",
  // AD-380 (2026-12-19): the test-replay conversion of the retired -local
  // board-coord name — exact-value roster, loadable source only.
  "agent-local-coord",
  "agent-board-coord-pr",
  "agent-card-reconcile",
  // AD-376 C04 (owner ruling Q11): the solo dependency-lane coordinator joins
  // the FULL leg — exact-value match, loadable source only.
  "agent-dep-coord",
];

// D9: the pointer law omits what's-done/what's-next ON PURPOSE — the small
// summary is the #59110-class mitigation and the successor re-reads the
// plan folder.
const HANDOFF_FULL_HEAD = "PIPELINE COMPACTION — summarize as a compact HANDOFF POINTER, not a recap: ";
const HANDOFF_POINTER_BODY =
  "the plan-folder path, the open questions, and the current chunk id + state. "
  + "Omit what has been done and the next step — you re-read the plan folder when you re-ground; files are the bus. "
  + "Keep this summary small.";
const HANDOFF_FULL_SUMMARY = HANDOFF_FULL_HEAD + HANDOFF_POINTER_BODY;
const HANDOFF_GENERIC_SUMMARY =
  "COMPACTION — summarize as a compact CONTEXT POINTER, not a recap: the working or plan-folder path, "
  + "the open questions, and the current chunk id + state. "
  + "Omit what has been done and the next step — a successor session re-reads the context files; files are the bus. "
  + "Keep this summary small.";
// Ruling A (2026-11-27): in-place re-grounding — the note answers at the NEXT
// STEP, no successor spawn, no handoff release, no end. A coord keeps its card
// and its registration (cf-140 C17: the lease that once stood behind that word
// is retired, so the note says what the registry actually holds).
//
// AD-381 C06 (AC1): the FULL note carries the skills-to-load clause. The
// ORDER is law: MUST-load skills FIRST, then handoff-named skills — the
// handoff-named set is whatever the ticket folder's read order surfaces
// (RESEARCH.md / EXPLORE.md name their own), and loading it ahead of the
// MUST-load contracts boots the session on the wrong law. The MUST-load
// SET's carrier is the agent definition's MUST-load block (single source —
// a hardcoded copy here drifts with every roster change); the branch names
// the reconciler's stable trio (its body's list) and points the coord legs
// at their definition. event.agent is already in hand at the leg selection.
const HANDOFF_SKILLS_BY_AGENT: Record<string, string> = {
  "agent-card-reconcile": "/wekan-mcp /boards /opencode",
};
const HANDOFF_SKILLS_DEFAULT = "your agent definition's MUST-load list";

function handoffFullNote(agent: string): string {
  const skills = HANDOFF_SKILLS_BY_AGENT[agent] ?? HANDOFF_SKILLS_DEFAULT;
  return (
    "compaction just fired — at your next step re-ground IN THIS session: first make the plan-folder state current (STATE.json), "
    + "then re-read the plan folder in the read order, and load skills in the fixed order — the MUST-load skills FIRST, then any skills the handoff names "
    + `(skills to load: ${skills})`
    + " — then continue at the step boundary. "
    + "A coord keeps its registration and its card; no successor spawn, no handoff release, no end. "
    + "The reconciler re-grounds in place too: no fresh-spawn, no end."
  );
}
const HANDOFF_GENERIC_NOTE =
  "compaction just fired — no pipeline protocol runs in this session: if a successor continues this work, it bootstraps from the context files "
  + "(read them in order, then load the MUST-load skills).";

export async function handleCompaction(env: any, event: any): Promise<void> {
  // The body of the ONE process-wide compaction hook. The agent SELECTS the
  // instruction variant, never gates — every other session takes the generic
  // leg, so nothing escapes the hook. The seam takes
  // {sessionID, agent, request} where request is rewritten IN PLACE
  // (request.text; setup's adapter pushes it into the runtime event's
  // mutable system parts). Never throws: a failed note costs the note.
  const sessionID = typeof event?.sessionID === "string" ? event.sessionID : "";
  if (sessionID === "") return; // an unshaped event names no session to instruct — degrade silently
  const full = HANDOFF_FULL_AGENTS.includes(String(event?.agent ?? ""));
  let cardId = "";
  if (full) {
    try {
      const run = await joinRun(env, sessionID);
      cardId = run?.cardId ?? "";
    } catch {
      cardId = ""; // an unreadable registry joins nothing — the pointer still carries the law
    }
  }
  const draft = full ? (cardId ? `${HANDOFF_FULL_HEAD}the card ${cardId}, ${HANDOFF_POINTER_BODY}` : HANDOFF_FULL_SUMMARY) : HANDOFF_GENERIC_SUMMARY;
  const request = event?.request;
  if (request && typeof request === "object") {
    const prior = typeof request.text === "string" ? request.text : "";
    request.text = prior ? `${prior} ${draft}` : draft;
  }
  try {
    // The note rides the keyed entry seam (capability-gated in setup); a
    // host without it degrades to the summary leg alone — the summary
    // carries the law on builds without the seam.
    if (typeof env?.instructions?.entry?.put === "function") {
      await env.instructions.entry.put({ sessionID, key: HANDOFF_ENTRY_KEY, value: full ? handoffFullNote(String(event?.agent ?? "")) : HANDOFF_GENERIC_NOTE });
    } else {
      logNote(env, `compaction note undeliverable for ${sessionID}: no instructions-entry seam on this host — the pointer-shaped summary still carries the law`);
    }
  } catch (err: any) {
    // A failed note costs the note — never the summary leg (already written),
    // never the compaction, never the session.
    logNote(env, `compaction note failed for ${sessionID}: ${String(err?.message ?? err)} — the missed note is the whole cost`);
  }
}

export async function recordCompactionFailure(env: any, data: any, sessionID: string): Promise<void> {
  // Body of the wedge listener, verbatim from the lease-era contract: the
  // repeat IS the #56784 wedge signal, so nothing dedupes and nothing
  // filters children out; nothing branches on the record downstream. The
  // live v2.3 envelope is {sessionID, reason, error} flat under data with no
  // agent field — hence the "unknown" fallback — while the compat twins are
  // not disproven, so the tolerant read stands. The cardId/setId weave
  // re-points at the C14 registry (the claims map died with the lease); a
  // mapped CHILD inherits its parent's row mapping (the child map is the
  // C14 filesystem twin) — the question-notify child filter is NOT copied.
  const agent = String(data?.agent ?? data?.info?.agent ?? "") || "unknown";
  const rawError = data?.error ?? data?.info?.error;
  const excerpt = (typeof rawError === "string" ? rawError : String(rawError?.message ?? rawError?.type ?? "")).slice(0, 500);
  let run = await joinRun(env, sessionID);
  if (!run) {
    // Child mapping: the durable children/ twin names the parent whose
    // registry row the child inherits (read-only; a miss records nulls).
    try {
      const raw = String(await storeFs(env).readFile(join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, "children", `${safeName(sessionID)}.json`), "utf8"));
      const parentID = String(JSON.parse(raw)?.parentID ?? "");
      if (parentID !== "" && parentID !== sessionID) run = await joinRun(env, parentID);
    } catch {
      // unmapped: the row records nulls, never a guess
    }
  }
  await appendAudit(env, {
    ev: "compaction_failed",
    sessionID,
    agent,
    error: excerpt,
    cardId: run?.cardId ?? null,
    setId: run?.setId ?? null,
  });
  logNote(env, `compaction failed recorded for ${sessionID} (agent ${agent}): ${excerpt || "no error text"}`);
}
