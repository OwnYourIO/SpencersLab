# EXPLORE — AD-273 coord question triage (QUESTIONS.md ledger + PR record)

Scout output for card AD-273 (WeKan AI-Dev, card D5u2jNXmuRAPAWhs2). Read-only
grounding of the surfaces a "self-triage questions before asking the user"
change touches. Every fact below carries its evidence (path + line). Repo
root: `/home/coder/SpencersLab` worktree
`.agents/worktrees/ad-273-feat-coord-question-triage`.

## 0. Repo machinery shape (the one thing every edit obeys)

- `.rulesync/` is the single source of truth; `.opencode/agents/`,
  `.opencode/commands/`, `.opencode/skills/` and `AGENTS.md` are GENERATED
  surfaces — never hand-edited. Evidence: AGENTS.md Hard rules ("Never
  hand-edit generated surfaces"); `rulesync.jsonc` (features: `rules`,
  `subagents`, `commands`, `skills`; target `opencode`; `delete: true`;
  `gitignoreTargetsOnly: true`).
- Regeneration: `rulesync generate` (then commit sources + generated
  together). CI pins the check: `.forgejo/workflows/rulesync.yaml:58` runs
  `npx --yes rulesync@37.0.0 generate --check`.
- Generated files are REAL FILES (not symlinks) and are tracked; the
  generated `.opencode/skills/pipeline-*/SKILL.md` differ from their
  `.rulesync/skills/` sources only by rulesync's frontmatter transform
  (description folded to `>-`, key reordering, `metadata.opencode/autoinvoke`
  quote style) — measured with `diff` on `pipeline-role-coord/SKILL.md` and
  `agent-board-coord-pr.md`. `.agents/agents/` is a symlink into
  `.opencode/agents/` (verified: `.agents/agents/agent-board-coord-pr.md`
  resolves; AGENTS.md "Where things live").
- Twin law: the coord family's `-local`↔`-pr` pairs share every permission
  row except the sanctioned `-pr` delta; a shared-row change must land on
  both halves in ONE commit. Evidence: `pipeline-role-coord/SKILL.md:67`
  ("Any change to a shared row must land on both halves of the pair in the
  same commit — the surface suites pin the pair delta, and a one-sided edit
  drifts silently"); pairs pinned by `tests/agent-perms/surface.sh` (A1..A24,
  pair arms A5/A17/A18/A19). Both pair sources:
  `.rulesync/subagents/agent-board-coord-{local,pr}.md`.

## 1. The coordinator's question-handling contract — current passages the card would modify

### 1a. `.rulesync/skills/pipeline-role-coord/SKILL.md` (generated mirror: `.opencode/skills/pipeline-role-coord/SKILL.md`)

- **Step-1 intake QUESTION LEDGER** (line 17) — the ledger the card's
  QUESTIONS.md generalizes; today the ledger rides the agent-plan launch and
  the plan's `## Open questions`:
  > "Whatever is missing or ambiguous enough to change the plan goes on the
  > run's QUESTION LEDGER instead of stopping the run: for each gap, a
  > `<PLACEHOLDER: …>` value, the question, the best guess you are proceeding
  > on, and its impact. Hand that ledger to `agent-plan` in the launch
  > message — it becomes the plan's `## Open questions` section — and
  > continue; the user answers the whole list once, as the consolidated input
  > list at plan approval (`pipeline-role-plan` step 9), not question by
  > question."
  The card's new triage ORDER (research → placeholder → reversibility →
  planner judgement → only major arch/security bubbles) would slot into /
  restructure this paragraph, and QUESTIONS.md becomes the durable home of
  that ledger (today it has none — see §3).
