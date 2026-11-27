# ARGO-GitHub TRIAGE — "Unable to sync media-k8s-monitoring: failed to list refs: github.com … context deadline exceeded"

Written by `agent-explore` (read-only triage) 2026-11-27, sweep completed ~21:30Z.
Owner symptom reported 21:12Z. No edits anywhere; no pod exec (absent by design) —
discriminating commands are given exactly, for the owner.

## Verdict (classification)

**Root cause: (c) egress failure shared by exactly the media + dev + infra network
path, ongoing since ~05:16Z today. Confidence: high (~85–90%).**

Not (a) a GitHub-side or transient fleet-wide hiccup: at the sweep time
(~21:20–21:25Z) home, grow, gpu and monitoring were fetching github.com successfully
(58–71 OK `GenerateManifest` calls each, zero deadline errors), and this scout's own
`git ls-remote` against the GitHub twin succeeded. Not (b) repo-server resource or a
fan-out burst: dev's and infra's repo-servers had been up continuously since 04:58Z
(11-27) and 17:07Z (11-20) with zero restarts through the failure, all three failing
nodes report no memory/disk/PID pressure, and the failure is continuous, not bursty.
Not (d) repo-side: the GitHub twin carries today's full main (see §5), and a second,
unrelated GitHub repo (`github.com/rancher/system-upgrade-controller.git`) fails with
the identical error on the same three clusters.

One sub-variant of (c) cannot be excluded from the cluster side alone: GitHub-side
rate limiting against a *shared source IP* (if the three machines share a NAT
uplink) vs a broken shared uplink/proxy. The discriminating owner command in §8
separates the two.

## 1. Per-cluster table (sweep ~21:20–21:30Z)

| cluster | repo-server pod (default ns) | restarts (pod) | current container | repo-server log (recent window) | app statuses |
|---|---|---|---|---|---|
| **media** | argocd-repo-server-6fc66fbcb5-5czm8 | 27 | started 21:05:52Z after prev container died 21:04:53Z (Unknown/255) | 15:42:17Z→21:02:42Z: **2,053 fails / 0 ok**, all `failed to list refs … github.com/OwnYourIO/SpencersLab.git … context deadline exceeded`; new container failing since 21:06:46Z | **all 20 Unknown**; ComparisonError lastTransition 05:16:32Z–05:19:00Z |
| **dev** | argocd-repo-server-6d7db6bf99-lp4f9 | 15 | up since 04:58:29Z (11-27, no restart) | ~21:14Z window: **62 fails / 0 ok**, all deadline | **all 14 Unknown**; ComparisonError 05:17:02Z / 05:18:59Z (sys-upgrade) |
| **infra** | argocd-repo-server-5c55597495-b86h2 | 8 | up since 17:07:11Z (11-20) | ~21:13Z window: **57 fails / 0 ok**, all deadline | **all 12 Unknown**; ComparisonError 05:18:33Z / 05:18:34Z |
| home | argocd-repo-server-85bf6cf89d-jpzlg | 18 | up since 04:14:40Z (11-26) | ~21:19Z: **70 ok / 0 fail** | 21 apps: 19 Synced, 2 OutOfSync (pre-existing warnings, no repo errors) |
| grow | argocd-repo-server-6c6b645789-n9dmw | 24 | up since 04:58:15Z (11-26) | ~21:19Z: **61 ok / 0 fail** | 14 apps: 12 Synced, 2 OutOfSync (no repo errors) |
| gpu | argocd-repo-server-7b6c4bdf87-ph86m | **206** | up since 03:22:28Z (11-27) after Unknown/255 at 03:20:22Z | ~21:22Z: **71 ok / 0 fail** | 20 apps: 15 Synced, 5 OutOfSync (app-level, no repo errors) |
| monitoring | argocd-repo-server-86bbb6856-fsgrd | 7 | up since 04:18:52Z (11-26) | ~21:20Z: **58 ok / 0 fail** | 11 apps: all Synced |

All seven clusters run ArgoCD in the `default` namespace (5 namespaces total on
media: default, kube-*, system-upgrade). Node states: media 4 CPU/34 GiB single-node
k3s v1.37.1+k3s1 — Ready, no pressure; dev 10 CPU — Ready, no pressure; infra
8 CPU/36 GiB — Ready, no pressure. **Still failing at sweep time: media, dev, infra.
Clean: home, grow, gpu, monitoring.**

The owner's "a couple other clusters (but not all of them?)" = **dev and infra**.

