# EXPLORE — AD-297 Renovate Auto Update

## Scout: draft-PR flow, ready-switch mechanism, shortlist pins, AD-206 observability

Read-only grounding for the card's six asks. Every fact cites its file (and line where the file is the evidence). Run: 2026-12-18, agent-explore.

### 1. `renovate.json` — current structure

- Extends `config:recommended` only (renovate.json:3-5); `timezone: America/Denver`, `ignoreTests: true`, `labels: ["dependencies"]`, `prHourlyLimit: 0`, `prConcurrentLimit: 0`, `semanticCommits: "disabled"`, `gitIgnoredAuthors: ["bot-and-reviewed@spencerslab.com"]` (lines 6-13).
- **No draft key exists today**: no `prDraft`, no draft-related packageRule anywhere in the file (full read, 718 lines). Renovate's native draft-PR support is a research question — see open_questions.
- **12 customManagers** (lines 14-169), the relevant ones:
  - generic plain-`image:` lines in charts/services templates (15-27),
  - helm chart pins — `chart:/version:/repository:` field form (56-65) and key-as-chart-name form (67-76),
  - grafana.com dashboards via the `# renovate:` annotation (91-100),
  - appset `baseChartVersion` (102-111),
  - Dockerfile pins: github-tags/releases ARG (112-121), containers-only node/golang/forgejo/npm ARG (122-131), git-refs branch + no-branch twins (132-157),
  - **Coder workspace-template npm pins** (158-168): `charts/coder/coder-templates/*` `main.tf`/`terraform.tfvars`, `# renovate: datasource=npm depName=X` above a quoted assignment — description records the owner ruling 2026-12-06: these pins **never automerge** (owner's gate).
- **Existing automerge packageRules (owner-side, already live)** — 4 rules carry `automerge: true` + `automergeSchedule`:
  - "Update base Chart nightly" — `chart/base`, minor/patch (180-193),
  - "Auto Update Proxies" — base/monitoring-agent/external-secrets-bitwarden (194-212),
  - "Internet facing services." — **`keycloakopenid`, `keycloakx`** (already on the shortlist!), traefik, openssh-server, crowdsec (213-233),
  - "Non-critical services" — includes **`org.keycloak:keycloak-parent`** (234-264).
- **Shortlist presence today** (openchamber / opencode / renovate / keycloak):
  - **openchamber**: npm `@openchamber/web` — one packageRule (585-593, sourceUrl only); pinned at `charts/coder/coder-templates/kubernetes/main.tf:54-57` (`openchamber_version`, `# renovate: datasource=npm depName=@openchamber/web`) + resolved twin `kubernetes/terraform.tfvars:27-28` (`openchamber_version = "2.10.2"`). Falls under the coder-templates customManager (158-168) → currently in the never-automerge class.
  - **opencode**: npm `@opencode/cli` — pinned at `charts/coder/coder-templates/kubernetes/main.tf:47-50` (same renovate annotation form; "the old opencode-ai package is V1-only"); no dedicated packageRule; same never-automerge class.
  - **renovate**: two surfaces, no direct packageRule — (a) the workflow image `ghcr.io/renovatebot/renovate:45.39.1-full` (`.forgejo/workflows/renovate.yaml:67`), self-tracked by Renovate's built-in github-actions manager per the file's own comment (renovate.yaml:25-32, deliberately un-annotated to avoid double-match); (b) `containers/renovate-mcp/Dockerfile:32-34` npm pins `renovate-mcp@1.4.11` + `supergateway@4.0.0` (renovate itself is a bundled runtime dependency, not separately pinned).
  - **keycloak**: chart pin `charts/keycloakx/values.yaml:11-13` (`tag: 26.8.3`, helm-key-as-chart-name manager); packageRules already automerge `keycloakx`/`keycloakopenid` (222-228) and `org.keycloak:keycloak-parent` (245) — keycloak is the one shortlist package with existing owner-side automerge coverage.
- Two `enabled: false` rules: `.agents/**` vendored skill content (332-338) and the `github-runners` datasource (662-668, AD-226).

### 2. `.forgejo/workflows/renovate.yaml` — the nightly pass

- Trigger: `schedule: cron '17 6 * * *'` (06:17 UTC daily) + `workflow_dispatch` (lines 55-58). **Schedules read from the default branch only; branch testing rides a manual dispatch** (header comment 50-51).
- Role guard: `if: contains(vars.ROLE, 'dev')` (line 62) — membership, not equality; unset ROLE fires nothing (header 7-14).
- Job: `runs-on: ubuntu-26.04`, container `ghcr.io/renovatebot/renovate:45.39.1-full` (66-67), env `RENOVATE_PLATFORM: forgejo`, endpoint/repository from run contexts, `RENOVATE_TOKEN`/`RENOVATE_GITHUB_COM_TOKEN` secrets, `RENOVATE_GIT_AUTHOR` from `vars` (70-82), `RENOVATE_BINARY_SOURCE: global` declared (83-87). No action steps — Renovate clones/pushes itself (header 1-5); it reads the repo's `renovate.json` from the default branch as usual.
- The renovate-mcp container image (`containers/renovate-mcp`) is the design-time config tooling served by ToolHive, not the nightly pass.

### 3. AD-296 §G dependency-manager surface — what exists, what a ready-switch leg needs

- Design home (cite, don't restate): AD-296 folder `.agents/plans/2026/2026-12-chore-agent-fleet-cleanup/` — plan file `2026-12-17-chore-agent-fleet-cleanup.md` (chunk table row C12 = brief §G, lines 56 + 62 mapping), chunk `chunks/C12.md` (full design + two review rounds), owner-legs runbook `2026-12-17-chore-agent-fleet-cleanup-owner-legs.md`.
- Agent source: `.rulesync/subagents/agent-dependency-manager.md` (481 lines). Duties today (frontmatter description, line 5): walks new/updated renovate PRs, reads diffs, assesses deployment risk, **posts findings on each PR (never merges/closes/rebases)**, owns the changelog duty, commits its own work + pushes its OWN ticket branch under pipeline-push-pr, routes research asks through the coordinator (never spawns).
- Contract skill `.rulesync/skills/pipeline-role-dependency/SKILL.md` (47 lines): the walk (line 16: `readonly-forgejo` `list_repo_pull_requests` → `get_pull_request_by_index` per PR → `list_pull_request_files`/`get_pull_request_diff`), the comment duty (line 22: **"Your writes on the forge are PR comments and the occasional changelog comment; nothing else"**), the five-rung changelog ladder (24-34), routing (38), hard rule line 42: **"Never merge, close or rebase a renovate PR; the comment is the end of your reach on the forge."**
- **What a ready-switch leg would need to ride** — the contract currently caps the agent's forge reach at comments, so a draft→ready flip is a contract change (new duty sentence in `pipeline-role-dependency` + an AC/test leg), and mechanically:
  - The MCP surface **cannot** do it: `global-forgejo.update_pull_request`'s signature carries only assignee/base/body/index/milestone/title — **no `draft` parameter** (catalog search, exact signature quoted in §4). No `mark_pr_ready`/draft-toggle tool exists on either forgejo tier (searches for "ready"/"draft" hit only release tools).
  - The **curl shell channel already exists on this agent**: `.rulesync/subagents/agent-dependency-manager.md:170-175` allows `curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*` plus `git credential fill*` — the PATCH `/repos/{owner}/{repo}/pulls/{index}` route is inside the allowed host+prefix. Whether Forgejo's PATCH-pulls endpoint accepts a draft toggle is upstream behavior — needs research (§open_questions).
  - Permissions that would need review for the leg: the agent's `git merge` denies stay untouched (the shortlist auto-merge is owner-side renovate/Forgejo config per the card, never an agent merge — consistent with C12's "never merge, close or rebase"); `admin*` stays denied.

### 4. Forgejo MCP tooling — exact catalog paths

Read tier (`readonly-forgejo`):
- `tools["readonly-forgejo"].list_repo_pull_requests({owner, repo, state?, sort?, page?, limit?, milestone?})` — **no head-branch filter**; list-by-head means filtering the response's head field client-side.
- `tools["readonly-forgejo"].get_pull_request_by_index({owner, repo, index})` — carries the draft state on the PR object.
- `tools["readonly-forgejo"].list_pull_request_files({owner, repo, index, …})`, `tools["readonly-forgejo"].get_pull_request_diff({owner, repo, index, file_path?})`.
- `tools["readonly-forgejo"].list_issue_comments({owner, repo, index, …})`, `get_issue_comment({…, comment_id})` — reads the walk's posted findings back.
- Workflow-run reads: `tools["readonly-forgejo"].list_workflow_runs({owner, repo, event?, head_sha?, status?, run_number?, …})`, `get_workflow_run({…, run_id})`, `list_action_run_jobs({…, run_id})`, `get_action_job_logs({…, job_id, …})`.
- `tools["readonly-forgejo"].search_issues({owner, q?, type: "pulls", labels?, …})` — owner-wide search, no repo param.

Write tier (`global-forgejo`):
- `tools["global-forgejo"].update_pull_request({owner, repo, index, title?, body?, base?, assignee?, milestone?})` — **no draft param** (the ready-switch gap).
- `tools["global-forgejo"].merge_pull_request({…, style, force_merge?, merge_when_checks_succeed?, …})` — exists but is NOT this card's merge path (owner-side config merges; agent never merges).
- `tools["global-forgejo"].create_issue_comment({owner, repo, index, body})`, `edit_issue_comment`, `create_pull_review`, `submit_pull_review` — the comment duty's write tools.
- Repo identity: owner `CuratedForest`, repo `SpencersLab` (from the agent's allowed curl prefix, agent-dependency-manager.md:171).

### 5. AD-206 / notification-email machinery in-repo

- **No AD-206 surface exists in the repo**: grep `AD-206` over all md/json/jsonc/yaml/ts/sh/py hits only test fixture data (`tests/opencode/card-runner-liveness.test.ts:384-395` — "AD-206" used as a sample card id); grep over `.rulesync` and `.agents/` for AD-206: zero matches.
- No email machinery anywhere: grep `email` in `.rulesync/` — zero matches; grep `email|notify|notification` in `scripts/` — one unrelated hit (`provision-board.py:399`, a comment about board checklist rules).
- The only existing notification surface is `.opencode/plugin/question-notify/` (hand-written OpenCode plugin): pushes to the user's **phone via Home Assistant** on question, top-level session finish/failure, and 15 s-pending approvals — not email, and not merge-aware. So "make the merge event observable to AD-206" has no in-repo hook today; the observable is the PR's own state (merged + ready-switch comment trail the walk leaves), and AD-206's consumer side is out-of-repo/human-owned. Plan should treat AD-206 as a contract, not an integration.

### 6. AD-296 ticket folder (cite for the dependency-manager design)

- `.agents/plans/2026/2026-12-chore-agent-fleet-cleanup/2026-12-17-chore-agent-fleet-cleanup.md` — plan of record; §G→C12 mapping at lines 56 (chunk table) and 62 (brief mapping).
- `.agents/plans/2026/2026-12-chore-agent-fleet-cleanup/chunks/C12.md` — the §G design chunk: tasks, ACs 1-6, G1-G7 test arms, review rounds (round 1 BLOCKED/validation_at_fault on gate.sh t17 want_order, round 2 APPROVED; review-full round 2 notes the C13 merge-allow delta and the cf254 s4 loop-file-diff FRICTION leg).
- `.agents/plans/2026/2026-12-chore-agent-fleet-cleanup/2026-12-17-chore-agent-fleet-cleanup-owner-legs.md` — the owner-legs runbook (scheduler enablement, loopFingerprint approvals — owner-owned).
- Live loop file: `.agents/loops/renovate-followup.md` (ships `enabled: false`, `0 8 * * *`, Q11 placeholder model literal — per C12 AC4/AC6 and the review-full re-verification).

### Gotchas for the plan

- Renovate's own automerge rules already exist for keycloak (renovate.json:222-228, 245) — the card's "shortlist auto-merges via owner-side renovate/Forgejo config" overlaps live config for keycloak; the plan must reconcile with, not duplicate, those rules.
- openchamber/opencode/renovate pins all sit in classes with deliberate postures: coder-template pins are owner-ruled never-automerge (renovate.json:158-168 description), the renovate workflow image is github-actions-manager-tracked and self-update-safe (renovate.yaml:25-32). A shortlist automerge rule for these classes collides with existing owner rulings — surface it as a question, don't silently override.
- The ready-switch has no MCP tool; the curl shell channel is the only in-repo mechanism today, and the contract must grow past "comments are the end of your reach."
- `list_repo_pull_requests` has no head filter — the walk filters client-side.

```
RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-ad-297-chore-renovate-auto-update/EXPLORE.md]
commands_run: [read renovate.json => pass, read .forgejo/workflows/renovate.yaml => pass, read .rulesync/subagents/agent-dependency-manager.md => pass, read .rulesync/skills/pipeline-role-dependency/SKILL.md => pass, read AD-296 chunks/C12.md => pass, grep AD-206 repo-wide => pass (test fixtures only), grep email in .rulesync+scripts => pass (no machinery), forgejo MCP catalog searches (ready/draft/pull/merge/comment/workflow) => pass]
deviations: none (pipeline-role-explore skill not loadable in this session — role body + pipeline-conventions carried the contract)
friction: none
open_questions: Needs research: yes — (1) does Renovate 45.x support opening PRs as drafts natively (no prDraft key exists in renovate.json and none is documented in-repo); if not, what produces the draft state (Forgejo-side auto-draft? agent-side ready→draft? config-side?). (2) Does the Forgejo API PATCH /repos/{owner}/{repo}/pulls/{index} accept a draft toggle (the ready-switch mechanism, since global-forgejo.update_pull_request has no draft param)? (3) Card-vs-existing-ruling conflict: shortlist auto-merge for openchamber/opencode (coder-template pins, owner-ruled never-automerge, renovate.json:158-168) and keycloak (already automerge-live, renovate.json:222-228) — does the shortlist rule the coder-template ruling, or is the shortlist meant for different dep surfaces? (4) What exactly "observable to AD-206" means given zero AD-206 surface in-repo (question-notify is HA phone push, not email) — contract boundary for this card.
next_suggested: agent-plan writes the plan from EXPLORE.md + CARD.yaml, treating the ready-switch as a pipeline-role-dependency contract change riding the existing curl channel, and routing open_questions (1)-(3) as one batched round.
```