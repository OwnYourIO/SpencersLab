# RESEARCH — cf-156 feat-actual-budget-mcp-server (Pre Research)

Scope: the MCP/budget-reconciliation half of the ticket (the wuulf instance
change list is fully grounded in `EXPLORE.md` §2 and needs no research).
Method: STORM, 5 perspectives, 26 recorded sources. Numbered citation trail:
`/tmp/opencode/storm/storm-runs/actual-budget-mcp-server-landscape-and-actual-budget-api/sources.md`
(intermediates `perspectives.md`, `contradictions.md`, `outline.md`, `raw/`
alongside). All `[n]` keys resolve there. Repo facts below that are cited as
[12] come from `EXPLORE.md` and were not re-derived.

## Reliability notes (peer review, 2026-11-23)

- "Official programmatic surface is the Node SDK only; no supported HTTP data
  API" — 9/10 (direct quote from official docs [1], architecture of every
  surveyed wrapper [3][13][15]).
- "agigante80 is the only mainstream server with a multi-server budget
  registry" — 9/10 (first-hand from its docs [11]; absence checked across all 7
  surveyed repos).
- "Budget-scoped API keys first ship in 26.12.0, not the lab's 26.10.0" —
  8/10 (release date [4] + merge dates [5] + npm dist-tags [2]; an inference,
  not a release-note citation — verify when 26.12.0 lands).
- "Statement-balance 'lock' (`reconciled`) is not writable in the documented
  surface" — 7/10 (negative claim: field absent from the documented Transaction
  table [6]; UI-only flow [7]; the one third-party impl is archived [23];
  undocumented paths unverified — blind spot B2).
- "s-stefanov pins @actual-app/api 26.10.0 == the lab's server image" — 10/10
  (package.json [14] vs EXPLORE image tag [12]).
- Weakest claim: "password login is disabled on 26.10.0 under
  ACTUAL_OPENID_ENFORCE=true" — sourced from an MCP author's README [13], not
  Actual's docs; the live server config is unverified (B3). Verify against the
  live instance before the plan fixes the auth model.
- Over-weighted perspective: none material; the deployer perspective is
  repo-grounded and kept to fit analysis.
- Angle that would change conclusions: an Actual-maintainer view of the
  HTTP-API/API-key roadmap (publicly nothing found; likely Discord-only). If
  26.12+ documents a `reconciled` setter or a real data API, the
  custom-container argument strengthens.
- Known source drift: s-stefanov's Docker Hub image lags the repo (image
  2026-10-20 vs repo push 2026-11-23 [18]); agigante80's Hub image is current
  (2026-11-23 [17]). jhonderson's image is tagged 26.10.0 [3].

## TL;DR

1. Six real Actual-Budget MCP servers exist; only **agigante80** (82★,
   127k pulls, pushed today) can point one deployment at **multiple Actual
   server instances** and ships the full write surface the ticket needs —
   in-place splits that preserve import-matching, paired transfers,
   import-with-dedupe, budgets, rules, schedules, read-only tier, Bearer auth.
2. Actual's **only** official programmatic surface is the Node SDK
   (`@actual-app/api`, calendar-versioned; the lab's 26.10.0 matches the
   s-stefanov pin exactly); there is **no supported HTTP data API** — every MCP
   server is a wrapper over the SDK, which downloads the budget file and runs
   the engine locally.
3. The owner's workflow is **mostly** API-reachable: import-reconciliation
   (dedupe/merge/cleared), splits, transfers, category assignment, rules,
   ActualQL. The one hard gap: **"lock to statement balance" (the `reconciled`
   flag) is a UI-only feature** — the one server that shipped it is archived;
   and no "grouped-payments export" exists in any source (owner question).
4. The lab's 26.10.0 + OIDC-enforced instances have **no budget-scoped API
   keys** (they land in 26.12.0, merged after 26.11.0 shipped); auth today is
   a **session token** (expiry caveat) — or upgrade all three instances.
5. Recommendation: one `agigante80/actual-mcp-server` ToolHive MCPServer on
   **home** (in-cluster URLs, no new public surface), BUDGET_N registry across
   all three instances, ExternalSecret Bearer, read-only tier first.

## Where these findings land against EXPLORE.md

- **EXPLORE §6.3 (which MCP server, which instances, auth model)** — answered
  here: agigante80 is the only mainstream option spanning multiple instances
  [11][15]; the auth model is session-token-on-26.10.0 or API-key-on-26.12+
  (§2 below), because the lab's instances run `ACTUAL_OPENID_ENFORCE: true`
  (password login disabled per [13]; Keycloak named as an OIDC case by
  jhonderson [3]).
- **EXPLORE §6.4 (home vs gpu for the MCP host)** — evidence now favours
  **home**: all three budget instances are on home, reachable in-cluster
  (`http://home-<name>.default.svc:5006`), no new public exposure, and the
  `mcp.home-lab` ingress/cert already exists [12]. Still a plan decision.