## 2. Error shape and error window (media detail)

- Exact message (owner quote confirmed in repo-server logs and in every app's
  `ComparisonError` condition): `failed to list refs: Get "https://github.com/OwnYourIO/SpencersLab.git/info/refs?service=git-upload-pack": context deadline exceeded (Client.Timeout exceeded while awaiting headers)` — ArgoCD v3.5.6 (helm chart argo-cd-10.11.1, `app.kubernetes.io/instance: media`).
- The shape is a **TCP/TLS hang waiting for HTTP headers** — there are **no** DNS
  `lookup …` errors and no `dial tcp` errors anywhere in the 2,053-line sample
  (previous container, 15:42:17Z→21:02:42Z) or the 500-line current-container sample
  (21:06:46Z→present). DNS is resolving; packets are not completing.
- **First recorded onset: 05:16:32Z** (oldest app `ComparisonError` lastTransitionTime,
  media; dev 05:17:02Z, infra 05:18:33Z — one ~5-minute onset window). The
  8000-line log window is 100% errors with zero successful `GenerateManifest` calls,
  so the failure is continuous from at least 15:42Z to the sweep. (Deeper history
  unattainable — 4 MB MCP log cap; §11.)
- Only `github.com` URLs appear in repo-server errors; no `failed to get helm chart`
  errors (the git source is the app's first source and fails before chart fetch is
  attempted).
- Collateral on media only: quay.io image pulls `DeadlineExceeded` at 21:21:13Z
  (`quay.io/argoproj/argocd:v3.2.3` for dex-server + notifications-controller →
  ImagePullBackOff — see §9 follow-up 2); `bitwarden-cli` pod crash-looping on its
  startup probe (connection refused) → every media ExternalSecret `UpdateFailed`
  ("SecretStore bitwarden-login is not ready") — a second, separate outage symptom
  on the same node (plausibly a consequence of the same egress break; unconfirmed).

## 3. Timeline (verified, not assumed)

| time (Z) | event | source |
|---|---|---|
| 11-26 03:59:12 | media repo-server container start (21 h run until 21:04:53Z) | pods_get lastTermination |
| 11-27 04:58:29 | dev repo-server container start (no restart since) | pods_get |
| 11-27 05:16:32 → 05:20:20 | **first ComparisonError conditions on media/dev/infra apps** | Application CR conditions |
| 11-27 17:11:10 | fan #362 healthy (marker → b50a5395c) | DIAGNOSE-MERGE.md §3 |
| 11-27 18:25:01 | fan #364 P2 failure (pre-merge) | DIAGNOSE-MERGE.md §3 |
| 11-27 19:22:34 | cf-159 merge commit 3e18457a1 (landing b7db9a59f, clean FF ~19:34–19:45Z) | git log |
| 11-27 19:34:54 | fan #366 (merge push) — no-op builders, advance-marker P2 red | DIAGNOSE-MERGE.md §3 |
| 11-27 20:20:23 | cf-139 lands (b0e1a9356); fan #367 at 20:22:44Z — same P2 red | git log + DIAGNOSE-MERGE.md |
| 11-27 20:33:31 | deploy-incident sanitizer lands (2c3a2d301); GitHub main == 2c3a2d301 verified | git log + ls-remote |
| 11-27 21:04:53–21:06:04 | **media node-level restart**: 32 `SandboxChanged` events, all default-ns pods re-created, repo-server prev container Unknown/255, new container up 21:05:52Z | events_list, pods_get |
| 11-27 21:06:46 | media repo-server (new container) github.com deadline errors begin immediately | pods_log |
| 11-27 21:12 | owner reports the symptom | owner |
| 11-27 21:21:13 | media quay.io pull still `DeadlineExceeded` — egress NOT fixed by the restart | events_list |
| 11-27 21:25–21:30 | this sweep: media/dev/infra still 100% failing; home/grow/gpu/monitoring clean | MCP probes |

**First appearance is ~05:16Z — ~14 h before the merge and ~1.5 h after the last
pre-merge state.** The cf-159 merge, cf-139 landing and the P2-red fans are
unrelated to this error (they affect the Forgejo marker, not cluster egress). The
21:05Z media restart (presumed owner recovery attempt — unconfirmed, §12) did not
fix the egress break.

## 4. Fan-out mechanics (why the fans are exonerated)

