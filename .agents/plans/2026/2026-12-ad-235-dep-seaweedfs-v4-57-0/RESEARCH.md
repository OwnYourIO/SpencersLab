# RESEARCH: AD-235 — Renovate PR #61, seaweedfs 4.50 → 4.57.0/4.58.0 (wave 0, agent-research)

Written 2026-12-15 by the commissioned research round. Every load-bearing claim carries its source; sources were read live this session.

## TL;DR

- PR #61's live target is now **4.58.0**, not 4.57.0 (Renovate rebased when upstream cut 4.58 on 2026-12-14); the running Renovate is **45.35.2**, not 45.28.5 — both plan assumptions are stale, findings cover the full 4.50→4.58 range either way.
- Round 1: the changelog source **is viable and already working** — the live PR renders a full Release Notes section (compare links v4.51.0→v4.58.0). The tag-family mismatch kills only the **embedded bodies** (compare-links-only ceiling, the wekan class), not the section. Verdict: **no rule change required**; `changelogUrl` would be a redundant second link and `extractVersion` is unsafe here.
- Round 2: values-schema diff 4.50→4.58 is **additive-only** (202+/9−, the removals inert for this lab); security-off posture makes the whole fips/gRPC-TLS/JWT wave inert; genuine upsides include S3-multipart data-loss fixes that bear directly on Loki-on-SeaweedFS; the informational risk rows are the near-full cluster × new sticky read-only margin, mount-semantics churn vs the pinned CSI driver, and a filer health-check behavior change.
- Recommendation: **mergeable, no configuration changes required**, with a post-bump re-verify pass (probe set + consumer mounts + Loki write path). Framing is informational per the owner ruling.

## Facts established this session (with sources)

