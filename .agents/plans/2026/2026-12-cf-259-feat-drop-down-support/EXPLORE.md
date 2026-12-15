# EXPLORE.md — cf-259 "Drop Down Support" (card AD-259, `_id` Me5zrCGQdWZ29nWCk, board AI-Dev)

Scout summary for the Exploration stage. Everything below was grounded by repo
reads and READ-ONLY live probes (dev-boards `list_boards` / `list_custom_fields` /
`get_card_details` + a catalog search of the deployed tool surface) on 2026-12-14,
in the worktree `/home/coder/SpencersLab/.agents/worktrees/cf-259-feat-drop-down-support`
(branch `cf-259-feat-drop-down-support`).

---

## 1. `scripts/provision-board.py` spec shape + where the schema-2 snapshot lives

**Engine**: `scripts/provision-board.py` (443 lines). Offline diff engine — a board
snapshot in (`--fixture <snapshot.json>`), an ordered idempotent action list out;
printing the plan IS the dry run; the engine NEVER applies (no network module, no
credential argument — module docstring L1–36).

- Snapshot schemas: `wekan-board-snapshot/1` and `/2` (`SNAPSHOT_SCHEMA` L71,
  `SNAPSHOT_SCHEMA_V2` L72). Schema-2 = schema-1 + a top-level `checklist_extras`
  map (checklist name → `{items, checked}`), gated at `load_snapshot` L186–205.
- Action vocabulary the engine can emit today (`plan_actions` L327–385,
  `render_text` L388–404): `create_list`, `create_label`, `create_rule`, and
  `update_createcard_checklists` (a HUMAN-EXECUTED runbook action naming
  `RULES_ARTIFACT = "charts/wekan/rules/board-rules-v12.99-research-rounds.json"`,
  L168). **There is NO custom-field vocabulary at all** — no field ensure, no
  dropdown type, no `custom_fields` key in either snapshot schema. Fixture keys
  observed: `board, checklist_extras, collected_at, labels, lists, provenance,
  rules, schema, swimlanes` (`tests/wekan-board-provision/fixtures/ai-dev-schema2-matching.json`).
  Adding the five dropdown fields therefore means NEW schema support (a
  `custom_fields` capture + a spec constant + new actions) in the engine, not just
  a spec-list edit.
- Spec constants: `PROVIDER_LABELS = (("Provider: API","purple"),("Provider:
  Local","yellow"))` L64, `PARALLEL_LABEL` L68, `BUCKET_PREFIX`/`BUCKET_COLOR`
  L65–67, `CHECKLIST_SPEC` L115–156 with `Model(s)` =
  `["Qwen Large","Qwen Dense","Qwen Flash","Local (gpu-ai)"]` L150–153,
  `LIFECYCLE_ITEMS` (12) L96–109, `HITL_ITEMS` = Lifecycle minus kickoff L110.
  Checklist drift diff: `checklist_extras_drift` L286–308.
- **Snapshot/skill location**: the wekan-board-provision SKILL is
  `skills/wekan-board-provision/SKILL.md` (hand-managed, NOT rulesync-generated).
  The schema-2 SNAPSHOTS (fixtures) live in `tests/wekan-board-provision/fixtures/`:
  `ai-dev-schema2-matching.json`, `ai-dev-schema2-drift.json`,
  `ai-dev-schema2-labelcase.json`, `ai-dev-schema2-no-parallel-label.json`, plus
  `ai-dev-full-provisioned.json`, `ai-dev-live-2026-10-31.json`,
  `ai-dev-awaiting-answers-provisioned.json`, `ai-dev-no-awaiting-answers.json`,
  `ai-dev-no-inbox.json`, `board-backfill-sample.json`. Capture procedure:
  SKILL.md step 1 (L92–111) — read-only via dev-boards `list_boards` →
  `get_board` → `list_swimlanes` → `list_lists` → `list_rules`, schema-2 extras
  from `get_rule` (checklist extras are write-restricted to the UI/import path,
  never REST).
- Companion engine: `scripts/board-checklist-backfill.py` (additive-only
  expansion of LIVE cards' checklists to the shipped generation; input schema
  `wekan-board-export/1`; apply leg owner-run per
  `skills/wekan-board-provision/references/checklist-backfill-runbook.md`).