- `main-sync.yaml` `sync-fanout` needs `[push-gh, build-containers, build-charts]`
  (NOT `advance-marker`), so even the P2-red fans #366/#367 would have fired the
  ArgoCD fan-out if push-gh was green and the no-op builders green (the no-op
  wrapper jobs are green).
- `scripts/argocd-fanout.py` only POSTs each cluster's ArgoCD app-sync API with the
  per-cluster bearer tokens (root → settle → children sweep, prune=false, 409 =
  success, per-target isolation, soft per-target failures). The actual `list refs`
  fetch is done by each cluster's own repo-server — so a fan-out trigger cannot
  itself produce `context deadline exceeded`; it can only re-trigger the same
  egress failure.
- Forgejo run details for #366/#367 (push-gh / sync-fanout step status) were not
  directly retrievable (API responses exceed 5 MB even at limit=1; the UI
  logCursors method needs an authenticated browser session — DIAGNOSE-MERGE's
  method). Indirect: GitHub main is fully up to date (§5) ⇒ push-gh worked for the
  post-merge pushes.

## 5. Repo-side cross-check (clean)

- `services/monitoring/prod/templates/appset.yaml` (and every category appset):
  prod stage ⇒ `targetRevision: main`; the services/values sources are pinned
  `targetRevision: main` against the `services.repo` annotation (the GitHub
  `https://github.com/OwnYourIO/SpencersLab.git`). App names on each cluster are
  `<cluster>-<app>` (hence `media-k8s-monitoring`); the app-of-apps shape is the
  per-cluster appset matrix (clusters {} × list) rendered by the `base` chart.
- `git ls-remote https://github.com/OwnYourIO/SpencersLab.git refs/heads/main
  refs/heads/ci/last-built` (run at sweep time, from this scout's node — which
  itself reached github.com without any timeout): `main = 2c3a2d301650…` == origin/main
  tip (20:33Z). `ci/last-built` is absent on GitHub — by design (the marker is
  Forgejo-local; main-sync mirrors `refs/heads/main` alone).
- Therefore the GitHub twin is complete and current; a missing/stale revision is not
  in play (and the observed error class is a timeout, not a missing ref).

## 6. Classification evidence (a)–(d)

- (a) transient GitHub/egress hiccup — **rejected**: four other clusters fetched
  github.com successfully in the same ~21:20Z window; the GitHub twin is current;
  the failure has been continuous 16 h+, not transient. (A *shared-IP* GitHub
  throttle variant remains — §8 separates it.)
- (b) repo-server resource / fan-out storm — **rejected**: no node pressure on any
  failing node; dev/infra repo-servers never restarted through the failure (up
  16.5 h / 7+ days); the error is a constant, not a burst; media's 21:04:53Z
  Unknown/255 death is a node restart (32 simultaneous pod recreations), not a
  crash loop. Note: the repo-server pod has **no resource requests/limits**
  (`resources: {}`) — not implicated here, recorded for completeness.
- (c) media+dev+infra egress — **accepted**: simultaneous 05:16–05:20Z onset on
  exactly three clusters; two different GitHub repos fail identically on all three;
  quay.io also fails on media (different endpoint, same node); clean clusters fetch
  the same repo fine at the same instant; a media node restart did not clear it.
- (d) repo-side — **rejected** (§5).

## 7. Still failing?

Yes — at sweep time (~21:25–21:30Z) media, dev and infra repo-servers were 100%
failing every `GenerateManifest` for github.com; all 46 apps across the three
clusters are `Sync Status: Unknown` (drift accumulating: today's cf-159 merge,
cf-139 and the sanitizer commit have not propagated to ArgoCD on those clusters).
No error stoppage was observed in any window.

## 8. ONE discriminating owner-side command set (top-2: shared egress path vs GitHub-side)

Run on **media, dev, infra** (failing) and **home** (clean), same round, host-level
(no pod exec needed):

```bash
getent hosts github.com
curl -sS -o /dev/null -w 'code=%{http_code} time_total=%{time_total}\n' --max-time 15 'https://github.com/OwnYourIO/SpencersLab.git/info/refs?service=git-upload-pack'
curl -sS -o /dev/null -w 'code=%{http_code} time_total=%{time_total}\n' --max-time 15 https://quay.io/v2/
```

- Failing machines hang/timeout while home returns quickly ⇒ **shared egress path
  break** (c) confirmed; then locate the hop: `ip route get <github.com IP>` +
  `traceroute -n -m 12 <github.com IP>` on one failing machine, and check the
  upstream router/proxy/uplink for a change at ~05:16Z.