| Fact | Source |
|---|---|
| PR #61 title/body: "Update Helm release seaweedfs to v4.58.0", `4.50.0 → 4.58.0`, minor; Release Notes section present with 8 compare-link entries (v4.51.0…v4.58.0), **no embedded release bodies**; one comment = Renovate's standard edited-PR rebase notice | `readonly-forgejo` `get_pull_request_by_index` + `list_issue_comments` (CuratedForest/SpencersLab #61), read 2026-12-15 |
| PR footer `<!--renovate-debug:-->` decodes to `createdInVer 44.181.5`, `updatedInVer 45.35.2`, target `main` — prod's running Renovate has moved past the plan's 45.28.5 note | same PR body footer |
| Upstream tags are 2-segment `X.Y` (`4.58` published 2026-12-14T21:21Z; `4.57` 2026-12-07; …; `4.51` 2026-10-25); release bodies are rich PR lists (1.5 KB–46 KB), no CHANGELOG.md involved | GitHub releases API `seaweedfs/seaweedfs`, fetched 2026-12-15 |
| Helm repo `seaweedfs.github.io/seaweedfs/helm` publishes chart versions `4.50.0`…`4.58.0` (3-segment, `apiVersion: v1`, **no `dependencies` block on any entry**) | index.yaml fetched 2026-12-15 |
| Running lab version: `Version: 30GB 4.50 ec8f97935`, 8 volume servers, EcShards total 0 | live probe `https://seaweedfs-master.infra.spencerslab.com/dir/status`, 2026-12-15 |
| Wrapper `charts/seaweedfs/Chart.yaml`: dep `seaweedfs 4.50.0`; upstream chart is standalone apiVersion v1 — **no bjw-s/app-template library chain to satisfy**; a bump is purely a values-schema + server-behavior question | `charts/seaweedfs/Chart.yaml`, `Chart.lock`; upstream `seaweedfs-4.57.0.tgz` Chart.yaml extracted locally |
| Upstream values.yaml diff 4.50.0→4.58.0: **202 lines added / 9 removed**; every removal is inert here (`worker.namespaceUrl` — worker disabled; cosi image line — cosi not enabled); new keys (`volumeHttps`, `namespaceOverride`, `volumeAttributesClassName`, `shareProcessNamespace`, `s3.mqBroker*`, `configReloader`, `preStopSeconds`, `vector.*`) all default off/empty; template additions are vector/cosi/volume-service-client only | local `tar` diff of the two chart tgz files |
| `admin.allowInsecureBind` opt-out still rendered identically in the 4.58 admin statefulset (the wrapper's posture comment stays valid) | template diff `admin/admin-statefulset.yaml` 4.50.0 vs 4.58.0 |
| Renovate 45.35.2 embedded-body matcher: `getExactReleaseMatch` filters `r.tag?.endsWith(version)` then `r.tag === version / 'v'+version / gitRef / 'v'+gitRef`; the `extractVersion` bridge only runs when `config.extractVersion` is set — none bridges `4.58` ↔ `4.58.0` | `release-notes.ts` at tag `45.35.2` (raw.githubusercontent.com), read in full |
| renovate.json index-14 rule today: `matchDatasources:[helm]`, `matchPackageNames:[seaweedfs]`, `sourceUrl: https://github.com/seaweedfs/seaweedfs`, `versioning: semver-coerced`, no `changelogUrl` | `renovate.json` lines 364–374 |
| Test census pins: k11 `shapeOk` expects 24 sourceUrl / 9 changelogUrl / 1 fetchChangeLogs-off; D35 leg pins exactly 1 seaweedfs sourceUrl rule | `tests/renovate/chart-yaml-legs.sh` lines 221–255 + plan's Verified grounding |

## Round 1 — External changelog source: verdict

**Viable source: YES — and it is already wired and already working.** The live PR #61 body renders a complete Release Notes section: eight headed entries `v4.51.0`…`v4.58.0` with compare links, produced by the existing index-14 rule (`sourceUrl` + `semver-coerced`). This is the strongest possible evidence, because it is the RUNNING Renovate version's own output on this exact dep.

**The tag-family hypothesis, corrected.** The card's hypothesis was "mismatch ⇒ no section at all" (cf-166/wekan precedent). Live data refutes the strong form: the section EXISTS. What the 2-segment tag vs 3-segment chart version actually defeats is the **embedded-body** match — the 45.35.2 matcher paths (`endsWith`, `===`, `v`-prefix, gitRef, and the extractVersion arm) none bridge `4.58` → `4.58.0`, so no release text is embedded even though every release body is rich (up to 46 KB). This is exactly the wekan cf-166 D33-1A ceiling class ("compare-links-only section"), now confirmed for seaweedfs against the live version.

**Honest config shape — the recommendation is NO CHANGE (C02 = no-op-with-record):**

1. The standing add-without-asking policy fires on a dep whose rule **lacks** `sourceUrl`/`changelogUrl` or has no rule. The seaweedfs rule has `sourceUrl`, and `sourceUrl` alone demonstrably produces the section (the live PR has no `changelogUrl`). The policy's purpose — surfacing the changelog source — is already met.
2. Adding `changelogUrl` would be a **redundant second link**: AD-214 shipped exactly this rejection ("no `changelogUrl` (redundant second link)") when `sourceUrl` already renders a section. The external-dns rule carries `changelogUrl` because its description documents the link-only ceiling as deliberate; here the section already renders without it.
3. `extractVersion` is **not safe and not wanted** for this dep: per the 45.35.2 source its arm only engages when no match exists AND the option is set; per AD-207's simulated failure it transforms the datasource's release list (here the helm chart versions `4.57.0`) and can empty `allVersions` — putting the WORKING update PR at risk to buy a bridge that this dep's `semver-coerced` versioning would not cleanly satisfy anyway (the same two-gate quagmire AD-207 documented). Decided from this dep's tag families, per the ask: tags `4.58` vs chart versions `4.58.0` — the mismatch is structural and upstream-owned; embedded notes would require upstream to publish 3-segment tags/releases.
4. Therefore **C02's exact shape is: ship nothing, record this verdict** — matching DECISIONS.md line 11's no-op branch in spirit (the matcher verdict is "section renders fine, bodies don't, source already wired"; enriching adds churn, and DECISIONS line 11's rationale — no churn on a rule that already works — applies).

**Optional one-liner, owner's discretion only** (NOT recommended, listed so C01/C03 can state it): if the owner wants an explicit releases-page link beside the section, extend the index-14 rule in place with `"changelogUrl": "https://github.com/seaweedfs/seaweedfs/releases"` plus a description sentence, and re-pin the k11 changelogUrl census 9→10 in the same chunk (D35 leg unchanged — it pins the sourceUrl count, which does not move). Validate via `global-renovate` `validate_config` with inline `configContent` (isolated-filesystem lesson, AD-214).

## Round 2 — Version change analysis 4.50 → 4.57.0/4.58.0

Range covered: releases `4.51` (2026-10-25) through `4.58` (2026-12-14), all bodies read in full from the GitHub releases API. Volume servers run 8 nodes at Max 3166 / Free 15 (~0.5% free), EC encode disabled, security off (`enableSecurity` unset in wrapper values; admin runs via `allowInsecureBind: true`), workers/cosi/vector not enabled, Loki writes chunks+index through the S3 gateway (`/buckets/logs/...` paths confirmed via the admin properties probe in the skill's endpoint reference).

### What changed, by release (abridged; full bodies cited)

- **4.51** (13 PRs): S3-API conformance fixes, EC shards sent in parallel per destination disk, no extra localhost listener when `-ip.bind` set. Low risk.
- **4.52**: helm fixes that touch this lab's values surface — `extraEnvironmentVars` now renders numbers/booleans as values (#12137; the lab's vars are all quoted strings, benign), filer DB credentials kept across uninstall/install (#12138), `existingClaim` data/logs volumes for filer/master (#12234 — the wrapper already uses `existingClaim` for logs; additive), `namespaceOverride`/`commonLabels` (additive, unused). Security: **fail closed on gRPC TLS errors** (#12263 — inert, no TLS configured). New capability: servers start on a read-only mounted directory and serve read-only (#12081).
- **4.53**: vacuum robustness — a read plan waits for a vacuum commit instead of answering 404 (#12375); admin re-sends master vacuum-disable every poll so it survives leader changes (#12430 — relevant: the owner kept global maintenance on for auto-vacuum); EC needle rebuild over corrupt shards (#12401). Helm: Lance-worker security.toml docs (inert, worker off).
- **4.54**: security hardening — scoped filer tokens are not admin credentials (#12551), **refuse to start when per-target gRPC allowlists are not applied** (#12662 — PR body read: fires only when `security.toml` sets `<target>_allowed_server_*` keys; the lab has no security.toml → inert), optional dialed-host check (#12663, off). Helm: chart-created buckets get replication/disk (#12543). Vacuum: fail a step that finds the volume already compacting (#12553) + dropped-request reporting (#12648).
- **4.55**: helm — stronger JWT signing keys + security config in a Secret (#12836; gated on `enableSecurity`, inert), opt-in volume-data-port HTTPS (#12843, default off), volume DNS discovery separated from ingress traffic (#12719, fix). Filer: **fail health check when absent from lock ring** (#12709 — new readiness semantics; watch the filer rollout). Security: accept previous JWT signing key during rotation (#12844); fips140 groundwork (#12845/12847/12855 — inert). S3: keep serving for `-preStopSeconds` after SIGTERM (#12703; chart default 0, inert unless set).
- **4.56**: helm — `shareProcessNamespace` for filer/S3 pods (#12944, default false), SIGHUP config-reload sidecar (#12945, opt-in), `volumeAttributesClassName` on PVCs (#12996, needs K8s 1.34+, opt-in). `master /col/delete` now requires an explicit collection name (#13055 — human-paste shell behavior change only). FIPS mode plumbing (#12912/13029/13110/13111 — inert). Many filer/mount rename-race and read-only-path fixes.
- **4.57**: helm — COSI driver cut at v0.5.x and chart kept on its newest image (#13407/#13375; cosi disabled here), S3-gateway MQ broker with mTLS (#13240 — only with `enableSecurity`, inert). Storage behavior: **keep a low-disk location read-only until free space is back by a margin** (#13199 — sticky read-only marking; see risk row 1), keep the largest needle id of a leveldb-indexed volume through a vacuum (#13306), `volume.check.disk` resurrects needles a vacuumed replica provably never had (#13304). Docker FIPS mode (#13296 — inert).
- **4.58**: block storage (seaweed-block — unused here), S3 Vectors/Tables work (unused), plus the items that matter: **S3 data-integrity fixes — "prevent duplicate multipart completion entries from deleting live chunks" (#13885) and "preserve live multipart chunks when routed completions race or fail" (#13912)**; s3api checksum/authorization-ordering hardening (#13671/13674/13678/13755); mount: refuse writes that would corrupt S3-encrypted objects (#13655), webdav refuses S3-encrypted objects instead of serving ciphertext (#13643); master lists a collection's volumes read-only while it is deleted (#13601); helm: per-component opt-out of the release-pod NetworkPolicy ingress rule (#13650, additive).

### Breaking changes / deprecations / migrations

**None declared** anywhere in the 4.51–4.58 release bodies, and none found in the chart values/template diff for this lab's configuration shape. The only behavior deltas that bite outside a security-enabled install: #12662's startup refusal (allowlist-key-gated — inert), #12709's filer health-check change (watch), #13199's sticky low-disk read-only margin (watch), #13055's shell flag requirement (human-paste docs only).

### Risk rows (informational, per the owner ruling)

| # | Risk | Grounding | Severity (info) |
|---|---|---|---|
| 1 | **Near-full cluster × sticky low-disk read-only** — Free 15/3166 (~0.5%) with `minFreeSpacePercent: 2` set; 4.57 #13199 keeps low-disk locations read-only until free space recovers *by a margin*, which can mark more volume servers read-only than 4.50 did and throttle Loki chunk writes | live `/dir/status` probe + wrapper values + PR #13199 | Med-high — post-bump watch |
| 2 | **Mount/FUSE semantics churn vs pinned CSI driver** — the 8-release jump is dense in mount/filer protocol-behavior fixes (rename races, ESTALE, O_APPEND, EDQUOT-on-read-only #12823, RENAME_EXCHANGE refusal #12921, chunk-cache changes); the 2026-10-25 incident proved server/driver coupling is the fragile surface (that one was driver-side — VAC store + filer HTTP ports — and the server chart was exonerated, but the coupling lesson stands); this PR does not move the CSI driver, so any regression lands as mount breakage on consumer clusters | `.agents/plans/2026-10-25-debug-seaweedfs-csi-vac-http.md`; release bodies; `seaweedfs-debug` skill re-verify law | Med — re-verify mounts on all consumer clusters after merge |
| 3 | **Filer health-check semantics** — #12709 fails the health check when the filer is absent from the lock ring; a bad rollout interaction would show as filer readiness flapping | PR #12709 via 4.55 body | Low-med — watch filer StatefulSet rollout |
| 4 | **Upside concentrated on the Loki path** — #13885/#13912 fix duplicate/racing multipart completions deleting LIVE chunks; Loki's chunks and index live in S3 buckets on this cluster. This is the strongest merge argument | PR bodies via 4.58 release | Positive |
| 5 | **Security wave inert** — fips/gRPC-TLS/JWT/allowlist changes all gate on `security.toml`/`enableSecurity`, which this lab does not set; `allowInsecureBind` rendering verified unchanged in 4.58 | 45.35.2-analogous chart diffs + PR #12662 body + template diff | None (informed inertness) |
| 6 | **Chart-compat expectation** — upstream chart is standalone apiVersion v1 with no dependencies block; no app-template/common-library version chain exists to break; values diff additive-only; the wrapper's `seaweedfs:` values keys all survive | index.yaml + tgz diffs + Chart.yaml | None |
| 7 | **Version-string drift in the ticket itself** — card/plan say 4.57.0 and prod 45.28.5; live PR says 4.58.0 and updatedInVer 45.35.2. C01/C03 must quote the live PR, not the card | PR #61 body + footer | Note |

### Recommendation line (follows the findings; informational framing)

**Mergeable — no configuration changes required.** Nothing in 4.51→4.58 breaks this lab's configuration shape; the values schema is additive-only; the security wave is inert; and the range carries data-integrity fixes (#13885/#13912) that bear directly on Loki-on-SeaweedFS plus vacuum/mount stability work the owner's maintenance-on posture benefits from. The honest caveat is not config risk but verification debt: an 8-release jump over the mount/filer surface warrants the standard post-bump re-verify — the `seaweedfs-debug` probe set (`skills/seaweedfs-debug/scripts/health-probe.sh` + `/dir/status` version check), a mount check on each consumer cluster, a Loki write-path check, and filer rollout watching (#12709), with special attention to read-only volume counts given risk row 1.

## Contradictions and how to weigh them

- **Card hypothesis vs live output**: the card predicted "no section at all" (cf-166/wekan strong form); the live PR shows the section WITH compare links. Weigh: live output wins — it is the running version's actual behavior on this dep; the wekan precedent's *mechanism* (2-segment tags defeat embedded-body matching) still holds, only its *severity* (whole-section suppression) did not transfer, because `semver-coerced` resolves the tag↔version correspondence for section generation.
- **Plan assumptions vs live facts**: 4.57.0→4.58.0 and 45.28.5→45.35.2. Weigh: the PR is the artifact under research; the card text is a snapshot. Findings here cover the whole range so C01 is not blocked by either drift.
- **Plan Q2 ("enrich in place") vs this verdict ("ship nothing")**: Q2 fixed the *shape if* enrichment fires; DECISIONS line 11 already anticipated a no-op branch, and the standing policy's trigger (missing sourceUrl/changelogUrl) is not met. C01 owns the final call; this file supplies the evidence for either branch.

## Implications for the plan

- C01: quote the LIVE PR (#61, 4.58.0, updatedInVer 45.35.2), not the card's 4.57.0/45.28.5; adopt the Round 1 verdict "source wired, compare-links-only ceiling, no config change needed" as the recommended C02 outcome (no-op-with-record), with the optional one-liner documented above if the owner prefers an explicit link.
- C02: if it ships anything, it is the in-place one-liner only (changelogUrl on index-14 + description), with the k11 census re-pin 9→10 in the same chunk; validate via inline `configContent`.
- C03: the PR comment should carry the Round 2 risk rows (esp. 1–4), the re-verify checklist, and whether C02 shipped.

## Open questions

- None blocking. (Owner-discretion only: whether to add the redundant `changelogUrl` one-liner anyway — recommendation is no.)

## Adjacent

- `services/infra/prod/values.yaml` still carries the `seadweedfs-filer` ingress typo noted in the 2026-10-25 debug plan's follow-ups — untouched by this ticket, unchanged here.
- The upstream repo now cuts `seaweed-block/v*` releases alongside `X.Y` releases; future Renovate helm-dep research on this repo should filter to the `^\d+\.\d+$` tag family when reading the releases API (the `seaweed-block` prereleases interleave).

---

RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-ad-235-dep-seaweedfs-v4-57-0/RESEARCH.md]
commands_run: [readonly-forgejo get_pull_request_by_index #61 => pass, readonly-forgejo list_issue_comments #61 => pass, GitHub releases API (seaweedfs 4.50–4.58 bodies) => pass, chart index.yaml + 4.50.0/4.57.0/4.58.0 tgz diff => pass, live /dir/status probe => pass, release-notes.ts@45.35.2 source read => pass]
deviations: none (scope kept to RESEARCH.md; no other file touched)
friction: GitHub releases API responses are asset-heavy (~250 KB/release); resolved by execute-fetch + JSON field extraction instead of webfetch. Plan/card staleness (4.57.0 vs live 4.58.0; 45.28.5 vs live 45.35.2) noted in RESEARCH.md, not a blocker.
open_questions: none
next_suggested: C01 consumes RESEARCH.md — adopt the "no rule change" verdict (or the documented one-liner at owner discretion), quote the live PR facts, and carry the Round 2 risk rows into the C03 comment.
---

## Synthesis + recommendation (C01, agent-dev-pr, 2026-12-15)

C01 consumed the rounds above, re-verified the load-bearing claims against live sources
(`readonly-forgejo` PR #61 read + diff, 45.35.2 matcher source, live `/dir/status`, wrapper
values), and corrects two stale facts. The synthesis is the single authority for C02/C03.

### Verdict line

**Mergeable — no configuration changes required.** (Sanctioned verdict #1 of three; the
Q4 informational framing stands — the risk rows below are reported, not gate-framed.)
C02 = **no-op-with-record**: the standing add-without-asking policy does not fire (the
index-14 rule already carries `sourceUrl` and demonstrably renders the Release Notes
section), `changelogUrl` would be a redundant second link per AD-214's reasoning, and
`extractVersion` remains unsafe per AD-207. The optional one-liner above stays owner-
discretion, NOT recommended.

### PR #61 facts — live re-read (C01, 2026-12-15)

- Title "Update Helm release seaweedfs to v4.58.0"; Updates table is ONE row
  (`seaweedfs`, minor, `4.50.0 → 4.58.0`); body carries a "Some dependencies could not be
  looked up" warning pointing at Dependency Dashboard issue #92 (unrelated to this dep).
- `<!--renovate-debug:-->` decodes to `createdInVer 44.181.5`, `updatedInVer 45.35.2`,
  `targetBranch main` — matches the fact table above.
- Release Notes section: 8 headed compare-link entries `v4.51.0`…`v4.58.0`, no embedded
  bodies — matches the fact table. RESEARCH.md's PR facts stand as written.

### Correction 1 — the diff is NOT chart-only; the pin surface is THREE, not one

The chunk's expected diff ("Chart.yaml dep bump + Chart.lock refresh — confirm nothing
else") is **wrong**: the live PR touches **6 files**. Repo-wide sweep confirms the upstream
`seaweedfs 4.50.0` helm pin lives in three Chart.yaml/Chart.lock pairs, and Renovate moves
all three in one PR:

| Surface | Pin | In PR #61 diff? |
|---|---|---|
| `charts/seaweedfs/Chart.yaml` + `Chart.lock` (the wrapper) | `seaweedfs 4.50.0` | yes |
| `services/backups/prod/Chart.yaml` + `Chart.lock` (AppSet pins the UPSTREAM chart directly, not the wrapper) | `seaweedfs 4.50.0` | yes |
| `services/personal/prod/Chart.yaml` + `Chart.lock` (same shape) | `seaweedfs 4.50.0` | yes |

The plan's Verified-grounding line "the single pin surface for this dep" is thereby
corrected: three surfaces, all upstream-chart pins, all covered by the one PR. Nothing
else in the diff. The sweep also confirms: **no Dockerfile pin** of the seaweedfs server
image anywhere in `containers/`; **no Renovate-tracked version-pinned test** —
`tests/seaweedfs-debug/surface.sh` pins `4.50`/`ec8f97935` but those are skill-doc
deployed-build facts, not chart pins; after a merge+sync they and the `seaweedfs-debug`
skill's version claims need the standard re-verify update (post-merge owner work, out of
this ticket's scope). `charts/seaweedfs-csi-driver` pins the CSI driver chart `0.2.42` —
a different dep, untouched by PR #61.

### Correction 2 — the k11 census fact is superseded

The fact-table row citing "k11 `shapeOk` expects 24 sourceUrl / 9 changelogUrl" predates
agent-test's AD-235 extension: k11's census is now **derived from the rule state** (9
no-enrichment / 10 enriched) and k14 is branch-aware (green on both the no-op and the
enriched outcome; coord-approved per DECISIONS line 15). The D35 leg still pins exactly
one seaweedfs `sourceUrl` rule. Suite run this session: `bash tests/renovate/chart-yaml-
legs.sh` → 9 passed, 0 failed, with the k14 leg reading "changelogUrl absent (AD-235
no-op verdict)" — the branch-aware leg already encodes the no-op branch as green.

### Round 1 matcher verdict — re-verified against 45.35.2 source (C01 re-derivation)

Re-derived independently from `lib/workers/repository/update/pr/changelog/release-notes.ts`
at tag `45.35.2` (note: the file MOVED from the old
`lib/workers/repository/process/lookup/` path — RESEARCH.md's citation resolves by content,
not path, in 45.35.2). The full chain for version `4.58.0` vs GitHub release tag `4.58`:

1. `getExactReleaseMatch`: candidates filtered by `r.tag?.endsWith(version)` —
   `'4.58'.endsWith('4.58.0')` is **false** → empty candidate set → no match (the
   name-pattern regex never even runs).
2. Fallback equality: `r.tag === version` / `'v'+version` / `gitRef` / `'v'+gitRef` —
   `4.58 === 4.58.0` fails on every arm; `gitRef` is the same 2-segment tag.
3. `extractVersion` arm: engages **only** `if (config.extractVersion)` — the index-14
   rule sets none.

**Deciding paths: none bridge `4.58` ↔ `4.58.0`; the embedded body cannot match.** The
Release Notes SECTION renders anyway because it is produced by the changelog source's
per-release list rendering (compare-link entries), not by the body matcher — `semver-
coerced` participates on the lookup side (version comparison), not in this string matcher.
The live PR body is the empirical confirmation of exactly this split. Round 1's verdict
("source wired, compare-links-only ceiling, no config change needed") is **adopted on
independent evidence**, with one refinement: the wekan cf-166 ceiling class is confirmed
at the body level only — the section itself is NOT suppressed, so the practical gap is
smaller than cf-166's, which is why the standing policy's trigger does not fire.

### Round 2 risk rows — lab grounding spot-checked (C01)

- Risk 1 (sticky low-disk read-only): wrapper values confirm `minFreeSpacePercent: 2`
  (L149) and NO `enableSecurity` anywhere; live `/dir/status` re-probed this session:
  `Max 3166 / Free 15 / EcShards 0` — the ~0.5% free posture stands. Med-high info.
- Risk 2 (mount/CSI churn): the precedent plan
  `.agents/plans/2026-10-25-debug-seaweedfs-csi-vac-http.md` exists and is the cited
  coupling lesson; PR #61 moves no CSI driver pin (correction 1). Med info.
- Risk 3 (filer health-check #12709): release-body fact; watch item only. Low-med info.
- Risk 4 (Loki-path upside #13885/#13912): positive row; strongest merge argument.
- Risk 5 (security wave inert): wrapper confirms `allowInsecureBind: true` (L32), EC
  encode disabled (wrapper comment), security.toml absent — the inertness grounding
  holds. None.
- Risks 6–7: chart-compat (additive-only diff) and the version-string-drift note stand
  as written; C03 must quote the LIVE PR facts (4.58.0 / 45.35.2), never the card's.

### Hand-off lines

- **C02:** no-op-with-record. Ship nothing to `renovate.json`; the branch-aware k14 leg
  already reads the no-op branch as green, so no test re-pin is needed either. The
  optional in-place one-liner (changelogUrl + description on index-14, census re-pin
  9→10, inline-`configContent` validation) remains available at owner discretion only.
- **C03:** the PR #61 comment carries the Round 2 risk rows (esp. 1–4), the re-verify
  checklist, and — per Q3's shape, adjusted for the no-op verdict — one line stating
  that **no rule change was needed and none shipped on this branch** (the comment must
  not claim a shipped change). Quote live PR facts: target 4.58.0, updatedInVer 45.35.2.
- **Post-merge (owner, informational):** re-verify wave per the `seaweedfs-debug` skill
  (health-probe sweep, `/dir/status` version, consumer-cluster mounts, Loki write path,
  filer rollout watch, read-only volume counts), then refresh the skill's 4.50 fact pins
  and `surface.sh`.

---

# Round 3 — Skill grounding: the compare-links-only trap class (agent-research, 2026-12-16)

Commissioned to ground a `dependency-management` skill update from the launch brief's claim:
"upstream seaweedfs core `4.x` GitHub release bodies are ALL EMPTY (body length 0) … the PR's
Release Notes section is ONLY compare-links because upstream never wrote prose." **That premise
fails live verification.** The trap *class* the brief wants captured is real, distinct, and worth
adding — but the seaweedfs instance is trap 2 (tag-family mismatch), not the empty-body trap.
This round records both, plus the misread mechanism the CHECK must guard against.

## TL;DR

- Live GitHub API reads (2026-12-16, this session) show every `4.50`–`4.58` release body is
  **rich** — 1.5 KB–46 KB "What's Changed" PR lists, byte counts matching Round 1's 2026-12-15
  reading almost exactly. Nothing is empty; there is no CHANGELOG file; tags are 2-segment.
- The brief's "body length 0" is a **misread with an identified mechanism**: querying
  `releases/tags/4.58.0` or `releases/tags/v4.58` (chart-version form / v-prefixed form) returns
  **404 error JSON with no `body` field** — a naive extraction reports "empty". Verified 404s.
- The proposed trap class ("matched release exists but has no prose") is **distinct** from the
  skill's trap 2 — same PR output (compare-links-only), different mechanism (content absent vs
  association broken), different remedy (none vs sourceUrl redirect). It belongs in the skill as
  a new trap bullet + a Round-1 CHECK; seaweedfs itself is recorded as the trap-2 instance.
- Renovate 45.35.2 (the running version, per PR #61's footer) grounds the mechanism: an explicit
  `// If there is no release notes, at least try to show the compare URL` fallback in
  `addReleaseNotes`. No renovate.json option manufactures prose — confirmed from source.

## What was verified this session (sources)

| Fact | Source |
|---|---|
| Release bodies `4.50`…`4.58` are non-empty: 10,957 / 1,572 / 29,176 / 17,781 / 18,740 / 24,050 / 25,322 / 46,393 / 44,311 bytes; each a `## What's Changed` PR list ending `**Full Changelog**: …/compare/4.57...4.58` | `https://api.github.com/repos/seaweedfs/seaweedfs/releases/tags/<tag>` read via `global-searxng` `web_url_read`, 2026-12-16 (per-tag reads for 4.50/4.51/4.53/4.55/4.57/4.58 + one `releases?per_page=30` sweep covering 4.35–4.58 and seaweed-block) |
| No CHANGELOG-shaped file at repo root (46 root entries; `docs/`, `note/`, five root `design-*.md`/`*_PLAN.md` — no `CHANGELOG*`) | `https://api.github.com/repos/seaweedfs/seaweedfs/contents/`, 2026-12-16 |
| Tags are 2-segment `4.58`…`4.00` (plus legacy `v3.33`/`v0.70beta`); no `v4.x` and no 3-segment `4.x.y` tag exists | `https://api.github.com/repos/seaweedfs/seaweedfs/tags?per_page=100`, 2026-12-16 |
| `seaweed-block/v1.1.x` bodies are ALSO rich (v1.1.4: 26,411 B; v1.1.3: 30,043 B; v1.1.2: 48,196 B) — the brief's "only component with real bodies" claim is doubly wrong | same `releases?per_page=30` sweep |
| Misread mechanism: `releases/tags/4.58.0` → 404, `releases/tags/v4.58` → 404 ("Website Error (404): Page not found") — an error JSON carries no `body` field, so a regex/length extraction on it yields "0" | both URLs read via `web_url_read`, 2026-12-16 |
| 45.35.2 `addReleaseNotes` chain per version: cache → `getReleaseNotesMd` (changelog-FILE path) → `getReleaseNotes` (release-body matcher) → fallback `{ url: v.compare.url, notesSourceUrl: '' }` under the comment `// If there is no release notes, at least try to show the compare URL`; compare-only fallback cached on miss only ("writing a hit back would refresh its TTL, so a cached compare-only fallback would never be retried" is the write-on-miss rationale) | `raw.githubusercontent.com/renovatebot/renovate/45.35.2/lib/workers/repository/update/pr/changelog/release-notes.ts`, read in full via `web_url_read` |
| Matcher arms re-confirmed at 45.35.2: exact `endsWith(version)` → `r.tag === version / 'v'+version / gitRef / 'v'+gitRef` → `extractVersion` arm **only if `config.extractVersion` is set** | same file, `getExactReleaseMatch` excerpt |
| `fetchChangeLogs === 'pr'` gates only truncation-to-platform-limit (`shouldTruncateToPlatformLimit`, `maxBodyLength`) — an on/off + budget gate, not a content source | same file, `addReleaseNotes` head |

## Q1 — Is this a distinct trap class? Verdict: YES, distinct — and the seaweedfs instance is trap 2, not trap 3

**The class is distinct from the skill's existing two traps** on mechanism and remedy, even
though its PR output is indistinguishable from trap 2's:

| | Trap 1: wrong-repo sourceUrl | Trap 2: version-string mismatch | Trap 3 (new): matched release, no prose |
|---|---|---|---|
| Failure axis | source resolves to the WRONG repo | association broken: right repo, matcher can't tie version→release | association FINE (or changelog-md path fine) but the content is absent: empty bodies, no release notes, no CHANGELOG file |
| PR output | no notes / notes from wrong repo | varies: cf-166 wekan = no section at all; AD-235 seaweedfs = section, compare-links only | section, compare-links only — **identical to trap 2's seaweedfs output** |
| Remedy | `sourceUrl` override (fix works) | `sourceUrl` redirect IF a body-rich repo exists (AD-214 proved it); else accept the ceiling | **none** — no config manufactures prose; compare-links (or a hand-curated commit/PR-history summary) is the ceiling; only upstream writing prose fixes it |
| seaweedfs instance? | no | **YES — this is the actual cause here** | no (bodies are rich; verified above) |

So: **not a sub-case of the version-string mismatch** — the failure axes are orthogonal
(association vs content) — but the two traps are deliberately *output-indistinguishable*, which
is exactly why the skill needs a CHECK that reads the source instead of eyeballing the PR. The
seaweedfs PR's compare-links-only section was produced by trap 2 (2-segment tags defeat every
matcher arm at 45.35.2 — Round 1 + C01 re-derivation, re-confirmed against the source this
round), **not** by empty bodies. The brief's evidence for trap 3 in seaweedfs does not survive
contact with the API.

**The misread mechanism is itself worth capturing**: a research session that queries the
releases API with the *dep-version* form (`4.58.0`) or a *v-prefixed* form (`v4.58`) gets a 404
error JSON; an extraction that looks for `"body"` and defaults to 0 reports "empty bodies" for
every tag. Both 404 shapes verified live this session. This is the third failure mode of the
check itself — query with the **upstream tag form** and assert the response is a release object
(`tag_name` present), never an error.

## Q2 — Skill shape: recommended wording and placement

Grounded in how the skill phrases AD-207/AD-214 (bold trap name → mechanism with cited version →
fix/ceiling → "what NOT to reach for"). Three edits, one new findings entry:

**(a) New numbered trap bullet in "Renovate changelog mechanics (and the traps)", after bullet 2:**

> 3. **Matched release, no prose (the compare-links ceiling).** The association succeeds — or
>    the changelog-FILE path finds nothing — and the source simply has no prose to embed: empty
>    release bodies, or a repo with no CHANGELOG file and no release notes. 45.35.2's
>    `addReleaseNotes` falls back under `// If there is no release notes, at least try to show
>    the compare URL`, so the PR renders a Release Notes section of compare links only —
>    **output-identical to trap 2**, which is why the PR alone cannot tell you which trap you
>    are in. **No renovate.json option manufactures prose**: `sourceUrl` only re-points,
>    `changelogUrl` is link-only, `extractVersion` only adds a matcher arm (and is unsafe — see
>    above), `fetchChangeLogs` is an on/off + truncation gate. Compare-links (or a hand-curated
>    summary distilled from the commit/PR history between the two tags) is the ceiling; the only
>    path to an auto-embedded changelog is upstream writing one.

**(b) The CHECK, folded into the workflow's step 3 (Round 1 — changelog source) as a mandatory
verification, phrased generally (not seaweedfs-specific):**

> **Verify the source actually has prose before believing any notes verdict.** After resolving
> `sourceUrl`, read the target release via the platform API **using the upstream tag form**
> (`releases/tags/<tag>` — never the dep-version form, never a guessed `v` prefix: a 404 error
> JSON read as "empty body" is itself a trap, and AD-235's kickoff brief carried exactly that
> misread), assert the response is a release object (`tag_name` present), and check the body
> length. Also scan the repo root for a CHANGELOG file. Outcomes: **body rich** → the ceiling is
> the matcher (trap 2 levers apply, with AD-207's `extractVersion` caveat); **body empty/absent
> or no CHANGELOG and no bodies** → trap 3, record the compare-links ceiling, ship no config
> change; **404 on the tag form you tried** → you have the wrong tag form or the wrong repo, go
> back to trap 1/2, do not conclude "empty".

**(c) One clause closing the standing-policy loop** (the policy already fires on "has an upstream
changelog source"; add its negation so trap 3 can never be "fixed" by config):

> The policy does not fire when the check finds no prose source (trap 3): there is then nothing
> to wire, and shipping a rule that pretends otherwise is worse than the compare-links ceiling.

**(d) New "Known findings" entry (AD-235)** recording the corrected instance facts — bodies rich
(1.5–46 KB, byte counts above), no root CHANGELOG, 2-segment tags, compare-links-only section
produced by the trap-2 matcher defeat at 45.35.2 — **plus the misread lesson** (the kickoff
brief's "all bodies empty" claim traced to 404-form queries; live re-verification 2026-12-16
overrode it). This mirrors how the AD-214 entry records its own ceiling reasoning, and the
skill's existing habit of recording refuted claims (cf-166's wrong round-1 claim is kept as
cautionary text too).

**Owner's ask (a)+(b) mapping:** the CHECK is (b); the STRONG PREFERENCE is the remedy column of
the Q1 table made normative in (a)+(c): when the check fails, prefer recording the ceiling and
offering a hand-curated summary — never `extractVersion`, never a `changelogUrl` "fix", never a
config change that cannot work; the one config lever worth considering is a `sourceUrl` redirect
to a body-rich sibling repo, and only when one exists (AD-214 pattern).

## Q3 — Scope: the check is dep-agnostic

The check as phrased in (b) names no dep: any dependency-update research run resolves the
source, reads the release **in the upstream tag form**, asserts a release object, measures the
body, and scans for a CHANGELOG file. The three outcome branches (rich / absent / wrong-form
404) map one-to-one onto the remedy branches. It composes with the existing traps: a 404 on the
correct tag form is trap 1 evidence (wrong repo); a rich body plus a failing matcher is trap 2;
a successful association with no content is trap 3.

## Q4 — Honest ceiling, confirmed

For a dep whose upstream bodies are empty (or whose only prose lives in a non-source repo):
compare-links — or a hand-curated summary distilled from the commit/PR history between the two
tags — **is the ceiling**. The lever survey, explicitly: `changelogUrl` renders a link only
(skill's own options table + `pr/body/index.ts` citation, unchanged); `sourceUrl` re-points the
source (fixes trap 1, cannot conjure content); `extractVersion` only adds a matcher arm and per
AD-207's simulation can empty `allVersions` and kill the update PR itself; `fetchChangeLogs`
gates whether/how-much changelog fetching happens (45.35.2 source: `shouldTruncateToPlatformLimit`
+ `maxBodyLength`) — an on/off and a budget, never a generator. **No renovate.json surface
manufactures prose that upstream never wrote.** The only path to an auto-embedded changelog for
such a dep is an upstream change (write bodies / publish a CHANGELOG / re-cut tags in a
matchable form). This is consistent with, and now source-grounded in, the skill's existing
AD-207 "honest, safe config improvement" paragraph.

## Contradictions and how to weigh them

- **Launch brief ("all bodies empty, length 0") vs live API (bodies 1.5–46 KB, two independent
  reads).** Weigh: the live API wins, doubly — Round 1 read the same endpoint 2026-12-15 and got
  the same byte range, and this round's 2026-12-16 per-tag reads reproduce it. No mechanism
  empties six release bodies in a day. The brief's evidence is a misread with a verified
  mechanism (404-form queries → error JSON → "body length 0"), not stale data.
- **Brief ("seaweed-block is the only component with real bodies") vs the same sweep** (4.x
  bodies are real too). Weigh: same resolution — live data wins.
- **Everything else in the brief's framing survives**: no CHANGELOG file (verified), 2-segment
  tag family (verified), compare-links-only PR section (verified in Round 1/C01 and explained by
  the 45.35.2 fallback line), tag-family mismatch defeating the embedded-body matcher (verified,
  Round 1 + C01 + this round's source read), and "no config can manufacture prose" (verified).
  The skill update should capture the trap-3 class and the check — just with seaweedfs recorded
  as the trap-2 instance, and the misread lesson attached to the check.

## Implications for the plan / skill update

- The skill edit (wherever it lands — this ticket's chunks or a follow-up card) should ship
  edits (a)–(d) above verbatim or near-verbatim; they are written to the skill's existing voice.
- The AD-235 Known-findings entry must state the corrected fact (bodies rich) — shipping the
  brief's "bodies empty" claim into the skill would seed a false precedent, the exact failure
  mode the skill already guards against with its cf-166 caution note.
- Optional: the frontmatter `description` says "working out why Renovate shows **no** Release
  Notes" — the trap-3/trap-2 output is "Release Notes present but compare-links-only"; widening
  that phrase would make the skill auto-select for this shape too. Owner's call; mechanics
  unchanged.

## Open questions

- None blocking. One owner-discretion item: whether the skill update rides this ticket's chunks
  or a follow-up card (the ticket's C02 verdict was no-op-with-record for renovate.json; a
  SKILL.md edit is a different file class, so it does not violate that verdict — but it is a
  scope call for C01/coord).

RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-ad-235-dep-seaweedfs-v4-57-0/RESEARCH.md]
commands_run: [global-searxng web_url_read: GitHub releases API (seaweedfs 4.50–4.58 per-tag bodies + releases sweep + root contents + tags list) => pass, global-searxng web_url_read: 404-shape probes (releases/tags/4.58.0, releases/tags/v4.58) => pass, global-searxng web_url_read: release-notes.ts@45.35.2 source read => pass]
deviations: the launch brief's core premise (seaweedfs 4.x release bodies all empty) was REFUTED by live API data — Round 3 records the correction instead of grounding the brief as written; the trap class and check it asked for are still delivered, re-anchored on verified facts
friction: none
open_questions: none blocking; owner-discretion only — does the SKILL.md edit ride this ticket's chunks or a follow-up card
next_suggested: coord applies the Q2 edits (a)–(d) to skills/dependency-management/SKILL.md with the CORRECTED AD-235 facts (bodies rich; trap-2 instance; misread lesson attached to the check)
