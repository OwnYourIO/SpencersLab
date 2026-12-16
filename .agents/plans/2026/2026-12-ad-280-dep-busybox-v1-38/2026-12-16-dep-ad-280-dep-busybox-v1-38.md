# PLAN: AD-280 — busybox 1.36→1.38 changelog-source rule + PR #257 findings comment
feature: 2026/2026-12-ad-280-dep-busybox-v1-38
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal

Land the standing-policy changelog-source rule for `docker.io/library/busybox` (link-only
`changelogUrl` → https://busybox.net/news.html — the only viable shape: no OCI label, no curated
source-url entry, no GitHub releases anywhere; RESEARCH.md Round 1) together with the full
count-pin re-pin wave it forces, annotate the playsms `busybox:stable` pin so Renovate tracks it
(user answer Q5), and deliver the card's required PR-comment artifact: the Round 1 + Round 2
findings and the SAFE-TO-MERGE recommendation posted as a comment on Renovate PR #257.

Grounding: `RESEARCH.md` (read first — it is the research round's output and grounds every claim
below). The bump itself (the one-line pin) was Renovate's PR #257 — **MERGED mid-run** (main
92f719189 carries `busybox:1.38`); this run is the config leg only (ruling F3, DECISIONS).

## Out of scope

- Merging, approving or commenting on PR #257's diff itself (merge is human-owned; the comment
  carries the recommendation only).
- Any top-level `fetchChangeLogs` / `versioning` / `extractVersion` change (RESEARCH: nothing to
  turn on; `extractVersion` is the AD-207 trap class).

## Commands

No chart files change → no `helm lint`/`helm template` on this ticket. The renovate suite runs
directly from the repo root (`bash tests/renovate/<script>.sh`; each script `cd`s to the repo
toplevel itself):

- test (C01, full renovate sweep + the services suite that also pins the count):
  - `bash tests/renovate/kubernetes-mcp-version-floor.sh`
  - `bash tests/renovate/github-runners-hold-rule.sh`
  - `bash tests/renovate/chart-yaml-legs.sh`
  - `bash tests/renovate/forgejo-move-config.sh`
  - `bash tests/renovate/services-values-pins.sh`
  - `bash tests/renovate/catthehacker-changelog-url-rule.sh`
  - `bash tests/services/forgejo-renovate.sh`
  - sweep: `for f in tests/renovate/*.sh; do bash "$f" || exit 1; done`
- validate (C01, MCP — `global-renovate` runs in an isolated filesystem: pass the whole config as
  inline `configContent`, never `configPath`; the AD-214 transfer friction applies — push-then-read
  via `readonly-forgejo get_file_content` if the file is too large to hand over byte-exact):
  - `validate_config` (strict) + `lint_config` + `test_package_rules` targeting
    `docker.io/library/busybox` (assert the new rule matches and carries `changelogUrl`, and that
    the busybox dep is NOT frozen — no `allowedVersions`).
- smoke (C02): `readonly-forgejo` read-back of the comment on PR #257 (a PR comment is an issue
  comment on `CuratedForest/SpencersLab` index 257).

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | busybox changelogUrl rule + full count re-pin + playsms pin annotation | M | 1 | [] | — |
| C02 | post the findings comment on PR #257 | S | 2 | [C01] | the comment body cites the rule C01 ships; posting first would describe an unlanded change |

## Wave order

1. C01
2. C02

## Risks / assumptions

- **Count-pin scope is wider than the research stated**: RESEARCH.md names one pin
  (`kubernetes-mcp-version-floor.sh` k2), but the repo carries **six** literals asserting 41 across
  five renovate scripts plus `tests/services/forgejo-renovate.sh`, and
  `github-runners-hold-rule.sh` T3 **greps the five pin literals** against its `EXPECTED_RULES`
  variable — a partial re-pin reds the suite (the AD-214 lesson, generalized; see Q2).
- **Tail-position law (REPLANNED, ruling F3)**: on main's 46-rule shape the new rule inserts at
  index 43, immediately **before** the github-runners hold (busybox==hold-1, the AD-240
  precedent); the owner-owned tika/catthehacker tail (AD-228) is never touched. The earlier F1
  index-39 ruling and the batched round's Q3 index-40 letter were both measured on the stale
  41-rule base and are superseded.
- **KNOWN PRE-EXISTING red**: `github-runners-hold-rule.sh` T2 is RED on main itself (tika is
  last; T2 demands catthehacker == `len-1`) — outside this ticket's repair scope; C01's AC3
  sanctions it (T2 red for the same reason, T3 green). Do not fix it in this chunk.
- `tests/renovate/services-values-pins.sh:207` carries a pre-existing stale `ok` message ("39
  packageRules") — prose only, not a check; leave it (out of scope).
- C02 transport: ANSWERED (Q1) — the coord posts the comment via `global-forgejo`
  `create_issue_comment` (the coord-family write row, AGENTS.md owner directive 2026-12-12),
  verified by `readonly-forgejo` read-back; fallback if the runtime denies the write is handing the
  comment text to the owner unposted.
- All six count-pin re-pins and the rule land in ONE wave, pair-whole law (the repo's own stated
  convention inside those messages).
- The playsms annotation (Q5) makes the floating `busybox:stable` pin Renovate-tracked; the busybox
  packageRule already matches `docker.io/library/busybox`, so no new rule and no count-pin change
  from it. The annotation is a standalone line above the pin — a trailing `# renovate:` on a
  version/pin line is the repo's documented anti-pattern class (chart-pin-extraction-guard.sh g4).
- Test surface for the rule is the SIX count pins only (Q4): no dedicated
  `busybox-changelog-url-rule.sh` — the plan's guess (add one) was overridden.

## Open questions

All five answered in the batched round (user, 2026-12-16); the plan is built on the answers.
Recorded here so no answer is re-litigated.

- **Q1 (launch brief).** Post the PR #257 comment via the coord's `global-forgejo` write row, or
  record it as an owner-leg deliverable? — **ANSWERED: POST IT + read-back** via
  `global-forgejo create_issue_comment`, verified by `readonly-forgejo`; fallback = hand text to
  owner unposted if the write is denied. (Guess held.)
- **Q2 (research vs repo reality).** RESEARCH.md names one count pin; the repo has six literals.
  Re-pin all six in one wave? — **ANSWERED: YES, ALL SIX.** (Guess held.)
- **Q3 (placement).** Insert at index 40, immediately before catthehacker (stays last)? —
  **ANSWERED: YES.** (Guess held.) Amended twice: ruling F1 moved it to index 39 (stale-base T2
  collision), then **ruling F3 (2026-12-16, planner consult #2) superseded both**: on main's
  46-rule shape the rule lands at index **43**, immediately before the github-runners hold
  (busybox==hold-1, the AD-240 precedent); the owner-owned tika/catthehacker tail is never
  touched and T2's red on main is sanctioned pre-existing (C01 AC3). See DECISIONS.
- **Q4 (test shape).** Dedicated `tests/renovate/busybox-changelog-url-rule.sh` vs count pins
  only? — **ANSWERED: COUNT PINS ONLY** — no dedicated test script; the six re-pins are the test
  surface. (Deviates from the plan's guess; the guess's dedicated script is dropped from C01.)
- **Q5 (research, optional).** Annotate `charts/playsms` `busybox:stable` for Renovate tracking? —
  **ANSWERED: ANNOTATE IN THIS RUN** — folded into C01's scope (same renovate.json/test concern,
  same wave), following the repo annotation law. (Deviates from the plan's out-of-scope guess.)