- **EXPLORE §6.5 (do the export/reconcile/split/assign verbs map to
  Actual's API?)** — answered with one gap: split/assign/import-reconcile are
  documented and reachable (§2); "reconcile" in the bank-lock sense is NOT in
  the documented surface (§2, C2); the "exports" the owner means are not
  defined anywhere (B1 — owner question).
- **EXPLORE §1 (two existing instances, SSO shape)** — confirmed the auth
  consequence: with `ACTUAL_USER_CREATION_MODE: login` + OIDC enforce, the MCP
  container needs a session token or a post-26.12 API key per budget, not a
  server password [1][3][13]. The repo's SSO ExternalSecret
  (`actualbudget-sso-secret`) feeds the *server's* OIDC client, not a usable
  login credential for the MCP container [12] — a **new** credential (token or
  API key) needs a new Bitwarden item + ExternalSecret per repo convention.
- **EXPLORE §3 (hivetools mechanics, wekan-mcp precedent)** — unchanged; the
  upstream images can ride the same `mcp.<name>:` entry shape (env +
  ExternalSecret secret + `mcp`-named container), with a data volume added for
  the SDK budget cache [11][15][12]. B6: upstream images' non-root/65532 fit
  is unverified — check in dev.

## Key findings

### 1. The MCP landscape (real options only)

| Server | Activity | Transport | Write model | Auth to Actual | Multi-server | Container image |
|---|---|---|---|---|---|---|
| **s-stefanov/actual-mcp** [13][14][18][19][21] | 294★, pushed 2026-11-23; e2e gate vs real server | stdio + streamable-http (`--sse`) | opt-in `--enable-write` | password or **session token** (OIDC-enforce aware) [13] | no (1 budget) | Docker Hub (59k pulls; image 2026-10-20 — lags repo [18]); npm; official MCP registry |
| **agigante80/actual-mcp-server** [15][16][17][20] | 82★, pushed 2026-11-23; 127,880 pulls (2026-11-23) | stdio + HTTP (`:3600`, `MCP_BRIDGE_PORT`) | per-toolset; `MCP_READ_ONLY` tier; deletes/merges never retried [15] | password or session token; Bearer/OIDC on the MCP side [15] | **yes — `BUDGET_N_SERVER_URL` spans servers** [11] | Docker Hub + GHCR (current [17]); npm; Unraid app |
| **henfrydls/actual-budget-mcp** [25][26] | 21★, pushed 2026-11-11; listed in the **official Actual community projects** [25] | stdio + HTTP | delete-preview + confirm; `ACTUAL_READ_ONLY=1` tier [25] | password (+ session-token/keychain variant) [25] | no (1 `ACTUAL_BUDGET_ID`) | npm + Claude-Desktop extension; no public container documented |
| type0labs-dev/actual-mcp [22] | 2★ | stdio only | 3-tier risk model; delete confirm-tokens; `readOnlyHint`/`destructiveHint` [22] | password only | no | npm |
| KazeFreeze/actual-budget-mcp [24] | 1★, v2 | stdio + streamable-http + SSE (deprecated) | full; multi-key Bearer with entropy enforcement; `MCP_STRICT_VERSION_CHECK` [24] | password only | no | GHCR multi-arch [24] |
| **guitarbeat/Actual-MCP-Server-Legacy** [23] | **ARCHIVED 2026-08**; README: work "moved to … agigante80/actual-mcp-server" [23] | stdio + HTTP | full incl. **`reconcile-account`** (statement balance) [23] | password or session token | switch-budget, one server | compose only |

Long tail (≤2★, no registry/image signal, from a 27-repo GitHub search):
3stacks, trek-boldly-go, dattmavis, Jacob-Tate (Claude.ai OAuth), cubicecho,
Saikumarmohan (the only Python one), mweichert, aaryan-rampal, jmlavoier
(wraps the official CLI), jwke21 (Rust), and index listings (Glama [19],
mcpservers.org [20], LobeHub [21]).

**Non-MCP surfaces:** `@actual-app/api` — the official Node SDK (npm latest
**26.11.0**, nightly 26.12.0; calendar versioning aligned to server releases;
MIT; maintained by the Actual team [2]); `@actual-app/cli` — official CLI
(Node 22; JSON/table/**CSV** output; ActualQL with group-by/limit/offset;
`_FILE` secret variants suited to Docker secrets; `bank-sync` subcommand [10]);
`jhonderson/actual-http-api` — 262★ REST wrapper over the SDK (public
version-matched images; Swagger; `EXPERIMENTAL_OPERATIONS_ENABLED` default-on
for endpoints that "rely on Actual internals" [3]).

### 2. What Actual's surface can and cannot do for the owner's workflow

Official stance, verbatim [1]: "Actual **does not** expose HTTP endpoints that
can be called. We do, however, offer a NPM package — API … the server does not
have the functionality for analyzing details of or modifying your budget … the
API client … will work on a local copy. … Other languages are not supported at
this point." The SDK downloads the budget file (SQLite) to a local data dir
and runs the full engine; writes sync back [1]. Consequently every MCP server
is a thin wrapper, and **breakage risk = SDK/server version drift** (KazeFreeze
built `MCP_STRICT_VERSION_CHECK` for exactly this [24]; henfrydls built
`repair_sync` for it [25]).

**API-reachable today (documented [6][7][8][9][10]):**
- **Import-reconciliation**: `importTransactions` — dedupe by `imported_id`,
  else amount + similar date + similar payee; "It will always favor the
  imported transaction" and resyncs the manual tx's date [8][6]; opts
  `defaultCleared` (default true), `dryRun`, `reimportDeleted`,
  `payeeNameNormalization` [6]; rules run on import [9].
- **Merging duplicates**: `mergeTransactions` (exactly two, same account/amount;
  imported preferred; survivor cleared if either was) [6] — the documented path
  for "bank-imported duplicate + manual entry" (agigante80 `merge` [16]).
- **`cleared` flag**: documented writable Transaction field [6]; rules can
  condition on and set it [9]; `importTransactions` marks imports cleared by
  default [6].
- **Splits**: `subtransactions` on create (children need amount/account/date/
  parent_id/is_child; parent `is_parent: true`); **the API does not validate
  the sum** — "the API call will succeed but an error will be displayed within
  the app" [6] — so the wrapper must enforce it (agigante80 does, and can split
  a plain tx **in place, preserving id / imported_id / cleared** so a
  bank-synced tx can be split without breaking import matching [16]).
- **Transfers**: via transfer payees (`transfer_acct`); import creates both
  sides; `transfer_id` must not be changed [6]; agigante80 `transfers_create`
  creates the paired debit+credit atomically [16].
- **Category/group assignment**: `updateTransaction({category})`, payee-level
  default category, full rules CRUD (pre/default/post stages, auto-learning
  from user behavior, per-payee/global opt-out [9]) — "assign items" is fully
  reachable.
- **Budgets**: amounts/carryover/hold/reset + experimental category templates
  [6]; schedules CRUD + computed dates [6][10]; batch updates [6][16].
- **Reads/queries**: `runQuery` — arbitrary ActualQL [6]; agigante80 exposes it
  SELECT-only as `run_query` [16]; CLI gives JSON/CSV/ActualQL from the
  terminal [10].
- **Exports**: `exportBudget()` → budget .zip (db.sqlite + metadata.json) [6]
  (agigante80 `budgets_export` [16]); CLI transaction list → CSV [10]. **There
  is no documented transaction-level "export" endpoint, and no "grouped
  payments" export in any surveyed source** (B1).
- **Bank sync**: `runBankSync` (GoCardless/SimpleFIN; Pluggy.ai named in
  import docs [8]) returns new/matched/updated [6].

**NOT API-reachable in the documented 26.10.0 surface:**
- **Statement-balance lock**: the UI flow (enter statement balance, mark txs
  cleared until the cleared total matches, "Lock transactions" → locked/
  `reconciled`; unlock reverts to cleared; "Create reconciliation transaction"
  for off-budget asset valuation [7]). `reconciled` is *queryable*
  (agigante80 filter [16]) and a tested rules *condition* [16], but it is
  **absent from the documented writable Transaction fields** [6]. The only
  surveyed server that shipped a `reconcile-account` tool is **archived** [23].
  Whether it can be set via undocumented SDK/DB paths is unverified (B2).
- **Budget-scoped API keys on 26.10.0**: the feature's commits
  ("budget API key lifecycle endpoints #9343", "authenticate budget downloads
  and sync with API keys #9344", "manage budget API keys in settings #9345",
  plus bank-sync key access #9485/#9486) merged **2026-11-08..21** — *after*
  v26.11.0 published 2026-11-02 [4][5]; npm's latest is 26.11.0, nightly
  26.12.0 [2]. API keys: per-budget scope, configurable permissions, revocable
  without signing out, passed as `sessionToken` [1]; "the better choice where
  available", but scoped keys may be refused for operations beyond an existing
  budget (e.g. importing a new budget) [3].
- **Auth on the lab's instances today**: `ACTUAL_OPENID_ENFORCE: true` [12] →
  "password login is disabled, so ACTUAL_PASSWORD can't be used" [13] (B3:
  verify live). Practical path: **session token** (`ACTUAL_SESSION_TOKEN` [13]
  / `ACTUAL_SERVER_SESSION_TOKEN` [3] / `ACTUAL_SESSION_TOKEN` for the CLI [10])
  — a `user-token` minted **after** the Keycloak login (enabling OpenID clears
  all sessions [3]), whose validity follows `ACTUAL_TOKEN_EXPIRATION` ("use
  never or a long duration for an unattended service" [3]); or **upgrade all
  three instances to 26.12+** (renovate-managed pin, routine bump flow [12])
  for API keys. Note: the repo's `actualbudget-sso-secret` ExternalSecret feeds
  the server's OIDC *client*, not a usable login for the MCP container [12] —
  the MCP credential is a new Bitwarden item + ExternalSecret per repo
  convention.

### 3. Deployment fit

- **Upstream image as a ToolHive MCPServer on home** [12]: any of the
  streamable-HTTP servers fits the `mcp.<name>:` entry shape (image,
  `transport: streamable-http`, `mcpPort: 8080` via `MCP_BRIDGE_PORT` [15] /
  `--sse --enable-bearer` [13] / `MCP_TRANSPORT=http` [24], Bearer via
  ExternalSecret). All need a **data volume for the SDK budget cache**
  (`MCP_BRIDGE_DATA_DIR` / `ACTUAL_DATA_DIR` / `MCP_DATA_DIR` [15][13][24]).
  The shared `mcp.home-lab` ingress + wildcard cert already exist [12]. B6:
  whether upstream images satisfy the hivetools non-root/65532 podTemplateSpec
  is unverified — check in dev (wekan-mcp sets its own user [12]).
- **Multi-tenancy**: (a) **one agigante80 deployment, `BUDGET_DEFAULT` +
  `BUDGET_1/2` with `BUDGET_N_SERVER_URL` per instance** — the documented
  "Budget 2 (different server)" case [11]; per-client static tokens can name
  their budgets [11]; caveat: one budget open per process — alternating budgets
  serialises on reload ("for heavy concurrent use of different budgets run one
  server per budget" [11]; unquantified, B5 — fine for single-agent use).
  (b) single-budget servers (s-stefanov [13], KazeFreeze [24], henfrydls [25])
  need **one deployment per instance** (3× surfaces/tokens). (c) an **in-repo
  custom container** (wekan-mcp shape [12]): the SDK is process-global [23], so
  it either switches in-process (reload per switch, as agigante80 does) or
  runs 3 SDK workers; it buys custom export shapes + a real
  reconcile-to-balance tool, at the cost of owning the code.
- **Cluster**: home is favoured by the evidence (all three budget instances on
  home; in-cluster `http://home-<name>.default.svc:5006`; no new public
  surface; `mcp.home-lab` cert pre-exists [12]). gpu (wekan-mcp's home [12])
  remains the plan's alternative.

## Contradictions and how to weigh them

- **C1 — "Does Actual have an API?"** Official docs deny any callable HTTP
  endpoints [1]; a 262★ REST wrapper [3] and curl-able endpoints
  (`/account/validate` [13]) exist, and jhonderson defaults ON "experimental
  endpoints that rely on Actual internals" [3]. Weighing: both are true at
  different layers — the SDK is the documented, versioned contract; the HTTP
  protocol is internal/unsupported. Don't build on raw endpoints; pin and track
  the SDK.
- **C2 — Is bank reconciliation a first-class API capability?** The archived
  guitarbeat server shipped `reconcile-account` + transfer-linking and its work
  "moved to" the agigante80 engine [23] — yet the current agigante80 surface
  has import/merge/bank_sync but **no** reconcile-to-balance tool [16], and the
  official docs keep `reconciled` out of the writable fields [6]. Weighing:
  import-reconciliation is first-class [6][8]; statement-balance locking is
  UI-only in the official surface [7]. The owner's "reconcile" must be
  disambiguated (decision point 2).
- **C3 — When do API keys exist?** npm latest 26.11.0 [2] vs feature merged
  2026-11-08..21 [5] vs v26.11.0 published 2026-11-02 [4]: keys land in
  **26.12.0**. jhonderson's "newer servers can create API keys" [3] is true
  but version-gated; the lab's 26.10.0 predates the feature.
- **C4 — Rules condition fields:** UI docs list `cleared` but not
  `reconciled`/`transfer`/`parent` [9]; agigante80's condition map — unit-
  tested against the installed Actual every run [16] — includes them. Weighing:
  trust the tested map [16] for what the engine accepts.
- **Agreements across all perspectives (likely true):** the Node SDK is the only
  official surface and every serious server wraps it [1][3][13][15][22][24][25];
  writes are opt-in/confirmed everywhere (genre safety convention [13][15][22][25]);
  splits + import dedupe are well-supported [6][8]; multi-budget support is thin
  outside agigante80 [11]; "lock transactions" is a UI feature [7].
- **Blind spots:** B1 the exact "payments grouped together" vs "item-level but
  not bank-balanced" export shapes — **no source covers them; owner question,
  not invented here**. B2 whether `reconciled` is settable via undocumented
  paths (needs a live test). B3 live `ACTUAL_TOKEN_EXPIRATION` and whether
  26.10.0 truly disables password login under OIDC enforce (repo doesn't pin
  it). B4 agigante80's OIDC per-user budget ACL vs the lab's
  `ACTUAL_USER_CREATION_MODE: login` (static-token mode sidesteps it). B5 the
  runtime cost of budget switching (documented caveat, unquantified [11]). B6
  upstream images' non-root/65532 fit (check in dev).

## Implications for the plan

**Recommended option:** deploy **`agigante80/actual-mcp-server`** (GHCR image,
current [17]; MIT [15]) as **one** ToolHive MCPServer on the **home** cluster,
configured with the `BUDGET_N` registry spanning the three in-cluster instances
[11], Bearer auth (`MCP_SSE_AUTHORIZATION`) from a new ExternalSecret, a data
volume for the SDK cache [15], `MCP_READ_ONLY=true` (or `MCP_TOOLSETS=chat`)
as the conservative first tier [15]. Rationale: the only mainstream server that
spans multiple servers in one deployment [11]; the complete write surface the
ticket names — in-place splits preserving import-matching, paired transfers,
import-with-dedupe, budgets, rules, schedules, ActualQL reads [16]; per-client
static tokens + read-only tier [15]; actively maintained (pushed 2026-11-23,
127,880 pulls [17]). henfrydls is the credible alternative if the owner prefers
the official-community-listed server [25] — but it is single-budget (3
deployments) and has no public container documented. An in-repo custom
container (wekan-mcp shape [12]) becomes justified **only if** the owner's
export/reconcile semantics (decision points 1–2) can't be met by the upstream
tools — decide that after the owner answers, not before.

**Decision points the planner must put to the owner:**
1. **Export shapes** — what exactly are "payments grouped together" vs
   "item-level but not bank-balanced" (format, source of the grouping)? Actual
   has no named such export (budget .zip [6], transaction CSV [10], ActualQL
   [6] are all it has); the answer decides whether upstream tools suffice or a
   custom container is needed (B1).
2. **Reconcile semantics** — is import-reconciliation (dedupe/merge/cleared,
   all API-reachable [6][8]) enough, or is statement-balance "lock" required
   (UI-only in the documented surface [7][6]; would need custom code over an
   undocumented flag — B2)?
3. **Auth/version** — stay on 26.10.0 with a session token (expiry caveat;
   minted after the Keycloak login [3][13]) vs upgrade all three instances to
   26.12+ for revocable budget-scoped API keys [1][3][4][5]?
4. **Target scope + tier** — one deployment covering all three instances
   (`BUDGET_N` [11]) vs wuulf-only, and read-only-first vs full writes as the
   default tier [15].

## Open questions (owner-only; not already answered by EXPLORE.md)

1. The exact "exports" the owner means — "payments grouped together" vs
   "item-level but not bank-balanced": which format, and what produces the
   grouping? (B1 — flagged, not invented.)
2. For "reconcile the lists": import-reconciliation (dedupe/merge/cleared) vs
   bank reconciliation (lock to statement balance — not in the documented API
   surface; would be custom code or UI work).
3. Auth: session tokens on 26.10.0 (one per instance, expiry caveat) vs
   upgrading all three instances to 26.12+ for budget-scoped API keys.
4. Scope: does the MCP cover all three instances (default/bri/wuulf) or wuulf
   only, and read-only-first vs full writes as the starting tier?

---

# Post Research (2026-11-24)

Scope: a targeted verification round on the Pre Research's five plan-critical
inferences (the coord's questions) — not a fresh multi-perspective STORM run;
each answer was fact-checked against primary sources (registry APIs, release
artifacts, repo source at master/tags, live cluster logs). Citation trail: the
same `sources.md` — [27]–[55] appended after the Pre Research's [1]–[26]. The
Pre Research sections above are untouched; where live evidence disagrees, this
section supersedes it (marked C-post-1..3).

## Q1 — Is 26.12.0 published? (confidence: 10/10 "not shipped"; 9/10 cadence)

**Verdict: NOT published (2026-11-24).** Four independent live sources agree:
GitHub releases top out at `v26.11.0` (published 2026-11-02T01:54:02Z) [27];
GitHub tags top at `v26.11.0`, no 26.12.0 or rc tag in the top 30 [28]; npm
`@actual-app/api` `latest` = 26.11.0 [29]; the live 26.11.0 blog release notes
list 22 PRs, zero of them API-key [30] — the API-key feature (merged
2026-11-08..21 [32]–[36]) is NOT in 26.11.0. The plan's gate (lines 27–33)
holds as written.

- **Earliest credible signals:** npm `nightly` = `26.12.0-nightly.20261124`
  (today's build) [29], plus the five `upcoming-release-notes/` API-key
  fragments on master (api-key-lifecycle, budget-api-key-access,
  api-key-settings, api-key-bank-sync, api-key-shared-bank-sync — the pending
  26.12.0 feature set, quoted verbatim in [31]).
- **Re-check cadence:** releases run ~monthly, early-month (26.8.1 Aug 7 →
  26.9.0 Sep 1 → 26.10.0 Oct 2 → 26.11.0 Nov 2 [30]) → **re-check early
  December 2026** (GitHub releases API [27]; the npm nightly date stamp rolls
  daily [29]).
- **Consequence (as planned):** the MCP pod stays **inert** until the owner
  merges the Renovate pin move (plan Prerequisite 3, lines 48–53); no
  session-token fallback (owner rejected the interim path, binding #4).

## Q2 — Budget-scoped API-key shape (confidence: 9/10)

9/10: mechanism verified against master source + release-note fragments + live
official docs; the 26.12.0 *published build* is presumed to match master —
unverified, it does not exist yet.

- **Minting:** per budget, in the UI (Settings → General → Security → API keys
  → Add key) [37][34]; the key is owned by the minting user and granted to
  selected budget files (`api_keys` + `api_key_budgets` schema [32]).
- **Format:** `/^actual_[A-Za-z0-9_-]{43}$/` [33].
- **Auth mechanism:** stateless per request (token → sha256 → key row → user +
  granted file ids; no stored session) [33]. API-key routes:
  `GET /sync/{list-user-files,get-user-file-info,download-user-file}`,
  `POST /sync`, `/user-get-key` [33].
- **Permission axes:** the per-budget-file grant is the hard scope — ungranted
  file → 403 `file-access-not-allowed`; `list-user-files` filtered to grants
  [33]. The only opt-in permission is `bank-sync-global` (SHARED bank
  connections; `api_key_permissions` table [36]); per-budget bank credentials
  (SimpleFIN/Pluggy) need no extra permission [35]. **There is NO read/write
  axis, NO per-account axis, NO per-operation axis** — a granted file = full
  read+write within that budget ("download and update selected budgets" [31]).
- **Passing:** `sessionToken` to `api.init()` — CONFIRMED in the official docs
  (live [37]); SDK error code `token-expired` [38].
- **Expiry: none** — the schema has no `expires_at` [32]; the UI docs list none
  [37]. Revocation: individual [31][37]. Wipe triggers:
  `enableOpenID`/`disableOpenID` delete **all** `api_keys`; a password change
  deletes the password user's keys [32].
- **Refusal beyond an existing budget:** mechanically = file-grant 403 +
  filtered file list [33] (a new budget = a new ungranted file id). The Pre
  Research third-party quote (jhonderson [3]: scoped keys "may be refused for
  operations beyond an existing budget (e.g. importing a new budget)") is
  consistent with the mechanism but is NOT an official-docs statement — neither
  the docs page nor the error table carries that sentence [37][38].
- **OQ2 verdict: the "full documented-workflow scope" IS mintable** — one grant
  to the wuulf budget file covers reads + every in-file write of the documented
  workflow, no extra permission (wuulf does not use shared bank connections).
  **No conflict with the owner's answer.**

## Q3 — Does agigante80 accept a budget-scoped API key? (confidence: 10/10 —
source + tag + docs + tracker agree) — **the central finding**

**Verdict: NO. Current upstream (0.35.2, pushed 2026-11-24T04:01:48Z [40])
authenticates to Actual PASSWORD ONLY.**

- Zero `sessionToken`/`SESSION_TOKEN` in src, `.env.example`, README, docs, or
  git history [43]. Config reference, verbatim [44]: "This server always signs
  in to Actual with a password, so upstream password login must stay enabled."
  The `v0.4.2` tag's `.env.example` is also password-only. No open issue in
  the tracker requesting API-key/session-token support [40].
- The plan's C02 "per-budget API-key env var" (line 14) and the
  `BUDGET_<name>_SESSION_TOKEN` convention guess (lines 48–54) **DO NOT EXIST
  upstream** [43][45]. The only Actual-credential vars are `ACTUAL_PASSWORD`
  (required) / `BUDGET_N_PASSWORD` (falls back to `ACTUAL_PASSWORD`) [45][46].
- Pre Research's "password or session token" for agigante80 ([11][15]) is
  **SUPERSEDED** — the multiple-budgets guide documents `BUDGET_N_PASSWORD`
  only [45]; no session-token var was ever documented. (C-post-1: correction,
  not contradiction.)
- **Compound:** a password login requires a password auth row on the server.
  `ACTUAL_OPENID_ENFORCE` does **NOT** close the password `/login` endpoint
  (source [39]: the flag filters the UI method list only when ≥2 auth rows
  exist; `POST /login` with `loginMethod: 'password'` stays in
  `allowedLoginMethods` by default and passes when a password row exists) —
  this REFUTES the s-stefanov README claim [13] carried as unverified B3
  (C-post-2). What kills password login is the ABSENCE of a password row: a
  fresh server bootstrapped with OIDC envs only is openid-only —
  `bootstrap({openId}, forced)` preserves an existing password row but never
  creates one [39]. C01's wuulf is a FRESH PVC + the bri-budget pattern (OIDC
  envs, no password row created) → **openid-only → `loginWithPassword` returns
  `invalid-password` → the current agigante80 cannot connect to wuulf at all**
  — regardless of the 26.12.0 gate.
- **Live (2026-11-24, home cluster):** the existing instances' main containers
  show the app.ts auto-bootstrap path ("OpenID configuration found. Preparing
  server to use it" → "OpenID configured!" → listening [52]); the `budget`
  instance's `01-enable-openid` initContainer **fails on every start** — `npm
  error Missing script: "enable-openid"` (the 26.10.0 image has
  `disable-openid`, not `enable-openid`; the chart's `|| true` swallows it)
  [52]. → Whether the lab's EXISTING instances carry a password row is
  history-dependent and not resolvable from read-only surfaces (dev/owner live
  check; only relevant if a password path is ever revisited — the binding
  rejects it, so recorded for completeness).
- **MCP-side auth is unaffected** (the plan is correct there):
  `MCP_SSE_AUTHORIZATION` static Bearer (≥32 chars) / `MCP_STATIC_TOKENS`
  per-client / `AUTH_PROVIDER=oidc` [46].
- **`MCP_READ_ONLY` semantics:** a DOUBLE boundary — both a tool-exposure
  filter AND a hard server-side refusal: `.env.example` [46]: "true" hides
  **AND** refuses every write-capable tool (including `actual_bank_sync`,
  `actual_budgets_export`, `actual_budgets_switch`, `actual_session_close`).
  README [47]: the compact surface publishes 6 tools under read-only
  (`get_context`, `list_entities`, `search_transactions`,
  `summarize_transactions`, `list_budget_months`, `run_query`); legacy
  publishes 37 of 85.
- **Workflow → tool map** [48] (tier 1 = blocked; flag flip = unblocked):
  import-with-dedupe → `actual_transactions_import`; merge duplicates →
  `actual_transactions_merge`; in-place split preserving imported_id/cleared →
  `actual_transactions_update` with `subtransactions`; transfer pairing →
  `actual_transfers_create`; category assignment →
  `actual_transactions_update`/`_batch`/`categories_*`; rules →
  `actual_rules_create_or_update`/`_batch`; budgets →
  `actual_budgets_set_amount`/`transfer`/`set_carryover`/`hold`/`updates_batch`;
  schedules → `actual_schedules_create`/`update`/`delete` (all writes blocked at
  tier 1; the matching reads survive). **Caveat: the flag flip alone unblocks
  the tools, but with the current upstream the CREDENTIAL path to pass an API
  key does not exist — the flag flip alone does NOT make the workflow usable;
  the credential is the gate (see the Effect section).**

## Q4 — Version-match hazard (confidence: 10/10 bundled versions — lockfile;
8/10 symptom list)

- **0.4.2 (the plan pin, published 2025-12-31 [55]):** bundles
  `@actual-app/api` **25.12.0** + crdt 2.1.0 (lockfile at the tag [42]);
  **no server-version guard in that build** [42][50].
- **0.35.2 (current, 2026-11-22 [40][41]):** bundles **26.11.0** + crdt 3.1.4
  [42]; an **advisory-only** version guard (#276: warn-once, fail-open, "never
  fails startup and never blocks an operation"; the real compatibility contract
  is the migration check `@actual-app/api` runs at `downloadBudget`) [50];
  range `minVersion 25.0.0 / testedMaxMajor 26` → 26.12.x falls INSIDE the
  tested major range, so NO warning fires.
- `package.json` is `^26.11.0` at HEAD with an `npm ci` lockfile build: the
  **next upstream image build after 26.12.0 publishes picks up the new SDK
  automatically** [42][43] — the image pin self-heals one release after the
  server pin move.
- No compatibility matrix published [50]. Upstream's release process gates its
  e2e stacks to the claimed server version (the 26.11 adoption: the gates had
  run against 26.7.0 since July; #618 fixed the scripts [51]).
- **Concrete drift (8/10 — the mechanism is documented; the 26.12-specific
  delta is unenumerable until the release notes exist):** 0.4.2 image vs
  26.12.x server = SDK 25.12 vs 26.12 (two calendar majors, no runtime guard
  in 0.4.2) → observable symptoms: login or budget-download failure,
  out-of-sync-migrations-class sync rejections, or silent drift in query
  results [38][50]. 0.35.2 vs 26.12.x = one major, same symptom surface. The
  plan's canary (server startup log + `tools/list`) is the check.
- **Stale pin:** the latest stable versioned tag is **0.35.2** (963 tags,
  0.2.0..0.35.2 [41]; npm latest 0.35.2; GitHub release v0.35.2 published
  2026-11-22T18:19:16Z [40]; 0.4.2 published 2025-12-31 [55]). The plan's
  "verified newest stable versioned GHCR tag 2026-11-24" was **factually wrong
  on that date** — 0.35.2 had topped the registry two days earlier.
  (C-post-3.)

## Q5 — Container runtime fit (confidence: (a) 10/10 — Dockerfile + entrypoint
source; (b) 9/10 — exhaustive docs grep)

- **(a) B6 resolved:** the image **starts as ROOT by design** (Dockerfile: no
  `USER` line — "the container starts as ROOT … then drops to the non-root
  `app` user via su-exec"; `adduser -u 1001`). The entrypoint handles a
  forced non-root orchestrator user: "When not started as root (the
  orchestrator forced a user), it execs the app directly without adjustments.
  … PUID/PGID ignored" [49]. Under the repo-standard 65532 block [53] (which
  carries **no `fsGroup`**) the app therefore runs as 65532 — but the
  image-baked `/app/data` (`MCP_BRIDGE_DATA_DIR` default) is uid-1001-owned
  (**not writable** by 65532) and the CWD `/app` is root-owned (a
  CWD-relative default "would fail with EACCES" [44]). The 65532 block works
  **only when `MCP_BRIDGE_DATA_DIR` points at the PVC mount AND the pod sets
  `fsGroup: 65532`** (an addition — the repo-standard block has no fsGroup).
  The evidence-backed adjustment: **KEEP 65532, ADD `fsGroup: 65532`, POINT
  `MCP_BRIDGE_DATA_DIR` AT THE MOUNT** (record in DECISIONS) — or run as
  root (deviating from the repo-standard block). The C02 note's "adjust the
  securityContext to match the image" is the wrong direction. Logs:
  `MCP_BRIDGE_STORE_LOGS` defaults false → `/app/logs` unused.
- **(b) Data-dir size:** the docs require a persistent PVC at `/app/data`
  [54] but carry **no size guidance anywhere** (exhaustive grep of docs/,
  README, docker-compose) — 5Gi stays a plan assumption (parity with the
  budget instances' 5Gi data PVCs); undersized → budget sync fails at runtime
  (visible).

## Contradictions and corrections vs Pre Research

- **C-post-1 — "agigante80 auth = password or session token" [11][15]:
  SUPERSEDED.** Password-only, no token var (source + tag + docs + tracker
  [40]–[46]).
- **C-post-2 — "password login is disabled under ACTUAL_OPENID_ENFORCE=true"
  [13] (B3, unverified): REFUTED at the endpoint level [39].** The flag is a
  UI-method-list filter; the password `/login` endpoint stays open when a
  password row exists. What kills password login is the ABSENCE of a password
  row (openid-only bootstrap [39]), which is PVC-history-dependent on the lab
  instances (live: the `enable-openid` initContainer never ran [52]).
- **C-post-3 — "0.4.2 = newest stable versioned GHCR tag" (plan verification
  claim): STALE.** 0.35.2 has been newest since 2026-11-22 [40][41].
- **Reconfirmed agreements:** the SDK is the only official surface and every
  serious server wraps it [1][3][13][15]; budget-scoped keys are the 26.12.0
  feature set [31]–[38]; `MCP_READ_ONLY` is a dual boundary (filter + refusal)
  [46][47]; agigante80's multi-server registry is the only mainstream
  multi-instance option [11][45].

## Effect on the approved plan

The plan was approved as written with C02 inert at first fire by design. The
Post Research verdict: **the plan's 26.12.x gate is NECESSARY BUT NOT
SUFFICIENT** — after 26.12.0 publishes and the owner merges the pin move, the
current upstream agigante80 image still cannot authenticate with an API key
(Q3). No binding is re-opened (the owner's 26.12+ API-key decision stands;
what is new is that the chosen server cannot consume such a key yet). Lines
that must move (the plan folds this delta per the DECISIONS rework sequence;
the owner decides: wait for upstream support — no ETA, no open issue [40] — or
re-evaluate the server/credential path):

1. **C02 line 12 + line 14 + lines 48–54 (credential design) + plan lines
   27–33, 48–55 (the gate):** the "per-budget API-key env var" /
   `BUDGET_<name>_SESSION_TOKEN` convention **does not exist upstream**
   [43][45][44]. The unlock condition must name **upstream session-token /
   API-key support** beside the 26.12.x gate. Flagged as a conflict with the
   plan's premise (C02 was written assuming the key can be handed to the
   server via an env var) — evidence: the config reference "always signs in …
   with a password" [44]. Compound blocker: even the one credential upstream
   supports (password) cannot reach wuulf — a fresh wuulf PVC + OIDC envs →
   openid-only bootstrap, no password row [39]; the existing instances'
   password-row state is inconclusive from read-only surfaces (the
   `enable-openid` initContainer never ran [52]).
2. **C02 line 12 (image pin) + plan lines 34–37 ("Verified at planning
   time"):** `0.4.2` → `0.35.2` (live GHCR 2026-11-24: 963 tags,
   0.2.0..0.35.2 [41]; 0.35.2 published 2026-11-22 [40]; 0.4.2 published
   2025-12-31 [55]). The pin line's "(verified newest stable versioned GHCR
   tag 2026-11-24)" was factually wrong on that date (C-post-3).
3. **C02 lines 55–57 (B6 check) + plan lines 134–136 (B6 risk) → RESOLVED in
   research** (no dev-time check needed): the image starts root by design;
   the entrypoint handles a forced non-root [49]. The evidence-backed
   adjustment: **KEEP 65532, ADD `fsGroup: 65532`, POINT `MCP_BRIDGE_DATA_DIR`
   AT THE PVC MOUNT** — or run root; record the chosen option in DECISIONS.md
   (touches C02 line 12's data-dir env, line 16's securityContext block).
4. **C02 line 15 + plan lines 137–139 (5Gi PVC):** no documented size
   guidance upstream [54] — 5Gi stays an assumption; the "undersized → sync
   fails at runtime (visible)" note stands.
5. **Plan OQ2 (lines 120–125) → resolved, no conflict:** the full
   documented-workflow scope IS mintable — one grant to the wuulf budget file
   = reads + every in-file write; no extra permission needed
   (`bank-sync-global` is only for shared bank connections, which wuulf does
   not use [35][36]); no TTL, individually revocable [32][31][37]; the
   `sessionToken` pass-through is the docs-confirmed path [37].
6. **Plan lines 128–133 (version-drift risk) — updated with concrete
   numbers:** 0.4.2 bundles SDK 25.12.0 (two majors behind; no guard in that
   build); 0.35.2 bundles 26.11.0 (one major behind; advisory-only warn-once
   fail-open guard, 26.12.x in-range → no warning; the real contract is the
   SDK's `downloadBudget` migration check) [42][50]. Upstream's `^26.11.0` +
   `npm ci`: the next upstream image build after 26.12.0 publishes picks up
   the new SDK automatically [42].
7. **C02 lines 58–64 (inert + tier notes):** the first tier is read-only
   `MCP_READ_ONLY=true` — confirmed the dual boundary (hides AND refuses
   [46]); the 6 surviving compact tools are enumerated [47]; the workflow →
   tool map is verified [48] — the write tier is a values flip, but **the
   credential is the gate, not the flag** (item 1).
8. **Re-check cadence (plan lines 27–33, 48–53):** 26.12.0 NOT shipped;
   earliest credible signals = the npm `nightly` date stamp [29] + the
   `upcoming-release-notes/` API-key fragments [31]; **re-check early December
   2026** (~monthly early-month cadence [30]). The MCP pod stays inert until
   the owner merges the Renovate pin move — unchanged.

---

# OQ-F Research (2026-12-06) — 26.10-exact `@actual-app/api` against a 26.12.x server

Scope: the coordinator's five OQ-F asks (compat policy; newer MCP image; API
keys on 26.10.0; the interim `ACTUAL_PASSWORD` path; the owner verdict with the
exact live tests). The context block in the launch is taken as settled and is
not re-litigated: the deployed pair is server `26.10.0@sha256:24645e97` + image
`sstefanov/actual-mcp:v1.15.1` (which pins `@actual-app/api` **exactly**
`26.10.0`, no self-heal), the credential class is a budget-scoped key in the
`sessionToken` slot, and the pin-freeze of DECISIONS 2026-12-06 stands until
this lands.

Method: targeted primary-source verification — the same shape as `Post
Research`, not a fresh STORM landscape. Everything version-bearing was read
**at the tag** (`v26.10.0` and `v26.12.0` of `actualbudget/actual`) rather than
from `master`, plus live registry reads (npm, Docker Hub, GitHub) taken
2026-12-07T05:55–06:05Z. Citations here are keyed `[F1]…[F37]` to the Sources
list at the end of this section (URL + access date) so they cannot collide with
the `[1]–[55]` trail of the earlier rounds. The sections above are untouched;
where this round supersedes a line, the line is marked **OQ-F-supersedes**.

## Reliability notes (peer review, 2026-12-06)

- **"26.10 client against a 26.12 server is the *supported* direction"** — 8/10.
  The policy is written down and CI-enforced in the repo, identically at both
  tags [F1][F2][F3][F4]; the sync wire-format version the client sends is `2` at
  26.10.0 **and** at 26.12.0, so the protocol did not move [F12]; and nothing on
  either side enforces a minimum client version [F8][F9]. What no public source
  provides is a tested SDK↔server matrix — and upstream deliberately pins its
  own e2e server image to the SDK version ("to match `@actual-app/api`") [F13],
  which is a preference, not a claim that anything else fails. That gap is the
  reason the verdict is a staged move with a canary, not a bare "safe".
- **"No s-stefanov release after v1.15.1, and `main` still pins 26.10.0"** —
  10/10: GitHub tags + releases, Docker Hub pushes, npm dist-tag and the HEAD
  `package.json`, all read the same day [F14][F15][F16][F17][F18].
- **"Budget-scoped API keys are impossible on 26.10.0"** —
  10/10: the 26.10.0 sync-server tree has no API-key module at all, and the five
  key PRs are named in the 26.12.0 release notes [F23][F24][F7][F25].
- **"The `ACTUAL_PASSWORD` path cannot authenticate our multiuser 26.10.0 wuulf"**
  — 9/10. The method-routing and the password-row / local-user requirements are
  read directly at the tag [F29][F30][F31]; the one unverified link is the exact
  body the 26.10 SDK posts at sign-in (OQ-F-1) — which cannot change the verdict
  for this instance, because there is no `password` auth row to route to.
- **Weakest claim:** that every route the 26.10 SDK needs is inside the 26.12
  API-key allowlist *with allow polarity*. The route set is read from the 26.12
  access test, but each route's allow/reject was not individually asserted here
  (OQ-F-2) [F11].
- **Blind spot none of the lenses covered:** no public report anywhere of anyone
  running a deliberately lagged `@actual-app/api` against a newer server (no
  issue, no discussion). The finding rests on the project's own machinery, not
  on field reports.

## TL;DR — one verdict per ask

1. **Compat policy:** older `@actual-app/api` against a newer server is the
   direction Actual explicitly designs, documents and CI-enforces for: "Actual
   supports running different app versions against the same synced budget. A
   device on an older release may still receive sync messages produced by a
   newer release, and it must keep loading and syncing until it upgrades" [F1],
   and the same text is in the tree at the 26.10.0 tag [F2]. There is **no**
   minimum-client-version enforcement and the sync format version is unchanged
   (`X-ACTUAL-FORMAT: 2` at both tags) [F8][F12]. An exactly-26.10.0 SDK is
   therefore *expected* to work against 26.12.x; the named residual classes are
   value-format drift, dropped deferred messages, and missing new methods — not
   a protocol break.
2. **Newer MCP image: none exists.** v1.15.1 (2026-10-20) is the newest GitHub
   tag/release, the newest Docker Hub push, and npm `latest`; `main` still pins
   `26.10.0` exactly. The repo is alive but `main` last advanced 2026-10-26, and
   the SDK bump sits **unmerged as open Renovate PR #272** (`api → 26.12.0`)
   [F14]–[F18][F21]. Advancing the SDK means waiting, or forking/building.
3. **API keys on 26.10.0: impossible**, so the credential prerequisite **P5
   forces the server move** — no key can exist before the instance runs
   ≥26.12.0 [F23][F24][F25]. Re-confirmed, and sharpened: `enableOpenID` **and**
   `disableOpenID` each run `DELETE FROM api_keys` (and `disableOpenID` also
   deletes every non-local user), and changing the local password deletes the
   local user's keys — but `bootstrap()`, which the pod re-runs on every start,
   does **not** touch keys [F27][F28].
4. **Interim `ACTUAL_PASSWORD`: no.** On this instance the password path is
   doubly dead: no `password` auth row exists (fresh OIDC-bootstrap wuulf), and
   `POST /account/login` routes by the *active* auth row, not by
   `ACTUAL_OPENID_ENFORCE` — with `openid` active it answers a redirect URL and
   no token. The docs' "only allowed login method" wording overstates what the
   handler enforces [F29][F30][F31]. There is **no documented local-credential
   coexistence** for the Node SDK in multiuser mode; the only pre-26.12
   credential class is a browser-minted session token (default expiry `never`)
   [F32] — the class the owner already rejected.
5. **Verdict: (c), staged — move wuulf to 26.12.x now (26.12.0 or the first
   26.12.x patch), keep `v1.15.1`, mint the key, and gate the rest of the fleet
   on the canary battery T1–T8.** (b) buys nothing: the key cannot be minted
   while the server is 26.10, so waiting for an image leaves P5 blocked
   indefinitely. (a) is the same move but unmeasured; (c) is (a) plus a
   rollback point. The exact battery is in Q5.

## 1. Compatibility policy: an older `@actual-app/api` against a newer server

**Verdict: the exact-26.10.0 SDK against a 26.12.x server is the supported
direction, by written policy and by CI-enforced code, with no client-version
gate anywhere. Expected to work; the pair itself is untested upstream.**

What the project actually guarantees, in its own words (read at both tags,
byte-identical text) [F1][F2]:

> "Actual supports running different app versions against the same synced
> budget. A device on an older release may still receive sync messages produced
> by a newer release, and it must keep loading and syncing until it upgrades.
> That only works if newer migrations are **additive-only**: they may extend the
> schema, but must not remove or rename anything an older client still reads or
> writes through sync."

That is not an aspiration — it is machine-checked:

- **CRDT/schema versioning.** `ADDITIVE_ONLY_CUTOFF = 1780606215001` (~2026-06)
  splits the migration history. `checkDatabaseValidity` treats an *unknown*
  applied migration id **after** the cutoff as a file "touched by a newer
  release … still safe to open", and only *pre-cutoff* unknown ids as
  corruption. The guard is that the older client must already have every
  migration it knows applied [F3]. `ADDITIVE_ONLY_CUTOFF`, `checkDatabaseValidity` and `migrate` are identical in
  `migrations.ts` at 26.10.0 and 26.12.0 (only the import block differs) [F3], so
  the 26.10 SDK already carries this tolerance — nothing about the client's
  version-tolerance behaviour changed.
- **CI enforces additivity.** `additive-migrations.test.ts` runs the real
  migration chain and fails on any post-cutoff drop/rename, with the message
  "Migrations must be additive-only so that older clients keep working" [F4].
  Allowed after the cutoff: new tables (single `id` primary key), nullable or
  defaulted columns, non-unique indexes, view rebuilds. Forbidden: drop/rename
  of tables or columns, table rebuilds, new required columns without a default,
  `ALTER TABLE … RENAME` ("a rename looks like a delete plus an add and breaks
  cross-version sync") [F1].
- **Sync-protocol versioning.** The client sends `X-ACTUAL-FORMAT: '2'` — the
  same constant at v26.10.0 and v26.12.0 [F12]. The server stores that value per
  file (`File.syncVersion`) from the `x-actual-format` header [F8]; it is
  bookkeeping, **not** a gate — `app-sync.ts` contains no minimum-version check,
  no client-version read and no rejection of an old `syncVersion` [F8].
  `getServerVersion()` on the client just reads `GET /info` →
  `build.version` (informational) [F9], and the SDK's only hard version gate is
  the **Node** runtime check (`compare-versions` is imported solely by
  `validateNodeVersion.ts`; `engines.node: ">=22"`) [F9].
- **Forward messages are deferred, not fatal.** `src/server/sync/` defers any
  incoming message that names a table/column/value-format the running client
  does not have (`deferMessage`, `messages_pending`, `isUnknownFormatValue`),
  replays them on budget load after migrations (`replayPendingMessages`), and
  keeps them pending for a later upgrade [F5]. `replay.ts` and the
  `messages_pending` migration (`1788468782000`) are **present at 26.10.0** too
  [F5], and the 26.10.0 README already points at them [F2] — the old client is
  the new-tolerant client.
- **The public error contract says the same thing.** The API docs' error table
  defines `out-of-sync-migrations` as "The budget file is damaged or from a
  version too old to open. **Files from a newer Actual open fine**", and
  `unsupported-key` as "…this version of the API does not support. Update the
  API" [F6]. The one documented *update-the-API* trigger is an encryption-key
  format, not a server release.

**Known break classes for 26.10 SDK vs 26.12.x server** (weighted):

| Class | Real on this stack? | Why |
|---|---|---|
| Schema/CRDT incompatibility | **No, by design** | additive-only enforcement + tolerance for newer-era ids [F1][F3][F4] |
| Sync-protocol break | **No** | format version unchanged at `2`; no server-side gate [F8][F12] |
| **Value/format drift** | Low, conditional | the policy's own named blind spot: the additive test does not inspect `UPDATE`/`INSERT` rewrites — "A data migration that changes the meaning or format of values already stored in a column can pass the test but still confuse an older app version reading those rows" [F1]. The concrete 26.12 candidate is #9313 (amounts in currencies **without decimals** — yen/won/rial — were stored at the wrong scale and users must re-enter them) [F7]; only relevant if the wuulf budget is zero-decimal. |
| **Dropped deferred messages** | Low | a deferred change is deleted when a newer acknowledged write supersedes the same cell (last-write-wins), and the client raises `deferred-messages` / `dropped-messages` events [F5]. Real only if a newer client writes cells the 26.10 SDK has never seen. |
| Missing new API surface | Certain, benign | 26.11/26.12 added SDK methods (e.g. `applyCategoryTemplate`, dashboard management, `getServerVersion`) that a v1.15.1 build cannot call — absence, not breakage [F10]. |
| Auth-route refusal with a key | Low | see §3: the 26.12 key-allowlist test's route set contains every `/sync/*` route the 26.10 SDK calls [F11]; T3–T5 below is the proof. |

What is genuinely **not** promised, and why the canary is not theatre: no
compatibility matrix is published, the docs never state an SDK↔server version
rule beyond the error table [F6], and the wrapper's own maintainer pins its e2e
Actual server image to the SDK version — PR #257, "fix(e2e): pin actual-server
image to 26.10.0 to match @actual-app/api" [F13]. So the honest statement to the
owner is: *the direction you want is the supported one; nobody has tested this
pair; the test costs one pod restart.*

## 2. Is there a newer `s-stefanov/actual-mcp` release? **No — and `main` has not moved either.**

**Verdict: v1.15.1 is the newest artifact on every surface, `main` still pins
`@actual-app/api` exactly `26.10.0`, and the SDK bump exists only as an
unmerged open Renovate PR. The owner needs a fork/PR (or to wait) to advance the
SDK.**

| Surface | Newest | Stamp | Evidence |
|---|---|---|---|
| GitHub releases | `v1.15.1` | published 2026-10-20T04:52:34Z | release list, newest first [F14] |
| GitHub tags | `v1.15.1` | (then v1.15.0, v1.14.0, v1.13.0…) | tags API [F15] |
| Docker Hub `sstefanov/actual-mcp` | `v1.15.1` + `latest` (same digest `sha256:9d6b2161…`) | last push 2026-10-20T04:59:14Z; 22 tags total | tags API ordered by `tag_last_pushed` [F16] |
| npm `actual-mcp` | `1.15.1` | `dist-tags.latest` | npm registry [F17] |
| Repo `main` `package.json` | `"@actual-app/api": "26.10.0"`, `"@actual-app/core": "26.10.0"`, `"version": "1.15.1"` | HEAD as of 2026-12-07 | raw file [F18] |

Activity — the repo is **alive but the release line is parked**:

- Repo object: `pushed_at` 2026-12-02T23:13:55Z, `updated_at` 2026-12-01,
  302★, 100 forks, 54 open issues+PRs, not archived [F19].
- `main`'s newest commit is **2026-10-26T20:27:11Z** (`fix: label split parents
  as (Split) in get-transactions (#267)`), i.e. ~6 weeks without a merge; the
  December pushes are PR branches, not `main` [F20].
- **Open Renovate PR #272 "fix(deps): update dependency @actual-app/api to
  v26.12.0"** (open, last touched 2026-12-01T21:30:01Z). Its diff moves
  `@actual-app/api` `26.10.0 → 26.12.0` (pulling `@actual-app/core` 26.12.0 and
  `@actual-app/crdt` 3.1.3 → 3.1.4 **nested**) while leaving the *direct*
  `@actual-app/core` dependency at `26.10.0` [F21]. Two consequences: (i) a
  merged #272 is a `fix(deps)` commit, so release-please would cut it as
  **v1.15.2** and rebuild the image automatically; (ii) a fork that merges #272
  as-is ships a mixed core (direct 26.10.0 / nested 26.12.0) — worth pinning
  `@actual-app/core` to `26.12.0` too in a fork.
- No release has shipped since the maintainer's own 26.10 adoption (v1.15.0:
  "bump @actual-app/api and core to 26.10.0" #254, "support session token auth
  for OpenID-enforced Actual servers" #255, "e2e: pin actual-server image to
  26.10.0" #257) [F13].
- Upstream SDK line: npm `@actual-app/api` `latest = 26.12.0`,
  `nightly = 27.1.0-nightly.20261207` — `master` is already on the 27.x calendar
  line, so a future "newest SDK" chase moves again in January [F22].

So the SDK-lag risk in the pin-freeze is not closable from the registry side:
the only routes to a 26.12-SDK image are (i) wait for the maintainer to merge
#272 and release, (ii) fork and build in-repo (`containers/actual-mcp`, the
wekan-mcp shape, with the tag minted by this repo's own build lane), or (iii)
run the npm package from a fork commit instead of the image. No open *issue*
asks for it, so there is no ETA signal beyond the PR itself [F19][F21].

## 3. API keys on Actual 26.10.0 — and the wipe question

**Verdict: budget-scoped API keys do not exist on 26.10.0 in any form, so P5
(our credential) has no path except moving the server to ≥26.12.0. The prior
`enableOpenID`/`disableOpenID` wipe finding is CONFIRMED at the published tag,
and it is narrower than feared in one important way: the per-start forced
bootstrap does not wipe keys.**

- **26.10.0 has no key machinery at all.** `packages/sync-server/src` at tag
  `v26.10.0` lists 34 entries and **zero** matching `api-key` — no
  `app-api-keys.ts`, no key tests [F23]. At `v26.12.0` the same directory
  carries `app-api-keys.ts`, `app-api-keys.test.ts`,
  `api-key-budget-access.test.ts` and `api-key-bank-sync.test.ts` [F24].
- **The release that ships them is 26.12.0**, published
  2026-12-01T17:24:32Z [F25], whose notes name the whole set: #9343 "Add server
  support for creating and revoking API keys for individual budgets", #9344
  "Allow scripts to download and update selected budgets using a separately
  revocable API key", #9345 "Create and revoke API keys … from Security
  settings", #9485 (SimpleFIN/Pluggy per-budget credentials), #9486
  (`bank-sync-global` opt-in) [F7]. Nothing key-related appears in the 26.10.0
  or 26.11.0 notes, and the 26.10.0 tag predates all five merges [F25].
- **The client side of keys is also 26.12+**: `@actual-app/core` 26.12.0 gained
  `src/server/auth/api-keys.ts` and the `api-keys-list` / `api-keys-create` /
  `api-keys-revoke` handlers [F26] — so keys are minted in the **UI** (or by a
  ≥26.12 client), never by our v1.15.1 image. That is fine for P5: the
  consumption path is the generic token header, and the 26.10 SDK's
  `sessionToken` slot sets exactly that (`X-ACTUAL-TOKEN`) [F10][F27].
- **Sequencing, stated plainly (this is the P5 consequence the owner is
  deciding on):** the key cannot be created before the move. The empty
  Bitwarden item `29e97ab5` (found by the scout) is not a mistake that can be
  filled today — the value it must hold only exists once wuulf runs ≥26.12.0.
  The order is therefore forced: **server move → mint key in the UI → paste into
  `29e97ab5` → SecretSync → `--test-resources` canary**. Nothing about the MCP
  image blocks that sequence (§1), which is exactly why the image pin and the
  server pin are separable decisions.
- **Wipe triggers, re-confirmed at the tag** (`packages/sync-server/src/account-db.js`,
  v26.12.0) [F27]:
  - `enableOpenID()` → transaction: `DELETE FROM sessions; DELETE FROM api_keys;`
    (line 169) — **all** keys, whoever owns them.
  - `disableOpenID()` → `DELETE FROM sessions; DELETE FROM api_keys;` (line 206)
    **plus** `DELETE FROM user_access … WHERE user_name <> ''`,
    `DELETE FROM users WHERE user_name <> ''` and `DELETE FROM auth WHERE
    method='openid'` — flipping back to password mode deletes the SSO users as
    well. Operationally: after the key is minted, the OpenID configuration is
    **immutable**; treat any enable/disable toggle as key-destroying and
    user-destroying.
  - Changing the **local password** → `DELETE FROM sessions WHERE
    auth_method='password'` and `DELETE FROM api_keys WHERE user_id IN (SELECT
    id FROM users WHERE user_name = '')` [F28] — only the local user's keys.
    **OQ-F-supersedes** nothing here; it confirms Post Research Q2's reading of
    master, now at the published tag.
  - **Not a trigger:** `bootstrap()`. The 26.10/26.12 forced startup bootstrap
    that the lab's pod logs on every start ("OpenID configuration found.
    Preparing server to use it" → "OpenID configured!") contains no
    `api_keys`/`sessions` deletes; `accounts/openid.ts` only removes the
    `openid` auth row (on re-setup) and expired pending OIDC login requests
    [F27]. So pod restarts and re-deploys after the move do **not** invalidate
    the key — only a human toggling the auth method does.

## 4. Interim alternative: does `ACTUAL_PASSWORD` work on a multiuser 26.10.0 server with OIDC enforced?

**Verdict: No — and not because of `ACTUAL_OPENID_ENFORCE`. The password path is
doubly dead on this instance, and no documented local credential coexists with
SSO-only users in multiuser mode. The only credential that works on 26.10 today
is the browser-minted session token the owner already excluded.**

**Docs vs code (a real contradiction).** The official OIDC docs state
`ACTUAL_OPENID_ENFORCE`: "Forces OpenID/OAuth2 authentication as the only
allowed login method when set to `true`" [F32], and the MCP image's README
repeats that verbatim as its justification for the session-token slot: "if your
Actual server uses OpenID login … with `ACTUAL_OPENID_ENFORCE=true`, password
login is disabled, so `ACTUAL_PASSWORD` can't be used" [F35]. The 26.10.0 source
is narrower [F29][F30]:

- `listLoginMethods()` filters the list to `openid` **only when more than one
  `auth` row exists and `enforceOpenId` is set** — and that list is what
  `GET /account/login-methods` and `/needs-bootstrap` return to the **UI**.
- `POST /account/login` does **not** consult `enforceOpenId`. It picks the method
  with `getLoginMethod(req)`: (1) `req.body.loginMethod`, accepted only if it is
  in `allowedLoginMethods` (default `['password','header','openid']`) **and** an
  `auth` row for that method exists; (2) a header-auth bypass when
  `loginMethod=header`; (3) otherwise `getActiveLoginMethod()` — the `auth` row
  with `active = 1` — falling back to the configured `loginMethod` [F29].
- With `openid` as the active row, the `/login` switch takes the `openid` branch
  and responds `{status:'ok', data:{returnUrl}}` — a browser redirect, **no
  token** — so a headless client handing a password gets nothing to store [F30].
- Independently, `loginWithPassword()` returns `invalid-password` when no
  `password` `auth` row exists, and `user-not-found` when users exist but no
  local user with `user_name = ''` does [F31].

On this stack both blades are in place: wuulf is a fresh PVC bootstrapped from
OIDC envs (so no `password` auth row — see EXPLORE's OIDC trace and Post
Research C-post-2), **and** even if a password row were created, the 26.10 SDK's
`init` hands only `{ password }` to `subscribe-sign-in` with no method override
at the call site [F10], so routing is decided by the active `auth` row =
`openid`. **OQ-F-sharpens C-post-2:** ENFORCE is not what closes the door; the
`auth`-row state and the active-method routing are.

**Documented coexistence?** The only "SSO + local credential" story Actual
documents is header auth — `ACTUAL_LOGIN_METHOD=header` plus an `x-actual-password`
header from a trusted proxy, where "the normal password authentication will
still work as a fallback" [F34]. That is a *browser/SSO-fronting* mechanism: it
still needs a `password` auth row, and the Node SDK cannot drive it (it
authenticates through the app's own login handler and then sends
`X-ACTUAL-TOKEN`) [F10][F34]. The multi-user docs describe only
provider-derived usernames with Basic/Admin roles and per-file access grants
[F33]; there is no documented per-user local password, and pre-26.12 there is no
per-user token either — keys are the 26.12 feature (§3).

So the honest answer to "can a local-password/API credential coexist with
SSO-only users on 26.10?" is: **no credential class qualifies.** The one thing
that does work today is a **session token minted by an interactive OIDC login**
(the `user-token` in the browser's IndexedDB, valid per `ACTUAL_TOKEN_EXPIRATION`
whose documented default is `never`) handed to `ACTUAL_SESSION_TOKEN`
[F32][F35] — which is precisely what the deployment is already wired to consume,
and precisely the class binding #4 excluded (it is account-wide, not
budget-scoped, revocable only by wiping sessions, and destroyed by any OpenID
toggle [F27]). Note the interim is *available* at zero repo change if the owner
ever wants the stack live before the move; that is a decision, not a gap.

## 5. Verdict for the owner

**Recommend (c) — but staged where it is actually possible: prove the pair on a
throwaway 26.12 server against a copy of the wuulf budget first (T1–T6), then
merge the Renovate pin move, then mint the key.** Keep `v1.15.1`. Do not
hand-author a per-instance server tag.

Why not (b): **P5 is not satisfiable on 26.10.0 at all** (§3), so "wait for a
newer actual-mcp image" does not defer the risk — it *is* the blocker, with no
ETA: `main` has not advanced since 2026-10-26 and the SDK bump is an unmerged
Renovate PR [F20][F21]. And §1 shows the SDK advance is not what makes the pair
work — the compatibility guarantee runs the other way.

Why not plain (a): the move is defensible on the evidence, but (a) as written
lands an untested pair on the fleet with no measured rollback point, and the one
class the project's own policy admits it cannot test (value-format drift,
e.g. #9313) is exactly the class only a live budget copy reveals [F1][F7].

A staging constraint worth knowing before deciding [F37]: the Actual image
pin is **chart-level**, not per-instance — `charts/actualbudget/values.yaml:34`
(`tag: 26.10.0@sha256:24645e97…`) feeds `home-wuulf-budget` and
`home-bri-budget`, and the home umbrella carries its own identical anchor
(`services/home/prod/values.yaml:902`, aliased again by its
`01-enable-openid` initContainer at :929). The `wuulf-budget:` block overrides
only `envFrom` / `mcp` / `sso`. So a Renovate bump moves **all three** instances
at once, and a "wuulf-only" pin would mean hand-writing a tag — against the
repo's no-hand-bump rule and desyncing Renovate. Hence: stage with a copy, not
with the pin. (One reassurance found while checking this: `enable-openid` does
not exist in the sync-server scripts at 26.12.0 either — only `disable-openid`,
`reset-password`, `health-check` — so that initContainer stays the same
`|| true` no-op it is today and does not start wiping anything after the move
[F36].)

### The exact tests, in order

**Stage A — prove the pair off-line (no live instance touched).**

- **T1 Baseline facts (read-only).** `GET https://wuulf…/info` → record
  `build.version`; from the UI read the wuulf budget's currency + Settings →
  Advanced → Sync ID; export the budget `.zip` (that file is both the rollback
  artifact and T2's input).
- **T2 Throwaway 26.12 server.** Run `ghcr.io/actualbudget/actual-server:26.12.0`
  as a **separate** Deployment/PVC (never the shared PVC — the scout's
  torn-cache class), with `ACTUAL_MULTIUSER=true` and the same OIDC envs the
  chart uses. Import T1's `.zip`.
- **T3 Key mint + validate on 26.12.** In the copy: Settings → General →
  Security → API keys → Add key, granted to that one budget file, no extra
  permissions. Then
  `curl -s -H "X-ACTUAL-TOKEN: <actual_…>" https://<copy>/account/validate`
  → expect `"validated": true`. This is the first proof that a 26.12 key is
  accepted through the plain token header, and it exercises the same
  `sessionToken` slot the deployment uses.
- **T4 The SDK canary (the decisive test).** Run the **exact pinned image**
  against the copy, fresh empty cache:
  `docker run --rm -e ACTUAL_SERVER_URL=… -e ACTUAL_SESSION_TOKEN=<actual_…> -e ACTUAL_DATA_DIR=/tmp/x sstefanov/actual-mcp:v1.15.1 --test-resources`
  Pass = it connects and enumerates resources with no
  `out-of-sync-migrations`, `unsupported-key` or `Authentication failed` line
  [F6][F35]. This single command performs login → `list-user-files` →
  `download-user-file` → the migration check → first sync into a 26.10 cache.
- **T5 Read `tools/call`.** `tools/list`, then `tools/call get-accounts` (and a
  `get-transactions` on a known month). Pass = sane amounts, no error class.
- **T6 Bounded write + cross-client check.** On the copy with `--enable-write`:
  create a scratch account + one transaction, then re-read in the browser UI of
  the copy. Pass = the write lands, the UI shows it, and **no
  "update available"/deferred-messages style notice** appears (the client raises
  `deferred-messages` / `dropped-messages` only for schema it cannot apply — a
  same-file write must not trigger them) [F5]. Then flip the copy's UI to a
  newer client (it is already 26.12) and re-read: this is the mixed-version
  condition our stack will live in.

**Stage B — the live move (owner-gated, after A is green).**

- **T7 Prerequisite hygiene.** Land **OQ-D first** (prune-enabled sync of
  `home-hivetools`) so `mcp-actual-budget` stops mounting
  `home-wuulf-budget-mcp-data` alongside the live pod; the move's re-download
  amplifies that torn-cache class.
- **T8 Merge + sync + read.** Owner merges the Renovate 26.12.x pin (never a
  hand-bump). After the sync: pod Ready with 0 restarts; startup log shows the
  OpenID bootstrap line and no migration errors; `GET /info` reports 26.12.x;
  ExternalSecrets still `SecretSynced`.
- **T9 Credential + canary on the live stack.** Mint the wuulf-scoped key in the
  live UI → paste into Bitwarden `29e97ab5` → let SecretSync refresh →
  `curl -H "X-ACTUAL-TOKEN: …" https://wuulf…/account/validate` → then the
  read-only tier's `tools/list` → `tools/call get-accounts`, and finally one
  bounded write through `wuulf-budget-admin` (`ACTUAL_SYNC_TTL_MS="0"`),
  verified in the UI. Re-run the suite's `--test-resources` shape after each
  tier start. This also settles **OQ-C** (does the ToolHive proxy forward the
  client `Authorization` header) with the same call.

**Rollback rule.** Any red in T4/T5/T6/T9 with an auth- or migration-shaped
error → owner reverts the pin PR (a one-line revert, nothing else moves) and the
plan pivots to **(b′)**: fork `s-stefanov/actual-mcp`, merge PR #272 and also
pin `@actual-app/core` to `26.12.0` (its diff leaves core at 26.10.0) [F21],
build it as a `containers/` image in this repo's own build lane, and re-run
T4–T6. Repeating the failed test with the same image is not a plan.

**Decision framing for the owner, in one line each.** (a) = move now, measure
after. (b) = keep the ticket's goal blocked on someone else's merge.
(c) = move now, measure first, on a copy, with a one-line revert.

## Contradictions and corrections vs the earlier rounds

- **C-oqf-1 — Post Research Q1 is now a date rollover, not a contradiction.**
  Its verdict ("26.12.0 NOT published", 10/10 on 2026-11-24) was correct then;
  26.12.0 published **2026-12-01T17:24:32Z** with the key feature set it
  predicted [F25][F7]. Its re-check-cadence instruction is discharged by this
  round.
- **C-oqf-2 — docs vs code on `ACTUAL_OPENID_ENFORCE` (live contradiction,
  both readings end the same way for us).** The docs say ENFORCE makes OpenID
  "the only allowed login method" [F32]; the 26.10.0 handler never consults
  `enforceOpenId` when dispatching `/account/login` — it routes on the active
  `auth` row, and `enforceOpenId` only filters the UI's method list [F29][F30].
  The end state for wuulf is identical (no password login), so **no design
  change**, but the *reason* recorded in the records should be the auth-row /
  active-method routing: a maintainer who believes ENFORCE is the switch may
  conclude that setting `ACTUAL_OPENID_ENFORCE=false` restores an `ACTUAL_PASSWORD`
  path. It does not — the active row stays `openid` and no `password` row exists.
- **C-oqf-3 — upstream still carries the loose claim.** s-stefanov's README at
  `main` repeats "password login is disabled, so `ACTUAL_PASSWORD` can't be
  used" [F35]; C-post-2's refutation stands, and this round sharpens it. No
  action: we are on the token slot.
- **C-oqf-4 — "the Docker Hub image lags the repo" is now moot in the direction
  that mattered.** The image matches `main` exactly (`v1.15.1`, both pins
  `26.10.0`) [F16][F18]; the real lag is `main` ↔ the published SDK (`26.12.0`),
  carried by an unmerged PR [F21][F22]. **OQ-F-supersedes** the "image lags the
  repo" framing in the Pre Research's reliability notes.
- **C-oqf-5 — the pin-freeze's release condition is unsatisfiable as written.**
  DECISIONS 2026-12-06 holds any server move for "any newer release carrying a
  26.12 SDK". There is none, `main` has not moved since 2026-10-26, and the pair
  is compatible by policy without one [F14][F18][F20][F21]. The freeze is the
  owner's to re-rule; no agent bumps either pin on this round's word.
- **Agreements across every lens (high confidence):** the SDK is still the only
  official programmatic surface [F6]; keys are a 26.12 server feature with no
  26.10 path [F23][F24][F25]; OpenID enable/disable wipes keys and (on disable)
  the SSO users [F27]; the session token remains the only 26.10 credential class
  [F32][F35].

## Implications for the plan and the records

1. **Prerequisite 3's attached "SDK re-check" is now answered** — the answer is
   "no image carries a 26.12 SDK; stay on `v1.15.1`; the 26.10-SDK ↔ 26.12-server
   pairing is the supported direction; prove it with T4 before the live move."
   Prerequisite 3 should be restated as: T1–T6 off-line proof → owner merges the
   Renovate 26.12.x pin → owner mints the key into `29e97ab5` → T8/T9 → **P5
   closes**. The "re-check for an s-stefanov release carrying a 26.12+ SDK"
   standing obligation (DECISIONS 2026-11-25) can be discharged as
   "checked 2026-12-06: none; open PR #272 is the only pending carrier".
2. **F4 is closed as a risk, not a mystery.** The pair matched today (26.10 ↔
   26.10) and, post-move, sits under a written and CI-enforced
   older-client-tolerance policy with a named, observable failure set (§1).
3. **Pin blast radius must be recorded:** the Actual pin is chart-level, so the
   bump moves `home-actualbudget`, `home-bri-budget` and `home-wuulf-budget`
   together [F37]; the ticket's wuulf-only ruling bounds the *MCP surface*, not
   the server upgrade, and the plan should say so where Prerequisite 3 lives.
4. **Add an operational risk line:** after the key is minted, the auth
   configuration is immutable in practice — `enableOpenID`/`disableOpenID` wipe
   every key (and `disableOpenID` deletes the SSO users), and `disable-openid`
   ships as a runnable script in both images [F27][F36]. Any future Keycloak
   reconfiguration is a re-mint event.
5. **No test-suite delta.** The move is a values/tag change; s5's
   tag-by-format leg and the s6 sentinel parity legs are unaffected, and the
   chart's `bitwardenIds` set stays at three. The canary battery is live-ops,
   not suite-assertible (hermetic-green ≠ deployed, as C03 taught).
6. **If the owner later wants a 26.12 SDK anyway**, the fork route is the only
   one with a date attached, and its diff has a wrinkle worth carrying into the
   fork plan: PR #272 leaves the direct `@actual-app/core` at 26.10.0 while
   nesting 26.12.0 under `@actual-app/api` [F21].

## Adjacent (not asked, found in passing)

- Open PR **#281** "feat: let agents manage schedules, notes, budget templates,
  preferences **and reconciliation**" (2026-11-26) in the MCP repo [F28-open].
  If it lands and covers the `reconciled` flag, the Pre Research's C2/B2 gap
  ("statement-balance lock is UI-only") may close upstream — worth watching
  before anyone builds custom code around that gap.
- Open PRs that change the image's shape if the fork path is ever taken: #243
  "stateless Streamable HTTP mode", #274 "filter get-transactions in the
  database" [F28-open].
- The SDK line has already rolled to `27.1.0-nightly.20261207` [F22]: the
  SDK-vs-server gap this ticket is arguing about widens by one calendar step in
  January, which is an argument for doing the move in this window rather than
  after the next release.

## Open questions (unprovable from public sources; for coord/owner)

1. **OQ-F-1** — the exact wire body the 26.10 SDK's `subscribe-sign-in` posts
   (no method override is visible at the `init` call site [F10], but the handler
   implementation was not located in this pass). Settled experimentally by a
   `POST /account/login {"password":…, "loginMethod":"password"}` probe against
   a throwaway server that has both auth rows. Verdict-independent for wuulf.
2. **OQ-F-2** — per-route allow/reject polarity of the 26.12 API-key allowlist
   for every route the 26.10 SDK calls (route set read from the access test
   [F11]; polarities not individually asserted). T3–T6 settle it in one run.
3. **OQ-F-3** — whether any 26.11/26.12 data migration rewrites values this
   budget actually holds (the additive test's admitted blind spot; #9313 is the
   named candidate and is currency-conditional) [F1][F7].
4. **OQ-F-4** — whether/when the maintainer merges #272 and cuts v1.15.2. No
   issue, no ETA, no compat matrix published anywhere [F19][F21].
5. **OQ-F-5** — whether the deferred-message path ever fires for a pure
   26.10-client workload against 26.12 (the code says it triggers only on
   unknown schema/values, so expected never; only the mixed-version observation
   in T6 proves it) [F5].
6. **OQ-F-6 (owner)** — is the fleet-wide blast radius of a chart-level pin bump
   acceptable, or is a per-instance `image.tag` override (a chart change plus a
   Renovate question) wanted so wuulf can move first in production? [F37]
7. **OQ-F-7 (owner)** — the pin-freeze ruling itself: its stated release
   condition cannot be met by waiting (§C-oqf-5). Re-rule or restate.

## Sources (OQ-F round; all read 2026-12-07T05:55–06:10Z unless noted)

- [F1] `packages/loot-core/migrations/README.md` @`v26.12.0` — https://raw.githubusercontent.com/actualbudget/actual/v26.12.0/packages/loot-core/migrations/README.md
- [F2] same file @`v26.10.0` — https://raw.githubusercontent.com/actualbudget/actual/v26.10.0/packages/loot-core/migrations/README.md
- [F3] `packages/loot-core/src/server/migrate/migrations.ts` @`v26.10.0` and @`v26.12.0` (identical `ADDITIVE_ONLY_CUTOFF` + `checkDatabaseValidity`) — https://github.com/actualbudget/actual/tree/v26.12.0/packages/loot-core/src/server/migrate
- [F4] `packages/loot-core/src/server/migrate/additive-migrations.test.ts` @`v26.12.0`
- [F5] `packages/loot-core/src/server/sync/{index.ts,messages-pending.ts,replay.ts,utils.ts}` @`v26.12.0`; `replay.ts` @`v26.10.0`
- [F6] Actual docs, "Using the API" (error-code table, API-keys section) — https://actualbudget.org/docs/api/
- [F7] Release 26.12.0 notes — https://actualbudget.org/blog/release-26.12.0
- [F8] `packages/sync-server/src/app-sync.ts` @`v26.12.0` (`x-actual-format` → `File.syncVersion`; no version gate)
- [F9] `packages/loot-core/src/server/main.ts` (`get-server-version` → `GET /info`) and `packages/api/validateNodeVersion.ts` @`v26.12.0`
- [F10] `packages/api/methods.ts`, `packages/api/index.ts`, `packages/loot-core/src/server/main.ts` (`init`: sessionToken-validate vs `subscribe-sign-in {password}`) @`v26.12.0`
- [F11] `packages/sync-server/src/api-key-budget-access.test.ts` @`v26.12.0` (route set incl. `/account/validate`, `/account/server-prefs`, `/sync/{list-user-files,get-user-file-info,download-user-file,sync,user-get-key,…}`) + the 26.10 client's route set from `packages/loot-core/src/server/{cloud-storage.ts,sync/index.ts}` @`v26.10.0`
- [F12] `packages/loot-core/src/server/cloud-storage.ts` — `X-ACTUAL-FORMAT: '2'` at `v26.10.0` (L342) and `v26.12.0` (L351)
- [F13] s-stefanov/actual-mcp release `v1.15.0` (#254 bump api+core to 26.10.0; #255 session-token auth for OpenID-enforced servers; #257 "e2e: pin actual-server image to 26.10.0 to match @actual-app/api") — https://github.com/s-stefanov/actual-mcp/releases/tag/v1.15.0
- [F14] releases API (newest `v1.15.1`, published 2026-10-20T04:52:34Z) — https://api.github.com/repos/s-stefanov/actual-mcp/releases
- [F15] tags API (newest `v1.15.1`) — https://api.github.com/repos/s-stefanov/actual-mcp/tags
- [F16] Docker Hub tags (22 tags; newest push `v1.15.1` 2026-10-20T04:59:14Z; `latest` digest `sha256:9d6b2161…`) — https://hub.docker.com/v2/repositories/sstefanov/actual-mcp/tags
- [F17] npm `actual-mcp` dist-tags `latest: 1.15.1` — https://registry.npmjs.org/-/package/actual-mcp/dist-tags
- [F18] `package.json` @`main` (api `26.10.0`, core `26.10.0`, version `1.15.1`) — https://raw.githubusercontent.com/s-stefanov/actual-mcp/main/package.json
- [F19] repo object (302★, 100 forks, 54 open issues+PRs, `pushed_at` 2026-12-02T23:13:55Z, `updated_at` 2026-12-01) — https://api.github.com/repos/s-stefanov/actual-mcp
- [F20] commits @`main` (newest 2026-10-26T20:27:11Z, `#267`) — https://api.github.com/repos/s-stefanov/actual-mcp/commits
- [F21] PR #272 diff (`@actual-app/api` 26.10.0→26.12.0; crdt 3.1.3→3.1.4; direct `@actual-app/core` left at 26.10.0; open, touched 2026-12-01T21:30:01Z) — https://patch-diff.githubusercontent.com/raw/s-stefanov/actual-mcp/pull/272.diff
- [F22] npm `@actual-app/api` dist-tags (`latest 26.12.0`, `nightly 27.1.0-nightly.20261207`); `@actual-app/crdt` `latest 3.1.4` — https://registry.npmjs.org/-/package/@actual-app/api/dist-tags
- [F23] `packages/sync-server/src` @`v26.10.0` (34 entries, no api-key module) — https://api.github.com/repos/actualbudget/actual/contents/packages/sync-server/src?ref=v26.10.0
- [F24] same directory @`v26.12.0` (`app-api-keys.ts`, `app-api-keys.test.ts`, `api-key-budget-access.test.ts`, `api-key-bank-sync.test.ts`)
- [F25] `actualbudget/actual` releases API (`v26.12.0` published 2026-12-01T17:24:32Z; `v26.11.0` 2026-11-02T01:54:02Z; `v26.10.0` 2026-10-02T15:32:36Z)
- [F26] `packages/loot-core/src/server/auth/{app.ts,api-keys.ts}` @`v26.12.0` (`api-keys-list/create/revoke` handlers; key CRUD over `X-ACTUAL-TOKEN`)
- [F27] `packages/sync-server/src/account-db.js` @`v26.12.0` (`enableOpenID` L169 / `disableOpenID` L206 `DELETE FROM api_keys`; `disableOpenID` also drops non-local users + the openid auth row; `bootstrap()` carries no such deletes) and `packages/sync-server/src/app-openid.ts` @`v26.12.0`
- [F28] `packages/sync-server/src/accounts/password.js` @`v26.12.0` (`changePassword` deletes the local user's keys)
- [F29] `packages/sync-server/src/account-db.js` @`v26.10.0` (`listLoginMethods` enforce filter only when >1 rows; `getLoginMethod` order; `getActiveLoginMethod`)
- [F30] `packages/sync-server/src/app-account.js` @`v26.10.0` (`/login` switch; `openid` branch returns `returnUrl`)
- [F31] `packages/sync-server/src/accounts/password.js` @`v26.10.0` (`loginWithPassword`: needs a `password` auth row; needs the `user_name=''` local user when users exist)
- [F32] Actual docs, "Authenticating with an OpenID Provider" (`ACTUAL_OPENID_ENFORCE` wording, `ACTUAL_TOKEN_EXPIRATION` default `never`, `ACTUAL_USER_CREATION_MODE`) — https://actualbudget.org/docs/config/oauth-auth
- [F33] Actual docs, "Managing Multi-User Support" — https://actualbudget.org/docs/config/multi-user
- [F34] Actual docs, "Authenticating with HTTP Headers" — https://actualbudget.org/docs/advanced/http-header-auth
- [F35] s-stefanov/actual-mcp `README.md` @`main` (session-token guidance, `--test-resources`, `ACTUAL_SYNC_TTL_MS`, `ACTUAL_BUDGET_ENCRYPTION_PASSWORD`) — https://raw.githubusercontent.com/s-stefanov/actual-mcp/main/README.md
- [F36] `packages/sync-server/package.json` @`v26.10.0` and @`v26.12.0` (scripts: `disable-openid`, `reset-password`, `health-check`; **no** `enable-openid` in either)
- [F37] In-repo reads, this worktree: `charts/actualbudget/values.yaml:34` and `services/home/prod/values.yaml:902` (identical `26.10.0@sha256:24645e97…` tags), `:929` (`01-enable-openid` initContainer aliasing `*img`), `:971` (`wuulf-budget:` block overriding only `envFrom`/`mcp`/`sso`)
- [F28-open] s-stefanov/actual-mcp open PR list (#272, #281, #274, #243, #86, #223) — https://api.github.com/search/issues?q=repo:s-stefanov/actual-mcp+is:pr+actual-app/api

```
RESULT
status: DONE
chunk: research-OQ-F
files_changed: [/home/coder/.local/share/opencode/worktree/e32e19/cf-156-feat-actual-budget-mcp-server/.agents/plans/2026/2026-11-cf-156-feat-actual-budget-mcp-server/RESEARCH.md]
commands_run: [no code touched => no helm/pytest/aislop run (research-only append); appended the new section to RESEARCH.md as 4 anchored blocks + 3 citation-anchor fix passes (git diff: 599 insertions, 0 deletions => the earlier rounds are byte-untouched) => pass; live registry/API reads: GitHub releases+tags+commits+repo+contents for s-stefanov/actual-mcp and actualbudget/actual, PR #272 .diff, Docker Hub tags API, npm dist-tags (actual-mcp, @actual-app/api, @actual-app/crdt), raw source at tags v26.10.0/v26.12.0 (migrations README+migrations.ts+additive test+sync/*+post+cloud-storage+main.ts+api/{index,methods,validateNodeVersion}+sync-server account-db/app-account/app-sync/app-openid/password/api-key tests) => all 200/verified; docs pages api, oauth-auth, multi-user, http-header-auth; blog release-26.12.0 => pass]
deviations: The launch asked for the five answers plus a RESULT block; all five are answered with explicit verdicts. Two small shape notes: (1) this section's citations use an [F#] key with its own Sources list instead of continuing the [1]–[55] numbering, because that trail lives in /tmp from earlier rounds and reusing its numbers would have made the file unreadable; (2) the STORM intermediate files could not be written under /tmp/opencode with the edit tool (subagent edit permission denied), so the audit trail is this section's [F#] Sources list plus `/tmp/opencode/storm/storm-runs/oq-f-actual-appapi-2610-exact-sdk-against-actual-2612x/perspectives.md` (written via shell); the section states its lenses and their disagreements inline instead of as separate files.
friction: GitHub unauthenticated API rate limit throttled two tree calls (retried) => raw.githubusercontent paths used instead; the SDK's `subscribe-sign-in` handler file could not be located in loot-core's tree in this pass (recorded as OQ-F-1, verdict-independent)
open_questions: OQ-F-1 exact 26.10 sign-in wire body / method override (probe T3-style); OQ-F-2 per-route allow-polarity of the 26.12 API-key allowlist for every route the 26.10 SDK calls (T3–T6 settle); OQ-F-3 whether a 26.11/26.12 data migration rewrites values this budget holds (currency read in T1); OQ-F-4 whether/when upstream merges #272 and cuts v1.15.2; OQ-F-5 whether the deferred-message path ever fires for a pure 26.10 client (T6); OQ-F-6 owner: accept the chart-level pin's fleet-wide blast radius, or add a per-instance image.tag override; OQ-F-7 owner: re-rule the pin-freeze whose release condition is unsatisfiable by waiting
next_suggested: Owner rules on the staged path (T1–T6 on a throwaway 26.12 server with an imported budget copy, then the Renovate pin merge, then mint the key into Bitwarden 29e97ab5 and run T7–T9); coord records the pin-freeze re-rule and restates Prerequisite 3 (its attached SDK re-check is now discharged: no image carries a 26.12 SDK, and none is needed for the pairing)
```
