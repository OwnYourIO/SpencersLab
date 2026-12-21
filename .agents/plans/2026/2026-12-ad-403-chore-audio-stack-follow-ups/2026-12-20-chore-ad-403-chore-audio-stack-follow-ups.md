# PLAN: Audio stack follow-ups (AD-403)
feature: 2026/2026-12-ad-403-chore-audio-stack-follow-ups
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal
Land the repo-workable slice of the media-cluster audio-stack follow-ups collected on AD-403: fill the spotDL playlists ConfigMap, move MinusPod's LLM+Whisper traffic onto the litellm front (adding the whisper-large-v3 row), and wire the unwired snapcast chart with an AirPlay (shairport-sync) input for the iPhone path. Investigate the two logged failures (slskd TLS chain, lidarr SQLite constraint) and record the already-decided legs (OPNsense mDNS repeater, LazyLibrarian token, SSO audit) as decisions, not work.

## Out of scope
- OPNsense mDNS repeater setup — owner-ruled and DECIDED on the card: firewall-native `os-mdns-repeater`, both VLANs on OPNsense, NO standalone avahi/mdns-repeater on any box (two daemons race the multicast socket). Operator action on OPNsense; no repo change. Recorded in DECISIONS.md.
- LazyLibrarian GitHub token (item 6) — ANSWERED on the card: no such setting exists upstream (#732); cosmetic rate-limit noise; no repo change.
- SSO audit (item 7) — ANSWERED on the card: native SSO only on Audiobookshelf + Jellyfin, both already wired; hub forward-auth covers the rest; nothing to add.
- Bitwarden acoustid/listenbrainz UUID correction (item 8) — SETTLED on ownership, OPEN on the key itself: the shared UUID `abdfbf3d-…` belongs to LISTENBRAINZ; there is NO AcoustID item. Research note (owner asked where to get one): best guess — a free API key from an acoustid.org account's API page; one-fact ask, no research round needed. Planner's proposed repo handling: comment-only — update the `custom-values/media/prod-values.yaml` NOTE(user) block to record the ruling and the obtain-a-key path; NO functional change until the owner obtains a key and creates a dedicated item, then the one UUID line is fixed (the existing NOTE already says "no chart changes"). Owner leg: obtain the key + create the item.
- litellm virtual-key MINT — RETIRED by the Q7 ruling: the owner already holds the Bitwarden item (UUID `039cde29-c261-4591-bae7-b527002c5b7e`); C02 wires the ExternalSecret/custom-values chain to that UUID directly, no sentinel placeholder remains.
- audiomuse-ai Setup Wizard completion — runtime/DB-stored app config (owner/operator completes it with the litellm endpoint + virtual key); not chart values.
- spotDL bootstrap after merge (delete `/config/playlists.spotdl` on the spotdl PVC or run the cronjob once) — operator leg, recorded here so it is not lost.
- The 200-URL list itself: its source of truth is the AD-403 card description (owner's browser capture, diff-verified 2026-12-20). The plan and chunks cite the card; they never restate the list.

## Commands
- test: `export PATH=$HOME/.local/bin:$PATH && helm lint charts/spotdl charts/litellm charts/minuspod charts/snapcast`
- lint: `export PATH=$HOME/.local/bin:$PATH && helm template spotdl charts/spotdl --set domain=test.example.com && helm template litellm charts/litellm && helm template minuspod charts/minuspod --set domain=test.example.com && helm template snapcast charts/snapcast`
- typecheck: n/a (no TS in this ticket)
- smoke: `grep -c "open.spotify.com/playlist" charts/spotdl/templates/configmap-spotdl-playlists.yaml` (expect 194 — Q2 ruled the 6 editorial 37i9 shelves OUT); trio greps for any service added: `grep -n "snapcast" services/dev/prod/values.yaml`; sentinel check: every `OVERRIDE_VIA_CUSTOM_VALUES` in touched charts matched 1:1 by a `custom-values/` entry; `npx aislop` on every touched file.

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | spotDL playlists ConfigMap fill | S | 1 | [] | none — independent single-file fill |
| C02 | litellm whisper row + MinusPod repoint to litellm | M | 1 | [] | none — independent litellm/minuspod subsystem |
| C03 | snapcast wiring + shairport-sync AirPlay input | L | 1 | [] | none — new service wiring; target services/dev + sidecar shape RULED (Q3/Q4) |
| C04 | Failure investigations: slskd TLS chain, lidarr SQLite constraint | M | 1 | [] | none — read-only investigations, findings ride the card comment |

## Wave order
1. C01, C02, C03, C04 — all independent; run in id order (fan-out ceiling 4, so all four may run parallel on read-only legs, but C03 holds the tracked writes longest).

## Risks / assumptions
- C03's deployment target (services/dev, Q3) and sidecar shape (Q4) are RULED; the only open value left in the chunk is the shairport-sync image `repository:tag` — dev resolves it per the image-tag law (pin the newest published version; `latest`+`pullPolicy: Always` + comment only if none exists).
- C02's secret leg is complete as of the Q7 ruling: the Bitwarden item exists (`039cde29-c261-4591-bae7-b527002c5b7e`); the chart keeps its `OVERRIDE_VIA_CUSTOM_VALUES` sentinel (repo law: real UUIDs live only in `custom-values/`) and `custom-values/media/prod-values.yaml` carries the real UUID — no placeholder remains.
- litellm's whisper row shape is CONFIRMED (Q5): `openai/whisper-large-v3` + `api_base http://gpu-llama-swap.default.svc.cluster.local:8080/v1`, no api_key on the internal leg; MinusPod/AudioMuse hit litellm with the virtual key.
- C04 is authorized to carry a repo diff for whatever root cause the two investigations surface (Q9); findings still ride the card comment either way.
- Type ruling (Q1): owner ruled the ticket type `feat`; the minted surfaces (folder, worktree, branch, session title, plan file) keep the `chore` slug — naming-only impact, rename churn rejected (DECISIONS.md).
- LARGE run: 4+ charts/services touched (spotdl, litellm, minuspod, snapcast; services/dev + services/gpu; custom-values/media) → the Planning Human-in-the-Loop stop applies; count recorded in DECISIONS.md.

## Open questions
One line per entry: every question planning raised and continued past rather than
parked on, with the guess the plan was built on. The plan-approval round presents
this list whole, in one batch; the answers come back the same way. ALL NINE ANSWERED
in the 2026-12-20 batched round — the rulings below are folded into the plan,
DECISIONS.md and the chunk files; nothing here waits on the user any more.

- **Q1 (Type checklist blank).** Ticket type — guess taken: `chore` — **RULED: `feat`** (owner). The minted surfaces (folder, worktree, branch, session title, plan file) keep the `chore` slug; rename churn rejected, naming-only impact (DECISIONS.md).
- **Q2 (card item 1).** Do the 6 editorial `37i9…` shelves ride the sync list? — guess taken: IN — **RULED: OUT** — the ConfigMap carries 194 user playlists; drop exactly `37i9dQZF1E4CRnzflRPpk7`, `37i9dQZF1DX2Nc3B70tvx0`, `37i9dQZEVXbfWIFxIIB8gb`, `37i9dQZF1DWYMroOc5KTTh`, `37i9dQZF1Cz0jVicbdiDuK`, `37i9dQZF1DWYGZAMYFDM8S`.
- **Q3 (card item 3).** snapcast deployment target — guess taken: media — **RULED: `services/dev`** (the repo's dev environment category), NOT services/media; follow-up ruling confirmed.
- **Q4 (card item 3).** shairport-sync shape — guess taken: sidecar — **RULED: sidecar container inside `charts/snapcast`** piping into the existing `pipe:///tmp/snapfifo?name=default` source; no new chart.
- **Q5 (card item 5b).** litellm whisper row shape — **CONFIRMED as planned**: `model_name: whisper-large-v3`, `litellm_params.model: openai/whisper-large-v3`, `api_base: http://gpu-llama-swap.default.svc.cluster.local:8080/v1`, no api_key on the internal litellm→llama-swap leg; MinusPod/AudioMuse hit litellm with the virtual key.
- **Q6 (card item 5d).** Keep the MinusPod `-cpu` image tag? — guess taken: KEEP — **RULED: MOVE to the PLAIN tag** (`2.104.30`, no bundled whisper.cpp) once whisper is remote.
- **Q7 (card item 5c).** litellm virtual key for MinusPod — guess taken: owner mint leg — **RULED: item ALREADY EXISTS, UUID `039cde29-c261-4591-bae7-b527002c5b7e`**; wire ExternalSecret/custom-values directly to it, no sentinel placeholder, no owner mint leg remains.
- **Q8 (card item 8).** Which Bitwarden item holds the real AcoustID key? — guess taken: unknown — **RULED: `abdfbf3d-…` is LISTENBRAINZ; there is NO AcoustID item.** Research note for the owner's "where to get one?": best guess — a free API key from an acoustid.org account's API page (one-fact ask, no research round). Planner's proposed repo handling: comment-only NOTE update in `custom-values/media/prod-values.yaml`; the one-UUID fix follows the owner's future item.
- **Q9 (card item 4).** Investigation scope — guess taken: findings-only — **RULED: fix repo-side when a root cause is found** — C04 is authorized to carry a repo diff for whatever the slskd TLS / lidarr SQLite investigations surface.