- Rules artifact (createCard extras, v12.99 generation):
  `charts/wekan/rules/board-rules-v12.99-research-rounds.json` — verified:
  Model(s) `checklistItems` = `"Qwen Large,Qwen Dense,Qwen Flash,Local (gpu-ai)"`
  (4 items, no Swift); sibling `board-rules-v12.99-kickoff-merge.json` is applied
  history. `charts/wekan/rules/README.md` sits beside them.
- Apply-leg constraint (SKILL.md L124–173): probe `tools/list` first — deployed
  build lags repo source; `create_list`/`create_label` were NOT on the deployed
  `:v87` pin at cf-96 time (ledger card L4 tracks the bump); checklist extras
  apply is HUMAN-EXECUTED (WeKan UI → Rules → Import JSON, backup first,
  append-only). The one sanctioned agent-executed write leg is the
  `/wekan-board-provision` additive apply the owner directs.

## 2. dev-boards MCP custom-field surface (dropdown support)

Live-catalog evidence (Code-Mode `search` over `dev-boards`, 2026-12-14) — the
deployed server DOES register:

- `create_custom_field(board_id, name, type, settings?, show_on_card?=true,
  automatically_on_card?=false, show_label_on_minicard?=false,
  show_sum_at_top_of_list?=false)` → `{id}`. `type` ∈
  text/number/date/**dropdown**/checkbox/currency/stringtemplate; `settings` must
  be a JSON object — `{"dropdownItems": [...]}` for dropdowns (contract:
  `skills/wekan-mcp/references/call-shapes.md` L89). Server-side: create IGNORES
  the always-on-card flag and does NOT backfill existing cards —
  `automatically_on_card=true` covers future cards; `set_card_custom_field`
  attaches existing ones.
- `set_card_custom_field(board_id, card_id, custom_field_id, value)` →
  `{card_id, custom_field_id, value, attached}` — upsert, attaches-if-missing;
  **`value` is stored VERBATIM; for dropdown the stored value is the OPTION ID**
  (call-shapes L90). Number/checkbox coercion is not expressible through the typed
  schema (raw REST via the wekan-api skill). NOTE: the deployed signature types
  `value: string` — dropdown option-id semantics must be verified against
  `get_custom_field`'s `settings.dropdownItems` at implementation time.
- `list_custom_fields(board_id)` → `[{id, name, type}]` (name key is `name`, not
  `title`; live-probe 2026-10-27 stamp). `get_custom_field` →
  `{id, name, type, settings, show_on_card, automatically_on_card, always_on_card}`
  — dropdown options live in `settings.dropdownItems` (call-shapes L51–52).
- `update_card` covers title/description/dates ONLY — no label or custom-field
  parameters (call-shapes L78). Custom-field writes go through
  `set_card_custom_field` exclusively.
- No `delete_custom_field` / field-update tool exists on the surface (write-tool
  table L75–97 has none) — renaming or dropping a field later is raw-REST/owner
  territory. WeKan dropdown items carry their own ids; a field's options are
  fixed at creation through this surface.
- Doc home for all of the above: `skills/wekan-mcp/SKILL.md` (gotchas L140–175,
  Board context block schema) + `skills/wekan-mcp/references/call-shapes.md`
  (per-tool rows). The kickoff-vocabulary filter in `preload_board` names the
  five checklists incl. Model(s) (SKILL.md L67, call-shapes L56) — dropping
  Model(s) from the createCard rule does NOT need a preload change (the filter is
  checklist-title-based and tolerant), but the prose enumerations do.

## 3. Consumers of the Model(s) checklist and the Provider: labels

### Model(s) consumers (file → what it says)