- **Hard rule "question is never a waiting mechanism"** (line 72):
  > "A `question` is never a waiting mechanism. Outside the sanctioned stops
  > — the plan-approval gate, a checked Human in the Loop stop, and the
  > stops your lane's run-shape defines — you do not suspend the run on an
  > answer: you record the question with the best guess you are taking,
  > surface it through the lane's non-blocking channel, and keep moving.
  > Those channels are the batched plan round; on a `-pr` run whose PR is
  > open, the PR's two check-box blocks, continuing on your own selection
  > (`pipeline-push-pr` owns the blocks and the transport — cite, never
  > restate); on board runs, the card comment beside the record of the ask.
  > The 15-minute Awaiting Answers breach is the reconciler's backstop…
  > Dated (2026-12-14, cf-259 Q13): a board card's `Interactive` field picks
  > which of those channels carries the ask (`boards` owns the three modes)…"
  Card item (5) — "do not ask whether the plan is approved unless that HITL
  Lifecycle stage is checked" — modifies the sanctioned-stops enumeration in
  this rule and in step 2's plan-approval gate (line 18: "`agent-plan`
  presents the plan to the user for approval; continue only once
  `STATE.json` shows `plan_status: "approved"`. Never approve on the user's
  behalf.").
- **Step 9 report routing** (line 30): on a `-pr` run with an open PR,
  leftover questions + friction "land as the PR's two checklist blocks,
  `## Open questions` and `## Friction`… (`pipeline-push-pr`'s PR end state
  owns the body and the transport — cite, never restate)". The
  QUESTIONS.md→PR transport instruction rides here (cite) plus its authority
  in `pipeline-push-pr` (§4).
- **Hard rule write-scope** (line 75): "Write only the feature folder's
  `STATE.json`, `DECISIONS.md` and `FRICTION.md`." — a coord-written
  QUESTIONS.md needs this row widened (and its generated mirror + the
  agent frontmatter description strings that say "writes only STATE.json,
  DECISIONS.md and FRICTION.md" — see §2/§6).
- Hard rule launch roster (line 73) names `agent-research`/`agent-explore`
  as launchable — the card's triage step (1) (kick off research/explore
  instead of asking) launches inside this existing grant; no permission
  change needed for that leg.

### 1b. `.rulesync/skills/pipeline-gates/SKILL.md` (mirror: `.opencode/skills/pipeline-gates/SKILL.md`)

- Line 15 — the BLOCKED/NEEDS_INFO handling the triage order would gate:
  > "`BLOCKED` or `NEEDS_INFO` from any agent: record it, ask the user if
  > the question needs them, otherwise answer from the plan file/DECISIONS.md
  > and relaunch. Never guess at product decisions."
- Line 14 — retry-cap question (a sanctioned ask the triage must NOT swallow):
  > "Retry cap: 3 dev rounds or 3 review rounds per chunk, then set the chunk
  > to `blocked` and ask the user with options…"
