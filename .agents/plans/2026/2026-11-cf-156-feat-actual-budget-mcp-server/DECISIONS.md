# DECISIONS — cf-156 feat-actual-budget-mcp-server

Append-only. Owner answers are binding for this ticket; do not re-ask them at a later gate.

## 2026-11-23 — kickoff facts (board-driven intake, card AD-156)

- **Type** `feat`, **Services** `home` + `agent context` — from the card's checklists, consumed as the owner's answers.
- **Slug** `cf-156-feat-actual-budget-mcp-server`; folder `.agents/plans/2026/2026-11-cf-156-feat-actual-budget-mcp-server/`. The `slug` custom field read null at claim, so this is a FRESH run, not a resume — and this slug matches the two earlier runs on the card, so a later write-back appends rather than collides.
- **Stages the card checks** (`Lifecycle`): Exploration → Pre Research → Planning → Post Research → Test Writing → Chunk Development → Chunk Review → Final Review. Unchecked: Agent Decides Research, Deployment, Single Session.
- **Stop points** (`Human in the Loop`): after Pre Research, after Planning (the plan-approval pause), after Final Review. The `Deployment` stop is vacuous because that stage is unchecked.
- **Gated legs read as UNCHECKED because the card carries the pre-cutover 11-item Lifecycle shape**, which has no `Session Rename` and no `Worktree Creation` items. Consequences accepted as doctrine, not worked around: no rename and no sessionID captured (`kickoff.coord_session: null`), no in-work mark, the claim comment carries `unnamed`, this run's slug-stack line is the bare slug, and there is **no worktree/branch — the run works uncommitted in place on `main` in `/home/coder/SpencersLab` and the coordinator makes ZERO commits**. Landing onto a branch is the owner's call alone.
- **Shared claim, by owner word only.** The `Local` pipeline was occupied by a live run (`ses_df6dcd46bffeG0el3qCKVmGh2X`, claimed 16:07:16Z). A run never decides to share on its own, so the choice was put to the owner, who authorized co-tenancy for this one claim (`shared: true`, setId `5d58d120…`).

## 2026-11-23 — model routing (owner override)

- Card route from `Model(s)` = Qwen Dense + Local is `gpu-ai/qwen3.8-27b-radiance`; it answered a loud 502 peer-proxy error (the q27 pod is parked at `replicas 0`). First `agent-explore` died on it, wrote nothing.
- Interim: the documented hosted fallback for the same dense family, `openrouter/qwen/qwen3.8-27b` — said out loud, never a silent switch. That is the model the completed Exploration scout ran on.
- **Owner then instructed: "use gpu-ai radiance tp2 27b for the model the subagents use."** Both tiers now ride `gpu-ai/qwen3.8-27b-radiance-tp2` for every launch from Pre Research onward. Kickoff/owner choices override `pipeline-models` defaults.
- Recorded, not assumed: git renders `gpu-ai-radiance-q27-tp2` at `replicas 0` and llama-swap neither health-checks nor hides peers, so an unscaled lane answers the same loud 502; this session has no kubernetes surface to pre-probe it. The research launch on that lane served cleanly, which is evidence the scale act landed.
- Deviation kept in the open: the Exploration scout is NOT re-run on the new lane, because duplicating a live subagent's work is forbidden and both would race on `EXPLORE.md`. Strict parity is available on request.

## 2026-11-24 — lock reap and owner-authorized takeover

- The shared `Local` claim was reaped at `2026-11-24T01:19:58.999Z` while the run sat paused at its own checked `Pre Research` stop point — the 2h stale clock does not freeze at stops.
- Exactly ONE sanctioned question was asked ("may I continue anyway?") and the owner answered YES. The resume is a **fresh claim under the card-id key** (`pipelines:[itMHzqvEWzc6LAWvh]`, setId `fd1d1121-7591-4ef1-896e-be6b2e394096`), never a self-reclaim of the reaped label. Card stayed in **Executing**; the co-tenant's holder was left untouched; this run releases only its own.

## 2026-11-24 — owner answers from the batched plan-question round (BINDING)

1. **Server: `agigante80/actual-mcp-server`.** Chosen over s-stefanov (294★, single-budget), henfrydls (officially listed, single-budget, no public image), KazeFreeze and type0labs (thin), and over a custom in-repo container. It is the only mainstream server that spans multiple Actual servers in one deployment, ships the full write surface this ticket names (in-place splits that preserve `imported_id`/`cleared`, paired transfers, import-with-dedupe, budgets, rules, schedules, ActualQL reads), has a current GHCR image, and offers a read-only tier.
2. **"Reconcile the lists" = IMPORT-reconciliation** (dedupe by `imported_id`, `mergeTransactions`, `cleared` flag). **Statement-balance "lock" (`reconciled`) is NOT in scope.** Recorded consequence: no custom code chases an undocumented flag, and the archived guitarbeat `reconcile-account` tool stays a dead end by decision.
3. **Export semantics pinned:** the two lists are a **bank/statement export** (payments grouped) versus **Actual's own item-level, not-yet-bank-balanced transactions**. The agent reads the statement file, compares it against Actual, then splits/assigns inside Actual. On this answer upstream tools suffice — the custom-container branch is closed unless planning finds a gap.
4. **Auth: upgrade all three instances to 26.12+ for revocable, budget-scoped API keys.** The owner chose this over the interim session-token path. Constraints the plan must carry, not fight: (a) this puts a server-version change on the *existing* default + bri instances inside this ticket while the MCP surface stays wuulf-only; (b) the repo's hard rule forbids hand-bumping image tags — pins are Renovate's, so the upgrade lands as a Renovate-tracked pin move; (c) the 26.12.0 landing is an 8/10 **inference** from merge dates, not a release note, so if 26.12.0 is not published yet the API-key wiring is gated on it and the plan must say so instead of inventing a fallback.
5. **Scope: WUULF ONLY** — one budget, one deployment. (The owner declined the all-three registry, accepting that default/bri get MCP entries later.)

## 2026-11-24 — owner-owned external step (flagged, never executed by this run)

- A third host needs a **live Keycloak mutation**: client `actualbudget` in realm `SpencersLab` currently carries redirect URIs only for `budget.` and `bri-budget.spencerslab.com/*`; `https://wuulf-budget.spencerslab.com/*` must be added to redirect URIs **and** web origins. That is outside this repo, needs an `admin-*` surface the run does not self-authorize, and is therefore the owner's ops step. The plan must name it as a prerequisite, not a chunk task.

## Deferred / open at planning time

- Whether `reconciled` is settable via undocumented SDK/DB paths (B2) — moot by decision 2, do not spend a chunk on it.
- `ACTUAL_TOKEN_EXPIRATION` and whether 26.10.0 truly disables password login under OIDC enforce (B3) — only relevant if decision 4's upgrade leg slips; verify live rather than trusting an MCP author's README.
- Upstream image fit against the hivetools non-root/65532 podTemplateSpec (B6) — a dev-time check.
- Budget-switching cost inside one process (B5) — mostly moot under the wuulf-only scope.

## 2026-11-24 — plan approved at the pause; OQ answers (BINDING)

- **Plan approved AS WRITTEN** by the owner, accepting that the 26.12.x gate makes C02 **inert at first fire**: wuulf ships and goes live; the MCP server + credential plumbing lands with the ExternalSecret unready and the pod unable to start — a designed VISIBLE failure, no session-token fallback (binding #4 stands). `Post Research` verifies publication.
- **OQ1 answered AGAINST the plan's best guess — SPLIT the credentials into two Bitwarden items.** Proposed stems for the planner to adopt or name better, keeping the repo's one-item-per-convention rule: `actual-budget-mcp` (LOGIN, `password` = a random MCP-side Bearer token, mintable today, independent of 26.12.x) **and** a second item holding the wuulf budget-scoped API key (only mintable after the version leg). Consequences the rework must carry: TWO `OVERRIDE_VIA_CUSTOM_VALUES` sentinels in the home service values, TWO real-UUID mirrors in `custom-values/home/prod-values.yaml` (the 1:1 check counts both), and the ExternalSecret wiring split per item rather than one item with two target keys. The owner took the cleaner rotation story over the one-item shortcut.
- **OQ2 answered as the plan guessed:** the key is minted with FULL documented-workflow scope (reads + import/merge/split/transfer/assign + rules/budgets) and `MCP_READ_ONLY=true` is the server-side boundary. Two controls: the flag restricts today, the credential caps blast radius if the flag flips. No re-mint needed to enable the write tier later.
- Rework sequence, recorded so nobody skips it: Post Research → `agent-plan` folds the OQ1 split (+ any Post Research delta) into the plan file and `chunks/C02.md` → `plan_status: approved` → post-plan card write-back (the `slug` field gets the BARE slug, because this run is rename-skipped; the Priority stamp; every unchecked checklist item deleted) → Test Writing → C01 → C02 → Final Review.

## 2026-11-24 — POST RESEARCH INVALIDATES A PLAN PREMISE (needs owner ruling)

`agent-research` (TP2 lane) re-verified the planning-time facts and the re-verification did not hold. Recorded, with confidence scores, in `RESEARCH.md`'s "Post Research (2026-11-24)" section (sources `[27]`–`[55]`, appended to the existing numbering).

- **The blocker is the credential, not the version flag.** Current agigante80 (`0.35.2`) is **password-only**: no `sessionToken` and no API-key variable exists in its source, docs, history or tracker, and **no open issue requests one** (10/10). The plan's `BUDGET_<name>_SESSION_TOKEN` was invented. Because a fresh wuulf instance lands in the OIDC-only shape with no password line, **agigante80 cannot connect to wuulf at all** — and that is true independently of when 26.12.x ships. The `26.12+ API keys` ruling (binding #4) is therefore *necessary but not sufficient*: the chosen server has no door for the key to come through.
- **The transport fact that decides it:** budget-scoped API keys are documented as being **passed as `sessionToken`** (9/10) — per-budget `actual_[43]`, stateless per-request, no TTL, individually revocable, only opt-in is `bank-sync-global`, and the full documented-workflow scope IS mintable (so OQ2 is resolved with no conflict). So the question for any candidate server is narrow: **does it expose a sessionToken-shaped env var?** If yes, the 26.12 key rides it with no code change. agigante80 answers no.
- **`0.4.2` was a stale pin.** The planner's "newest stable versioned GHCR tag, queried 2026-11-24" was wrong: `0.4.2` published **2025-12-31** and bundles SDK **25.12.0**; `0.35.2` has been latest since **2026-11-22** and bundles **26.11.0** with an advisory-only, fail-open server guard (26.12.x sits inside the supported range, so it will not even warn). Whatever server is chosen, the pin must come from the registry's real latest, not a lexicographic guess.
- **B6 resolved by evidence:** the image starts as root by design; the hivetools non-root/65532 shape works **only** with `fsGroup: 65532` plus `MCP_BRIDGE_DATA_DIR` pointed at the PVC mount — and `fsGroup` is absent from the repo's standard block. 5Gi stays an assumption: no upstream size guidance exists.
- **26.12.0 is still unpublished** (10/10, four live sources agree). Earliest signal: the npm nightly `26.12.0-nightly.20261124` plus five `upcoming-release-notes/` API-key fragments. Recheck early December 2026.
- **Two live-cluster facts the run did not act on:** the `01-enable-openid` initContainer fails on **every** startup of `home-actualbudget` and `home-bri-budget` with `Missing script: enable-openid` (the SSO enable rides the auto-bootstrap path instead), and the `ACTUAL_OPENID_ENFORCE` "password login disabled" claim sourced from an MCP author's README is **disproven at the endpoint level by Actual's own source** (RESEARCH blind spot B3 closed). Neither is a chunk; both belong in the final summary for the owner.

`plan_status` is set to **needs-replan**. C01 (the wuulf instance) is untouched by any of this and stays approved; only C02's server/credential decision moves. Binding #1 (the server pick) is re-opened **only** because new evidence contradicts its premise, and the re-open belongs to the owner, not to this run.

## 2026-11-24 — planning-time verification that changes the auth story

- **26.12.0 is NOT published** (planner, 2026-11-24, live checks): GitHub releases for `actualbudget/actual` top out at `v26.11.0` published 2026-11-02; npm `@actual-app/api` `latest` = 26.11.0, `nightly` = 26.12.0-nightly.20261124. RESEARCH's 8/10 inference is confirmed as "not yet", so the API-key wiring is genuinely gated, not merely unimplemented.
- **MCP image pin chosen: `ghcr.io/agigante80/actual-mcp-server:0.4.2`** — newest stable versioned GHCR tag, queried live; `latest`/`main` rolling aliases deliberately not used; Renovate-tracked via the plain-image custom manager.
- The auth/version leg is **not a chunk**: its repo-side file work lives inside C02, and the version move itself is a Renovate PR the owner merges (hard rule: never hand-bump pins) plus owner mint acts. Carried consequence of binding #4: the shared pin move re-renders **all three** instances while the MCP surface stays wuulf-only.

## 2026-11-24 — replan rulings after the premise conflict (BINDING)

- **C02 server changed to `s-stefanov/actual-mcp`** (owner answer, after `agent-research` proved agigante80 is password-only with no `sessionToken` slot). Why it fits now: it already accepts a credential in the sessionToken slot, so binding #4 (26.12+ budget-scoped API keys) is satisfied the day the keys ship — by **dropping the key into the same variable, with no code change and no session-token stopgap**, which is exactly the auth ruling the owner made. It is active (294★, pushed 2026-11-23), e2e-tested against a real server, speaks stdio + streamable HTTP, carries Bearer auth on the MCP side, and exposes writes behind an opt-in flag. Its former downside (single budget) is moot under binding #5 (wuulf only). Standing caveats for dev: its Docker Hub image **lags the repo** (2026-10-20 vs 2026-11-23) so the pin must be taken from a live registry query, never from a lexicographic guess — the `0.4.2` mistake repeats if nobody checks; and the hivetools non-root/65532 fit is unverified (B6's `fsGroup` finding carries over as a check, not a conclusion).
- **agigante80 is dropped, not postponed.** Recorded so a later reader does not "restore" it: its multi-budget registry was the only reason it won, and the owner declined that scope. If a future ticket wants default/bri/wuulf in one server, the premise re-opens then.
- **C01 gains one scoped criterion: the `enable-openid` defect is fixed for WUULF ONLY.** The initContainer fails on every startup of both existing instances with `Missing script: enable-openid` (the SSO enable is actually carried by the auto-bootstrap path). The owner wants wuulf to come up without the broken step, and explicitly **not** a shared-chart change: the fix must land in wuulf's per-instance values, leaving `home-actualbudget` and `home-bri-budget` untouched. If the planner finds that no per-instance override exists and a shared-chart edit is the only way, that is a fresh question for the owner, not a licence to edit the shared chart.
- **OQ2 (API-key scope) and OQ1 (split credential items) are unchanged** by the server swap: full documented-workflow scope with the server-side read-only flag as the boundary, and two Bitwarden items (Bearer token / budget-scoped key). The variable names the plan references must be re-derived from the s-stefanov surface, not inherited from agigante80's (`MCP_BRIDGE_*`, `BUDGET_N_*` are the wrong project's names).
- Post Research remains authoritative on the gate: **26.12.0 is not published** (recheck early December 2026), API keys are minted per-budget and passed as `sessionToken`, and until then the MCP server cannot reach wuulf. The inert-until-the-key-lands framing survives the server swap; only its cause changes from "waiting on upstream to add a slot" to "waiting on Actual to ship 26.12.x so the slot has something revocable to hold".

