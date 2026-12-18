# RESEARCH — AD-297 Renovate Auto Update

Round: `agent-research` (storm + global-searxng), 2026-12-18. Scope: the card's five RESEARCH asks — draft PRs, automerge mechanism for the four-package shortlist, ordering vs the dependency-manager ready-flip, merged-observability for AD-206, and the meaning of "approved".

Grounding facts established live first: the lab forge is **Forgejo 17.0.2+gitea-1.22.0** (`GET https://git.spencerslab.com/api/v1/version`), the repo runs **Renovate 45.39.1-full** with `RENOVATE_PLATFORM: forgejo` on a daily 06:17 UTC cron (`.forgejo/workflows/renovate.yaml:57,67,77`), and `renovate.json` sets `ignoreTests: true`, `prHourlyLimit: 0`, `prConcurrentLimit: 0`, extends `config:recommended` [20][21]. PR #408 (renovate 45.41.3 bump) is open at research time [19].

## TL;DR

- The draft key is **`draftPR`** — `useDraftPR` does not exist in any Renovate version's schema; on Forgejo drafts are **title-prefix** PRs (`WIP: `), not an API field.
- Renovate's automerge **natively supports Forgejo** (platform module = Gitea wrapper, native automerge gated at Forgejo >= 10.0.0; lab is 17.0.2) and schedules Forgejo's `merge_when_checks_succeed` at PR creation.
- Ordering is **safe by construction**: Forgejo refuses to merge (even scheduled-merge) a WIP PR, and does not re-evaluate on a title change — so automerge cannot race the ready-flip; a draft PR simply cannot merge until the prefix is stripped, and Renovate merges on its next daily run after that.
- `ignoreTests: true` (this repo) **disables Renovate's own CI-green gate** — "CI green" must come from Forgejo branch protection required checks, which scheduled merges wait for.
- Merged-observability: Forgejo emits a native **`pull_request` webhook event** (plus granular PR events) and the PR API carries `merged`/`merged_at`/`merged_by` — webhook-first with API polling as the no-infrastructure fallback; the repo's `push`-to-main + card-trailer grep is a fourth, forge-native source.

## Key findings

### Q1 — Draft PRs: the key is `draftPR`, not `useDraftPR`