- Line 16 — the `validation_at_fault` silent-route rule (already the
  template for "self-triage instead of asking"; card item (4)'s "hand to the
  planner for judgement" would extend the same shape to unclear questions).

### 1c. `.rulesync/skills/boards/SKILL.md` (mirror: `.opencode/skills/boards/SKILL.md`)

- **Batched question protocol** section (lines 721–736). Current lead law
  (line 723): "Until the plan is finalized, no one in this flow calls the
  `question` tool on the user" with the two sanctioned exceptions (a)
  Provider-filtering kickoff ask, (b) PROPOSE intake round (line 725), and
  the accumulation law (lines 729–732):
  > "The board-coord session AND every agent it launches for research/planning
  > work MUST NOT ask the user questions. / Every question is recorded in the
  > plan file's **Open questions** section — the question, the best-guess
  > answer taken, and its impact — and work continues on the best guess. /
  > … asks the user the ENTIRE built-up list in ONE `question` call…"
  Card item (4) ("still unclear → hand to the planner for judgement") sits
  on this accumulation law; item (1) (research first) is already partially
  here via the research loops — the triage ORDER is the new content.
- **`interactive` dropdown bullet** (lines 461–475): QUESTION-handling mode
  authority — `Real Time` / `Async` / `None` — cites "a `question` is never
  a waiting mechanism" and STATE.json `kickoff.interactive`. The card's
  triage must not contradict the mode authority; interaction between the two
  is a design call for plan, not a fact to guess here.
- **Sanctioned stop paragraph** (line 727) + Awaiting Answers breach text
  (line 268): the two frozen stop-text spellings, byte-equal in both homes
  (`boards` + `pipeline-push-pr` line 181/185). Any QUESTIONS.md wording
  stays OUT of these frozen strings.
- Launch prompt to agent-plan (lines 738–745): the no-questions rule quoted
  verbatim into the planner launch — "Record every question you would ask —
  question, the best-guess answer you take, and its impact — in the plan's
  Open questions section" — the planner-judgement hand (item 4) rides this
  prompt.

### 1d. `.rulesync/skills/pipeline-kickoff/SKILL.md` (mirror: `.opencode/skills/pipeline-kickoff/SKILL.md`)

- Lines 14–29: the live kickoff questions (slug pick, models multi-select).
  Board runs REPLACE these with card answers (boards skill line 394: "this
  section REPLACES the live `pipeline-kickoff` questions… the override lives
  here, not in their files (D1)"). The card's item (5) does not touch the
  kickoff questions themselves — no edit expected here unless the triage
  order wants the kickoff asks exempted by name.

## 2. Generated mirrors + agent source

- Mirrors exist for every touched skill: `.opencode/skills/{pipeline-role-coord,pipeline-gates,pipeline-kickoff,pipeline-push-pr,boards}/SKILL.md`
  (verified by `ls .opencode/skills | grep pipeline` and diff of the
  frontmatter transform).
- `.opencode/agents/agent-board-coord-pr.md` is the generated mirror of
  `.rulesync/subagents/agent-board-coord-pr.md` (diff shows only the
  frontmatter transform + body reflow).
- Regeneration command surface: `rulesync generate` locally (binary is
  npx-resolvable; CI pins `rulesync@37.0.0`,
  `.forgejo/workflows/rulesync.yaml:58`); `rulesync generate --check` must
  pass before done (AGENTS.md: "Commit sources and generated files
  together").

## 3. QUESTIONS.md angle — nothing exists today

- `grep -rn "QUESTIONS.md"` over the whole repo (md/ts/json/jsonc/py/sh,
  excluding worktrees): ZERO hits. No machinery reads or writes a
  QUESTIONS.md — this is a new ledger, and the plan owns its format.
- Template folder `.agents/plans/templates/` contains exactly:
  `DECISIONS.md`, `FRICTION.md`, `PLAN.md`, `STATE.json`, `chunks/` (ls
  verified; AGENTS.md "Where things live" agrees; `PLAN.md` template line 3
  also references `CARD.yaml` as board-only). A QUESTIONS.md template, if
  the plan adds one, joins this set — note `tests/agent-board-coord/gate.sh`
  t14 pins a ticket Files-in-scope path whitelist that already admits
  `.agents/plans/templates/PLAN.md` and `.agents/plans/templates/STATE.json`
  by exact path (lines 1219–1220); a NEW template file would need its own
  scope-admit in whatever suite guards that ticket — historical, but the
  pattern warns that template-folder paths are pinned surfaces.
- `STATE.json` template shape (`.agents/plans/templates/STATE.json`, 30
  lines): `feature, plan_status, coord_session, test_session, current_wave,
  updated_at, kickoff{session_model, resolved_models{route,plan,code,context}},
  chunks{C01{status,wave,depends_on,dev_rounds,review_rounds,last_verdict,handoffs[]}},
  blocked[], deferred[]`. `kickoff.interactive` (boards line 475) and
  `kickoff.priority`, `kickoff.claim`, `kickoff.origin_dir` etc. are
  coord-written at runtime, not in the template.
- FRICTION.md as the close analogue for a per-ticket append-only ledger:
  template (`.agents/plans/templates/FRICTION.md`, 7 lines) — "Append-only.
  Never delete entries — re-status them: open → fixed… or ignored"; one line
  shape `- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> ·
  resolution: <…> · open`; written ONLY by coord (`pipeline-conventions`
  plan-folder bullet: "only coord appends"; `pipeline-role-coord` step 6:
  "append every reported `friction:` item (plus your own) to the feature
  folder's `FRICTION.md` with the resolution used"). QUESTIONS.md would
  mirror this discipline (coord-only writer, append-only, everyone reads at
  run start) — and the `pipeline-conventions` plan-folder bullet list + the
  "Files are the bus" read order (positions 1–8) would need a QUESTIONS.md
  slot if later agents must read it.
- `PLAN.md` template `## Open questions` section (lines 29–35) is today's
  question ledger FORMAT (`**Q<n> (<source>).** <question> —
  recommended/best-guess taken: <answer> — impact: <one line>`) — the card
  adds "possible answers" and "which it picked" columns; this is the natural
  entry shape to reuse.

## 4. PR angle — how the -pr lane builds the PR body

- Authority: `.rulesync/skills/pipeline-push-pr/SKILL.md` "PR end state"
  (lines 155–173). Envelope: ticket folder's `PR-body.json`,
  `{"head","base":"main","title","body"}`, posted by the Route-2 single-call
  curl (lines 44–58; `PR-body.md` is the human-readable sibling — "authored
  by the ticket's docs lane… in the ticket folder", line 130).
- The two end-state checklist blocks (lines 161–169), quoted:
  ```markdown
  ## Open questions
  - [ ] <the question> — options: <a | b | c> — taken: <the run's choice or best guess> — why: <one line>

  ## Friction
  - [ ] <one-line summary of the FRICTION.md item> — resolution used: <one line>
  ```
  "The body is the ticket folder's `PR-body.json`, and it ENDS with two
  checklist blocks… Each box is self-contained… A box the run later resolves
  gets its body-PATCH re-post with the box ticked" (lines 161–171).
- Card-link footer on every card-driven PR body (lines 70–74):
  `wekan-card: AD-<cardNumber> · <slug> · card=<_id> · <url>`.
- Question timeout self-select (lines 175–185): the SECOND sanctioned
  spelling posts the question/options/choice as a PR comment and "mirrors it
  into the PR body's `## Open questions` block with that box ticked, on the
  body-PATCH leg" — QUESTIONS.md entries already answered by timeout would
  land here.
- **Transport-instruction home**: the QUESTIONS.md → PR-body instruction
  belongs in `pipeline-push-pr`'s PR end state section (it owns "the body and
  the transport" per `pipeline-role-coord` step 9's cite) with step 9
  (line 30) keeping its cite-only shape; the boards skill and the coord
  agents cite, never restate.

## 5. Tests pinning these surfaces

- `tests/pipeline-gates/validation-fix.sh` — pins the exact wording of
  `pipeline-role-coord` + `pipeline-gates` + `pipeline-role-review` sources
  AND their generated mirrors, plus agents-sync references and AGENTS.md,
  and "proves source and generated surfaces never diverge". Its header
  names the legit questions the rewrite must NOT touch (retry cap,
  BLOCKED/NEEDS_INFO generic ask, deviation/replan ask, kickoff and
  friction-round questions) — a triage rewrite that swallows those needles
  goes red.
- `tests/pipeline-push-pr/surface.sh` — pins the push-pr skill's contracts
  incl. mirror integrity (P5) and regen (P6); the PR end state / timeout
  sections are pinned by cf-251 lineage.
- `tests/agent-board-coord/rulesync-surface.sh` — pins boards-skill prose,
  agent body deltas, permissions rows (c8 scope union; re-pin history shows
  every prose change lands with a matching test re-pin).
- `tests/agent-board-coord/gate.sh` + `tests/agent-board-coord/agents-md.sh`
  — pin AGENTS.md content and the ticket Files-in-scope whitelist (see §3
  template-pin warning).
- `tests/agent-perms/surface.sh` — twin-pair permission-row deltas
  (A5/A17/A18/A19): the write-scope widening in §1a's Hard-rule bullet lives
  in agent frontmatter? — NO: it lives in the SKILL prose; the frontmatter
  description strings ("writes only STATE.json, DECISIONS.md and FRICTION.md"
  in the agent `description:` fields) are pinned surfaces that a
  write-scope change must carry through BOTH pair halves.
- `tests/coord-inwork/surface.sh:111` pins `templates/PLAN.md`'s
  `## Open questions` section shape (DECISIONS D7) — the format reuse in §3
  collides with this pin if the entry shape changes.
- CI: `.forgejo/workflows/rulesync.yaml` runs `rulesync generate --check`
  (pinned `rulesync@37.0.0`); `.forgejo/workflows/aislop.yaml` runs
  `aislop ci --changes` on PRs. Any touched skill prose must also clear the
  aislop score floor (AGENTS.md quality-gate rules; comment-slop skill
  applies).

## 6. The coord agent source — `.rulesync/subagents/agent-board-coord-pr.md`

- It DELEGATES by citation but RESTATES a condensed form: MUST-load list at
  lines 511–522 (`/pipeline-conventions`, `/pipeline-kickoff`,
  `/pipeline-models`, `/pipeline-gates`, `/pipeline-role-coord`,
  `/pipeline-push-pr`, `/boards`), and a board-flow section (line 547:
  "The board flow lives entirely in the `boards` skill; this section only
  points at its sections… never restate them") whose **Batched question
  protocol** paragraph (line 559) DOES restate the no-questions-until-plan-
  round rule and the frozen cancelled-Form stop text verbatim:
  > "**Batched question protocol**: REPLACES per-question escalation during
  > the planning phase — no user questions until the plan question round…
  > The cancelled-Form stop: a `question` call returning cancelled with the
  > message 'card-runner: question unanswered >15 min; …' is the sanctioned
  > stop…"
  So a triage-order change that alters the accumulation law must check BOTH
  this restatement (line 559) and the skill's Batched section for drift —
  the file's own cite-law ("never restate") is already bent here, and the
  surface suites pin this body text.
- Frontmatter `description:` (line 4) says "writes only STATE.json,
  DECISIONS.md and FRICTION.md" — the QUESTIONS.md write-scope change must
  update this description in BOTH pair sources (`-local` and `-pr`) in one
  commit (twin law, §0).
- `action: question` permission row exists at line 47 (question stays
  allowed — AGENTS.md hard rule; the triage moves WHEN, never WHETHER).

## 7. Gotchas

1. **Generated files tracked; edit sources only.** Every `.rulesync/` edit
   needs `rulesync generate` + commit-together; `generate --check` is CI.
2. **Twin law**: `agent-board-coord-local.md` + `agent-board-coord-pr.md`
   (and `agent-coord-local/pr`) move shared rows in ONE commit; the
   description string and any shared prose delta are shared rows.
3. **Frozen stop-text strings**: the two "card-runner: question unanswered
   >15 min…" spellings are byte-equal in `boards` (line 268),
   `pipeline-push-pr` (181/185) and the agent body (line 559) — do not
   paraphrase; two spellings only, never a third (line 185's law).
4. **Cite-don't-restate discipline**: the repo's prose tests pin exact
   needles; a new home for a rule means the old homes become cites. Adding
   the triage order in one authority (likely `pipeline-role-coord` step 1 +
   gates) and citing it elsewhere is the drift-safe shape.
5. **QUESTIONS.md is greenfield** — no template, no read-order slot, no
   bus mention; `pipeline-conventions`' plan-folder list and "Files are the
   bus" read order are the surfaces that would name it for all roles.
6. **Interactive-mode interaction**: cf-259's `Interactive` dropdown already
   governs question CHANNELS (Real Time/Async/None); the triage order
   governs WHETHER to ask. The plan must state their precedence explicitly
   or the two contracts will contradict at the batched round.
7. **aislop gate**: touched prose must clear `aislop ci --changes`;
   comment-slop rules apply to any docstring/comment edits (not really in
   scope for skill markdown, but the floor still runs).
8. **HITL stage naming**: card item (5) says "HITL Lifecycle stage checked"
   — the Stage map's row name is `Human in the Loop` (boards Stage map;
   `pipeline-role-coord` line 72 says "a checked Human in the Loop stop");
   use the map's literal row name in any new prose.

## Unknowns (recorded, not asked)

- Whether the plan wants QUESTIONS.md as a NEW template file in
  `.agents/plans/templates/` (then the gate.sh-style scope pins matter) or
  coord-minted ad hoc per ticket folder — both are viable; plan's call.
- Exact interaction ruling between the triage order and the `Interactive`
  dropdown modes — design decision, flagged as gotcha 6.