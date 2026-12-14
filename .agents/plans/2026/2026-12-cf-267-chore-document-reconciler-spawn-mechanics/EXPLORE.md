# EXPLORE.md — cf-267 chore: document reconciler spawn mechanics

Scout grounding for card AD-267 (WeKan zifL8BNZQ9f5vKaBe). Read-only pass; every fact below was read on disk in this worktree (branch `cf-267-chore-document-reconciler-spawn-mechanics`, 2026-12-14).

**The edit-surface law that frames everything:** `.rulesync/**` is the single source of truth; `.opencode/agents/`, `.opencode/commands/`, `.opencode/skills/` and root `AGENTS.md` are rulesync OUTPUT — never hand-edit them. `rulesync.jsonc` (root) declares `targets: ["opencode"]`, `features: ["rules","subagents","commands","skills"]`, `delete: true`; `rulesync generate` regenerates all four generated surfaces from the sources named below. AGENTS.md hard rule: commit sources AND generated files together (`rulesync generate --check` verifies currency). Every edit surface in this file is therefore a `.rulesync/` path; the matching `.opencode/` mirror exists for each and is regenerated, not edited.

---

## Target 1 — `location:{"directory": …}` shape on POST /api/session

**Existing documentation: NONE.** Grep across `.rulesync/` for `parentDirectory`, `projectID`, `?directory=`, `"root"`, and the location shape found no text documenting the honored/ignored placements. This is new documentation, not an in-place fix.

Where the shape is *implied* today (the edit targets):

- **boards skill SOURCE**: `.rulesync/skills/boards/SKILL.md`, section `## Reconcile loop (agent-card-reconcile)` (heading at line 190), paragraph **"The spawn contract"** (line 210). Current text: *"…then create the coord session with `POST /api/session` carrying `agent` + `model` + `location` …"* — names the field `location` but never its shape. Edit surface: append the shape law here (only `location:{"directory": <absolute path>}` honors; `"directory"`/`"root"`/`"parentDirectory"`/`"projectID"`/`?directory=` silently ignored → 201 into the wrong default project; PATCH cannot move location).
- **agent file SOURCE**: `.rulesync/subagents/agent-card-reconcile.md`, section `## Spawn roster and engine verbs` (line 152). Line 154: *"The sessions you CREATE … every one TOP-LEVEL through the session-creation API rows (`opencode api post /api/session*`)"* — no body shape. Line 143 bullet also names the session API for spawns. Edit surface: one clause on the roster bullet (or a sibling bullet) citing the boards spawn contract; per the repo's single-authority habit the full law belongs in boards, the agent file cites it (line 168 already says the Reconcile mechanics are single-authored in the boards skill).
- Read-side precedent (no edit needed, cited for consistency): `.rulesync/skills/pipeline-role-fuser/SKILL.md` line 38 reads `location.directory` off a session record — confirms `location.directory` is the read shape too.

## Target 2 — prompt endpoint flat-text shape + size ceiling

**Existing documentation: PARTIAL.**

- The HANDOFF-file escape route IS documented: `.rulesync/skills/boards/SKILL.md`, subsection `### Long-form handoff content (HANDOFF files)` (line 266, inside the Reconcile loop section) — Route (line 268: content too long for card/brief → `HANDOFF*.md` in the ticket folder on the scoped edit grant), Fallback (line 270), Provenance (line 272). The matching grant row is `agent-card-reconcile.md` lines 109–118 (`edit .agents/plans/**/HANDOFF*.md`) and is described in `agents-sync/references/permissions.md` line 30. Edit surface: the size-ceiling fact (flat `{"text": …}` bodies beyond ~1.2–3 KB fail opaquely with "Expected a valid JSON body" from caller-side argument truncation; ~1.2 KB payload per shell command; HANDOFF route is the working escape for long briefs) belongs in this subsection — it currently frames HANDOFF purely as card/brief-length relief, not as the prompt-body ceiling escape.
- The flat `{"text": …}` shape appears once in practice: `.rulesync/skills/pipeline-role-fuser/SKILL.md` line 38 — `opencode api post /api/session/<sessionID>/prompt --data '{"text": "..."}'`. No failure-mode or ceiling text anywhere (grep for `Expected a valid JSON`, `1.2 KB`, `truncation` in `.rulesync/`: no hits). New text, no duplicate risk.
- boards line 243 (Run-state → delivery table) uses `POST /api/session/:id/prompt` with `synthetic: true` / `delivery: "queue"` — the same endpoint, different fields; the ceiling note should not contradict it.

## Target 3 — shell grants are literal-prefix matches (already documented — confirm only)

Documented in TWO places, both sources:

- `.rulesync/skills/boards/SKILL.md` line 216, paragraph **"Session-API shell spellings (a grant fact, not a style choice)"**: *"Never quote an `opencode api <verb> /api/…` path … a path wrapped in quotes matches no allow row and falls through to that role's `shell *` deny row … The one sanctioned quoting is a query string."*
- `.rulesync/subagents/agent-card-reconcile.md` line 146: *"Never quote the path in an `opencode api` call … Your session grants are literal-prefix rows …"*

Note: the card's framing is "a leading token before `opencode api ...` falls through to deny" — the existing texts cover the QUOTED-PATH miss; the leading-token (e.g. `cd … && opencode api …`) variant is the same literal-prefix law but is not spelled out verbatim. Existing note is present and covers the core; per the card ("propose nothing new unless the note is missing") the note is NOT missing — no edit required unless the plan wants the leading-token spelling added to line 216.

## Target 4 — `route:flash-local` citation vs served catalog

Grep `flash-local` across `.rulesync/` — 4 hits in 3 files; the citation and the retirement table CONTRADICT each other today:

- **Cited as LIVE (the drift to reconcile):**
  - `.rulesync/skills/boards/SKILL.md` line 400–402, section `## Card-driven kickoff — replaces pipeline-kickoff Q1–Q2 for board runs` (heading line 382), models bullet: *"`Qwen Flash` + `Local` checked together → `route:flash-local` (the served quality lane; other quants only on explicit request, per `pipeline-models`)"*.
  - `.rulesync/skills/pipeline-kickoff/SKILL.md` line 26 (Kickoff picker mapping bullets): *"Flash+Local → `route:flash-local` (combination rule — there is no plain-flash local route)"* — same line also cites `route:dense-local` (line 26), which the retirement table also lists as retired (line 111).
- **Recorded as RETIRED (the authority):** `.rulesync/skills/pipeline-models/SKILL.md`, retired-alias table (lines 105–123): line 110 — *"`route:flash-local` (retired 2026-12-13, D-P34) … the rewritten combination bullet in Kickoff picker mapping routes it directly"*; line 111 retires `route:dense-local` likewise. The live authority is the Kickoff picker mapping combination rule at line 214: *"`Qwen Flash` + `Local` checked together → … `gpu-ai/qwen3.8-flash-next-radiance-long-context` (dated 2026-12-13, D-P34: the `route:flash-local` alias retired — the combination IS that lane, so the bullet routes it directly)"*, with the 2026-12-14 cf-205 C15/D-P47 rider moving the alternates' prefix to `gpu-llama/`. The live grammar is the 70-row `route:<role>[-variant]` alias table (section `## Alias table` line 19; grammar section line 130; C15 note line 138: route:* aliases launchable at the ai-router front since 2026-12-14).
- Edit surface: boards SKILL.md line 401 and pipeline-kickoff SKILL.md line 26 must stop citing the retired alias and point at the pipeline-models combination rule (cite-never-restate is already the stated law in both files — the citations simply went stale). `pipeline-models` itself needs no change; it already records the retirement and the live rule. This is a text-alignment edit, not a doctrine re-adjudication (per the card's note).

## Generated mirrors (regenerate, never edit)

- `.opencode/skills/boards/`, `.opencode/skills/pipeline-models/`, `.opencode/skills/pipeline-kickoff/`, `.opencode/agents/agent-card-reconcile.md` — all exist as rulesync output; `rulesync generate` + `rulesync generate --check` is the validation pair. Root `AGENTS.md` regenerates from `.rulesync/rules/` (only relevant if the plan touches the rules source — none of the four items does).

## Operational notes check

`.agents/notes/` (17 files) — no note covers the session API / spawn mechanics / prompt shape (only unrelated infra notes; the cf-205 design note is urgency-tier doctrine, not spawn mechanics). `.rulesync/rules/` holds only `00-comments-and-slop.md` and `overview.md` (the AGENTS.md source). The "operational notes" the card names have no separate home — the boards skill's Reconcile section IS the operational-note home for spawn mechanics.

---

RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-cf-267-chore-document-reconciler-spawn-mechanics/EXPLORE.md]
commands_run: [grep flash-local .rulesync => pass, grep location/prompt-shape patterns .rulesync => pass (no existing docs for items 1–2), grep .agents/notes => pass (no spawn-mechanics note), ls .rulesync + rulesync.jsonc => pass]
deviations: none
friction: none
open_questions: pipeline-kickoff line 26 cites `route:dense-local` (retired per pipeline-models line 111) beside the stale `route:flash-local` citation — the plan should fix both in the same edit (no research needed; grounding-only).
next_suggested: agent-plan writes the plan: edits to .rulesync/skills/boards/SKILL.md (spawn contract + Long-form handoff subsection), .rulesync/subagents/agent-card-reconcile.md (roster bullet cite), .rulesync/skills/pipeline-kickoff/SKILL.md line 26 citation fix, then `rulesync generate` + `--check`.