> **Note on ordering:** the block headed **"planning decisions (agent-plan)"** further below is the planner's own log from BEFORE the replan rulings above it. Its agigante80 pin line and its "OQ1 one-item" naming are **superseded** by the replan rulings (server = s-stefanov, credentials = two split Bitwarden items). Kept verbatim as history, per the append-only rule.

## 2026-11-24 — C02 lands KNOWINGLY INCOMPLETE (owner ruling, deviates from the done-gate)

- **The blocker is data, not code.** C02's `custom-values/home/prod-values.yaml` leg needs two real Bitwarden **item UUIDs**, and the items do not exist yet. A UUID is issued by Bitwarden when an item is created, so it is the one value in this chunk that cannot be derived, looked up or deferred to a render — and a fabricated one would satisfy s6's *form* assertion while producing an ExternalSecret that points at nothing. The option was put to the owner (create both items and supply the IDs / implement incomplete / close on C01) and the owner ruled: **implement C02 now, leave it knowingly incomplete.**
- **What that means concretely, so nobody later reads it as a bug.** C02's entry, its two ExternalSecret templates and its PVC template land; the two UUID mirrors stay unwritten, so the repo's 1:1 sentinel↔custom-values convention is **deliberately violated on these two keys only** and the suite's s6 legs stay RED. The chunk therefore **cannot reach `done`**: it is recorded `dev_done_blocked`, and the Final Review covers it as a partial delivery by ruling, not as passing work.
- **The inert shape is unchanged and still visible.** Unresolved sentinels render the literal placeholder into the two NEW ExternalSecrets → both stay unready → the MCP pod cannot start. Verified scope limit: the two sentinels are new top-level keys, so they touch nothing on the existing instances; the acceptance bar for this chunk includes proving no pre-existing resource gains a sentinel or loses a mirror (the 8-sentinel baseline must still be 0 unmirrored, and `bri-budget`/`home-actualbudget` renders must be unchanged).
- **What closes it, in order:** (1) the owner mints the two LOGIN items and merges their UUIDs into `custom-values/home/prod-values.yaml` under `wuulf`-style nesting used by the existing entries — this is the remaining repo edit, one line per item; (2) the 26.12.x pin move lands via Renovate and the owner merges it; (3) the owner mints the wuulf budget-scoped API key into `actual-budget-mcp-key`'s password; (4) `--enable-write` is flipped when the read-only tier has proved itself. Steps 2–4 are owner ops; step 1 is the only thing that keeps this ticket's tests red.
- **Not an invitation to guess:** no session-token stopgap (binding #4), no invented Bearer token value in git, no shared-chart edit, no Keycloak or Bitwarden mutation by this run. If a dev or review step needs any of those to proceed, it stops and escalates instead.

## 2026-11-24 — planning decisions (agent-plan)

- **Chunk shape: two dev chunks (C01 the instance, C02 the MCP server); the auth/version leg is NOT a chunk.** Evidence: the auth leg's repo-side work (the credential plumbing — the ExternalSecret's second data entry, the per-budget credential env var) is the SAME file set as C02 (the `mcp` entry's env + the same ExternalSecret template); a split chunk would edit the same block under the uncommitted in-place posture, where the review surface is the working diff. The version leg is a Renovate-tracked pin move (never hand-bump) + the owner's mint acts — carried as plan Prerequisites 3–4, not a chunk task. C01 → C02 wave order: the BUDGET registry URL resolves against C01's in-cluster Service (data dependency) and sequential waves keep the working-diff review clean.
- **26.12.0 verified NOT published at planning time (2026-11-24):** GitHub releases top out at `v26.11.0` (published 2026-11-02); npm `@actual-app/api` `latest` = 26.11.0, `nightly` = 26.12.0-nightly.20261124. RESEARCH's 8/10 inference is confirmed as "not yet". The API-key wiring is gated on 26.12.x publication; verification handed to the Post Research round; no session-token fallback (owner rejected).
- **agigante80 pin `ghcr.io/agigante80/actual-mcp-server:0.4.2`** — the newest stable versioned tag in the GHCR registry (queried 2026-11-24; `latest`/`main` are rolling aliases, not used). Renovate-managed via the plain-image custom manager (semver-parseable).
- **Naming (conventional, OQ1):** the MCP server entry `hivetools.mcp.actual-budget` and the Bitwarden item `actual-budget-mcp` (LOGIN `password` = a random MCP-side Bearer token; custom field `api_key` = the budget-scoped key) — the `wekan-mcp` precedent. A rename is a two-line edit + the item name.

## 2026-11-24 — rework fold (agent-plan) — plan of record reworked in place

- **OQ1 stems adopted as proposed:** `actual-budget-mcp` (Bearer token, mintable today) + `actual-budget-mcp-key` (budget-scoped API key, mintable only after 26.12.x) — two LOGIN items, one ExternalSecret per item, two top-level sentinels, two UUID mirrors (the 1:1 check counts both). The owner's "adopt or name better" was answered by adopting.
- **R2 resolved WITHOUT a blocking owner question.** The replan ruling's fallback ("if no per-instance override exists and a shared-chart edit is the only way, that is a fresh question for the owner") never fires: `charts/actualbudget/values.yaml` defines **no** initContainers (verified 2026-11-24) — the broken `01-enable-openid` step (`npm run enable-openid --prefix /app || true`; fails `Missing script: enable-openid` on the 26.10.0 image) exists ONLY in the umbrella's instance-1 `actualbudget:` block (`services/home/prod/values.yaml:912-919`). The wuulf `chart:`-field copy inherits only the chart's values → comes up without the broken step **by construction**; SSO enablement rides the auto-bootstrap path (live-verified). `charts/actualbudget/values.yaml` untouched; `home-actualbudget` and `home-bri-budget` untouched. Recorded fallback if the criterion ever fails (a future chart change adds an initContainer; app-template has no negative container override): candidate A = a shared-chart gate (blast radius: every `chart:`-field actualbudget deployment re-renders — the owner explicitly rejected a shared-chart change), candidate B = accept the swallowed failing initContainer (`|| true`; the live instances already operate with the step failing). C01 Notes, not a blocking open question.
- **s-stefanov surface grounded at planning time (2026-11-24, README at master):** image `sstefanov/actual-mcp` (Docker Hub); `--sse` = streamable-http; `--enable-bearer` requires the `BEARER_TOKEN` env; `--enable-write` enables write-access tools (its ABSENCE is the first tier's boundary); `ACTUAL_SESSION_TOKEN` takes precedence over `ACTUAL_PASSWORD`; `ACTUAL_SERVER_URL`; `ACTUAL_DATA_DIR` (default `~/.actual`); `ACTUAL_BUDGET_SYNC_ID` (optional — deliberately NOT set; the key's per-budget-file grant selects wuulf); `ACTUAL_SYNC_TTL_MS` default 60000 (stays at default); the `--port <PORT>` flag exists but the default listen port is not stated as a default; `--test-resources` reports connection errors immediately at startup.
- **Dev-time verification items (C02 Notes, each with its check to run — never invent a value):** (1) the tag — a live Docker Hub registry query, newest published by the registry's own ordering/date (the image lags the repo: 2026-10-20 vs 2026-11-23; the `0.4.2` lexicographic trap); (2) the default HTTP port — read the repo source's port handling; pin `--port <verified>` if not 3000; (3) a read-only flag beyond the absence of `--enable-write` — grep the repo's argument parsing; (4) the image's entrypoint/user — `Dockerfile` + manifest `config.User`; derive the securityContext (the agigante80 `fsGroup: 65532` finding is NOT inherited); (5) the `BEARER_TOKEN` env wiring — confirm against the repo source.
- **B3 assumption stripped** (Post Research C-post-2, the "POST RESEARCH INVALIDATES" block): the `ACTUAL_OPENID_ENFORCE` "password login disabled" claim is disproven at the endpoint level; no plan text relies on it. The `enable-openid` defect fact stands and is C01's R2 criterion.
- **Inert reframed per the replan rulings' gate line:** the cause is now "waiting on Actual to ship 26.12.x so the slot has something revocable to hold" (26.12.0 unpublished — Post Research confirmed; earliest signals: the npm `nightly` stamp + five `upcoming-release-notes/` API-key fragments; re-check early December 2026). No session-token stopgap; the write-tier flip is a values change with no re-mint (the full-scope key covers it, OQ2).
- **Plan of record reworked in place** (the same dated file — never a second plan file): Goal / Out of scope / Verified / Prerequisites / Commands / Chunks / Open questions (resolved note) / Risks re-folded; `chunks/C01.md` gains the R2 criterion (AC2 + the s4 test + the Notes fallback); `chunks/C02.md` rewritten for the s-stefanov surface (all agigante80 names gone — `MCP_BRIDGE_*`, `BUDGET_N_*`, `MCP_READ_ONLY`, 3600, 0.4.2 as a pin); test numbering coherent across the one script (C01 s1–s4, C02 s5–s7). `plan_status` → draft (no blocking owner question); next = the plan-approval pause, then Test Writing → C01 → C02 → Final Review (the recorded rework sequence, the OQ-answer block of this same date).

## 2026-11-24 — C02 dev-time verification items (agent-dev, C02; verified, never invented)

All five C02 Notes dev-time items resolved with real checks (query
2026-11-24T21:24:50Z; source = s-stefanov/actual-mcp default branch `main`,
compared identical to `master` for the files fetched; Docker Hub tags API +
registry manifest — never memory or string sort):

- **1. Image tag: `v1.15.1`.** Docker Hub tags API for `sstefanov/actual-mcp`
  (22 tags total, all on page 1): newest *published* tag by the registry's own
  `tag_last_pushed` ordering = `v1.15.1` (pushed 2026-10-20T04:59:14Z; 3 s
  before the `latest` alias, i.e. the same build — the image-lags-repo fact
  holds: the repo default branch's `pushed_at` 2026-11-24T20:55:10Z is
  post-v1.15.1 unreleased work). Corroborated by the repo HEAD
  `package.json` `version` == `1.15.1`. No lexicographic trap (semver-newest
  too). **Carried fact (plan risk leg): the image bundles
  `@actual-app/api` exactly `26.10.0` — a pin, not a caret**, so it will not
  self-heal to 26.12.x when the version leg lands; the server-side key routes
  carry the key, but the image-side SDK pin stays a drift risk for the
  post-sync canary (`--test-resources` + `tools/list`).
- **2. Default listen port: 3000.** `src/index.ts`:
  `const resolvedPort = port ? parseInt(port, 10) : 3000;` +
  `app.listen(resolvedPort)`; the registry manifest's `ExposedPorts:
  3000/tcp` agrees. → `mcpPort: 3000`, and no `--port` arg (the Notes
  condition "pin `--port <verified>` if the default is not 3000" did not fire).
- **3. No dedicated read-only flag exists.** The full `parseArgs` flag set is
  exactly `--sse`, `--enable-write`, `--enable-bearer`, `--port`,
  `--test-resources`, `--test-custom` (booleans default false; `--port` a
  string); the write surface is `createServer({ enableWrite })` off
  `--enable-write`. The first tier's boundary (the owner ruling) is the
  absence of `--enable-write` — confirmed to be the ONLY write control.
- **4. Image user: root by default, no user-switching wrapper; chosen shape
  = repo-standard 65532 non-root block + pod-level `fsGroup: 65532`.**
  The Dockerfile has no `USER` line; the registry manifest (amd64,
  `v1.15.1`) has `config.User: null`, `Entrypoint: ["node", "build/index.js"]`
  (bare node — no su-exec/PUID logic, so the agigante80 entrypoint finding
  is NOT inherited), `WorkingDir: /app`, and `TMPDIR=` baked EMPTY (the
  Dockerfile's `mktemp -d` trick left nothing in the final image). The app's
  only filesystem write is `ACTUAL_DATA_DIR` (the app itself
  `fs.mkdirSync(dataDir, {recursive: true})` + the SDK budget cache; no
  temp-file usage anywhere in `src/`). Hence the pod-level `fsGroup: 65532`
  (group-writable PVC mount) is the SOLE write enabler needed, and the
  65532 non-root block (as in every other hivetools entry) + fsGroup is the
  chosen shape — re-derived from this image's real write surface, not
  inherited from agigante80 (whose root-by-design + su-exec entrypoint does
  not exist here). The pod-level `fsGroup` shape is established in-repo by
  the hivetools `renovate` entry.
- **5. Bearer wiring: environment, not an arg.** `src/index.ts`: the express
  middleware reads `process.env.BEARER_TOKEN` (401 absent/wrong token; 500
  unset) on `/sse`, `/`, `/mcp`, `/messages`, gated by `--enable-bearer`.
  `src/integrations/actual/connection.ts` reads
  `process.env.ACTUAL_SESSION_TOKEN` into the SDK init config (the
  sessionToken slot) and `ACTUAL_BUDGET_SYNC_ID` falls back to
  `budgets[0].cloudFileId` — with the single granted budget file the wuulf
  budget auto-selects, so that env stays deliberately absent (the plan's
  ruling).

## 2026-11-25 — C02 review outcome (APPROVED on the implemented surface, by ruling)

- **Verdict semantics, recorded so "APPROVED" is never over-read.** The reviewer approved *the implemented surface* and confirmed the suite's only two red checks are the two ruled-out `custom-values` mirrors. The chunk is **not** `done` and cannot become `done` while the owner-side UUIDs are outstanding; `STATE.json` carries it as `dev_done_blocked`, with `last_verdict` stating that scope in words.
- **The regression bound was confirmed independently, not inherited from the dev:** 10 top-level sentinels with the 8 pre-existing still 0-unmirrored, unmirrored bounded to precisely the two new keys, no sentinel VALUES anywhere in `custom-values`, `home-bri-budget` rendering unchanged, and `home-actualbudget` **still carrying the broken `01-enable-openid` step**. Nothing was repaired outside wuulf.
- **A plan-text error found and judged, not silently absorbed.** The plan's single hivetools render cannot contain the two new ExternalSecrets: service-specific ExternalSecret templates live in `services/<svc>/prod/templates/`, while `charts/hivetools/templates/` holds only chart-scoped ones (`mcp-sso`, `postgres-mcp-*`). The dev's substitute proof — the home-umbrella render plus the suite's file-presence/boilerplate asserts — was assessed as **fully covering AC1/AC2 without weakening them**, since those templates are unconditional and their only dynamic content is the UUID. The approved plan file stays as approved; the finding lives here rather than being edited into a signed artifact.
- **The SDK-pin consequence is now a standing close-out obligation attached to Prerequisite 3.** `v1.15.1` bundles `@actual-app/api` **exactly `26.10.0` — a pin, not a caret**, so the image will **not** self-heal when the 26.12.x server pin move lands. Whoever executes leg 3 must re-check for an s-stefanov release carrying a 26.12+ SDK (none exists at `v1.15.1`); until then the only runtime guard is the `--test-resources` + `tools/list` canary. The plan's Risks names the drift hazard but not this sharpness.
- **Deferred, not a change demand:** the new `mcp.actual-budget` entry omits the commented `# oidc:` "OIDC temporarily disabled (2026-09)" marker every pre-existing hivetools entry carries. Functionally the same opt-out (no `oidcConfigRef` in the render), but a future platform-wide OIDC re-enable grep will not surface this server. A later touch should add the marker for consistency.
- **All five dev-time values were spot-verified upstream at the tag itself** — tag by the registry's own `tag_last_pushed` plus repo `package.json` corroboration; port 3000 in source and manifest; the complete six-flag set proving `--enable-write`'s absence is the *only* write control; no `USER`, bare `node` entrypoint, empty baked `TMPDIR`; `BEARER_TOKEN` from `process.env`. The agigante80 root/su-exec conclusion was confirmed **not** inherited: the 65532 + `fsGroup` choice derives from this image's own write surface.

## 2026-11-26 — C03 replan: the owner's four instructions (binding) + the gate/naming decisions

### The owner's four instructions (2026-11-26, verbatim record, binding — folded as C03, not re-litigated)
1. Remove `wuulf-budget: enabled: true` from `services/proxy-remote/prod/values.yaml`
   (owner's words: "so I don't want anything on proxy-remote yet") — wuulf stays on
   proxy-local.
2. Use `actualbudget-mcp-key: 29e97ab5-db7f-4214-affd-b50e0032788d` and
   `actualbudget-mcp-bearer: 075f18ca-a137-415a-9296-b50e0033589c` — rename both
   `bitwardenIds` sentinels, both ExternalSecret templates/resources and their
   `remoteRef` item names to the owner's spelling; use these UUIDs.
3. Move the two ExternalSecret templates (and, if judged correct, the PVC — state and
   justify explicitly) from `services/home/prod/templates/` into
   `charts/actualbudget/templates/`.
4. Add both UUIDs to `custom-values/home/prod-values.yaml`.

### Decisions (recorded with the grounding that settled them)
- **Per-instance opt-in gate, chart default off.** `mcp: {enabled: false}` (new key,
  chart default) in `charts/actualbudget/values.yaml`; the `wuulf-budget:` per-instance
  block sets `mcp: {enabled: true}`; the moved templates gate on
  `{{- if index .Values "mcp" "enabled" }}` (nil-safe `index` access — the same access
  shape as the chart's own `pvc-data-default.yaml` name expression). Precedents: the
  `shared-storage` conditional-template pattern (`storage-and-secrets.md` §2 — chart
  declares the default map, the template uses `index` access); the `enabled` nil-safe
  gate vocabulary (`appset-charts.yaml:17-18` comment referencing the hivetools
  pattern). The hazard the gate exists for: `chart: actualbudget` is consumed by
  **two** Applications — `bri-budget` and `wuulf-budget` (the only two `chart:`
  consumers in `services/`, verified 2026-11-26); an unconditional move would render a
  second copy of the same-named ExternalSecret + PVC into the **bri** release — the
  documented two-Application sync-fight hazard. `home-actualbudget` cannot render the
  chart's templates by construction (the umbrella's `Chart.yaml` carries seven
  `app-template` dependencies, one aliased `actualbudget`, and **no** `actualbudget`
  chart dependency — verified 2026-11-26), so it renders NONE without any gate.
- **Release-prefixed, collision-safe names.** `{{ .Release.Name }}-mcp-key` /
  `-mcp-bearer` / `-mcp-data` (rendering `home-wuulf-budget-mcp-*` for the wuulf
  release; the appset release-name convention is `<category>-<appName>` — consistent
  with the entry's existing hardcoded `http://home-wuulf-budget.default.svc:5006`).
  Precedent: `charts/zigbee2mqtt` — a `chart:`-multi-instance chart (deployed three
  times: `zigbee2mqtt` / `zigbee2mqtt-coord` / `zigbee2mqtt-remote`) whose
  `secret-zigbee2mqtt.yaml` and `pvc-zigbee2mqtt-default.yaml` name their objects
  `{{ .Release.Name }}`-prefixed. Consequence proven in the C03 AC: a second instance
  enabling the gate renders `home-bri-budget-mcp-*` — **no object name shared** with
  the wuulf release, so the gate can never cause a sync-fight.
- **The PVC moves too (instruction 3's "if judged correct" — judged YES, justified).**
  The data PVC is part of the MCP-side resource set (the SDK budget-cache claim the
  mcp pod mounts at `/data`); gating it with the same key keeps all three MCP objects
  owned by the one Application that enables the gate, so no Application owns an object
  nobody uses. The bri release's **own** data PVC (the chart's pre-existing
  `pvc-data-default.yaml`, rendering `home-bri-budget-data`) is untouched and
  coexists with the gated template.
- **`deletionPolicy: Delete` on the two credential ExternalSecrets — a named part of
  the moved shape** (the mcp-servers.md Techniques recommendation; the repo-wide
  convention: `secret-argocd-mcp.yaml`, `secret-grafana-mcp-token.yaml`,
  `secret-grafana-mcp-admin-token.yaml`, `secret-postgres-mcp.yaml` all carry it,
  under `target:` beside `creationPolicy`).
- **Injection path after the move (stated, not re-derived in dev).** The sentinels
  move from the home service values' top-level `bitwardenIds` into a **new**
  `bitwardenIds:` map in `charts/actualbudget/values.yaml` (the lowest merge tier);
  the real UUIDs stay at the **top level** of
  `custom-values/home/prod-values.yaml`, where the appset merge
  (`appset-charts.yaml:101-123`: per-app custom > service-wide custom > service-level
  globals > base values) overrides the chart tier — the same injection that resolves
  `actualbudget-sso-secret` today. Per-app `custom-values` blocks
  (`wuulf-budget: bitwardenIds: …`) land as **nested** keys in chart values and never
  feed the chart's top-level map — so **no per-app MCP UUID blocks are added**; the
  two top-level UUIDs are the only mirror. The 1:1 check is re-pinned to count the
  chart sentinels (both files 1:1, GREEN with the owner's UUIDs).
- **Name→UUID mapping (OQ3, name-derived best guess, impact named).** The owner
  supplied names + UUIDs without restating roles; the plan wires by name semantics:
  `actualbudget-mcp-key` = the budget-scoped API key → `ACTUAL_SESSION_TOKEN` (the
  "key" naming is this plan's own across binding #4 / Prerequisite 4 / C02; the old
  `actual-budget-mcp-key` item is its direct dash-normalized successor);
  `actualbudget-mcp-bearer` = the MCP-side Bearer token → `BEARER_TOKEN`. If the
  roles were minted swapped, the fix is a two-line `secrets:`/`remoteRef` swap —
  **no re-mint, no item change** — and the failure mode is visible, not silent (the
  pod 401s at startup; `--test-resources` surfaces it).
- **C01's AC3 is recorded as a CHANGED requirement, not a re-opened chunk.**
  Instruction 1 removes the proxy-remote leg from C01's grep trio (C01 is `done`; the
  post-hoc revision is recorded in the plan's Open questions, the suite's s2 leg is
  re-pinned to an **absence** assertion by the Test Writing session, and the plan's
  `## Commands` trio is updated in place).

### Verified at replan time (2026-11-26, grounding the decisions above)
- **The C01/C02 surface is branch-only — nothing of it is live.** Targeted live gets
  (readonly-home-kubernetes): PVC `actual-budget-mcp-data`, PVC `wuulf-budget-data`,
  ExternalSecret `actual-budget-mcp`, ExternalSecret `actual-budget-mcp-key`,
  MCPServer `mcp-actual-budget` — **all five not found** (the branch is unmerged;
  ArgoCD tracks `main`). Consequence: the template move prunes **no live object** —
  the `values-and-appset.md` ownership-flip hazard (prune-before-adopt credential
  gaps, orphaned target Secrets) does not fire; every object is a pure creation at
  first post-merge sync. One residual, self-healing window: at first sync the mcp pod
  can start before `home-wuulf-budget-mcp-data` exists → Pending until the `wuulf-budget`
  Application syncs the PVC; the next ArgoCD loop recovers it. No action needed.
- **The standing-constraint comment goes with the old sentinels** (C02's deliberate-red
  record; C03 resolves the red it documented, so the comment is stale narration).

### The inert premise is over (consequence, recorded)
The 2026-11-24 "inert until the key lands" cause is gone: **Prerequisites 2 (the two
Bitwarden items) and 4 (the API-key mint) are SATISFIED** by the owner's rework —
`actualbudget-mcp-key` (the budget-scoped key, minted per OQ2's full documented-
workflow scope) and `actualbudget-mcp-bearer` (the random MCP-side Bearer) exist with
the supplied UUIDs. Therefore: the 1:1 sentinel check goes **GREEN** with C03; the
suite's designed 29/2 shape is **RETIRED** — the re-pinned suite's expected outcome
is passing in full (**0 failures**); and a live MCP pod **may now actually start and
connect** the moment C03 lands (the ExternalSecrets resolve the real UUIDs → the
target Secrets exist → the pod starts, connecting to wuulf through the budget-scoped
key in the `ACTUAL_SESSION_TOKEN` slot). The credential-is-the-gate mechanism stands
(Post Research Q2: the key has no read/write axis; a budget-file grant is full
read+write *within that budget only*); the first tier's boundary is unchanged — the
**absence of `--enable-write`**. Prerequisite 1 (Keycloak redirect URIs + web origins
for the wuulf host) and Prerequisite 3 (the 26.12.x pin move **+ the attached
`@actual-app/api` exactly-26.10.0 re-check** — `v1.15.1` bundles the SDK as a pin,
the image does not self-heal; canary `--test-resources` + `tools/list`) remain
owner-owned.

## 2026-11-26 — C03 reviewed APPROVED; C02 cleared to done; two record corrections

- **C03 is done.** The reviewer re-ran everything and it held: suite **48 pass / 0 fail** (the first fully green run in this ticket), three lints clean, the three-way render proof (wuulf gate-open with both real UUIDs resolved; **bri gate-closed rendering zero MCP objects**, confirmed also by the `--show-only` empty-render error; the umbrella rendering zero), the collision proof (`home-bri-budget-mcp-*` names with **zero** shared against the wuulf set), and live-pair byte-parity (bri chart render byte-identical pre/post, md5 `109d542ef8757a867e180f5721a8484f`; `home-actualbudget` Deployment doc sha256 identical, `01-enable-openid` still present).
- **It also checked the thing I would have wanted checked: whether a first-ever green run means the tests got soft.** It read the suite whole and confirmed s2 asserts absence with unreadable-file-fails, s5 checks the nil-safe `index` gate regex, release-prefixed names and gone-old-files, and s6 re-pins 1:1 to the chart sentinel source with the 8-sentinel regression pin — the re-pin is substance, not a widened no-op.
- **The architecture objection I raised is now resolved on evidence, not on assertion.** `charts/actualbudget` is **not** cluster-wide (absent from `charts/base`'s `charts:` list; exactly two `chart:` consumers), so the mcp-servers.md cross-cluster broken-sentinel concern cannot arise here. `deletionPolicy: Delete` is the repo convention on ExternalSecrets and the moved PVC carries none (an ES-only field); it is the SDK **cache**, so a prune self-heals, while the instances' own `pvc-data-default.yaml` stays unmodified and ungated. The relocation therefore overrides the documented services-templates rule **by owner instruction**, with the gate and naming as the documented counter to the sync-fight it would otherwise create.
- **C02 moves from `dev_done_blocked` to `done`** on the reviewer's recommendation, recorded in the same post-hoc changed-requirement form as C01's AC3: its blocker (the two UUID mirrors) landed via C03's top-level custom-values leg under the **owner's renamed items**, so instruction 2 supersedes the names C02 originally pinned, and its AC3 (template location) and AC6 (the 29/2 suite shape) are satisfied in C03's re-pinned form rather than their original wording. AC1/AC2/AC4/AC5 invariants were re-verified by the C03 renders. **No C02 criterion is unmet in substance.**
- **Correction to my own contract understanding, and a permission fact worth knowing:** `chunks/C03.md`'s Notes bullet contradicted itself — "dev commits C03 on the ticket branch" beside "the coordinator remains the sole committer". The C03 dev followed the contract and the coordinator committed. When I tried to fix the chunk line directly, **`edit` was denied on `chunks/*`**: chunk files belong to the planner, so the authoritative correction lives here and `agent-plan` applies the one-line text fix. My writable set in the folder is `STATE.json`, `DECISIONS.md`, `FRICTION.md` — which is exactly what `pipeline-role-coord` says and what I briefly forgot.
- **Nit recorded, not fixed:** the suite's s5 PVC pass message narrates `deletionPolicy Delete` boilerplate although a PVC has no such field and the checked extras are kind/namespace/RWO/5Gi. The checks are honest; only the label overstates. Left alone rather than churning a passing suite.
- **Consequence of the owner's UUIDs, now unavoidable:** C02 was delivered inert because the credentials could not exist. They exist, so on the next ArgoCD sync the ExternalSecrets resolve and the MCP server can actually start and connect to wuulf. The only thing keeping it read-only is the absence of `--enable-write`.

## 2026-11-27 — C04 replan: the owner's four post-merge rulings (BINDING) + the SSO design decisions

### The owner's four instructions (2026-11-26/27, verbatim record, binding — folded as C04, not re-litigated)

1. **Credential placement (the rework trigger).** The two credential UUIDs
   (`actualbudget-mcp-key: 29e97ab5-…`, `actualbudget-mcp-bearer: 075f18ca-…`) must
   live in the `wuulf-budget: bitwardenIds:` per-app block of
   `custom-values/home/prod-values.yaml`; the **dead top-level copies are deleted**.
   No base-chart change, no `customValuesUrl` annotation wiring, no convention
   deviation (no service-values UUID placement). Root cause of the live failure: the
   per-app `wuulf-budget` Application never reads the top-level `bitwardenIds` map
   (the corrected mechanism check — EXPLORE 2026-11-27 — is the authoritative read:
   the generator element carries only the merged per-app block + `shared-storage` +
   `subDomain`; the per-app custom block IS delivered via the appset
   `valuesObject`), so the live MCP ExternalSecrets carry the literal sentinel
   `remoteRef.key: OVERRIDE_VIA_CUSTOM_VALUES` (`SecretSyncedError`) and the MCP pod
   sits `Pending` / `CreateContainerConfigError` (zero restarts — the container never
   started).
2. **The hivetools entry key rename `actual-budget` → `wuulf-budget`** (the owner's
   choice). Derived object set (grounded in the `generic-mcpserver` /
   `generic-mcp-ingress` templates, not a pattern): `MCPServer mcp-wuulf-budget`,
   proxy Service `mcp-mcp-wuulf-budget-proxy:8080`, headless
   `mcp-mcp-wuulf-budget-headless`, pod `mcp-wuulf-budget-0`, label
   `toolhive-name=mcp-wuulf-budget`, OIDC audience `wuulf-budget` (inert — ToolHive
   OIDC is disabled chart-wide), public path `/wuulf-budget` on
   `mcp.home-lab.spencerslab.com`. The entry's `secrets[].name` / `claimName` are
   already release-prefixed (`home-wuulf-budget-mcp-*`) — key-independent, unchanged;
   the pod-local volume name `actual-budget-mcp-data` stays (C03 ruling — not a
   cluster object; the stale-name sweep tolerates it). **Client-visible URL change —
   owner-accepted:** `https://mcp.home-lab.spencerslab.com/actual-budget/…` →
   `https://mcp.home-lab.spencerslab.com/wuulf-budget/…`; existing MCP client configs
   must be re-pointed. Multi-instance story: the later `bri` MCP ticket adds its own
   entry key + its own UUID block — no name collision (distinct keys,
   release-prefixed object names). The shared-UUID-pair hazard (pre-C04 OQ4 wording)
   is dissolved by the per-app placement: a second instance enabling the gate without
   its own UUIDs renders the chart sentinel (a visible `SecretSyncedError`) instead of
   silently resolving wuulf's credentials.
3. **The wuulf-only per-instance SSO secret.** A per-instance SSO ExternalSecret
   carrying `ACTUAL_OPENID_SERVER_HOSTNAME = https://wuulf-budget.<domain>` for
   **wuulf only** — the OIDC fix. The `Invalid redirect URL` 400 comes from
   **Actual's own `isValidRedirectUrl` gate** (UI `returnUrl` host vs stored
   `server_hostname` host, re-saved on every start by the forced bootstrap on the
   pinned 26.10.0 source) — the stored value is the regressed `https://login.
   <domain>` constant (`9e347b84c`, 2026-08-05); Keycloak is never contacted, and
   the owner's Keycloak redirect URIs + web origins for `budget.` / `bri-budget.` /
   `wuulf-budget.` **DID land and are correct and complete** (live read-only SQL,
   2026-11-27 — Prerequisite 1 SATISFIED). `home-actualbudget` (the umbrella) and
   `bri-budget` stay **untouched** (consistent with the earlier wuulf-only ruling on
   the `enable-openid` defect — the pre-existing instances' OIDC login stays broken
   and is named in the final summary). **No new Bitwarden item is minted or needed**:
   the per-instance secret re-pulls the existing `actualbudget-sso-secret` item
   (LOGIN username/password + URI; UUID `3f3ebb88-…` already delivered per-app in the
   `wuulf-budget:` custom block) — only the hostname constant is per-instance. A
   genuinely per-instance value requiring a **new** Bitwarden item (e.g. a per-instance
   Keycloak client) is an **owner prerequisite for a future ticket — stated, never
   invented**.
4. **The validation-insufficiency lesson.** C04 adds an AC that the UUIDs land on
   the path the **per-app** Application actually reads (the merged per-app block —
   service block ← custom block, `appset-charts.yaml:36` merge → templatePatch →
   `helm.valuesObject` → chart values — with **no manual UUID injection of any
   kind**), and records that a render which injects values manually (`-f` extracted
   map — the C03 recipe) is **NOT evidence of ArgoCD delivery; the post-sync live
   check is**. The 1:1 sentinel check is re-pointed at the real pairing — **chart
   sentinel ↔ the consuming per-app custom block key** — with unpaired top-level
   custom keys **flagged as dead** (dead config is what misled the C03 round: the
   48/0 green suite passed on a broken deploy). The suite re-pin is authored by a
   **FRESH Test Writing session before C04 dev**; the stale-name sweep, the
   `--enable-write`-absence, and the gate legs are kept.

### The F1/F2 retraction (grounded in the corrected mechanism check — not re-litigated)

- **F1 (UUIDs into the service `wuulf-budget:` block) — retracted.** It *would* have
  worked via the same `valuesObject`, but it is convention-violating (real UUIDs
  belong in `custom-values/`). The correction makes it unnecessary.
- **F2 (a `customValuesUrl` annotation wiring — base-chart bump) — withdrawn.** The
  mechanism **already delivers** the per-app custom block (live element evidence: the
  `home-charts-appset` element for `wuulf-budget` carries
  `bitwardenIds.actualbudget-sso-secret: 3f3ebb88-…`); nothing is missing. **The
  per-app custom block is the only sanctioned placement.**

### The SSO design decisions (recorded with the grounding that settled them)

- **Gate key: `sso.perInstanceSecret`** (chart default `false`; the wuulf per-app block
  sets `true`). Nil-safe `index` gate in the same vocabulary as the `mcp.enabled`
  gate (`{{- if index .Values "sso" "perInstanceSecret" }}`). The chart carries no
  `sso` key today — no name collision. The chart gains the sentinel
  `actualbudget-sso-secret: OVERRIDE_VIA_CUSTOM_VALUES` (the fail-loud guard for a
  release that opens the SSO gate without supplying the UUID; resolved per-app by the
  `wuulf-budget:` block's existing `3f3ebb88-…` — the `bri-budget:` block also
  carries it, asserted as regression).
- **New chart template** `charts/actualbudget/templates/secret-actualbudget-sso-
  instance.yaml`: `{{ .Release.Name }}-sso-secret` (release-prefixed — renders
  `home-wuulf-budget-sso-secret` for the wuulf release; collision-safe, the C03
  pattern), `creationPolicy: Owner` + `deletionPolicy: Delete` (repo convention for
  credential ES) + `refreshInterval: 1h` + `template.engineVersion: v2`, the three
  pulls at byte-parity with `services/home/prod/templates/secret-actualbudget-sso.yaml`
  (`bitwarden-login` username → `client_id` → `ACTUAL_OPENID_CLIENT_ID`;
  `bitwarden-login` password → `client_secret` → `ACTUAL_OPENID_CLIENT_SECRET`;
  `bitwarden-uri` → `discovery_url` → `ACTUAL_OPENID_DISCOVERY_URL`) with
  `remoteRef.key` = `index .Values "bitwardenIds" "actualbudget-sso-secret"`, the
  verbatim boilerplate + `conversionStrategy: Default` / `decodingStrategy: None` /
  `metadataPolicy: None` block.
- **The per-instance hostname — the minimal per-instance expression, no new value
  invented:** `ACTUAL_OPENID_SERVER_HOSTNAME: "https://{{ (index .Values
  "app-template" "global" "nameOverride") | default .Chart.Name }}.{{ .Values.domain
  }}"` — derived from the instance's own `nameOverride` (the per-app block sets
  `wuulf-budget`; the chart default is the chart name — the in-chart precedent
  expression, the same shape `pvc-data-default.yaml` uses) with `domain` reaching the
  per-app chart via `helm.parameters` (`appset-charts.yaml:73-76`, verified 2026-11-27)
  → renders `https://wuulf-budget.<domain>`. Constants `ACTUAL_OPENID_ENFORCE:
  "true"` + `ACTUAL_USER_CREATION_MODE: "login"` mirror the shared template.
- **The wuulf envFrom override:** the chart hardcodes `envFrom: - secretRef: name:
  "actualbudget-sso-secret"` (a list — a per-app value REPLACES it on deep-merge);
  the wuulf per-app block sets
  `app-template.controllers.actual.containers.main.envFrom: - secretRef: name:
  home-wuulf-budget-sso-secret` (the deterministic release name `home-wuulf-budget`
  = `serviceName-appName` is the exact name the new template renders). The `bri` /
  `home-actualbudget` blocks carry no override — the chart default stands (the shared
  secret is unchanged for the two existing instances).
- **The `hostname` regression's provenance (recorded so nobody "fixes" it the other
  way):** `9e347b84c` (2026-08-05, "ACTUAL_OPENID_SERVER_HOSTNAME needs to point to
  login not budget") changed the shared template's constant from the app host to the
  `login.` host — which fails Actual's own `isValidRedirectUrl` gate for every app
  host. The fix is per-instance (wuulf) only; the shared template and the two
  pre-existing instances stay exactly as they are.

### Verified at C04 replan time (2026-11-27, grounding the decisions above)

- **The corrected per-app value flow** (the authoritative read — EXPLORE "Mechanism
  correction check (2026-11-27)"): `home` base Application (base-chart source;
  `valueFiles`: service values file → custom-values URL, custom wins) → base chart
  renders `home-charts-appset` (per-app block = service block ← custom block, merged
  at `appset-charts.yaml:36` — `merge $extraValues (index $.Values $appName)`) →
  templatePatch → `helm.valuesObject` (lines 115-122) → final chart values = chart
  defaults ← `valueFiles: [values.yaml]` (a no-op: no repo-root `values.yaml`; the
  chart's own file re-applied, resolved against `charts/actualbudget`) ←
  `valuesObject`. The **top-level** `bitwardenIds` map is NOT part of the per-app
  pipeline (the live element carries only the app block + `shared-storage` +
  `subDomain`); the per-app custom block IS delivered (the same element carries
  `bitwardenIds.actualbudget-sso-secret: 3f3ebb88-…` — the distinguishing evidence;
  the umbrella's SSO ES cannot distinguish the path because the UUID value is
  identical at both levels). `domain` / `clusterName` additionally reach the per-app
  chart via `helm.parameters` (`appset-charts.yaml:73-76`).
- **The live failure state (2026-11-27, the rework trigger):** MCP pod
  `mcp-actual-budget-0` `Pending` / `CreateContainerConfigError: secret
  "home-wuulf-budget-mcp-bearer" not found` (zero restarts — the kubelet wait
  message is authoritative; the operator's `CrashLoopBackOff` condition mislabels it),
  both MCP ExternalSecrets `Ready: False` / `SecretSyncedError` with `remoteRef.key`
  literally `"OVERRIDE_VIA_CUSTOM_VALUES"` (the derived Secrets absent; the MCP SA is
  `forbidden` on `get secrets`), PVC `home-wuulf-budget-mcp-data` `Bound` 5Gi; the
  wuulf app pod `Running 1/1` (its envFrom target `actualbudget-sso-secret` exists —
  the shared ES is `Ready: True / SecretSynced` with the real UUID).
- **The hivetools name derivation, grounded in the actual templates (not a pattern):**
  `generic-mcpserver.yaml` — `metadata.name: mcp-{{ $name }}` +
  `oidcConfigRef.audience: {{ $config.oidc.audience | default $name }}`;
  `generic-mcp-ingress.yaml` — ONE shared `Ingress mcp-multi-server-ingress` on host
  `mcp.{{ subDomain|clusterName }}.{{ domain }}` (home:
  `mcp.home-lab.spencerslab.com`, `cluster-wildcard-cert`), one `path: /{{ $name }}`
  (Prefix) per enabled server → `mcp-mcp-{{ $name }}-proxy:8080` (the operator
  prefixes service names with `mcp-`); the operator also derives the
  StatefulSet/pod `mcp-<name>` / `mcp-<name>-0` + label
  `toolhive-name=mcp-<name>` + the `-headless` Service (mcp-servers.md + the live
  object naming). For the key `wuulf-budget`: `MCPServer mcp-wuulf-budget`, path
  `/wuulf-budget`, proxy Service `mcp-mcp-wuulf-budget-proxy`, headless
  `mcp-mcp-wuulf-budget-headless`, pod `mcp-wuulf-budget-0`.
- **`charts/actualbudget/values.yaml` (origin/main):** `mcp: {enabled: false}` chart
  default + the `bitwardenIds` map with exactly the two MCP sentinels (no SSO key
  today); `envFrom: - secretRef: name: "actualbudget-sso-secret"` hardcoded under
  `app-template.controllers.actual.containers.main` (a list — overridable: a per-app
  value replaces it on deep-merge); the chart defines no SSO template (the four
  templates are the two MCP ExternalSecrets + the MCP data PVC + the ungated
  `pvc-data-default.yaml`); no `sso` / `perInstanceSecret` key anywhere (no name
  collision for the C04 gate); the `nameOverride` lives under `app-template.global`
  (the in-chart precedent expression for per-instance naming).
- **The shared SSO template** (`services/home/prod/templates/secret-actualbudget-sso.yaml`,
  rendered by the service chart via the `home` base Application) — where the hostname
  value is set today: the rendered constant `ACTUAL_OPENID_SERVER_HOSTNAME:
  "https://login.{{ .Values.domain }}"` (regressed by `9e347b84c`), `ACTUAL_OPENID_
  ENFORCE: "true"`, `ACTUAL_USER_CREATION_MODE: "login"`, the three pulls with
  `remoteRef.key` = `index .Values "bitwardenIds" "actualbudget-sso-secret"` resolved
  through the service chart's TOP-LEVEL values (the top-level custom mirror); the
  per-app custom block carries the same UUID (live element evidence) — what a
  chart-level template consumes.
- **The OIDC failure trace (EXPLORE Q3, grounded in the pinned v26.10.0 source +
  live Keycloak):** the `Invalid redirect URL` 400 is produced by Actual's own
  `isValidRedirectUrl` gate (`app-account.js` → `accounts/openid.ts`: true only when
  the UI `returnUrl` host equals the stored `server_hostname` host) — the UI at
  `https://wuulf-budget.spencerslab.com` presents that host, the stored value is
  `https://login.spencerslab.com` → mismatch → 400, Keycloak never contacted; the
  Keycloak-side redirect (`https://login.spencerslab.com/account/login`) is
  unregistered and routes to Keycloak itself. Live Keycloak (read-only SQL): client
  `actualbudget` (realm `SpencersLab`) carries redirect URIs + web origins for
  `budget.` / `bri-budget.` / **`wuulf-budget.`** (the `wuulf-budget` entry is NEW —
  the 2026-11-23 baseline had only the first two). The same gate failure applies to
  the pre-existing `budget.`/`bri-budget.` instances (shared secret, same `login.`
  hostname) — out of scope by the wuulf-only ruling.
- **`custom-values/home/prod-values.yaml` layout (origin/main):** the DEAD top-level
  MCP UUID copies (~lines 30-31); the `bri-budget:` / `wuulf-budget:` /
  `actualbudget:` per-app blocks carry only `actualbudget-sso-secret: 3f3ebb88-…`;
  the top-level `actualbudget-sso-secret` mirror + the 8 pre-existing top-level
  mirrors are ALIVE (the umbrella templates consume top-level).

## 2026-11-27 — model routing moved to the cloud dense lane (owner act, resource exhaustion)

- **What happened:** the owner stopped my in-flight `agent-plan` correction (running on `gpu-ai/qwen3.8-27b-radiance-tp2`) and restarted it on the hosted dense model: *"I stopped the subagent and restarted it with a cloud 27b because I ran out of resources locally."* The local TP2 lane is out of capacity, so the 2026-11-23 ruling that put every tier on it is superseded by resources, not preference.
- **Routing for the rest of the run:** `openrouter/qwen/qwen3.8-27b` for both planning and code tiers. This still honours the card's `Model(s)` answer — `Qwen Dense` — only the local-vs-hosted serving choice changed.
- **The correction landed on the cloud model.** `chunks/C04.md` and the plan now carry the owner's actual design: a **per-release** SSO ExternalSecret (`{{ .Release.Name }}-sso-secret`, gate default off, wuulf on) that **re-pulls the existing shared `actualbudget-sso-secret` item — no new Bitwarden item** — with the **generated** `ACTUAL_OPENID_SERVER_HOSTNAME` (`https://<nameOverride>.<domain>`) inside the secret data. The shared service-chart template is **not** deleted, so the two live instances stay byte-unchanged by construction (bri render md5 parity and umbrella Deployment sha256 parity are ACs).
- **My misread, on the record:** my first amendment brief told the planner to move the hostname *out* of the secret into container env. The owner said *"have the release name be apart of the secret so that it's generated different for different apps"* — the **object name** is per-release and the hostname stays inside the secret. Corrected before any implementation, so nothing was built against my reading.
- **Why the shared template survives:** deleting it would stop whichever Application produces the secret both live instances consume, and their pods' `envFrom` would lose it — an outage caused by a naming change on instances this ticket must not touch.
- **`plan_status` is `draft`:** C04 needs the owner's approval at the pause, then a **fresh** Test Writing session re-pins s5/s6 (1:1 moves to chart-sentinel ↔ consuming per-app block, dead top-level keys flagged, the C03 `-f` injection recipe retired as an AC), then C04 dev, chunk review, final-review re-run. F4 stays evidence-gated to the MCP container's first post-sync logs.

## 2026-11-30 — aislop suppression approved for one ESO template line (owner ruling)

- **The finding.** `npx aislop ci --changes` exits 1 on C04 with a single error, `security/hardcoded-secret`, at `charts/actualbudget/templates/secret-actualbudget-sso-release.yaml:23` — the `ACTUAL_OPENID_CLIENT_SECRET` line. The tool itself classifies it `conservative-security`, not a confirmed defect, and the line carries **zero secret bytes**: it is an ExternalSecret Operator template reference (`{{ .client_secret }}`, Helm-escaped) that ESO resolves from Bitwarden at deploy time.
- **Why it is provably a false positive, on independently reproduced evidence.** A byte-for-byte unmodified copy of the already-merged shared template trips the identical rule at its own line; 6 such findings pre-exist in `services/home/prod/templates/` and 79 exist repo-wide — CI is green today only because the gate is scoped to changed lines, so this is the rule meeting new code, not new code being worse. Single-file scans report *nothing* for these templates; only directory/CI scope shows them, which is precisely how a scan can appear clean and then fail the leg.
- **Owner ruling: the pragma.** `# aislop-ignore-next-line security/hardcoded-secret` above that line, with a why-comment naming the ESO indirection. Approved with three facts stated plainly: the bare `aislop-ignore` and `aislop-ignore-line` forms do **not** work, this is the **first use of the directive in the repo** and therefore sets precedent, and the vendored aislop skill's own policy is that suppression is the user's call — which is why it was asked rather than applied. It is proven exit-1 → exit-0 in real ci-gate mode with no side findings.
- **Alternatives rejected, with reasons.** `exclude:`-ing `**/templates/secret-*.yaml` would blind the security engine across **94 files** to silence one line — the definition of shooting the messenger. `aislop baseline write` would grandfather all 79 findings, a repo-wide policy change far beyond this ticket's remit. Reshaping the scalar to a folded spelling clears the heuristic without any suppression, but it is evasion of a false positive: the next person normalising the quoting re-breaks CI, and the code would be written to satisfy a scanner rather than to state intent. Committing with a red leg contradicts AGENTS.md, which says a change that fails the gate is not done.
- **Mechanism corrected after the ruling (2026-11-30, round-2 review).** The fix round's premise — that aislop cannot see a directive inside a Helm comment, so a plain YAML `#` was the only option — is **wrong**, and the accurate version matters: aislop's directive matcher accepts `#`, `//`, `/*` and `<!--` marker forms and rescans at an inline marker outside quotes, so **both** `{{- /* … */ -}}` and `{{/* … */}}` suppress on the CI-pinned `0.20.0` and on `0.24.0`. The chomped form is still unusable, but for a **render** reason rather than a scanner reason: `{{-` and `-}}` consume both newlines, joining the CLIENT_ID and CLIENT_SECRET lines into a YAML parse error. The non-chomping `{{/* … */}}` renders a whitespace-only line, suppresses, and would have kept the comment text out of applied manifests entirely. Consequence: the landed `#` form stays (YAML comments are dropped at parse, so nothing applied changes), but **do not "tidy" it into the chomped form** — that breaks the wuulf render while looking like harmless markup cleanup. Relocation is impossible anyway: `next-line` binds to the following line and `aislop-ignore-file` is precisely the broadening the owner refused.
- **Precedent this sets, recorded so it is not discovered later:** Helm/ESO template lines that reference remote secret fields are to carry a rule-scoped pragma with a why-comment rather than be excluded wholesale or reshaped. If that precedent ever looks wrong in practice, the correction is a gate-policy conversation, not a silent broadening of `exclude:`.
- **Gate stays honest elsewhere:** the `--enable-write` absence, the `no OVERRIDE_*` legs, the no-UUID-literals-in-`charts/`/`services/` leg and the byte-parity proofs are untouched by this decision; the suppression covers exactly one rule on one line.

### Posture (2026-11-27 replan)

- **`plan_status` → `draft`** (the 2026-11-26 replan precedent: the owner rulings
  are recorded binding; approval happens at the pause). C04 = wave 4,
  `depends_on: [C01, C02, C03]` — all landed in upstream history (`cad58eb6e`,
  `f3c6976c3`; the branch rebased onto `origin/main`, worktree clean at the tip).
- **Sequencing:** no dev commits (the coordinator is the sole committer —
  uncommitted → the coordinator commits C04 on the ticket branch after review
  approval); never push; `main` never advanced or touched; ArgoCD applies
  everything (no `kubectl apply`); no cluster mutation; `readonly-*` MCP tiers only;
  no Bitwarden/Keycloak mutation by any agent (the Keycloak side has already landed).
  The post-merge verification is a **named follow-up** (sync → ExternalSecret
  `Ready: True / SecretSynced` → read the MCP container's **first logs** to settle
  F4 by evidence — the 26.12.x pin move merges only if the log line proves a
  key-route auth failure; if it authenticates, F4 is not needed — never
  pre-empted on speculation).
- **Expected first post-merge sync (not a defect):** the three per-app
  ExternalSecrets flip to `Ready: True / SecretSynced`; `mcp-wuulf-budget-0` starts
  (the old-named object prune is a low-risk swap — the old pod never ran); the wuulf
  app pod restarts consuming `home-wuulf-budget-sso-secret` (Running 1/1); the SSO
  login flow completes end-to-end on the already-registered Keycloak side. The
  `budget` / `bri-budget` instances' OIDC login stays broken (named in the final
  summary).

## 2026-11-27 — C04 CORRECTION: the owner ruling re-read (the SSO design retracted,
the per-release-secret shape adopted)

### The owner's words (2026-11-27, verbatim, answering the C04 approval question)

> *"OK, so I want to share the sso secret, but have the release name be apart of the
> secret so that it's generated different for different apps."*

### The misread (recorded)

The first 2026-11-27 amendment brief **misread** this ruling as "keep the shared
secret object, deliver the hostname as a generated container ENV value on the chart's
main container" (hostname out of the secret's data map). That env-based design is
**RETIRED in full**. The precise read is:

1. **Share the credential source** — one Bitwarden item (`actualbudget-sso-secret`,
   `3f3ebb88-…`) feeds every instance. No new Bitwarden item, no duplicated
   credentials.
2. **The rendered Secret/ExternalSecret object NAME carries the release name** —
   `{{ .Release.Name }}-sso-secret` (the C03 release-prefixed pattern) — so each
   release gets its OWN secret object whose data can differ.
3. **`ACTUAL_OPENID_SERVER_HOSTNAME` stays INSIDE that secret's data map**, generated
   per release from `nameOverride` + `domain` (wuulf's copy says
   `https://wuulf-budget.<domain>` instead of inheriting `https://login.<domain>` from
   `9e347b84c`). It is NOT a container env var, NOT a hardcoded literal.
4. The shared UUID stays reachable for all of it via the proven per-app block
   injection (`.Values.bitwardenIds.actualbudget-sso-secret` per-app merge — not
   re-opened; it does work, the credential-placement investigation proved it).

### What changed (the section above is superseded in its SSO design, kept verbatim as
the round-1 record)

- **Retracted:** the `sso.perInstanceSecret` gate key and the
  `secret-actualbudget-sso-instance.yaml` template name, and the "hostname delivered
  as container env" variant (never even written into the files — the correction
  landed before any dev).
