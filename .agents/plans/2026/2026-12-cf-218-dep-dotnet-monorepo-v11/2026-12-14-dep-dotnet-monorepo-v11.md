# PLAN: dotnet monorepo 10.0 → 11.0 — paired bump + changelog rule + PR #125 findings (AD-218)
feature: 2026/2026-12-cf-218-dep-dotnet-monorepo-v11
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal

Retarget `containers/audio-ad-detection` from .NET 10 to .NET 11 as a single PAIRED change
(Dockerfile 11.0 pins + csproj `net11.0` + M.E.* 11.0.x + test-pin updates), because Renovate
PR #125 merged alone breaks the live worker (roll-forward does not cross majors; the net10.0
app fails to start on an 11.0-only runtime image — RESEARCH.md round 2). Add the validated
link-only `changelogUrl` packageRule for the dotnet runtime/sdk images and deliver the PR #125
findings comment the card promises.

Grounding: `RESEARCH.md` (read first — it is the evidence base for every chunk).

## Out of scope

- Merging PR #125 or any PR; landing on `main` (user-owned). This is a `-local` coord run:
  commits are the coordinator's, no push.
- The chart (`charts/audio-ad-detection`) — it pins no dotnet version; image-tag flow only.
- Any `versioning`/`extractVersion`/`sourceUrl` change for the dotnet deps (banned by
  RESEARCH.md §1.3/§1.4; AD-207 precedent).
- The PR body's "some dependencies could not be looked up" warning (other deps, AD-207
  territory).
- Nuget manager in renovate.json (the csproj stays manually pinned — RESEARCH.md §2.2 #4).

## Commands

- test (container contract, from repo root): `bash tests/containers/audio-ad-detection.sh`
  (full t1..t31; the version-bearing arms are t1, t2, t3, t5 — subset run
  `bash tests/containers/audio-ad-detection.sh t1 t2 t3 t5` while iterating). Per-directory
  pytest convention does not apply here (no pytest suite for this container).
- lint: hadolint runs inside t9 (honest skip when the tool is absent); `helm` not needed —
  no chart files change. `export PATH=$HOME/.local/bin:$PATH` before any suite run.
- renovate config validity: `python3 -m json.tool renovate.json > /dev/null` plus
  `global-renovate` `validate_config` on the merged config (inline `configContent`; the
  rule text is already schema-validated per RESEARCH.md §1.5).
- build (CI-primary, no docker daemon in agent sessions): `docker build => no-daemon,
  CI-deferred` is the designed passing shape (cf-77). Dev captures build-critical facts from
  the pinned MCR manifest/config blobs (11.0 → runtime 11.0.1 / SDK 11.0.101, Ubuntu 26.04
  base) and reports them honestly in `commands_run`. The forge CI build certifies the retarget
  only once the branch is pushed — a user-owned leg on this `-local` lane.
- node CPU baseline check (x86-64-v2, no pod exec from sessions): present
  `grep -o 'cx16\|popcnt\|sse4_2' /proc/cpuinfo | sort -u` on the target node to the user.

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Paired .NET 11 bump (Dockerfile + csproj + test pins) | M | 1 | [] | — (the parity law: image, TFM, packages and test pins must land in one change) |
| C02 | renovate.json link-only changelogUrl rule | S | 1 | [] | independent of C01 (different file, different review axis) |
| C03 | PR #125 findings comment (draft + post) | S | 2 | [C01, C02] | the comment reports the landed change + the rule, so it is written after both |

## Wave order

1. C01, C02 (independent; run in id order)
2. C03

## Risks / assumptions

- **Ubuntu 24.04 → 26.04 base jump** (RESEARCH.md §2.2 #2): the bookworm snapclient `.deb`,
  the apt ffmpeg, and glibc generation must survive the new base. Certifiable only by the
  forge CI build + a pod smoke — user-owned legs on this lane (no push, no daemon). Assumed
  working; a red CI build escalates to the owner, never to a silent hold workaround.
- **Third-party net11.0 compat** (NAudio.Core 3.3.0, SoundFingerprinting 18.0.0, MQTTnet
  5.2): no documented incompatibilities; only the CI compile + runtime smoke can certify
  (RESEARCH.md open question 4). If the compile fails, the fix is package version bumps
  inside C01's scope, not a replan.
- **x86-64-v2 baseline**: modern k3s nodes are near-certainly fine; the one-node cpuinfo
  check is folded into C01's verification hand-back (question to the user, since no pod exec).
- **Support runway**: none lost — .NET 11 (STS) and .NET 10 (LTS) share the 2028-11-14 EOL
  (RESEARCH.md §2.1); the move buys the shared-framework slim-down only.
- Stale Dockerfile comment ("10.0.15 on noble") and the test-file header comment
  (".NET 10 worker") are refreshed in C01 as part of the same parity pin.

## Open questions

One line per entry, with the answer folded back from the batched round (the `boards`
Batched question protocol is the authority). Q5 carries the one pending
approval-pause clarification.

- **Q1 (RESEARCH.md open Q2 — owner call). ANSWERED: MOVE to .NET 11 now.** C01 proceeds as
  planned (paired bump); the stay-on-10-LTS alternative is closed.
- **Q2 (who posts the PR #125 comment). ANSWERED: the coordinator posts at run end** via its
  `global-forgejo` write row from C03's `COMMENT-PR125.md` draft; dev does not post.
  C03 stands as drafted.
- **Q3 (node CPU x86-64-v2). ANSWERED: hand-back command.** The exact
  `grep -o 'cx16\|popcnt\|sse4_2' /proc/cpuinfo | sort -u` command rides the verification
  hand-back for the user to run on the target node (no pod exec from sessions).
- **Q4 (future changelog shape). ANSWERED: record-only.** No plan impact; revisit only if
  `dotnet/runtime` starts publishing `v11.0.x` GitHub releases. Expectation stands: this dep
  ships without embedded Release Notes.
- **Q5 (CI certification / lane). PENDING — approval-pause clarification.** The user answered
  "I think I moved you to -pr", but the fact check stands: this session runs as
  `agent-board-coord-local` (session metadata `coordRole=agent-board-coord-local`), the
  card's Lifecycle has `Deployment` UNCHECKED, and the `-local` surface is push-free — this
  run cannot push for CI. Default handling: CI-deferred, with the push/PR leg handed to the
  owner; if the owner wants the `-pr` end state, the relaunch/owner push is an explicit
  separate leg. No push chunk is planned.