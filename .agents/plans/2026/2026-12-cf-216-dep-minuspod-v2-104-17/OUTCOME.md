# OUTCOME — AD-216: ttlequals0/minuspod `2.102.26-cpu` → `2.104.23-cpu` (Renovate PR #129)

Record of the AD-216 dependency-update research, condensed from `RESEARCH.md`
Rounds 1–3 in this folder — each section cites its round; the round analyses
are not restated here. Repo state is unchanged by design: the sole version
pin (`charts/minuspod/values.yaml`, `tag: 2.102.26-cpu`) stays put — the bump
is PR #129's content and the merge is human-owned.

## Target — owner-ruled: `2.104.23-cpu`

The card brief named stable `v2.104.17`; the owner ruled the **live PR head
`2.104.23-cpu`** (upstream-flagged prerelease) in the batched round (Q1;
DECISIONS.md human entry 2026-12-14). The tension is recorded, not resolved
away: the chart's CAUTION comment (values.yaml:26-28) says merge only
stable-note-matching bumps, and the owner explicitly chose the prerelease
head — the choice is owner-ruled (RESEARCH.md Round 1 "Discrepancy vs the
card brief"; Round 2 "Secondary delta"). Mitigant: 2.104.18–2.104.23 carry no
Breaking sections (RESEARCH.md Round 2).

## Recommendation — NEEDS REVIEW

No repo configuration changes are required by any Breaking item: the chart
seeds no reviewer provider, no `community_sync_cron`, no tags, and nothing
in-repo calls the removed routes (RESEARCH.md Round 2 "Risk assessment").
The security tailwind — 6 CVE-bearing updates/rebuilds (libsndfile ×2, tar
×2, filelock, cryptography), the 2.103.1 setup-token fix and the 2.103.5
prompt-injection hardening — argues for moving soon (RESEARCH.md Round 2
"Recommendation").

## Operator pre-merge checks (hand-off items, not run tasks)

- **Media-node disk headroom** for the one-time patterns-table rebuilds:
  2.104.0 rebuilds the patterns table (a second copy needs free disk) and
  2.104.18 rebuilds it again for the sponsorblock source — both in range of
  this target; the node's ~16.5 GB free figure is the PVC comment's,
  unverified live (RESEARCH.md Round 2, risk 1).
- **AdSieve / community-pattern usage** in the live instance: 2.104.7's
  tag-vocabulary removal needs an AdSieve server on client contract 0.16.0 —
  an instance using community patterns pauses votes/submissions until it
  upgrades (RESEARCH.md Round 2, risk 3). App-state, invisible in-repo.

## Round-3 verdicts (2026-12-14, agent-research)

- **Q4 — plain-tag parity: lever CLOSED.** Plain `2.104.23` and
  `2.104.23-cpu` are different images — plain is the GPU/CUDA build
  (~2.8 GB, NVIDIA surface), `-cpu` the CPU build (~850 MB, multi-arch) — so
  a pin-family switch would deploy CUDA onto the CPU media node. Embedding
  stays blocked for the `-cpu` family; Round 1's validated `sourceUrl` +
  link-only `changelogUrl` rule remains the shipped-safe shape, and adopting
  it stays a human-owned follow-up card either way (RESEARCH.md Round 3
  "Ask 1").
- **Q5 — Dependency-Dashboard issue 92: UNRELATED.** Its six lookup
  failures are NuGet `no-result` lookups on
  `containers/audio-ad-detection/src/AudioAdDetection.csproj`; minuspod is a
  successful lookup, and PR #129's banner is Renovate's repo-wide warning,
  not about this dep (RESEARCH.md Round 3 "Ask 2"). The audio-ad-detection
  hygiene item rides a friction follow-up (DECISIONS.md cord entry), not this
  ticket.

## Post-merge watch

First-boot startup probe (300 s budget against the one-time rebuilds), disk
on the media node, and feed-refresh cadence — adaptive refresh defaults ON
after upgrade (2.103.0), a behavior flip reversible only in the Settings UI
(RESEARCH.md Round 2 "Recommendation" post-merge watch line; risk 2).

## Human-owned legs

- **Merge Renovate PR #129** —
  https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/129 — target
  already owner-ruled; only the merge decision remains.
- **Optional follow-up card**: the validated `sourceUrl` + link-only
  `changelogUrl` MinusPod packageRule (RESEARCH.md Round 1 "Q3"; the Round-3
  verdict keeps it link-only) — whether to file stays human-owned
  (DECISIONS.md "Deferred").

## PR #129 comment verification (read-only)

Verified 2026-12-14 via `readonly-forgejo` `list_issue_comments` on
CuratedForest/SpencersLab index 129: the coordinator's research-findings
comment is **present** — comment id **2136**, user `dev`, created
**2026-12-14** (21:15:42Z), the PR's only comment, opening "## Dependency
research findings — ttlequals0/minuspod 2.102.26-cpu → target (AD-216)".
No PR write was made on this lane.

## No-repo-change proofs

- `grep -n "tag:" charts/minuspod/values.yaml` → `tag: 2.102.26-cpu` (pin
  untouched; the bump is the Renovate PR's job).
- `grep -ci "minuspod|ttlequals" renovate.json` → `0` (no rule added).
- `git status`: every changed path lives in this ticket folder (plus the
  agent-test suite dir `tests/cf-216-dep-minuspod/`); nothing else moved.