- **Adopted (replaces the above for C04):** the gate key is `sso.perReleaseSecret`
  (chart default `false`; the wuulf per-app block `true`) and the new chart template
  is `charts/actualbudget/templates/secret-actualbudget-sso-release.yaml`, rendering
  `{{ .Release.Name }}-sso-secret` (→ `home-wuulf-budget-sso-secret` for wuulf) with
  the three pulls at `remoteRef.key` = the **shared** item UUID (per-app
  `valuesObject` delivery) + `ACTUAL_OPENID_SERVER_HOSTNAME` =
  `https://{{ (index .Values "app-template" "global" "nameOverride") | default
  .Chart.Name }}.{{ .Values.domain }}` + the `ENFORCE`/`CREATION_MODE` constants,
  `creationPolicy: Owner` + `deletionPolicy: Delete` (repo convention).
- **Added (the load-bearing live-workload constraint):** the **shared
  service-chart SSO template is NOT deleted or modified** — C04 ADDs the per-release
  chart template without touching the shared one. The wuulf per-app block gets the
  `envFrom` override (the list-replacement trap, now the delivery path) pointing the
  wuulf app at its own release-prefixed secret.

### The live-workload analysis (evidence, not optimism — quoted from `origin/main`)

The shared `ExternalSecret` template lives in `services/home/prod/templates/
secret-actualbudget-sso.yaml` and is rendered by the **base `home` Application**
(service chart) as the single shared object:

