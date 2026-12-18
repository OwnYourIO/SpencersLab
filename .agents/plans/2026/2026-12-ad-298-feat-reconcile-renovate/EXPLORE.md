# EXPLORE — AD-298 Reconcile Renovate

## coord scout — AD-298

Grounded 2026-12-18 by `agent-explore` (read-only scout). One ask: ground the surfaces the AD-298 amendment touches — reconciler loop + boards Reconcile write bounds, renovate config conventions, readonly-forgejo PR surface, AD-296 §G/§J + AD-297 §A sources, provision engine, PR-tracking prior art. Verified facts with evidence; no proposals.

### 1. Reconciler loop file — `.agents/loops/card-reconcile.md`

- 46 lines; frontmatter `name: card-reconcile`, `schedule: 0 * * * *`, `enabled: true`, `model: gpu-ai/qwen3.8-flash-next-radiance-long-context`, `agent: agent-card-reconcile`.
- The loop body is ONE paragraph (line 46): live-session check → proxy-forward (`delegated` marker) or self-identify as reconciler (`metadata.pipelineDispatcher = true`) → "load the boards skill and run exactly one Reconcile iteration per its Reconcile section: first call `pipeline_status`, then follow the section."
- **Consequence for AD-298**: the loop file itself carries no per-tick input/read/write bound text — all three live in the boards skill's Reconcile section (§2 below). A body edit of the loop file rotates the owner-approved `loopFingerprint` (its own comment, lines 41–43), so an amendment should land in the boards skill, not this file.

### 2. Boards skill — real source path and the write-bounds text

- Source: `.rulesync/skills/boards/SKILL.md` (794 lines; the generated copy agents read is `.opencode/skills/boards/SKILL.md` — rulesync output, never hand-edit; edits go to `.rulesync/` then `rulesync generate`).
- Section: `## Reconcile loop (agent-card-reconcile)` at **line 198**; subsections `### Awaiting Answers` (line 290), `### Long-form handoff content` (line 304).
- **Per-tick inputs** (line 224, bold lead "**Per-tick inputs.**"): (1) one scoped `preload_board` (`swimlane_titles: ["In Process"]`), (2) `pipeline_reconcile_state(action:"read")`, (3) typed board reads only (`preload_board` + single-card `get_card_details`); the fleet-usage table (lines 202–220) names `agent-card-reconcile` = "bounded board writes + session API".
- **The write-bounds sentences the amendment extends** (both quote the bound as "comments and pause-list moves"):
  - line 222: "Its own board writes are the moves this section's rows allow (the Awaiting Answers move, the Timeout degrade, plus comments) — never a claim, never a pickup of a card it did not spawn."
  - line 267 (conflict watch, AD-296 C13): "…inside the Reconcile write bounds (comments and pause-list moves only)."
  - line 312 (Provenance): "the board-write bounds, never-claims posture, roster and verbs stand."
  - An amend-for-card-creation line would land in this section — most naturally beside the line-222 bounds sentence and/or the conflict-watch paragraph, with the line-312 "bounds stand" wording left intact or updated in the same edit.
- **Follow-up-card landing law the card overrides** — `## Follow-up cards` (line 716): line 721 "**Destination** — EVERY follow-up/ledger card lands in the **Inbox** list of the **Backlog** swimlane — never Review, never Low Priority." AD-298's Low-Priority destination for renovate-PR cards is a named exception to this law; the law also states the head-insert `create_card` `position` default and the create-is-not-a-run posture (line 725).
- **Permission fact** (`.rulesync/subagents/agent-card-reconcile.md` lines 62–76): the reconciler's board grant is the wildcard `dev-boards*` allow ("the permission is the surface, the skill is the law") — `create_card` is ALREADY inside that grant; AD-298 is a doctrine (skill prose) change, not a permissions change. `readonly-forgejo*` allow is present (AD-272 row, line 74) with "the write tier stays absent".

### 3. Renovate conventions — `renovate.json` + `.forgejo/workflows/renovate.yaml`

