# PLAN: Renovate Skills (AD-294) — REPLANNED against the actual request

feature: 2026/2026-12-chore-renovate-skills
card: `CARD.yaml` — BOARD RUNS ONLY. The card this run holds; coordinator-written at kickoff,
reconciler-refreshed on detected human changes; a snapshot, never a freeze.

**Provenance of this revision:** the kickoff card description was empty and the first plan was a
grounded guess (interpretation A+C). The user pasted the ACTUAL request in-session 2026-12-18 —
verbatim in `HANDOFF-actual-request.md` — and it supersedes that draft (DECISIONS D6). Type
`chore` is CONFIRMED (Q1 answered). The ask: a changelog-hunting skill, implementation of the
changelog MCP servers (the research's §3 gap-fillers), and the supporting skill(s) — qualified by
the repo ground truth that `global-renovate` (tibuntu renovate-mcp, `containers/renovate-mcp`)
and `github-mcp` (gpu) ALREADY exist.

## Goal

Author the repo's changelog-hunting skill (`skills/renovate-changelog`) on top of the existing
dependency-management trap knowledge, and deploy the two missing changelog MCP servers
(`release-notes-mcp`, `packagetrackdev-mcp`) through this repo's ToolHive/hivetools conventions
— containers, MCPServer entries, AGENTS.md table record — so the renovate-changelog ladder has
live tooling behind its lower rungs.

## Out of scope

- **`global-renovate` re-implementation** — it exists (dev cluster, `containers/renovate-mcp`,
  supergateway bridge); research rec B ("renovate-config skill") maps onto the EXISTING server +
  the existing `skills/dependency-management` Tooling section. No new renovate-config skill
  (DECISIONS D7). The old draft's dependency-management staleness refresh is NOT this plan's
  scope either (deferred follow-up candidate, D6).
- **GitHub MCP server deploy** (the research's third option) — the lab's github-mcp SERVER entry
  no longer exists (its ExternalSecret now backs only the renovate server's repo-clone
  initContainer — `services/gpu/prod/templates/secret-github-mcp.yaml` header comment); the
  GitHub-Releases rung is served by release-notes-mcp's internal fetch with the Q5-wired
  GITHUB_TOKEN (D13).
- **`/renovate-triage` command** (research rec C) — excluded: the `agent-dependency-manager`
  nightly lane already walks renovate PRs and posts findings, and the gh-specific shape does not
  fit the Forgejo lab (D8, deferred).
- **Board skill-pack row** (the superseded draft's rider C) — deferred (D6).
- **Machine-local client config** (`~/.config/opencode/opencode.json`) — the new servers' client
  rows are the owner's machine-local edit; the repo side is the AGENTS.md table record only.
- Mend/jobs-API surfaces (research §2: nothing exists, Mend advises against exposure) and the
  unvetted servers (ReleaseScout, npm-registry-mcp, …).

## Commands

Prose gates + this repo's chart/grep validation net:

- lint: `npx aislop ci --changes` (score floor, zero error findings) on every chunk's diff.
- test (skills): every repo path named in a new/edited SKILL.md resolves (`test -e` per path);
  frontmatter carries `name` + trigger-only `description`.
- test (containers): Dockerfile pins carry `# renovate: datasource=… depName=…` annotations
  wherever a package datasource EXISTS (never hand-bumped); base images digest-pinned. C02's
  release-notes-mcp pin is the D14 exception — a GitHub-SHA pin (no npm, no tags upstream),
  recorded manual. `docker build` is **no-daemon, CI-deferred**
  (cf-77 law) — dev captures base-image digest facts and reports them in `commands_run`; the
  `.forgejo/workflows/build-containers.yaml` fan on the pushed branch is the build gate.
- test (wiring): `PATH=$HOME/.local/bin:$PATH helm lint services/gpu/prod` and
  `helm template services/gpu/prod` (sentinel set per the existing gpu suite conventions);
  grep checks: each new `mcp.<name>` entry renders; every `OVERRIDE_VIA_CUSTOM_VALUES`
  placeholder matched 1:1 by a `custom-values/gpu/prod-values.yaml` entry.
- test (record): after the `.rulesync/rules` table edit, `rulesync generate` +
  `rulesync generate --check` green, second generate a no-op.

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Author `skills/renovate-changelog` (the changelog-hunting skill) | M | 1 | [] | — |
| C02 | Deploy `release-notes-mcp` (container + MCPServer entry + GITHUB_TOKEN secret leg + table record) | M | 1 | [] | — |
| C03 | Deploy `packagetrackdev-mcp` (container + MCPServer entry + table record) | S | 1 | [] | — |

## Wave order

1. C01, C02, C03 — independent; run in id order. No interface/data coupling: C01 references the
  new servers BY NAME (a skill stubs shippably — its upper rungs work with existing tooling:
  github-mcp, searxng, readonly-forgejo — before C02/C03 land); C02/C03 share the deploy pattern
  but touch disjoint files (`containers/release-notes-mcp` vs `containers/packagetrackdev-mcp`,
  their own values entries, their own table rows).

## Risks / assumptions

- **Borderline LARGE.** Surfaces: 2 containers + dev-service values + rules/AGENTS.md + 1 skill —
  below the 4+-containers/charts/services test (2 containers), so the Planning HITL default stays
  OFF; flagged here because coord asked, and because the container legs ride CI (no local build).
- **Image-pinning bootstrap:** new images do not exist until the CI fan mints them; the values
  entries ship `:main` + `pullPolicy: Always` (the dev-values precedent at
  `services/dev/prod/values.yaml:485`) until Renovate re-pins to a calendar tag (D11). A transient
  ImagePullBackOff until the first main-branch build is the designed shape, not a red flag.
- **Community-server risk (research Caveats):** release-notes-mcp is 0-star/single-maintainer —
  and D14 falsified the research's pin premise outright: it is NOT on npm and has no tags; the
  container pins the upstream tip SHA (manual bumps, the git-pinned-source pattern).
- **Placement: gpu CONFIRMED (Q4).** Both entries live in `services/gpu/prod/values.yaml`'s
  `hivetools.mcp` beside the existing servers; the github-mcp secret precedent
  (`services/gpu/prod/templates/secret-github-mcp.yaml` + sentinel + custom-values UUID) is the
  Q5 secret-wiring model.
- **Q5 secret leg has an owner action:** the Bitwarden custom-field item must exist and its UUID
  land in `custom-values/gpu/prod-values.yaml` — owner-owned; the repo side ships the sentinel +
  template + the 1:1 placeholder wiring.

## Open questions

- **Q1–Q3 (batched round 1 — ANSWERED 2026-12-18).** Q1 type `chore` CONFIRMED; Q2 the user had
  forgotten the card description — the actual request is `HANDOFF-actual-request.md` and the
  A+C draft was SUPERSEDED; Q3 rode with Q2.
- **Q4–Q6 (batched round 2 — ANSWERED 2026-12-18; QUESTIONS.md carries the ledger).**
  - Q4 placement: **GPU cluster** — `hivetools.mcp` entries in `services/gpu/prod/values.yaml`
    beside the existing servers (folded into C02/C03; D12's entry names hold).
  - Q5 release-notes-mcp token: **GITHUB_TOKEN WIRED** — ExternalSecret + Bitwarden per the
    repo secrets law (sentinel in services values, real UUID in custom-values/gpu; the Bitwarden
    item + UUID is an OWNER action); the Renovate-side `GITHUB_COM_TOKEN` knowledge stays in
    dependency-management, knowledge-only.
  - Q6 packagetrackdev scope: **keyless-core CONFIRMED** (project-report tools stay API-key-
    gated, unused; the packagetrack.dev SaaS dependency stays a recorded risk).
- No open input remains; plan_status approved per the run's HITL set (Planning not checked —
  not LARGE by the 4+ test).