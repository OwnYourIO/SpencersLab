# PLAN: mariadb 13.0.2 → 13.1.2 — pin bump + ilias old_mode gate + renovate changelog rule

feature: 2026/2026-12-dep-cf-217-dep-mariadb-v13-1-2
card: `CARD.yaml` — written by coord at post-plan write-back (this folder is a board run; card AD-217, id ij5Fg6DMaWKoCZuPb).

Grounding: read `RESEARCH.md` FIRST — both research rounds are DONE and this plan
implements its repo-side implications. PR #128 (branch `renovate/mariadb-13.x`)
was the bump's original home; per the user's Q3 ruling the bump is re-applied on
this branch too (PR disposition then becomes the human's close-or-merge call).
The PR comment deliverable is already posted.

## Goal

Carry the whole mariadb 13.0.2 → 13.1.2 change on this branch, gated: re-apply
the pin bump on both MariaDB CRs (user ruling, Q3), add the explicit
`old_mode = UTF8_IS_UTF8MB3` gate on the ilias CR (13.1 drops `UTF8_IS_UTF8MB3`
from the `old_mode` default — MDEV-30041 — which silently flips `utf8` to
utf8mb4 against ILIAS's documented 3-byte-utf8 requirement), fix the erp-next
stale "10.6 LTS" image comment in the same chunk, and add a renovate.json
packageRule pointing the mariadb changelog fetcher at `MariaDB/server`. PR #128
remains the human's to merge or close — this plan never merges or pushes.

## Out of scope

- Merging PR #128 or any branch; pushing anywhere (this is a `-local` run).
- Deciding PR #128's disposition: with the bump re-applied here (user ruling,
  Q3), the PR may be closed instead of merged — the human's call at merge time.
- The playsms `lts` floating tag (untouched by PR #128; Renovate never proposes a
  concrete version for it — recorded in RESEARCH.md, not a this-ticket fix).
- LTS-convergence governance (11.8 vs rolling 13.x) — owner decision, recorded.
- The erp-next `10.6 LTS` comment drift — flagged in RESEARCH.md, not fixed here
  unless the user says otherwise (open question Q4).
- Runtime/cluster verification after ArgoCD sync (no Deployment stage checked;
  post-merge health check is a human/owner leg).

## Commands

All from repo root; helm needs `export PATH=$HOME/.local/bin:$PATH` first.
Both charts need `helm dependency update <chart>` before render (deps not
vendored; `charts/**/charts` is gitignored — verified 2026-12-14).

- lint: `helm lint charts/ilias charts/erp-next`
- test: `helm template ilias charts/ilias` and `helm template erp-next charts/erp-next` —
  render must succeed; ilias render must contain `old_mode = UTF8_IS_UTF8MB3`
  inside the MariaDB CR myCnf and no `OVERRIDE_*` sentinels in output.
- grep (pins move together): `grep -n "image: mariadb:" charts/ilias/templates/mariadb-ilias.yaml charts/erp-next/templates/mariadb-erp-next.yaml`
  — BOTH must read `mariadb:13.1.2` on this branch (same dep — they never move
  apart), and each `# renovate: datasource=docker depName=mariadb` annotation
  line directly above the pin stays intact.
- renovate config: `python3 -m json.tool renovate.json > /dev/null` (JSON parse);
  schema/lint via `global-renovate` MCP `validate_config` + `lint_config` with an
  inline `configContent` (the MCP runs isolated — `repoPath` reads fail; it
  bundles 44.181.5, matching PR #128's creating version).
- quality gate: `npx aislop ci --changes` on the touched files (repo hard rule).

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | ilias MariaDB CR: explicit old_mode gate | S | 1 | [] | none — standalone chart edit |
| C02 | renovate.json: mariadb changelog source rule | S | 1 | [] | none — standalone config edit |
| C03 | pin bump 13.0.2 → 13.1.2 on both CRs + erp-next comment fix | S | 1 | [] | none data-wise; runs AFTER C01 because both chunks edit mariadb-ilias.yaml (disjoint hunks — sequential id order keeps the diffs clean) |

## Wave order

1. C01, C02, C03 (independent subsystems; run in id order — C03 last so the
   bump lands on top of the gate).

## Risks / assumptions

- **PR #128 disposition**: with the bump re-applied here (Q3 ruling), merging
  both would double-apply/conflict — the human closes the PR or merges this
  branch instead; that call is the human's at merge time and is recorded, not
  decided here.
- **One-way door on merge**: once this branch lands and the 13.1 datadir
  upgrade runs, rolling back the tag is unsupported (RESEARCH.md Round 2).
  Backup-before-sync for both instances is a human/owner step at merge time —
  the plan records it, no chunk can perform it.
- **myCnf opacity**: helm renders myCnf as an opaque string — a typo in
  `old_mode = UTF8_IS_UTF8MB3` passes every render check and fails at server
  start. The spelling is the release-notes knob name (RESEARCH.md Round 2);
  copy it exactly. Runtime acceptance is a post-merge observation.
- **sourceUrl repoint trade-off** (C02): the rule also moves the Updates-table
  "source" link from MariaDB/mariadb-docker to MariaDB/server. Repo precedent
  (llama-swap, supabase family) accepts this; the zero-risk fallback is
  changelogUrl-only.
- No Dockerfile pins, no version-pinned tests, no chart-internal tests exist for
  this dep — blast radius is exactly the two files each chunk touches.

## Open questions

All five answered in the batched round (2026-12-14); recorded RESOLVED with the
user's answer. No plan input remains open.

- **Q1 (research) — RESOLVED: YES.** Add `old_mode = UTF8_IS_UTF8MB3` to the
  ilias myCnf? C01 stands as written.
- **Q2 (research) — RESOLVED: SHIP NOW.** renovate.json rule ships in this
  ticket; C02 stands as written.
- **Q3 (plan) — RESOLVED: OVERTURNED.** The user wants the pin bump re-applied
  on this branch: both pins 13.0.2 → 13.1.2 together (C03), over the plan's
  original PR-#128-only stance. Acknowledged consequence: PR #128 may be closed
  instead of merged — the human's call at merge time.
- **Q4 (plan) — RESOLVED: FIX.** The erp-next stale "MariaDB 10.6 LTS" comment
  is corrected in C03 — the same chunk that touches that file (the bump and the
  comment describe the same fact; splitting them would leave the comment stale
  between commits).
- **Q5 (research) — RESOLVED: ACCEPT.** No material CVE beyond the researched
  set; no further research commissioned.
- Owner-recorded, not asked: LTS convergence (11.8 vs rolling 13.x) is the
  owner's governance call (RESEARCH.md governance flag).