- Template: L4 `name: "actualbudget-sso-secret"` (metadata) + L8-9 `name:
  "actualbudget-sso-secret"` (target) + `creationPolicy: Owner`; L16
  `ACTUAL_OPENID_SERVER_HOSTNAME: "https://login.{{ .Values.domain }}"` — the
  `login.` regression (`9e347b84c`, 2026-08-05, re-saved on every start by the forced
  bootstrap).
- **Consumer 1 — `home-actualbudget` (the umbrella):** `services/home/prod/
  values.yaml` L892 top-level `actualbudget:` block — **NOT a chart consumer**
  (`services/home/prod/Chart.yaml` carries no `actualbudget` dependency, verified
  2026-11-26); L908-910 `envFrom: - secretRef: name: "actualbudget-sso-secret"`;
  L928 the broken `01-enable-openid:` initContainer. After C04: the chart's new
  per-release template renders NOTHING into the `home` Application manifest; the
  shared object its `envFrom` references is still produced by the service chart →
  **no prune, env wiring intact, OIDC env unchanged (still the `login.` value — the
  wuulf-only ruling).**
- **Consumer 2 — `home-bri-budget`:** `bri-budget:` block L961-964 carries ONLY
  `app-template.global.nameOverride: bri-budget` → no `envFrom` override → the chart
  default `charts/actualbudget/values.yaml` L33-36 `envFrom: - secretRef: name:
  "actualbudget-sso-secret"` stands. With the `sso.perReleaseSecret` chart default
  `false`, the per-release template renders EMPTY for bri → **zero new objects, the
  bri chart render byte-identical (md5 parity), the `envFrom` target still produced
  by the `home` Application → no prune, OIDC env unchanged.**