- The Renovate 45.43.1 config schema contains **`draftPR`** (boolean, default `false`) and **zero occurrences of `useDraftPR`** anywhere in `renovate-schema.json` [2]; the docs section is `draftPR` [1]. A May-2022 archive snapshot of the config-options page already shows `draftPR` and no `useDraftPR` [22] — the name on the card is a misremembering (it is not a Renovate key at any version I could verify; if some other tool's key was meant, it is out of scope here).
- Scopes: `repo, packageRule, manager, updateType, vulnerabilityAlert, group` — so it can be set **globally** or **per-package via packageRules** [1]. Env `RENOVATE_DRAFT_P_R`, CLI `--draft-p-r` [1].
- On Forgejo/Gitea/GitLab, draft status is implemented by **PR-title prefix**, not a platform draft flag: Renovate prepends `DRAFT_PREFIX = 'WIP: '` at creation and re-applies it when it sees an existing PR `isDraft` (source: `lib/modules/platform/gitea/utils.ts:112,140-143`; `lib/modules/platform/gitea/index.ts:609-616,729-731`) [3][6]. The docs note this explicitly and warn it is **incompatible with the legacy `rebase!` title-rename trigger** (unused here) [1].
- Live confirmation on the lab: the PR list API returns objects with **no `draft` field** (fields include `mergeable`, `merged`, `merged_at`, `merge_commit_sha`, `merged_by`, `merge_base`) [19] — draft state on this instance is title-prefix only, matching Renovate's mechanism.

### Q2 — Automerge mechanism for the four-package shortlist

- **Renovate's own automerge supports Forgejo.** The `forgejo` platform module is a thin wrapper over `gitea` (`createPlatform({...})`) with one gate: native automerge requires Forgejo **>= 10.0.0** (Codeberg-style version strings handled) [4][5]. Lab is 17.0.2 → native automerge available [19]. `platformAutomerge` defaults to `true` and lists forgejo among supported platforms [10].
- Mechanics at PR creation (`lib/modules/platform/gitea/index.ts:635-658`): with `automerge: true` + `automergeType: pr` (default) + `platformAutomerge: true`, Renovate calls the merge API with `merge_when_checks_succeed: true, delete_branch_after_merge: true` — i.e. it **schedules Forgejo's native "merge when checks succeed"** [6]. Forgejo's merge API accepts `merge_when_checks_succeed`, answers 201 when scheduled, 409 when already scheduled, 405 for WIP/conflict/style/already-merged; a scheduled merge **waits for branch-protection checks** (required approvals, required status checks, behind-base) and re-evaluates when a commit status arrives, an approval/review-dismissal lands, or a post-push check finishes — **not on title changes** [13].
- Renovate-side gates when it merges itself (`checkAutoMerge`, `lib/workers/repository/update/pr/automerge.ts`): `automergeSchedule` window, conflict check, `pr.cannotMergeReason` (**skipped when `ignoreTests: true`**), branch status green (**`resolveBranchStatus` returns green unconditionally when `ignoreTests: true`** — `status-checks.ts:34-37`), branch-modified check, then `platform.mergePr`; a refused merge logs `PlatformRejection` [7][8]. Also: Renovate never merges a PR in the run that creates it, and merges at most one branch/PR per target branch per run [11].
- Shortlist mapping in this repo (live grep): **keycloak** is already inside two automerge packageRules (`keycloakopenid`/`keycloakx` internet-facing; `org.keycloak:keycloak-parent` non-critical) [20]; **openchamber** (`@openchamber/web`) and **opencode** (`@opencode/cli`) are npm ARG pins in `containers/coder-workspace/Dockerfile:81-83` with an existing `@openchamber/web` sourceUrl rule but **no automerge rule** [20]; **renovate** itself is the image pin in `.forgejo/workflows/renovate.yaml:67`, tracked by Renovate's built-in github-actions manager and deliberately **not in any automerge list** (workflow header comment) [21].
- `stabilityDays` is renamed **`minimumReleaseAge`** ("previously known as stabilityDays" — docs) [12]; schema default is `null` (no cooldown), and `config:recommended` does not set it (verified in the preset source) [2][23]. Security updates bypass it. If the card wants a cooldown on the shortlist, that is an explicit `minimumReleaseAge` decision, not a legacy `stabilityDays` one.
- **Forgejo-side automation as the merge leg?** Not needed as the primary: Renovate's platform-native path already *is* owner-side config (renovate.json + branch protection), satisfying the never-agent-merge constraint. A Forgejo Actions merge bot is only worth building for the `automergeType: "label"` design below (Q5), where Renovate marks readiness with the `automerge` label and an owner-side workflow does the merge [9][7].

### Q3 — Ordering law: automerge cannot race the ready-flip

- **A draft PR cannot be merged on Forgejo, full stop**: WIP PRs are refused (405 "Work in progress PRs cannot be merged") for both ordinary and scheduled merges, checked at schedule time [13]. So with `draftPR: true` + `automerge: true`, the creation-time platform-automerge scheduling **fails with a warn** ("Platform-native automerge: fail") and nothing is scheduled [6]; on later runs the `cannotMergeReason` gate blocks with `PlatformNotReady` — except this repo's `ignoreTests: true` skips that gate, so Renovate attempts the merge and gets `PlatformRejection` from the 405 every run until the PR is ready [7][20].
- **The ready-flip does not re-trigger a dormant schedule** (Forgejo re-evaluates only on status arrival / review change / post-push checks [13]) — but there is nothing dormant to re-trigger: the WIP case was never scheduled. After the flip, **Renovate's next daily run** merges (subject to `automergeSchedule` + conflict/modified gates). Latency: up to ~24 h after the flip; there is no per-flip instant merge unless the owner merges manually or dispatches the workflow.
- **Recommended ordering** (design, for the planner): (1) Renovate opens shortlist PRs as drafts (`draftPR` via packageRules) with `automerge: true`; (2) dependency-manager's nightly assessment posts findings and, for SAFE PRs, strips the `WIP: ` title prefix (ready-flip — a PR-title edit, **not** a merge/close/rebase, so it stays inside the agent-dependency-manager never-merge law and the card's owner-side-merge constraint, if the card rules the flip agent-allowed); (3) next Renovate run automerges; (4) "CI green" enforced by **Forgejo branch protection required status checks** on `main`, which both direct merges and scheduled merges must satisfy [10][13] — because `ignoreTests: true` makes Renovate's own green-gate a no-op [8]. No race exists between (2) and (3) by construction; the only interleaving risk is a base-branch move between flip and merge, handled by Renovate's rebase/branch-modified gates [7][11].
- Historical caveat, resolved: a 2023 maintainer discussion reported automerge broken on Gitea/Forgejo v1.21-era (commit-status 404s) [14]; the lab runs 17.0.2 and the current platform module has no such gate — treat [14] as dated history, not a live constraint.