- `.rulesync/skills/boards/SKILL.md` — the main consumer:
  - L16 Board facts: custom-field roster "exactly TWO board-level fields" + "the
    D12 carve-out: model choice still rides the Model(s) checklist" + "There is
    no `models` custom field (D12) — model routing rides the Model(s) checklist,
    never a field" (the new fields CONTRADICT this sentence directly).
  - L21 Board facts five-checklists bullet: Model(s) = the four options; blank is
    consumed without mutating the card.
  - L382–420 Card-driven kickoff: "models — the sole routing input is the checked
    Model(s) items (D12)"; blank → inherit; transition alias `Qwen 27b` →
    `Qwen Dense`; resolved tiers recorded in STATE.json `kickoff.models` +
    `kickoff.resolved_models` "never as a custom field".
  - L188 Provider filtering: "treat the Model(s) checklist as `Local`-checked"
    for Provider: Local cards.
  - L210 Reconcile spawn contract: "Resolve the card's Model(s) checklist to the
    tiers through `pipeline-models`".
  - L567 Card lifecycle pickup comment: "the resolved model tiers (from the
    Model(s) checklist)".
  - L630–633 Post-plan write-back step 4: `delete_checklist_item` for EVERY
    unchecked item of the five checklists; "the checked Model(s) options ARE the
    routing record (D12)".
  - L682 agent-plan launch brief: "for each of Services / Type / Model(s) /
    Lifecycle / Human in the Loop the CHECKED items".
  - L3 (frontmatter description): "model choice still rides the Model(s)
    checklist".
- `.rulesync/skills/pipeline-models/SKILL.md` — L128 "blank Model(s) means
  **inherit**"; L195–196 launch rules (blank → no `model`; explicit check →
  resolve alias); L204–217 Kickoff picker mapping over the four options; L21
  grammar preamble. The alias TABLE itself (L25–97, 70 rows) is checklist-agnostic
  — it is addressed by role names, so the fields shift the DRIVER, not the table.
- `.rulesync/skills/pipeline-kickoff/SKILL.md` — L18–26 the live kickoff model
  question (`Qwen Large/Dense/Flash` openrouter picker rows + `Local (gpu-ai)`
  row). This is the NON-board live path; board runs override it (boards L384).