- `getent hosts` hangs on failing machines ⇒ DNS-level break on the same segment
  (still (c), different layer).
- All machines return quickly ⇒ re-check pod-level egress on media:
  `kubectl -n default exec deploy/argocd-repo-server -- curl -sS -o /dev/null -w 'code=%{http_code} time_total=%{time_total}\n' --max-time 15 'https://github.com/OwnYourIO/SpencersLab.git/info/refs?service=git-upload-pack'`
  (if the pod hangs but the host doesn't: node iptables/conntrack/proxy-env check
  on media — e.g. `ip6tables -S`/`iptables -S` egress rules, `env | grep -i proxy`
  in the repo-server pod).
- If media/dev/infra share one public IP: a GitHub-side rate-limit variant is the
  only remaining candidate; the same set shows it (all machines fast locally except
  the ArgoCD fetches, or all machines' github fetches slow only from the shared IP).

## 9. Recommendation

**Fix now — do not watch.** The failure is persistent (16 h+, every 3-minute app
refresh fails), spans three clusters, and self-healing is not expected (the egress
path does not appear to be recovering; the 21:05Z media restart did not clear it).
Action order for the owner:

1. Run the §8 set → identify the shared egress break (most likely a router/uplink
   or proxy change that landed ~05:16Z; check that equipment's logs/status).
2. After restoration, the apps self-refresh (3-minute cycle); verify via the
   Application list that media/dev/infra leave `Unknown` and pick up today's main.
   No manual sync is needed — the next prod push's `sync-fanout` also re-drives
   all clusters (soft-failure per target, next push self-heals).
3. Do NOT repeat the media node restart as the fix — it demonstrably did not help.

**Follow-up cards (warranted):**

1. **This incident's root cause** (owner network): card should carry the
   05:16–05:20Z onset window, the three-cluster pattern, and the §8 command set.
2. **media ArgoCD image-tag drift**: dex-server and notifications-controller pull
   `quay.io/argoproj/argocd:v3.2.3` while every other component runs `v3.5.6`
   (helm `argo-cd-10.11.1`). Not managed in this repo (no argocd chart under
   `charts/` — the ArgoCD install is external). On any node reboot with a cold
   image cache these two components go ImagePullBackOff; with a flaky egress they
   stay down. Fix the tag alignment wherever the ArgoCD values live.
3. **Fleet-wide repo-server Unknown/255 restart pattern** (low priority): gpu 206,
   media 27, grow 24, home 18, dev 15, infra 8 restarts over ~1 month, mostly
   Unknown/255 deaths — a chronic node/runtime restart pattern worth one card.
4. The P2 marker bug (stuck marker b50a5395c) is already tracked in
   DIAGNOSE-MERGE.md → C05; the sanitizer guard (F3) landed on main at 20:33Z
   (2c3a2d301). No new card.

Repo-side knobs: none applicable — the appset `targetRevision: main` is correct as
is, and repo-server replicas/timeouts live in the external ArgoCD helm chart, not
in this repo's files.

## 11. Constraints / deviations

- Forgejo run step status (push-gh/sync-fanout for #366/#367 and the post-20:33Z
  fan) not directly retrievable: `actions/runs?limit=1..8` responses exceed the
  5 MB webfetch cap; `?status=all` → 400; `actions/workflows` → 404; the UI
  logCursors method (DIAGNOSE-MERGE's) needs an authenticated browser session.
  Indirect evidence used instead (§5, §4).
- MCP log cap 4 MB: deepest media window = 8000 lines (15:42Z→21:02Z); pre-15:42Z
  history not log-verifiable — onset anchored on app-condition timestamps instead.
- `nodes_top` returned no resource fields for dev/infra/home nodes; node pressure
  taken from `resources_get` Node conditions instead.
- Clean-cluster "did they also blip and self-heal?" is unanswerable within the
  log cap; no ComparisonError conditions exist on any clean cluster and all are
  fully Synced now — recorded as clean.

## 12. Open questions (for owner)

1. What changed at ~05:16Z on the network path shared by media+dev+infra (router,
   uplink, proxy)? — needs the §8 results / network-side logs.
2. Was the 21:04Z media node restart an owner recovery attempt? (timing fits;
   egress persisted afterwards.)
3. Confirm the media ArgoCD v3.2.3 tag drift (follow-up 2) — where are the ArgoCD
   values applied from?
4. (Noted) gpu repo-server's 206 restarts — chronic pattern, separate card (follow-up 3).