### Q4 — Making approved+merged observable (AD-206 email leg)

Ranked by cleanliness for "shortlisted PR approved and merged":

1. **Forgejo webhook `pull_request` event** — Forgejo emits it natively: source constant `HookEventPullRequest = "pull_request"` plus granular types (`pull_request_review_approved`, `pull_request_sync`, …) in `modules/webhook/type.go` [17]; the webhook page documents Forgejo/Gitea/Gogs payload formats [16]; a real Forgejo consumer documents `pull_request` actions `opened, closed, reopened, ready_for_review` and renders "merged" from the payload's merged flag [18]. Merged detection = `action == "closed"` with the payload's merged state true (Gitea-compatible payload; the same `merged`/`merged_at`/`merged_by` fields the API carries [19]). **Caveat to verify on the lab instance**: the granular event toggles are from current Forgejo source — confirm the instance's hook-settings UI offers the `pull_request` event before designing on it (one UI check, owner leg).
2. **Forgejo Actions** — `on: pull_request: types: [closed]` fires ("closed the pull request was closed **or merged**" — docs are explicit), with the full event payload at `FORGEJO_EVENT_PATH` / `forgejo.event` [15]. A tiny owner-side workflow on that event can post the email trigger with zero external listener; it runs on the lab's own runner.
3. **API polling** — `GET /repos/{owner}/{repo}/pulls/{index}` returns `merged`, `merged_at`, `merged_by` (verified live on the lab) [19]; the repo's own reconciler already reads merge state this way (`pipeline_reconcile_state`'s `merge_state`). Zero infrastructure, coarse latency — the fallback if webhooks/Actions are unwanted.
4. **push-to-main + trailer grep** — the repo's R5 layer-2 join: every board-run commit carries `Card: AD-<n>` and survives squash-merge, so "did it land" is answerable from `main`'s log with no forge API at all (AGENTS.md committers' laws). Forge-native and already trusted by this repo; it observes the merge, not the approval.

### Q5 — What "approved" should mean mechanically

| Option | Mechanism | Trade-offs |
|---|---|---|
| **(a) dependency-manager ready-flip** (Q3 ordering) | SAFE assessment → strip `WIP: ` → Renovate automerges next run | Fully automated; "approved" = agent assessment, no human review record on the PR; flip is a title edit, not a merge — constraint-compliant **iff the card explicitly allows the agent to flip**; relies on branch protection for CI-green (ignoreTests nullifies Renovate's gate) [7][8][20] |
| **(b) Human review approval** | Forgejo branch protection required approvals; scheduled merges wait for them [13]; Renovate cannot automerge past mandatory reviews [11] | Strongest "approved" semantics (a real approval event, observable via `pull_request_review` webhook/Actions); defeats the automation's purpose per-PR; best reserved for a high-risk subset (e.g. `renovate` itself, keycloak) |
| **(c) Label gate** (`automergeType: "label"`) | Renovate adds the `automerge` label when the PR is merge-ready; an owner-side merge bot/workflow watches the label and merges [9][7] | Clean separation: label = machine-ready signal, workflow = the only merger (owner-side config); extra moving part (the workflow); note Renovate re-adds the label if removed [9] |
| **(d) Draft + ready-flip, with label as secondary signal** | (a) as primary gate, `automergeLabel` semantics for observability | Belt-and-braces; more config surface |

The card's constraint ("merge leg must be owner-side config, never an agent merge") is satisfied by (a)+(b)+(c) alike: in every option the merge is performed by Renovate/Forgejo config, never by an agent. What differs is **who or what produces the approval signal**: the dependency-manager's assessment (a), a human review (b), or Renovate's own readiness verdict surfaced as a label (c).

## Contradictions and how to weigh them

- **`ignoreTests: true` vs "automerge only when CI green"** — the docs' automerge model assumes tests gate the merge [11], but this repo's `ignoreTests: true` makes Renovate's status gate vacuous [8][20]. Weighing: the repo's intent (no pytest CI lane) is recorded and deliberate; the fix is branch-protection required checks (owner-side), not flipping `ignoreTests`. The planner should treat "CI green" as a **Forgejo-side** property.
- **Lesstep's "Forgejo does not check when you schedule" vs the native-automerge-at-creation design** [13] vs [6] — not a true conflict: the creation-time schedule is for *non-draft* PRs (checks arrive later → status-arrival re-check fires); for drafts the schedule 405s and Renovate's own next-run merge carries it. Weighing: trust the source-level reading [6][7][13] over any prose implication that platform scheduling "just works" for drafts.
- **`ready_for_review` action in [18] vs no `draft` field in the lab API [19]** — unresolved; [18] is a third-party bot's documented event list (may span Forgejo versions/instances), [19] is the live lab API. Weighing: design on title-prefix drafts (both [1][3] and [19] agree); verify the lab's hook UI/event payload before committing to webhook specifics.
- **[14] (2023 automerge-broken discussion) vs current support** — dated; superseded by the 17.0.2 instance and current platform source [4][19].

## Implications for the plan

1. Use **`draftPR`** (never `useDraftPR`) in packageRules scoped to the shortlist; the ready-flip is a **title-prefix strip**, and the planner must specify the exact API call the dependency-manager lane will make (PR title edit) and whether the card allows it — that is the one agent-write the ordering design needs.
2. Keep `automergeType: "pr"` (default) and `platformAutomerge: true`; do **not** switch to `automergeType: "branch"` (it would push direct-to-main commits, colliding with the repo's merge laws and the shortlist's human-visible posture) [9][11].
3. "CI green" belongs in **Forgejo branch protection** (required status checks on `main`), which scheduled and direct merges alike must satisfy [10][13] — Renovate's own gate is disabled by `ignoreTests: true`.
4. Expect **~24 h merge latency after a ready-flip** (daily pass at 06:17 UTC); if the owner wants faster, the levers are a manual merge or a `workflow_dispatch` of the Renovate job — both owner-side.
5. For AD-206, design the email trigger on the **`pull_request` webhook (closed+merged)** with **API polling as fallback**, plus the existing push+trailer join as a cross-check; verify the instance's available hook events first (one owner-side UI check).
6. Decide "approved" explicitly: recommendation from the trade-off table is **(a) ready-flip as the approval signal for low-risk shortlist members, (b) human approval reserved for `renovate` itself and keycloak** (the two with fleet-wide blast radius) — the card/owner rules, the research only frames it.
7. `minimumReleaseAge` (the successor of `stabilityDays`) is unset repo-wide; if the card wants a cooldown on the shortlist it is a new explicit decision [12][2].

## Open questions

1. Does the card authorize the dependency-manager lane to **flip PR titles** (strip `WIP: `)? The never-merge law forbids merging/closing/rebasing; a title flip is unlisted — needs an explicit ruling (it is the linchpin of ordering option (a)).
2. Lab-instance hook surface: does `git.spencerslab.com` offer the `pull_request` webhook event (and which granular types) in its repo-hook settings UI? Source-verified on current Forgejo [17]; instance-UI check pending (owner leg).
3. Does Forgejo 17 expose any native draft flag anywhere (single-PR GET, hook payloads — the `ready_for_review` action in [18] hints at something)? Design does not depend on it; confirm before building the flip on the title-prefix assumption alone.
4. Which branch-protection required checks should gate `main` for this lane (which of the repo's workflows are "required")? Owner config decision; research only establishes the mechanism.
5. `renovate`-itself automerge policy: the workflow header says its class is deliberately in no automerge list [21] — does AD-206/AD-297 intend to reverse that for the `renovate` image pin, and if so under which approval option?

## Adjacent

- PR #408 already proposes Renovate 45.41.3 over the running 45.39.1 [19][21] — the schema facts above are 45.43.1-docs-based; 45.x point releases did not touch these options (45.0.0's breaking list contains no draftPR/automerge rename [22]).
- The standing add-without-asking changelog rule (dependency-management skill) is unaffected by this ticket's changes.
- `agent-dependency-manager`'s write surface today is PR comments only (`create_issue_comment`) per AD-296 C12 — a title-flip duty would need a new tool grant (`global-forgejo` PR-update row), which is a permission change with its own audit trail (agents-sync).

## Sources

[1] https://docs.renovatebot.com/configuration-options/#draftpr — `draftPR` section: scopes, default, forgejo support, title-prefix note, `rebase!` incompatibility (docs for 45.43.1)
[2] https://docs.renovatebot.com/renovate-schema.json (45.43.1) — `draftPR` present; `useDraftPR` 0 hits; defaults (`automerge:false`, `automergeType:"pr"`, `platformAutomerge:true`, `minimumReleaseAge:null`)
[3] https://github.com/renovatebot/renovate/blob/main/lib/modules/platform/gitea/utils.ts — `DRAFT_PREFIX = 'WIP: '` (L112), title-prefix draft detection (L140-143)
[4] https://github.com/renovatebot/renovate/blob/main/lib/modules/platform/forgejo/index.ts — forgejo = gitea wrapper; native-automerge gate `>= 10.0.0-0`
[5] https://docs.renovatebot.com/modules/platform/forgejo/ — Forgejo platform support; platformAutomerge unsupported below v10.0.0; merge-style fallback
[6] https://github.com/renovatebot/renovate/blob/main/lib/modules/platform/gitea/index.ts — createPr: WIP prefix (L609-616), creation-time `merge_when_checks_succeed` scheduling + warn-only failure (L635-658), re-apply prefix on draft update (L729-731)
[7] https://github.com/renovatebot/renovate/blob/main/lib/workers/repository/update/pr/automerge.ts — checkAutoMerge gates incl. `cannotMergeReason` skipped under `ignoreTests`, `PlatformRejection`, label/pr-comment merge types
[8] https://github.com/renovatebot/renovate/blob/main/lib/workers/repository/update/branch/status-checks.ts — `ignoreTests` → unconditional `'green'` (L34-37)
[9] https://docs.renovatebot.com/configuration-options/#automergetype — `automergeType` pr/branch/pr-comment/label semantics
[10] https://docs.renovatebot.com/configuration-options/#platformautomerge — default true, forgejo supported, required-checks warning
[11] https://docs.renovatebot.com/key-concepts/automerge/ — automerge latency, one-merge-per-run law, never-merge-in-creation-run, required-reviews block
[12] https://docs.renovatebot.com/key-concepts/minimum-release-age/ — `minimumReleaseAge` ("previously known as `stabilityDays`"), timestamp behaviour, security bypass
[13] https://lesstep.com/forgejo-pull-requests/errors/auto-merge-refused/ — Forgejo merge API `merge_when_checks_succeed` semantics (checked 2026-10-24 against Forgejo/Gitea source): 201/405/409, WIP refusal, protection-check waiting, re-evaluation triggers (no title-change trigger), DELETE cancel
[14] https://github.com/renovatebot/renovate/discussions/26246 — 2023 Gitea/Forgejo automerge breakage (dated history)
[15] https://forgejo.org/docs/latest/user/actions/reference/ — `on.pull_request` types incl. `closed` ("closed or merged"), `forgejo.event` payload, `FORGEJO_EVENT_PATH`
[16] https://forgejo.org/docs/v15.0/user/repository/webhooks/ — webhook payload types (Forgejo/Gitea/Gogs), delivery headers
[17] https://codeberg.org/forgejo/forgejo/src/branch/forgejo/modules/webhook/type.go — `HookEventPullRequest = "pull_request"` + granular PR event types (source-verified)
[18] https://github.com/ArThirtyFour/forgejo-notifi-bot — Forgejo `pull_request` webhook consumer: actions opened/closed/reopened/ready_for_review, merged rendered from payload
[19] Live lab reads (2026-12-18): `GET https://git.spencerslab.com/api/v1/version` → `17.0.2+gitea-1.22.0`; `readonly-forgejo list_repo_pull_requests` → PR fields `mergeable/merged/merged_at/merge_commit_sha/merged_by/merge_base`, no `draft`; open renovate PR #408 (45.41.3)
[20] Repo `renovate.json` — `ignoreTests: true`, limits 0, existing automerge rules (keycloak coverage), `@openchamber/web` rule; `containers/coder-workspace/Dockerfile:81-83` npm ARG pins
[21] Repo `.forgejo/workflows/renovate.yaml` — `RENOVATE_PLATFORM: forgejo`, image `ghcr.io/renovatebot/renovate:45.39.1-full`, cron `17 6 * * *`, header note that the renovate-pin class is in no automerge list
[22] https://web.archive.org/web/20220531193213/https://docs.renovatebot.com/configuration-options/ — 2022-05-31 snapshot: `draftPR` present (4×), `useDraftPR` absent (0×); https://github.com/renovatebot/renovate/releases/tag/45.0.0 — 45 breaking list contains no draft/automerge rename
[23] https://github.com/renovatebot/renovate/blob/main/lib/config/presets/internal/config.preset.ts + group.preset.ts — `config:recommended`/`group:recommended` set no `minimumReleaseAge`

RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-ad-297-chore-renovate-auto-update/RESEARCH.md]
commands_run: [curl+grep renovate schema/source/tree reads => pass, readonly-forgejo list_repo_pull_requests => pass, searxng searches => pass (one 429 burst, resolved by spacing)]
deviations: none — no subagents available, so storm interviews ran inline in-session per the skill's fallback
friction: searxng 429 under parallel bursts (resolved: sequential calls + native webfetch); renovate raw-file paths moved (resolved via git-trees API lookup)
open_questions: (1) card ruling needed: may dependency-manager flip PR titles (strip "WIP: ") — linchpin of the ordering design; (2) verify lab instance's repo-hook UI offers the pull_request webhook event; (3) whether Forgejo 17 exposes any native draft flag (design does not depend on it); (4) which required status checks should gate main; (5) does AD-297 reverse the "renovate pin never automerges" posture for the renovate image itself
next_suggested: planner adopts Q3's ordering (draftPR + ready-flip + branch-protection required checks + Renovate daily automerge), rules on the title-flip grant, and picks the approval semantics per package (ready-flip for openchamber/opencode; human approval for renovate/keycloak)