- **The deletion consequence (why ADD-without-DELETE is the adopted shape):**
  deleting the shared template would drop `actualbudget-sso-secret` from the `home`
  Application manifest → ArgoCD prunes the shared `Secret` on the next sync → both
  consumers' `envFrom` references dangle → the kubelet blocks both pods with
  `CreateContainerConfigError: secret "actualbudget-sso-secret" not found` — the
  **exact hard-fail mode observed live on the MCP secret** (zero restarts, 2026-11-27
  probe). The ESO template-data-key-drop semantics (removed vs stale, version-
  dependent) are recorded as a risk with the dev-time verification check (deployed
  ESO version + its release-notes behavior), but C04 **never triggers that
  mechanism** — the shared template's data map is byte-unchanged, so no shared-
  Secret key is ever dropped.
- **A single template cannot serve both (checked, rejected with reasons):** the
  per-release name (`{{ .Release.Name }}-sso-secret`) exists only in the per-app
  chart flow — the appset element carries the per-app `helm.releaseName`
  (`appset-charts.yaml`); the service chart is rendered ONCE by the `home` base
  Application with NO per-release context and a single fixed object name. Two
  templates therefore coexist, both pulling the SAME Bitwarden item: the shared one
  (service chart, TOP-LEVEL UUID resolution) + the per-release one (chart, per-app
  `valuesObject` UUID resolution).