- `renovate.json` (718 lines): `labels: ["dependencies"]` (line 8), `semanticCommits: "disabled"` (line 11), `gitIgnoredAuthors: ["bot-and-reviewed@spencerslab.com"]` (line 13), `extends: ["config:recommended"]`, no `branchPrefix` and no `useDraftPR` key today (AD-297 §A will add draft PRs). 12 customManagers + long packageRules tail (changelog sourceUrl rules per AD-207/AD-214 pattern).
- `.forgejo/workflows/renovate.yaml`: schedule `cron: '17 6 * * *'` (06:17 UTC daily) + `workflow_dispatch`; job guard `if: contains(vars.ROLE, 'dev')`; image `ghcr.io/renovatebot/renovate:45.39.1-full` (digest-pinned); `RENOVATE_PLATFORM: forgejo`; `RENOVATE_GIT_AUTHOR: ${{ vars.RENOVATE_GIT_AUTHOR }}` — the header records the identity as **Renovate <tms@spencerslab.com>**, the running PAT account's commit email (lines 34–48).
- **Author/branch convention verified live** (readonly-forgejo probe, 2026-12-18): renovate PRs are authored by user `tms` (`tms@spencerslab.com`), head branches `renovate/<dep>-<major>.x` (default Renovate branch prefix). Open PRs: 43 total, **36 with `renovate/` head branches**; sample rows #87/#116 carry `WIP: ` title prefix (draft-shape), newer #417/#418 do not. Notable observed fact: the `labels` array on the sampled renovate PR rows is EMPTY — the config's `dependencies` label is not visibly landing on PRs (report as fact; plan may want to confirm why before keying detection on labels — branch prefix + author are the reliable signals today).

### 4. `readonly-forgejo` PR-list surface

- Tool: `tools["readonly-forgejo"].list_repo_pull_requests` — args `{owner, repo, state?: "open"|"closed"|"all" (default open), page?=1, limit?=20, milestone?, sort?}`. Companion reads on the same tier: `list_pull_request_files({owner,repo,index,limit?})`, `get_pull_request_diff`, `list_pull_reviews`.
- PR row fields (verified from a live call): `id, url, number, user{login,email,full_name,…}, title, body, labels[], milestone, assignee(s), state, is_locked, comments, html_url, diff_url, patch_url, mergeable, merged, merged_at, merge_commit_sha, merged_by, allow_maintainer_edit, base{ref,…}, head{ref,sha,…}, merge_base, due_date, created_at, updated_at, closed_at`. No `draft` key in the list-row projection (WIP state shows as the `WIP: ` title prefix on the sampled rows).
- Repo coords for the probe: owner `CuratedForest`, repo `SpencersLab` (`git remote origin` = `https://git.spencerslab.com/CuratedForest/SpencersLab.git`).

### 5. Prior tickets — AD-296 and AD-297

- **AD-296 plan folder**: `.agents/plans/2026/2026-12-chore-agent-fleet-cleanup/` (plan file `2026-12-17-chore-agent-fleet-cleanup.md` + owner-legs runbook `2026-12-17-chore-agent-fleet-cleanup-owner-legs.md`; present in this worktree at HEAD 1e3086a73). `STATE.json`: `plan_status: "complete"`, final_review verdict **APPROVED** (round 2, 2026-12-17T23:55-07:00). Plan of record's "Brief coverage (A–P → chunk)" maps **§G → C12**, **§J → C04 (fields) + C05 (Bucket) + C06 (board URL/Running Pipelines)**.
  - **§G content** = `chunks/C12.md` "New agent `agent-dependency-manager` + its nightly post-renovate task file": nightly walk lists open renovate PRs through `readonly-forgejo`, reads each diff, assesses deployment risk, POSTS findings on each PR, owns the changelog duty ladder, routes research asks back through the coordinator, never spawns; contract skill `.rulesync/skills/pipeline-role-dependency/SKILL.md`.
  - **§J content** = `chunks/C04.md` "Board custom-field roster": the `PRs` field is the second agent-written TEXT field (`Sessions` + `PRs`), twelve owner-set dropdowns beside it, FOURTEEN-field roster arithmetic; option-id mint law (`cf259<letter><index>`, append-only).