- `.rulesync/rules/overview.md` (AGENTS.md source) — L325, L334–335 ("the
  Model(s) checklist alone routes models"), L401 (reconciler sets "model tiers
  from the Model(s) checklist").
- `.rulesync/subagents/agent-board-coord-local.md` L519 / `agent-board-coord-pr.md`
  L551 — card-driven-kickoff override pointers (cite the boards skill; the twin
  files differ, 533 vs 565 lines — shared rows move in ONE commit per the twin
  law).
- `skills/wekan-board-provision/SKILL.md` — L59–80 (checklist-extras spec: "Model(s)
  (4, arriving unchecked)"; retired-item-name drift law), L3 frontmatter.
- `skills/wekan-mcp/SKILL.md` L67 + `references/call-shapes.md` L56 —
  `preload_board` kickoff-vocabulary filter names Model(s).
- `scripts/provision-board.py` — `CHECKLIST_SPEC["Model(s)"]` L150–153.
- `charts/wekan/rules/board-rules-v12.99-research-rounds.json` — Model(s)
  `checklistItems`.
- Tests pinning the prose: `tests/wekan-board-provision/surface.sh` t9 (L468–535:
  the provision skill must state the FOUR Model(s) options, a FIFTH-item copy
  FAILS the pin); `tests/cf178-checklist-law/surface.sh`;
  `tests/cf178-vocabulary/surface.sh`; `tests/agent-board-coord/rulesync-surface.sh`
  + `agents-md.sh`; `tests/pipeline-models/surface.sh` + `TEST_SPEC.md`.

### Provider: label consumers

- `.rulesync/skills/boards/SKILL.md` — L182–188 "Provider filtering" section (the
  single home: one scheduled walk both flavors; ask-on-unlabeled; routing once
  set); L162 (walk applies no provider filter; label routes models inside the
  run); L3 frontmatter; L643 follow-up label inheritance ("every other label
  (`Pipeline:`, `Provider:`, `Bucket:`) carries over").
- `.rulesync/rules/overview.md` L441 (AGENTS.md Agents section: "the card's
  `Provider:` label routes the model").
- `scripts/provision-board.py` — `PROVIDER_LABELS` L64 + ensure loop L371–373.
- `skills/wekan-board-provision/SKILL.md` L32 (Provider labels ensure) + L3.
- `tests/wekan-board-provision/surface.sh` L206–246 (the expected action set
  includes the two `create_label` Provider ensures).
- Live board: card AD-259 itself carries `Provider: Local`
  (`label_ids` → `{"PnhFKk": "Provider: Local"}`, plus `Bucket: Context`,
  `Pipeline: Context`).

## 4. Where "cf" in the slug derivation comes from

- The derivation prose: `.rulesync/skills/boards/SKILL.md` L462–476 (Card-driven
  kickoff **slug** bullet): "`cf-<cardNumber>-<type>-<desc>` … (`cardNumber`
  comes from `get_card`, the type from the checked Type item, the desc from the
  card title)". Same literal at L538 (research-only loop) and L600 (post-plan
  write-back). Also `.rulesync/rules/overview.md` L335 ("`cf-<card-number>-<type>-<desc>`
  slugs name the feature folder, worktree, branch and session alike").
- **`cf` is a hard-coded literal in prose, not derived.** `get_card` returns
  `card_number` as a bare integer (verified live: AD-259 → `card_number: 259`).
  The DISPLAY prefix comes from the board key: wekan-mcp Board context block
  schema (`skills/wekan-mcp/SKILL.md` L214–218): `card_number` renders
  `<boardKey>-<cardNumber>` from `get_board`'s `key` — "AI-Dev's key is `AD`, so
  card 123 reads `AD-123`". So the board's own prefix is `AD`; the slug's `cf-`
  is an independent literal (CuratedForest-lineage naming the agent files keep
  repo-agnostically — cf-143-style provenance) that never matched this board's
  key. No `cf-` literal lives in `scripts/` or `.opencode/plugin/card-runner/`
  (grep: only cf-<ticketNumber> history comments); the plugin carries no slug
  logic beyond the registry.
- Inconsistency evidence inside the boards skill itself: sibling dumps are named
  `CARD-AD-<cardNumber>.yaml` (L568, L585) — already using the board key — while
  the slug uses `cf-<cardNumber>`.
- The card's own Notes say the slug should be `ad-<this-number>-feat-drop-down-
  support` (lowercase per the slug convention); this run was pre-resolved by the
  owner as `cf-259-feat-drop-down-support` (launch brief) — the correction is
  ticket work, not a correction to this run.
- Gotcha: every surface names itself from the slug (folder, worktree, branch,
  session rename — boards L470–472), and the slug stack's parse rule keys on the
  bracketed text of the last non-empty line (L462–464, L166–176). A prefix change
  mid-stack is tolerated on read (mixed shapes frozen history) but changes what
  NEW runs derive.

## 5. Current parallelism support in the agent context

- **One-chunk-at-a-time law**: `.rulesync/skills/pipeline-role-coord/SKILL.md`
  step 4: "execution still runs them one at a time, never two agents writing at
  once, because you are the pipeline's sole committer" (waves group independent
  chunks for ORDER only). Step 5 runs dev → (review) → fix serially per chunk;
  max 3 fix rounds (step 5c).
- **Serial research with a label escape**: boards Stage map L37–40 — "one
  `agent-research` session per distinct research ask, serial unless the card
  carries the human-created `Research: Parallel` label" (the label is
  `PARALLEL_LABEL` in the provision engine, L68).
- **Concurrent COORD sessions are capped on the BOARD, not per-run**: boards
  Reconcile loop L196–206 — `Pipeline Control` card (Inbox) carries
  `pipeline_cap: <int>` (clamp 1–10, `PIPELINE_CAP_DEFAULT = 1`, owner chose 1)
  and the `Pipelines` checklist pickup filter; the reconciler's spawn budget is
  `cap − |running set|`. Ruling 14 rejected a cap constant in agent files; the
  bound lives on the board. **No per-card "max concurrent subagents for a
  coordinator" concept exists anywhere** — the closest analogues are the coord
  cap (runs, not subagents) and the serial chunk loop.
- Harness-level parallelism exists outside the agent context (`openchamber_workflow`
  runs at most 8 agents) — not a coord-subagent surface.
- The Single Session stage (boards L46) is the one-subagent run-shape opt-in.
- So the card's "look for current parallelism support and ADD this understanding
  if absent": it is absent for subagents; adding `Max sessions` needs a home in
  `pipeline-role-coord` (the loop law) + the boards Stage map/kickoff prose, and
  the sole-committer law (cf-106 OQ10: coordinator stays the sole chunk
  committer) is the constraint the field must not silently break.

## 6. LiteLLM / routing context (charts/litellm)

- Config home: `charts/litellm/values.yaml` (1813 lines; `templates/configmap-litellm.yaml`
  is a 28-line render). 70 `model_name: route:*` rows verified by grep count.
- Grammar (`.rulesync/skills/pipeline-models/SKILL.md` L130–159, authoritative):
  ten bases `coord, explore, research, plan, test, code, dev, review, deploy,
  debug` × variants `-low, -high, -urgent, -interactive, -hard, -easy` = 70 rows;
  NO `-normal` (base IS Normal); difficulty×urgency concatenation is a REJECTED
  class (D-P32/D-P34) — the two axes compose CLIENT-side (catalog `variants`
  `body.reasoning_effort`), never in an alias name.
- **`route:review-easy` EXISTS** (values.yaml L794; pipeline-models L82 — q435
  pack on the Swift-TP2 leg, `high`). **`route:review-chunk` does NOT exist
  anywhere** (grep: zero hits repo-wide). Chunk review today rides `route:review`
  (pipeline-models L76: "per-chunk `agent-review`") — the card's "may need to add
  review-chunk to litellm — use the review-easy model" means a NEW alias row
  (values.yaml + pipeline-models table + `charts/litellm/tests/` suite pins:
  `test_alias_surface.py`, `airouter_testlib.py`, TEST_SPEC.md census "70 rows =
  9 lane + 60 route:*" would move).
- Board Priority → tier mapping already exists as the Class-lane model table
  (pipeline-models L219–240): 1/2/3 → tiers 1–3 (top rung), unset/4–7 Normal,
  8–9 Low, 10+ background; polarity landmine documented (board lower-wins,
  radiance higher-wins).
- **OpenRouter**: NO openrouter row in `charts/litellm/values.yaml` (grep: zero),
  none in `.opencode/opencode.jsonc` providers (only `gpu-ai` + `gpu-llama`, L217+),
  none in `~/.config/opencode/opencode.json` (grep count 0). The `openrouter/qwen/…`
  trio exists ONLY as pipeline-kickoff picker rows (L18–20) and the pipeline-models
  `(hosted)` ceiling row (L97) — "explicit choice only, never a fallback" — riding
  OpenCode's built-in openrouter provider, NOT the litellm front. So "Large
  (Qwen4 Max — needs OpenRouter API connection)" is NEW connection work with no
  current referent in either config layer. Whether "Qwen4 Max" exists on
  OpenRouter under that name is unverified — needs research (open question below).
- Difficulty/Urgency "dynamic mapping" today = the composed `route:<role>-<tier>`
  rows + client-side effort variants; there is no dynamic/board-driven mapping
  layer — the board fields would become its driver, per the card.
- T1 context: the `gpu-ai` endpoint IS the ai-router front since 2026-12-14
  (cf-205 C15, D-P46) — alias launches resolve at discovery now.

## 7. Regeneration path + tests that pin the prose

- `rulesync.jsonc`: targets `["opencode"]`, features rules/subagents/commands/
  skills, outputRoots `.`; MCP/permissions/hooks features deliberately OFF.
- Generated surfaces carrying the affected prose: `AGENTS.md` (from
  `.rulesync/rules/overview.md` + `00-comments-and-slop.md`), `.opencode/skills/`
  (boards, pipeline-models, pipeline-kickoff, pipeline-role-coord, … — 25 entries,
  generated; `.agents/skills` symlinks in), `.opencode/agents/` (generated from
  `.rulesync/subagents/`; `.agents/agents` symlinks in), `.opencode/commands/`
  (pipeline-boards*.md carry the Model(s) intake line). `skills/wekan-board-provision/`,
  `skills/wekan-mcp/`, `scripts/provision-board.py` are HAND-managed (not
  rulesync output) — edit directly.
- Twin law: `agent-board-coord-local.md` ↔ `agent-board-coord-pr.md` shared rows
  move in ONE commit (533 vs 565 lines today); `agent-card-reconcile.md` cites
  the same boards sections.
- Pinning tests to update alongside any prose move (grep-verified Model(s)/
  Provider hits): `tests/wekan-board-provision/surface.sh` (t2 expected action
  set incl. Provider label ensures; t9 Model(s) four-item vocabulary pin — a
  FIFTH-item skill copy fails it), `tests/cf178-checklist-law/surface.sh`,
  `tests/cf178-vocabulary/surface.sh`, `tests/agent-board-coord/{rulesync-surface,agents-md}.sh`,
  `tests/pipeline-models/surface.sh` + `TEST_SPEC.md`, `tests/cf178-model-routes/
  surface.sh`, `charts/litellm/tests/` (alias census). The cf96 cutover suite
  pins Lifecycle-name equality between the engine and the boards skill
  (provision-board.py L79–81 comment).
- `rulesync generate --check` verifies the committed output is current (AGENTS.md
  Hard rules); commit sources + generated together.

## 8. Card-side reality (live probe, 2026-12-14)

- Board **AI-Dev** id `TNQJ2BrXenZovngTS`; card AD-259 `_id Me5zrCGQdWZ29nWCk`,
  `card_number: 259`, list `qZ9CLZqCRbv7NQQ6R`, swimlane `jLzy39L7djCRr67SF`,
  labels: `Bucket: Context`, `Pipeline: Context`, `Provider: Local`.
- Custom fields: EXACTLY TWO — `slug` (text, `RaNeqvh9YoT4bnkZ8`), `Priority`
  (number, `fp5vnD5YrA7oAxPiK`). Both null on this card. The retired `session`
  field is NOT present (boards L16's "may linger" is stale on this board or was
  removed — either way absent now).
- **Model(s) drift CONFIRMED**: the live card's Model(s) checklist carries FIVE
  items — `Qwen Large, Qwen Dense, Swift, Qwen Flash, Local (gpu-ai)` — the third
  `Swift` is NOT in `CHECKLIST_SPEC` (4 items) nor in the v12.99 rules artifact.
  Under the provision engine's drift law this is drift; under the boards skill's
  creation law agents never mutate checklists, and `tests/wekan-board-provision/
  surface.sh` t9 pins the skill prose at FOUR options — so whoever added Swift
  did it outside the spec (owner, post-cutover). Dropping Model(s) wholesale
  makes the Swift drift moot for the checklist itself, but the Swift item is
  evidence the owner already reached for the Swift/swift lane vocabulary the new
  Difficulty field's "Small (swift)" endpoint names.
- This card's checked state (the run's own intake): Type `feat`; Services
  `agent context`; Lifecycle 10 of 12 checked (all but `Pre Plan Research`,
  `Post Plan Research`, `Single Session` — `Deployment` IS checked ⇒ the `-pr`
  variant + reconciler deploy-follow-up shape); HITL `Final Review` +
  `Deployment`. `slug`/`Priority` null.
- Deployed dev-boards catalog (probe): `preload_board` advertises only
  `board_id` + `swimlane_titles` (no `with_checklists` arg visible in the
  catalog signature) — consistent with the boards L522 build-lag law; the
  claim-time lean ask stays build-gated as written.

---

## Implications for planning

1. **The provision engine needs new vocabulary, not a spec-list edit.** Neither
   snapshot schema carries custom fields; the engine has no field-ensure action.
   Plan a schema-3 (or an additive `custom_fields` key both engines tolerate) +
   a `create_custom_field` action type + spec constants for the five dropdowns
   (exact option lists from the card), and decide the `automatically_on_card`
   posture (future cards only — existing cards attach via
   `set_card_custom_field`, and the server ignores the flag at create time).
2. **Dropdown value semantics are the risk.** The stored value is the OPTION ID
   (call-shapes L90) and the typed schema forces `value: string`; the plan should
   include an implementation-time probe (`create_custom_field` on a scratch board
   or `get_custom_field` settings read) to pin whether consumers write option id
   or option text, and the boards/provision prose must record whichever the
   deployed server proves.
3. **Consumer surface is large and prose-pinned.** Model(s) routing authority
   spans boards skill (7+ sites), pipeline-models (launch rules + picker),
   pipeline-kickoff, overview.md/AGENTS.md, both board-coord subagent twins,
   wekan-mcp docs, provision engine + artifact + skill, and ≥6 test suites. The
   transition design must keep every in-flight consumption working while the new
   fields populate — the boards skill's existing transition-alias pattern (L405–410)
   and the provision engine's "drift is the engine telling the truth" pattern are
   the precedents to extend, and `surface.sh` t9's four-item pin shows the tests
   redden BEFORE the prose moves if fixtures change first.
4. **`route:review-chunk` does not exist**; chunk review rides `route:review`.
   Adding it touches values.yaml (70-row census), pipeline-models' table, and the
   `charts/litellm/tests/` suite pins in one change.
5. **OpenRouter has no connection anywhere** — no litellm row, no provider entry
   in either config layer. The "Large (Qwen4 Max)" endpoint is greenfield and the
   model's existence/name on OpenRouter is unverified (research item).
6. **Parallelism is absent for subagents** — `Max sessions` has no existing
   referent; the nearest laws are pipeline-role-coord's one-at-a-time/sole-
   committer law and the board-side `pipeline_cap` (coord sessions, ruling 14's
   no-cap-constant law). The plan must say which layer each cap governs.
7. **Slug prefix fix is a prose+law change with a derivation source available**:
   board key via `get_board` (`AD`), lowercased per slug convention; the `cf-`
   literal lives only in boards L465/538/600 + overview.md L335 (and the
   generated mirrors). Mixed-prefix slug stacks must stay tolerated on read.
8. **Regeneration discipline**: edit `.rulesync/` sources + hand-managed skills/
   scripts, run `rulesync generate`, commit sources + generated together; keep
   `question` allowed in every agent touched; the `-local`/`-pr` twins move
   shared rows in one commit.

## Open questions for research (Needs research: yes)

- R1. Does "Qwen4 Max" exist on OpenRouter (exact model id), and what is the
  sanctioned OpenRouter connection shape (API key via Bitwarden/ExternalSecret if
  it lands in litellm; provider entry if it lands in client config)? The card
  names it as a needed setup — no current referent exists in either layer.
- R2. LiteLLM dynamic Difficulty/Urgency mapping design: the card frames the new
  fields as "board-side drivers for route:<role>[-easy|-hard][-<tier>] aliases"
  and "LiteLLM's dynamic Difficulty/Urgency mapping" — today's grammar REJECTS
  difficulty×urgency composition in alias names (D-P32/D-P34) and composes
  client-side. Whether cf-205/AD-205 plans a dynamic mapping layer (and where it
  lives) is a research/coordination question, not a repo fact.
- R3. WeKan dropdown storage semantics on the deployed v12.99 server (option id
  vs option text in `set_card_custom_field.value`) — probe at implementation,
  flagged here so the plan budgets the probe.

---

RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-cf-259-feat-drop-down-support/EXPLORE.md]
commands_run: [repo greps + reads (provision-board.py, wekan-board-provision SKILL, wekan-mcp call-shapes, boards/pipeline-models/pipeline-kickoff/pipeline-role-coord SKILLs, rulesync.jsonc, charts/litellm values+tests, tests/ surfaces) => pass, dev-boards list_boards/list_custom_fields/get_card_details (read-only live probe) => pass, dev-boards catalog search (custom-field tools) => pass]
deviations: none
friction: none
open_questions: R1 OpenRouter/Qwen4 Max existence + connection shape (Needs research: yes); R2 cf-205 dynamic Difficulty/Urgency mapping design vs the rejected-composition grammar (Needs research: yes); R3 dropdown stored-value semantics (option id vs text) — implementation-time probe, contract doc says option id
next_suggested: plan the ticket as (a) provision-engine schema-3 + five dropdown fields additive apply through the wekan-board-provision skill's dry-run-first flow, (b) .rulesync prose transition (boards/pipeline-models/overview/twins) keeping Model(s)+Provider labels working until fields populate, (c) route:review-chunk litellm row if ruled, (d) slug-prefix derivation from the board key, (e) Max-sessions parallelism law in pipeline-role-coord — with R1/R2 routed to agent-research first