### Consequences recorded

- **Risks (plan):** the shared-secret mutation mechanism (recorded, never
  materialized by C04) + the wuulf app pod's transient `envFrom` flip at first sync
  (the release-named Secret is a pure creation; if the app syncs a beat before the
  ES syncs, a brief `CreateContainerConfigError` self-heals on the next loop —
  visible, not silent; the shared object exists throughout, no cross-instance
  outage).
- **Named future follow-up (owner's choice, NOT this ticket):** migrating the two
  running instances onto per-release secrets once wuulf works — it deletes the
  shared template and re-points the consumers' `envFrom` names in the SAME change
  (or the pods hard-fail — the documented prune consequence); the umbrella is not a
  chart consumer, so that migration is an architectural change belonging to a
  future ticket.
- **Everything else in C04 stands unchanged:** the credential-placement fix (both
  mcp UUIDs into the `wuulf-budget.bitwardenIds` per-app block, dead top-level
  copies deleted), the `hivetools.mcp` key rename `actual-budget` → `wuulf-budget`
  with all derived names grounded in the templates, the live-path render AC
  replacing the retired `-f` injection recipe, the bri/umbrella byte-parity and
  collision proofs (now including the shared-object-PRESENT + shared-template-
  diff-empty legs + the generated-not-literal leg), the s5/s6 re-pin spec for a
  fresh Test Writing session, and F4 gated on the MCP container's first
  post-sync logs.

## 2026-12-06 — resume: two-tier ruling, the scout's live findings, and the pin freeze

- **Owner scope ruling (resume):** the budget MCP gets a SECOND privilege tier — a
  `wuulf-budget-admin` hivetools entry with `--enable-write` — and BOTH tiers get
  registered as OpenChamber clients. Owner decisions: **share one bearer token across
  the tiers** (homeassistant precedent; the tier boundary is the flag, not the token),
  and the client registration is worked by an **agent-dev-local** session (this
  coordinator session is denied every external-path write post-compaction).
- **F4 settles inverted (scout, live cluster reads).** The read-only tier is Ready and
  its public route answers 401, but it has NEVER authenticated: the container's startup
  warning proves `ACTUAL_SESSION_TOKEN` arrives EMPTY — the Bitwarden LOGIN item
  `29e97ab5` (actualbudget-mcp-key) has a blank `password` field (owner leg: mint the
  Actual API key and paste it). The version-mismatch premise was wrong in both
  directions: the live server is **26.10.0** (not 26.12.x) and the image pins
  `@actual-app/api` EXACTLY 26.10.0 — they match today.
- **Pin freeze ruling (binding for C05/C06):** the Actual server stays `26.10.0@sha256:24645e97`
  and the MCP image stays `v1.15.1`. 26.12.0 published 2026-12-01 (the key-minting
  enabler) but v1.15.1 still pins the SDK at 26.10.0 with no self-heal, so any server
  move waits for the agent-research OQ-F verdict (26.10-SDK vs 26.12 server beyond the
  key route; any newer release carrying a 26.12 SDK). No agent bumps either pin
  speculatively.
- **Ship-now ruling (OQ-B):** C05/C06 land ungated by the credential fix — values-only,
  harms nothing, and the post-credential smoke needs the admin tier already deployed.
- **The duplicate live server is a real hazard, retired by owner act.** `mcp-actual-budget`
  (pre-rename) still runs live, sharing `home-wuulf-budget-mcp-data` with the new pod —
  two writers on one RWO sync cache is the class the scout rules UNSAFE (torn state; the
  CRDT sync position must belong to one client). It survives because `home-hivetools`
  was never synced with prune (no automated syncPolicy). Retirement = a prune-enabled
  ArgoCD sync (owner); C05 must NOT touch it from git beyond what already prunes.
- **Admin-tier shape (per scout verdicts):** emptyDir `/data` (a second chart-PVC would
  mean a chart + sentinel change for a disposable client cache; ACTUAL_DATA_DIR is
  cache, the CRDT log is server-side); `ACTUAL_SYNC_TTL_MS: "0"` on the admin tier for
  read-after-write (separate caches leave the read tier up to one TTL behind — default
  60s stands on readonly); identical two-secret triples on both entries = what "shares
  the bearer" means; the ingress path is `/wuulf-budget-admin` and the proxy Service
  port is **8080, not 3000** (`references/mcp-servers.md:80` `<mcpPort>` is wrong —
  separate skill fix, deferred).
- **Client-config facts that bind C06:** `oauth: false` is REQUIRED (the server 404s the
  OIDC discovery route); `{file:}` interpolation beats `{env:}` because a missing
  source silently becomes an EMPTY string — a permanent 401 with no config error; the
  token file lives outside the repo (`~/.config/opencode/secrets/`, never committed);
  never reuse the names `readonly-home-wuulf-budget` / `admin-home-wuulf-budget` in the
  project config (project entries REPLACE same-named global objects wholesale). The
  fleet-table row goes in `.rulesync/rules/overview.md` + `rulesync generate`, never a
  hand-edit of AGENTS.md.
- **OQ-C stays open by design:** whether the ToolHive proxy forwards a client
  `Authorization` header is unproven; one authenticated call through the public URL
  after the credentials land settles it. If the header is stripped, no bearer'd client
  can connect and the answer is OIDC, not a different token.
- **Takeover recorded:** this session's first registration (f8ba71ae) was superseded by
  a now-dead spawn from the main checkout; owner answered the sanctioned question YES and
  the run continues under d18ab5c0 (full lineage in STATE.json `resume_2026_12_06`).

## 2026-12-06 — OQ-F lands: pin-freeze re-ruled to staged-proof, owner sequence rewritten

- **The freeze's release condition is unattainable, so it was re-ruled, not relaxed.**
  Research (RESEARCH.md [F1]-[F37]) proves no `s-stefanov/actual-mcp` release carries a
  26.12+ SDK — v1.15.1 is newest on GitHub, Docker Hub and npm, HEAD still pins 26.10.0
  exactly, and the bump is an open unmerged PR (#272). The 2026-12-06 freeze ("stay on
  26.10.0 pending research") would therefore block the ticket forever if read literally.
  Re-ruled to: **proceed only through the staged proof** — throwaway 26.12 server + an
  imported copy of the wuulf budget, mint a real key there, run the pinned v1.15.1 image
  through the T1-T9 battery — then merge the pin move, then mint the live key. Still:
  no agent bumps any pin; every move is owner-executed.
- **Why the move is safe in the direction we need:** upstream states older clients
  against newer servers is supported (identical text at the v26.10.0 tag), migrations are
  CI-enforced additive-only, the sync format header is unchanged and never server-gated,
  and unknown migrations are "safe to open" with newer messages deferred, not fatal.
- **Sequencing consequence (binding):** API keys cannot exist on 26.10.0 at all (no key
  module at the tag), so **P5 (paste the key) is impossible until the server moves** —
  the owner order is now P6 (prune-sync) → staged 26.12 proof → merge pin → P5 → canary.
  Key-mint hazard re-confirmed: `enableOpenID`/`disableOpenID` toggles DELETE all API
  keys (disable also deletes SSO users) — re-mint after any such toggle; pod restarts
  never wipe.
- **Open owner ruling (OQ-F-6):** the Actual server pin is chart-level, mirrored by the
  umbrella — a Renovate bump moves `home-actualbudget`, `bri-budget` AND `wuulf-budget`
  together; a wuulf-only move means hand-writing the umbrella/chart tag (convention
  violation, named as such). Owner's call, recorded as a prerequisite, not made here.
- **Interim credential path closed on evidence:** `ACTUAL_PASSWORD` cannot work on this
  instance (`/account/login` routes on the active auth row — openid active means no
  token; `loginWithPassword` requires a password row a fresh OIDC bootstrap lacks). The
  browser-minted session token remains the excluded class it already was.
- **Watch item, recorded so nobody builds around it:** upstream PR #281 may close the
  "statement-lock is UI-only" gap; check it before any custom reconcile-code plan.

## 2026-12-07 — owner ruling: C06 registers in the PROJECT config, not the machine fleet

- **Owner's words:** *"ok, to be clear, this needs to go in the project opencode config,
  not machine"* — the two MCP client entries land in `.opencode/opencode.jsonc`
  (version-controlled, this repo's sessions only), read as **wave-5 approval with this
  revision** (the approval was confirmed again next to the takeover question). The
  machine-local `~/.config/opencode/opencode.json` is NOT touched.
- **Consequences (all simplifications):** C06 becomes fully repo-side — dev-local works
  entirely inside the worktree, no external-path permission needed, the registration is
  committed and reviewed like any other change. Scope fact stated plainly: budget MCP
  access then exists **only for sessions in this project**, by the owner's choice.
- **The scout's "never reuse the names in the project config" warning is moot here** —
  it guards against a project entry silently REPLACING a same-named global one; no
  global `readonly-home-wuulf-budget`/`admin-home-wuulf-budget` exists, so nothing is
  shadowed. The `{file:}` bearer indirection is UNCHANGED (an absolute `~`-path resolves
  identically from project config; the secret file stays outside the repo — a committed
  token would violate the secrets hard rule).
- **Scope-description drift named:** AGENTS.md (generated) describes the project config
  as "the dev-cluster MCP servers". C06 therefore also updates the rules-source
  description + fleet table (`.rulesync/rules/overview.md` → `rulesync generate`) to
  state the file now also carries the two home-cluster bearer'd budget servers.
- **Test consequence:** the project config is now a REVIEWED ARTIFACT — the suite gains
  a C06-scoped section asserting the two entries' shape (names, urls, `oauth: false`,
  `headers.Authorization` uses `{file:}`, zero raw token bytes in git). Designed-reds
  from the not-yet-implemented later chunk follow the C02 precedent (verdict-scope
  wording, never a weakened check).

## 2026-12-06 — C05/C06 replan authoring (agent-plan): the wave-5 chunk shapes

The resume scope (two-tier ruling + both-tier client registration, verbatim rulings and
the scout's live findings in the section above and STATE.json `resume_2026_12_06` /
`explore_2026_12_06`) is folded into the plan of record IN PLACE as wave 5 — no second
plan file. The chunk-authoring decisions made here (the scope rulings themselves are
NOT re-decided, only their execution shape):

- **Two chunks, not one and not three.** C05 (repo: admin entry + suite re-pin, one
  coordinator commit after review) and C06 (machine-local client registration + the
  repo fleet-table leg). REJECTED: folding C06 into C05 — different executor
  (`agent-dev-local` per owner ruling), different write surface (machine-local vs
  git-tracked), different commit target; REJECTED: a third chunk for the suite re-pin —
  the established precedent rides the test re-pin inside the chunk it pins, authored by
  a FRESH Test Writing session before that chunk's dev (C03/C04 pattern). C05 ∥ C06 run
  in parallel: disjoint file sets, and C06's ACs are config-parse + catalog presence,
  not reachability — only the authenticated smoke waits for C05's sync + P5.
- **Admin `/data` = emptyDir, decided at record level** (per the scout verdict, echoed
  in the resume section above): the chart names its MCP PVC per release, so a second
  PVC means a chart template + a fourth sentinel + a custom-values mirror — a
  chart/sentinel change for a disposable client cache (durable state = the server-side
  CRDT log). Consequences owned: per-start re-download on the admin tier, and an
  encrypted budget could never skip password re-entry there (OQ-E; wuulf's encryption
  state unobserved). The readonly tier's PVC claim stays untouched.
- **`ACTUAL_SYNC_TTL_MS: "0"` on the admin tier only** (the coord decision carried from
  `explore_2026_12_06`): read-after-write where it matters; the 60 s default stands on
  readonly, so the readonly tier may trail admin writes by up to one TTL — the designed
  drift, recorded as a Risk, not a bug.
- **Suite polarity is per-entry from C05 on:** the global `--enable-write`-absent leg
  becomes absent-on-readonly / present-on-admin; images compared by EQUALITY + FORMAT,
  never a tag literal (the 0.4.2 lesson generalized to the second entry); **s6 frozen**
  — the chart `bitwardenIds` stays exactly three sentinels because the admin tier
  consumes the EXISTING Secret objects (the identical two triples ARE the shared-bearer
  design); s7 extends to both keys; the bri/umbrella byte-parity legs untouched.
- **Prerequisite 4 re-status (correction, history kept):** its 2026-11-26 SATISFIED
  covered the ITEM MINT; the scout proved the item's `password` field EMPTY (the
  container's startup warning is the evidence — zero tool calls ever reached Actual).
  The credential leg re-opens as **P5**, paired with **P6** (prune-enabled sync retiring
  the live duplicate `mcp-actual-budget` — two writers on the shared RWO cache is the
  UNSAFE class the moment credentials exist, hence the ORDER: **P6 before P5**).
- **F4 is RESOLVED, inverted** (pointer added at the follow-ups item; the original text
  kept): the version-mismatch premise was wrong in both directions — live server
  26.10.0, image SDK pin exactly 26.10.0, they match today; the blocker was the empty
  credential. The pin question moved to OQ-F under the pin freeze (server 26.10.0 +
  image v1.15.1 — no agent bumps speculatively).
- **The `# oidc:` marker goes on BOTH entries** (admin: required by the platform shape;
  readonly: retires the carried deferred nit F2 from the 2026-11-25 final review). YAML
  values comments do not render, so the readonly render stays byte-identical — the
  C05 render AC says so explicitly to make the nit-fix provably inert.
- **C06 token discipline (binding for the dev):** the bearer NEVER transits chat — the
  dev creates `~/.config/opencode/secrets/` (700) + a placeholder file (600) if absent
  and instructs the owner to paste from Bitwarden; `{file:}` interpolation beats
  `{env:}` (a missing source silently becomes an empty string = a permanent 401; a file
  at least has checkable presence + mode). `oauth: false` REQUIRED (server 404s the OIDC
  discovery). The two client names stay RESERVED for the machine-global config —
  reusing them in `.opencode/opencode.jsonc` would wholesale-replace the global entries.
- **Scout artifact routing:** the scout's verbatim EXPLORE section is appended to
  `EXPLORE.md` by the COORDINATOR (the registered holder) at/before the C05 dev launch —
  a scout holds no card row and its own append was firewall-denied (FRICTION 2026-12-06;
  the C02 lesson: no brief may demand a write the target role cannot do).
- **Model routing for wave 5:** subagent launches ride
  `gpu-ai/qwen3.8-flash-next-radiance-long-context` (the served radiance-flash row per
  the STATE.json `model_catalog_drift` record — the owner's 2026-11-30 radiance-flash
  ruling honored through the served variant; if the catalog churns again, report, don't
  silently re-route).

## 2026-12-07 — C05 review round: APPROVED round 1; readonly entry raw-byte-identical is cmp-provable

- **The tier boundary is exactly the flag — proven by executing the mutation, not by
  reading the suite.** Removing `--enable-write` from the ADMIN entry fires EXACTLY ONE
  red ('admin tier lacks --enable-write [C05 AC1]'); the per-entry pairing legs
  (`mcp_server_arg_for_app`) make flag polarity mechanically checked in both directions.
  C06's dev needs no re-derivation of this property.
- **`grep -c persistentVolumeClaim` over the whole rendered admin doc == 0** is the
  strongest no-PVC shape proof (the entry has NO volumes stanza of its own — the chart
  carries the emptyDir `mcp-data` at /data); the suite enforces the repo-side half
  (no `claimName:` in the VALUES block) which is exactly the half this repo owns.
- **Readonly untouchedness is cmp-grade**: the rendered `MCPServer/mcp-wuulf-budget`
  doc (184 lines) is byte-identical pre/post C05 — this is the AC6 invariant any future
  edit of the hivetools block must re-prove (git baseline + cmp, not visual diff).
- **The admin ingress path is service-port 8080** (`mcp-mcp-wuulf-budget-admin-proxy`),
  the per-app proxy service — NOT mcpPort 9609; the chart derives it (proven for the
  readonly twin by the s2 legs and re-confirmed on the render).

## 2026-12-07 — C07 replan authoring (agent-plan): the wave-6 credential-free fold

The owner ruling (STATE `resume_2026_12_07_wave6`, verbatim: "That's not how this is
supposed to work. Credentials go in the MCP server" + DROP CLIENT AUTH NOW) is binding
and not re-litigated. The chunk-authoring decisions (execution shape only):

- **ONE M chunk, C07 (wave 6, depends C01–C06), fully repo-side.** C06's project-config
  placement made every touched byte a git-tracked artifact, so the retirement is one
  reviewable commit: values args/secrets + the bearer-trio deletion + the jsonc
  sibling-shape reduce + the four records legs + the suite re-pin (FRESH Test Writing
  session first, C02/C05 precedent — C07 being the LAST chunk, no designed-reds remain
  after it, the suite ends 0-fail). REJECTED: keeping the bearer ExternalSecret chain
  "parked" (template + sentinel + UUID) in case auth returns — the C04 dead-config
  lesson is explicit (dead config misled a whole round once); if OIDC ever lands it
  creates its own wiring, and the `# oidc:` markers are the grep the ruling names.
  REJECTED: splitting values-flip and plumbing-deletion into two chunks — landing the
  values flip alone is fine but landing the deletion alone recreates the C03
  sentinel/sync-error class, and a split review surface buys nothing here.
- **Evidence correction against the resume shorthand (grounded, recorded):** the resume
  summary says "the bearer template carried the ONE repo directive — its deletion
  removes that directive too; directive count 1->0". The tree says otherwise: the
  single repo-wide `aislop-ignore-next-line` sits on
  `charts/actualbudget/templates/secret-actualbudget-sso-release.yaml:24` (the SSO
  template, C04-era, NOT deleted by C07); `secret-actualbudget-mcp-bearer.yaml` carries
  no directive (grep-verified 2026-12-07), and the suite has no directive-count leg.
  So the post-C07 count stays exactly **1**, and C07's ACs + an optional new hygiene
  pin say so. The suite's bearer hygiene legs still all flip to zero-hit (the
  `--enable-bearer`/`mcp-bearer`/`BEARER_TOKEN`/bearer-UUID sweep).
- **P7 RETIRED (history kept at the Prerequisite, struck through).** No token file, no
  owner paste, nothing created under `~/.config/opencode/secrets/`. The bearer
  Bitwarden item (075f18ca) becomes UNREFERENCED — archiving is owner-only; agents
  never touch the vault. **OQ-C is MOOT/RETIRED** (no client header exists for the
  proxy to forward or strip); the smoke becomes an unauthenticated `tools/list` and a
  401 post-C07 means regression, not design.
- **Security posture recorded honestly (owner decision):** post-C07 the endpoints are
  unauthenticated at the MCP layer — the identical posture of every other ToolHive
  server on the platform; remaining defense = the server-side Actual budget-scoped key
  (P5: full read+write within the wuulf file, no read/write axis, no other budget
  reachable), the absent proxy-remote exposure, and which client name a session is
  granted. Plan Risks carries the paragraph verbatim-in-substance; reviews must treat
  it as ruled, not as a finding.
- **Same-sync prune is safe BY THE SAME CHANGE, with one transient named:** the pod env
  stops referencing the bearer Secret in the same commit the ES template + sentinel +
  UUID disappear; `deletionPolicy: Delete` retires the derived Secret; bri/umbrella
  render nothing either way (gate-closed — the deleted template never rendered for
  them, and their render-parity legs (bri md5 `109d542e…`, umbrella object-set) prove
  it). Residual window recorded as a Risk: the chart app and the hivetools app sync
  independently; a pod restart between the ES prune and the MCPServer update can brief
  `CreateContainerConfigError` until both settle — the C04 envFrom-flip class,
  self-healing, zero data risk.
- **Suite re-pin is INVERSIONS of the waves-5 legs, not new surface:** s5 args
  polarity (`--enable-bearer` presence -> absence; exact per-entry arg lists),
  exactly-ONE secret per entry (byte-equal single triple — the shared-KEY design
  replaces the shared-bearer wording), the bearer `moved_shape` leg flips to
  must-not-exist (the C03 gone-old-files pattern), s6 chart sentinel set 3->2
  (count-based) + per-app block exactly the two keys + the dead-config check extends
  to the bearer UUID anywhere in custom-values, the stale sweep gains the bearer family
  (`--enable-bearer`, `mcp-bearer`, `BEARER_TOKEN`, `075f18ca-…`), s8 client legs
  invert to sibling key-set equality (`{type,url,disabled,timeout}` exactly — `oauth`
  or `headers` present FAILS) and the Bearer-occurrence leg inverts to zero
  occurrences across the three C06/C07 files, records legs re-word to the
  credential-free description. Bri/umbrella/sentinel-parity and the OIDC/gate legs
  untouched.
- **Pin path untouched:** C07 touches no pin; P5/P6/OQ-F-6 and the staged-proof
  sequence (T1–T6 → merge → P5 → canary) stand as written in the Pin-freeze fold.
- **Wave-5 wording preserved as history:** the C05/C06 chunk files, their table rows,
  Commands blocks and the F4/OQ-F folds stay byte-untouched (done chunks); C07's
  edits are additive folds, exactly as waves 3–5 handled their predecessors.

## 2026-12-09 — C08: the C07 wording amendment (owner-approved); our own records contradicted each other and the newer one lost

- **Owner ruling (verbatim):** *"That's not how this is supposed to work. Credentials go
  in the MCP server."* Its **substance is untouched** by this amendment — the budget
  clients carry no token and no headers. What changes is one word-level mistake in how
  "credential-free" was written into config and then into the suite.
- **The contradiction, on our own page.** This file said, on 2026-12-06 (C06-era, "Client
  config facts that bind C06"): **"`oauth: false` is REQUIRED (the server 404s the OIDC
  discovery route)"**. On 2026-12-07 the C07 fold pinned the opposite: *"s8 client legs
  invert to sibling key-set equality (`{type,url,disabled,timeout}` exactly — `oauth` or
  `headers` present FAILS)"*. Retiring the *credential* was right; retiring the *key*
  along with it was wrong, and the suite hardened the mistake. Both statements were in
  the same file; the newer, more specific one won, and the AC made the wrong belief
  uncatchable.
- **Mechanism, now proven rather than inferred.** OpenCode v2.4.5 docs: *"Remote servers
  use OAuth by default… enabled for remote servers unless `oauth` is `false`"* — **omitting
  the key ARMS OAuth**. The credential-free shape is therefore `oauth: false` **and** no
  headers, not "no oauth key". The control that settles eager-vs-triggered: `dev-boards`
  also omits `oauth` and shows connected, because it has never answered 401 — so OAuth is
  **401-triggered, not eager**, and the defect needed both halves (a 401 window *and* the
  missing key) to persist.
- **The failure chain the owner saw:** during the merge→sync window the live servers still
  carried `--enable-bearer`, so anonymous calls got **401** → OpenCode ran OAuth discovery
  (`/.well-known/oauth-authorization-server` → **404** on this stack) → fell through to
  **Dynamic Client Registration** → the Go server answered `404 page not found`, with a
  **Sign in** badge on a server that needs no sign-in. The message was accurate about the
  404 and misleading about the remedy.
- **Stickiness, proven:** after the sync the endpoints answer **400 on GET** and **200 +
  `mcp-session-id`** on an anonymous `initialize` — zero 401s, zero `www-authenticate` —
  yet `opencode mcp list` still reports both entries as needing authentication. A `/mcps`
  reconnect clears it today; `oauth: false` is what stops it re-arming.
- **Rejected:** re-adding `headers` + bearer (reverses the owner's ruling and resurrects
  the token-file leg). Also rejected: sweeping `oauth: false` onto the six working
  dev-cluster entries "for uniformity" — changing config that works to fix config that
  doesn't is the failure class this ticket has already been bitten by twice.
- **Standing lesson for how ACs get written:** an assertion that pins a shape *exactly*
  (key-set equality, "present FAILS") encodes the author's belief more firmly than the
  config it guards, and it will green-light a regression of that belief. Where a prior
  record states a requirement, a later inversion must cite and refute it explicitly, not
  silently overwrite it.