- **AD-297**: NO plan folder exists on disk in any worktree (ad-297 worktree `/home/coder/SpencersLab/.agents/worktrees/ad-297-chore-renovate-auto-update` is at the same sha 1e3086a73, tree clean — the ticket has not started planning). **The card is the §A source**: WeKan AI-Dev board `TNQJ2BrXenZovngTS`, card `_id 8H69yQ3sgyYFQ7um6`, card_number 297, title "Renovate Auto Update", list **Executing**, label `Pipeline: Context`, outbound `related-to` → `rak7Mm35zi24KmY6j`. Description sections: **A. Draft-PR intake** — "Renovate config change: PRs open as drafts (`useDraftPR` true — verify the exact key/behavior for this Renovate version during research). Applies to all Renovate-managed PRs on this repo." §B rides AD-296 §G as the draft→ready gate; §C automerge shortlist (openchamber/opencode/renovate/keycloak, owner-side only); §D owner-email leg handled by AD-206; §E never-merge-to-main constraint.

### 6. `scripts/provision-board.py`

- **No Low Priority list-id constant exists.** The engine's list constants (lines 61–71) are `SOURCE_SWIMLANE = "Backlog"`, `INBOX_LIST = "Inbox"`, `IN_PROCESS_SWIMLANE = "In Process"`, `AWAITING_ANSWERS_LIST = "Awaiting Answers"`, `TIMEOUT_LIST = "Timeout"` — it ensures Inbox + the two In Process reconcile lists and mirrors Backlog→Planning; Low Priority is a pre-existing human-owned In Process list the engine never touches (Board-facts law: list ids resolve live via the board block / `list_lists`). A reconciler create into Low Priority must resolve the list id live, not from a constant.
- **PRs field spec entry** (line 282): `{"name": "PRs", "type": "text", "options": []}` in `CUSTOM_FIELD_SPEC` (AD-296 C04; takes freed letter `m`/position, mints nothing — text field carries no dropdownItems; comment block lines 240–283 records the letter-stability law).

### 7. PR-tracking prior art ("renovate" grep)

- `.opencode/plugin/**`: **no matches** — no plugin-level PR-tracking helper exists.
- `.agents/loops/renovate-followup.md` (AD-296 C12): the nightly `0 8 * * *` loop file, `enabled: false`, model row is the Q11 placeholder byte-exact; its body is the closest prior art for AD-298's duty sentence: "list the open renovate PRs through `readonly-forgejo`, read each diff, assess the deployment risk per the skill's walk, and POST the findings on each PR".
- `.rulesync/skills/pipeline-role-dependency/` — the dependency-manager's contract (the walk + comment duty C12's task list describes).
- `skills/dependency-management/SKILL.md` — carries the `global-renovate` tool shapes + changelog knowledge the worker rides.
- Card-side tracking today: the `PRs` custom field (AD-296 §J) is the agent-written per-card PR record — the "no card tracks it" check for AD-298 has no existing reader/writer; the `Sessions` field's append-only stack is the analogous prior art for an append-only text field.

### Gotchas for planning

- The `dependencies` label from renovate.json is NOT visible on live renovate PR rows (sampled labels empty) — detection keyed on labels alone would miss; author `tms` + `renovate/` branch prefix are the verified live signals.
- List-row projection carries no `draft` field; after AD-297 lands, draft state may need `get_pull_request` (single-PR read) or title-prefix/WIP detection — unverified, flagged for the plan.
- Editing the boards skill = edit `.rulesync/skills/boards/SKILL.md` + regenerate; editing `card-reconcile.md` body rotates the owner-owned loopFingerprint (avoid).
- Reconciler card creation needs no new permission row (`dev-boards*` wildcard already allows `create_card`); the change is prose doctrine in the Reconcile section + the Follow-up-cards destination exception.