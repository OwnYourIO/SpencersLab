# RESEARCH.md — AD-298 Reconcile Renovate

Research round R1, run 2026-12-18 by `agent-research` (repo-grounded; live forge + board probes included). Sources are cited inline as repo paths with line anchors and doc URLs; the probe commands are named so a later agent can re-verify rather than trust.

## R1 — renovate PR identification + bounded sweep

### R1.1 — What marks a PR as renovate-authored on this forge

Measured live 2026-12-18 via `readonly-forgejo.list_repo_pull_requests({owner:"CuratedForest", repo:"SpencersLab", state:"open", limit:100})` (envelope key is `Result`, capital R; no pagination metadata in the envelope — only `Result`):

| Signal | Measured value | Verdict |
|---|---|---|
| Head branch prefix | all 36 renovate PRs carry `head.ref` starting `renovate/` (e.g. `renovate/toolhive-operator-crds-0.x`); the 7 non-renovate open PRs all carry slug branches (`ad-252-…`, `cf-206-…`) | **Primary machine-readable signal.** `renovate.json` sets no `branchPrefix`, so the Renovate default `"renovate/"` applies (docs.renovatebot.com/configuration-options/, `branchPrefix` section: default `"renovate/"`). Config-stable, author-independent. |
| Author login | every renovate PR's `user.login` is `tms` (the RENOVATE PAT account — `.forgejo/workflows/renovate.yaml:82` stamps `RENOVATE_GIT_AUTHOR: ${{ vars.RENOVATE_GIT_AUTHOR }}` = `Renovate <tms@spencerslab.com>`, header lines 34–48); every non-renovate open PR is authored by `dev` (the pipeline PR PAT account, e.g. PR #388) | **Strong secondary signal today**, but identity-based: it moves if the PAT account moves, while the branch prefix is config-owned. Use as conjunction or corroboration, never alone. |
| PR title | `Update <dep> to v<ver>` / `Update Helm release X to vN` / `Update dependency X to vN` (`semanticCommits: "disabled"`, `renovate.json:11`) | Human-readable convention only — grouped PRs and manager-specific titles vary; never a machine filter. |
| Labels | `renovate.json:8` sets `"labels": ["dependencies"]` but **every live PR returns `labels: []`** (measured on both the list and the single-PR read) | **Not usable** — the label is not present in the live projection (either never created on the repo or stripped by the wrapper). Do not build the filter on labels. |
| Draft state | the `readonly-forgejo` PR projection (list AND `get_pull_request_by_index`, #418 key list measured) carries **no `draft`/`wip` field at all** | Draft state is unreadable through the current tool shape; if ever needed it must be parsed from the title prefix (Forgejo implements drafts as a title-prefix check — docs note under `draftPR`). Today no open PR is draft (AD-297 not landed). |
| Commit trailers | none from Renovate (`commitTrailers` unset; the `Card:` trailer is a pipeline-only convention, `pipeline-conventions` Committers' laws) | Not a renovate signal. |

**Filter shape for the reconciler:** `list_repo_pull_requests` accepts only `owner/repo/state/sort/limit/page/milestone` (tool signature measured) — there is **no server-side author/label/head filter**; the renovate filter is client-side over the returned array, i.e. `head.ref.startsWith("renovate/")` (optionally ∧ `user.login === "tms"`). The envelope carries no total count, so "did I see everything" is answered by `len(Result) < limit` — a truncated list (`len == limit`) is a report-named skip, the existing bound vocabulary (R1.2).

### R1.2 — Fitting a per-tick PR sweep into the reconcile read bounds

The reconciler's existing bound vocabulary (`.rulesync/skills/boards/SKILL.md`, Reconcile section):

- **Typed reads only** (line 224, "Per-tick inputs"): "The board reads a tick wants are the TYPED ones, never an ad-hoc reach". A forge-leg sweep is a new *typed* read on a grant the reconciler already holds — the `readonly-forgejo*` allow row (`.rulesync/subagents/agent-card-reconcile.md:74`; landed by AD-272, `.agents/plans/2026/2026-12-ad-272-chore-reconcile-forgejo-read/`). No grant change needed.
- **Cap + report, named** (line 224): `pipeline_reconcile_state`'s "byte cap bounds the answer AS RECEIVED, notes included, sections shed whole with the shed named, and the notes home is where the answer names any bound it hit — list caps, skipped Form reads". A sweep cap follows the same law: fetch `limit=N`, and when the open set exceeds N (or `len == limit`) the tick report names the cap and the skipped count. The tick report already carries counters (`running=<N> pipelines_active=<n>` plus its read source) — the sweep line joins them (`sweep=<renovate>/<untracked>/<created>/<skipped>` shape).
- **One retry, then fail-open** (control-card posture, Reconcile section: "An MCP read that fails gets at most ONE retry, then that posture; no retry loop, no stall"). A sweep failure skips the sweep and reports; it never fails the tick and never stalls it — the same degrade shape as `preload_board`'s.
- **Bounded write cadence precedent** — C13 conflict watch (line 267): the forge read rides the reconcile precompute row ("no extra forge read") and the write side is "at most one prompt per run per state change … never a re-prompt loop". The card-creation analog: at most one card per untracked PR per tick, idempotent against the live board (R1.3), and a per-tick creation cap in the same capped-five spirit as the M6 bounded forward (line 286: "capped at five per card before the human-visible flag").
- **Alternative shape worth noting:** C13's read rides the *plugin's* precompute; a sweep could likewise be precomputed plugin-side (zero reconciler reads). That is a card-runner plugin change though; the reconciler's own typed `readonly-forgejo` read is the within-grant shape and needs no plugin work. The plan should pick one, not blend.

**Sizing (measured 2026-12-18):** 43 open PRs total, 36 renovate. The nightly pass is unbounded — `prHourlyLimit: 0` and `prConcurrentLimit: 0` (`renovate.json:9-10`) — so a burst can land in one 06:17 UTC pass and the open set can grow well past today's 43. `limit=100` (one page) covers today with headroom; the cap must be report-named when hit, per the law above. Cadence is the card's own open ("Per tick (or per the cadence the plan rules)", AD-298 §A) — hourly works (renovate PRs appear once daily) but the plan owns the choice.

**No-new-failure-mode test the plan should hold itself to:** bounded `limit` + truncation reported + one retry + fail-open + idempotent tracked-check + capped creations. All six legs have in-repo precedent; none is new machinery.

### R1.3 — Interaction with AD-297 (draft intake) and what "tracked" means

**AD-297 state (verified):** live card #297 (`8H69yQ3sgyYFQ7um6`, In Process swimlane, no slug — never picked up). **No plan folder exists** — searched `.agents/plans/` on this branch and on `ad-297-chore-renovate-auto-update` (worktree clean at main's tip `1e3086a73`); the branch carries no AD-297 artifacts. The card text is the only source of its design. Its `related-to` edge points at AD-296's card.

- **§A key correction:** the card says `useDraftPR` — the real Renovate key is **`draftPR`** (boolean, default `false`, `supportedPlatforms` includes forgejo, env `REOVATE_DRAFT_P_R`→`RENOVATE_DRAFT_P_R`; docs.renovatebot.com/configuration-options/, `draftPR` section). The docs' note matters for this forge: "Forgejo, Gitea and GitLab implement draft status by checking if the PR's title starts with certain strings" — so post-AD-297 drafts are title-prefix drafts, and since the `readonly-forgejo` projection has no draft field (R1.1), **AD-298's sweep must be draft-agnostic** — the `renovate/` head-prefix filter already is. Do not build any leg on reading draft state through the current tools.
- **§B/§C:** the dependency-manager's nightly walk becomes the draft→ready gate; the auto-merge shortlist (openchamber, opencode, renovate, keycloak) is owner-side config — agents never merge (the never-merge law). AD-298 only builds the intake pipe and cites both.
- **§C claim to correct in planning:** "Low Priority is the dependency-manager's queue per AD-297's flow" is not what the current contracts say — `pipeline-role-dependency`'s walk (`.rulesync/skills/pipeline-role-dependency/SKILL.md`, "The walk" step 1) and `.agents/loops/renovate-followup.md`'s body both read **PRs from the forge directly**, not cards. The cards AD-298 creates are a tracking/queue artifact the dependency-manager contract does not currently consume. See the hazard in R1.4.

**"Tracked" once cards exist — the `PRs` field is specced but NOT live:**

- Roster spec: `scripts/provision-board.py:282` — `{"name": "PRs", "type": "text", "options": []}`, position m in `CUSTOM_FIELD_SPEC` (lines 255–283 comments: `PRs` joins as the second agent-written text field; AD-296 C04).
- Live board (measured via `get_card_details` on #297/#298): the `custom_fields` read returns the **old roster** (`slug`, `Priority`, `Max sessions`, `Provider` present; **no `PRs`**) — the AD-296 C04 roster apply is an owner-owned board leg and has not landed.
- Payload law: `preload_board` never carries custom-field *values* ("absent from the payload by design", boards skill Board context block); `get_card_details` does. So the tracked-check's two shapes are:
  1. **Degrade (today):** scan the Low Priority list's cards — `list_cards_in_list` then `get_card_details` per card (bounded to one list) — matching the PR number or `renovate/…` branch in the card description. AD-298 §A already names this fallback ("until then, card search by PR number/branch"). Put the PR number and branch **in the created card's title and description** so this scan is cheap and unambiguous.
  2. **Steady state (after the owner applies C04):** read the `PRs` field in the same per-card `get_card_details`. Idempotency then rides the field; until then it rides the text scan. Either way the check runs against the live board each pass (AD-298 §B's law) — never against a remembered set.

### R1.4 — Card-creation bounds: what the follow-up protocol transfers to a Low Priority landing, and what does not

The Follow-up cards protocol (`.rulesync/skills/boards/SKILL.md:716-725`) and the Creation law (line 19):

**Transfers unchanged:**
- **Creation law** (line 19): never `add_checklist` for the five standard sets (the live createCard rule provisions them), never `default_checked` for a convenience, never tick what the owner did not ask. Binding on "EVERY card this run creates, not only a follow-up" — the reconciler's new cards inherit it verbatim.
- **Head-insert position** (line 121): `create_card` head-inserts by default on a carrying build — newest renovate card at the top of Low Priority.
- **Always-link law** (line 288): the PR rides as a whole LINK in the card description, never a bare number.
- **Not-a-run posture** (Follow-up cards foot): the creating session claims nothing, moves nothing else, sets no fields beyond the cards it creates.
- **Per-leg probe + degrade** (Mechanics bullet): one unavailable tool never blocks the card's creation.

**Does not transfer (the amendment AD-298 §B is the vehicle for):**
- **Destination** — line 721 is explicit: "EVERY follow-up/ledger card lands in the **Inbox** list … — never Review, **never Low Priority**". AD-298 §B's Low Priority landing is the owner-directed exception; the boards Reconcile-section write bounds (line 222: "the Awaiting Answers move, the Timeout degrade, plus comments") and the Follow-up Destination rule both need the amendment written in, exactly as the card says.
- **Lineage** — `parent_id` + the child→parent `fixes` edge exist because a follow-up has a parent card. These cards' origin is a PR, not a card: no `parent_id`, no edge; the lineage rides in the description text (PR link, dep, versions — AD-298 §B's content spec). The dependency gate is unaffected (`related-to` is the sole gating type; a `fixes` edge never gated anyway).
- **Label inheritance** — "parent's labels minus Research" has no parent; created cards carry no labels unless the plan rules otherwise (labels are human-owned; agents never create/mutate them).
- **Timing gate** — "after the post-research stage and before Test Writing" is meaningless for a reconciler tick; drop it.
- **Idempotency is NEW** — the protocol's only UPSERT is `add_card_dependency`; `create_card` is not idempotent. AD-298 §B's "never create a second card for a PR already tracked; the check runs against the live board each pass" is a requirement the follow-up protocol never had — it is the sweep's tracked-check (R1.3) doing the work, and it must run **before** every creation, not once per tick against a cached set.

**Hazard the plan must rule on (found in research, not in the card):** Low Priority is a **pickup list** — the walk visits `Rework → Not Started → Low Priority` (line 117), and Inbox's safety came from its *location* in the Backlog swimlane the walk never visits (line 721: "the location law above is what keeps that list out of auto-pickup"). A created card with no `Repo:` label is eligible for this repo (default picker) and with no `Pipeline:` label is **ungated** (fail-open, step 4b) — so the next hourly tick may pick one and run it as a full coord pipeline. Options for the plan: (a) accept coord pickup as the consumption mechanism and write the card body to route the work (the card is then self-describing); (b) a gating label — human-owned, so an owner ask, not an agent leg; (c) a different landing the plan rules. This is the single design decision AD-298's plan cannot inherit from precedent — flag it as the plan's first question.

### Sources

- `renovate.json:8-13` (labels, prHourlyLimit/prConcurrentLimit 0, semanticCommits disabled, gitIgnoredAuthors), `:9-10` (unbounded limits)
- `.forgejo/workflows/renovate.yaml:34-48, 55-58, 62, 80-87` (RENOVATE_GIT_AUTHOR, cron 17 6 * * *, ROLE guard, token env)
- `.rulesync/skills/boards/SKILL.md:14, 19, 117, 121, 222, 224, 267, 286, 288, 321, 716-725` (lists, Creation law, pickup walk, reconciler write bounds, per-tick inputs/byte cap, conflict watch, bounded forward, always-link, pick-per-registry, Follow-up cards)
- `.rulesync/subagents/agent-card-reconcile.md:74` (`readonly-forgejo*` allow row)
- `.agents/plans/2026/2026-12-ad-272-chore-reconcile-forgejo-read/` (the grant's plan + DECISIONS)
- `.rulesync/skills/pipeline-role-dependency/SKILL.md` ("The walk" steps 1-3 — PR-based, not card-based)
- `.agents/loops/renovate-followup.md:11-20, 40` (nightly slot reads; body walks PRs via readonly-forgejo)
- `scripts/provision-board.py:255-297` (`PRs` text field in CUSTOM_FIELD_SPEC, position m, AD-296 C04 comments)
- `.agents/plans/2026/2026-12-cf-214-dep-alpine-helm-v3-22-2/` + `skills/dependency-management/` (PR-body Updates table + `<!--renovate-debug:-->` footer as the dep-map read)
- Live probes 2026-12-18: `readonly-forgejo.list_repo_pull_requests` / `get_pull_request_by_index` (#418) — 43 open / 36 renovate / author+head+labels+draft-field measurements; `dev-boards.get_card_details` on #297/#298 (card texts, old custom-field roster live); `preload_board` full-board scan (no AD-297/298 slug).
- Docs: https://docs.renovatebot.com/configuration-options/ — `draftPR` (default false, forgejo-capable, Forgejo draft = title-prefix implementation) and `branchPrefix` (default `"renovate/"`) sections.

### Contradictions / open points for the plan

1. **Low Priority is pickable** (R1.4 hazard) — the plan's first decision; no precedent covers it.
2. **AD-297 §C's "Low Priority is the dependency-manager's queue"** conflicts with the dependency-manager contract, which reads PRs from the forge, not cards — the plan should either align the card body with the PR-based walk (cards as tracking artifacts) or commission the contract change deliberately.
3. **AD-297 §A's `useDraftPR`** is the wrong key — `draftPR` (R1.3); AD-298 must not depend on draft state either way (no draft field in the read tier).
4. **`PRs` field not live** — the tracked-check ships in its text-scan degrade until the owner applies AD-296 C04; the plan should say which shape gates the idempotency AC.