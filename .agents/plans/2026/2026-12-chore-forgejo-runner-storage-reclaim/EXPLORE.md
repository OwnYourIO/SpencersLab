# EXPLORE.md — ad-402-chore-forgejo-runner-storage-reclaim

Landing checkout branch (declared fact, self-verified with
`git branch --show-current` in the scout's working directory):
`ad-402-chore-forgejo-runner-storage-reclaim` — a linked worktree off
`783ad8fd5`, NOT main, so this file is written here per the
`pipeline-conventions` EXPLORE.md contract (multi-scout shape: one named
section, appended-only).

## ad-402 scout

Scope: ground exact file locations + shapes for AD-402 ("forgejo-runner:
replicas 10→6 (gpu+dev) + builder.gc cap — reclaim ~1.4 TiB docker-data").
Facts only, each with file:line evidence. No plan proposed.

### 1. The two replicas slices (both currently `replicas: 10`)

- **gpu slice**: `services/gpu/prod/values.yaml:1384-1393` — top-level
  `forgejo-runner-gpu:` at :1384; the D57 comment at **:1387-1389** ("Owner
  ruling 2026-11-26 (cf-55 round-5 directive 5, D57 amends B1): replicas 10
  on one registration, capacity 1 per pod; the chart default stays single —
  both instances scale via their slices."); the override at :1390-1393
  (`app-template: controllers: runner: replicas: 10` — `replicas: 10` on
  **:1393**). Sibling key `runner.url: https://git.spencerslab.com` at
  :1385-1386 (comment :1378-1383 explains the appset top-level merge law).
- **dev slice**: `services/dev/prod/values.yaml:190-197` — top-level
  `forgejo-runner-dev:` at :190; D57 comment at **:191-193** (same ruling,
  "10 poller pods share one (uuid, token) registration"); `replicas: 10` on
  **:197** (the card's cited range :190-196 is one line short — the replicas
  line itself is :197). Sibling `runner.url: https://git.scifi.farm` at
  :198-209.
- **Chart each slice points at**: both aliases render
  `chart: forgejo-runner` — gpu entry `services/gpu/prod/values.yaml:145-148`
  (`chart: forgejo-runner` :148), dev entry
  `services/dev/prod/values.yaml:121-124` (`chart: forgejo-runner` :124).
  Chart default is single: `charts/forgejo-runner/values.yaml:198-199`
  (`type: statefulset`, `replicas: 1`), with the B1-as-amended comment at
  :192-197. The appset merges ONLY the top-level `<appName>` key into the
  release (law stated in both values files' comments: gpu :1378-1380, dev
  :186-189; chart header :70-75).

### 2. daemon.json render (dind-config ConfigMap) — today debug-only

- **Template**: `charts/forgejo-runner/templates/configmap-dind-config.yaml`
  (20 lines). Self-gates on `runner.backend == "docker"` (:1); ConfigMap
  named `{{ .Release.Name }}-dind-config` (:14);
  `reloader.stakater.com/ignore: "true"` annotation (:15-16, cf-159 D65);
  daemon.json rendered at **:18-19** as the single line
  `    {"debug": {{ eq true .Values.runner.dind.debug }}}` — confirmed the
  card's "carries only `debug` today".
- **Feeding values keys**: exactly one — `runner.dind.debug`
  (`charts/forgejo-runner/values.yaml:142-143`, default `false`), documented
  by the comment block :125-141 (MINIMAL-by-law: a key duplicating a dind
  arg flag is refused at reload; SIGHUP reload path; no pod restart). A
  `builder.gc` addition needs a NEW values key (none exists today — grep of
  the chart values finds no `builder`/`gc` key) and a template change at
  :18-19. The only dind flag that could collide is `--mtu=1450`
  (`charts/forgejo-runner/values.yaml:266-267`) — `builder.gc` is not in
  that collision class.
- **Mount shape**: `persistence.dind-config`
  (`charts/forgejo-runner/values.yaml:493-499`) — `type: configMap`,
  `advancedMounts` dind-only at `/etc/docker`, NO subPath (kubelet
  propagation is deliberate).

### 3. Test pins that go red on replicas 10→6 + daemon.json builder.gc

Harness shape: bash suites with embedded python3 legs, run as
`bash tests/services/<file>.sh` (helm lives at `~/.local/bin` — export PATH
first, per AGENTS.md Agent-shell tooling recipes).

- **gpu g2** — `tests/services/gpu-forgejo-runner.sh:290-291`: asserts
  rendered StatefulSet `spec.replicas == 10` (failure message cites the
  2026-11-26 D57 ruling); ok-line :305. **Breaks on replicas 10→6.**
  (VCT/labels legs :292-316 are unaffected by the replica count.)
- **gpu g7 byte-hunk** — same file:
  - **:802-804** defines `REPS4 = ('  app-template:', '    controllers:',
    '      runner:', '        replicas: 10')` — the byte-exact four-line
    hunk. Consumed by the dev-slice diff walk at :875-888 (`reps_moved`;
    removal of any REPS4 line is rejected at :879-881, add-side-only law;
    partial set rejected :887-888) and by the gpu leg at :1239-1259
    (`gshape`/`grem` removal rejection :1246-1248; add-set equality
    :1257-1258).
  - **Breaks on replicas 10→6 in both legs**: the diff now contains
    `-        replicas: 10` (matches REPS4 → removal check reddens) and
    `+        replicas: 6` (matches NOTHING → falls into the nonlab fence
    :1206-1207 / unsanctioned-content walk :865-870). Amendment must
    re-date REPS4 to the new value and re-cite the ruling.
  - **Breaks on the daemon.json change too**: the C22 debug-switch byte set
    `DEBUG_CM` at **:1003-1007** pins the exact template line
    `    {"debug": {{ eq true .Values.runner.dind.debug }}}` (:1006); any
    change to that line reddens the removal check (:1025-1026) and the
    stray/nonlab fences. `DEBUG_VALUES` (:995-999) pins the nine values
    keys — a new gc key under `runner.dind:` is new content the nonlab
    fence catches unless sanctioned.
- **dev t2** — `tests/services/dev-forgejo-runner.sh:549-560`: the
  slice-overlay render asserts `replicas == 10` (:555-556, D57-cited) plus
  the VCT set (:557-559). **Breaks on replicas 10→6.**
- **dev t18** — same file **:2036-2062**: static pin on
  `services/dev/prod/values.yaml` — `app-template.controllers.runner.replicas`
  must be `10` (:2054-2057). **Breaks on replicas 10→6.** (t19 :2064+ pins
  capacity stays 1 — unaffected by replica count.)
- **NOT in the card's list but goes red on the daemon.json change**: dev
  **t22** (`tests/services/dev-forgejo-runner.sh:2161-2274`) pins daemon.json
  to EXACTLY `{"debug": false}` / `{"debug": true}` (:2229-2239, "MINIMAL by
  law" message :2234-2235) — a `builder.gc` block in the render fails both
  equality checks. Also t16 :927-929 (host-render freedom from daemon.json)
  is unaffected by content, only by the self-gate.
- The dev suite has NO diff-based replicas byte-hunk (grep: only t18's
  static pin and a comment at :224); the REPS4 walks live in the GPU suite
  (which watches both services' diffs).

### 4. PVC / whenScaled settings (ordinals 6-9 cleanup)

- `charts/forgejo-runner/values.yaml:202-217` —
  `statefulset.persistentVolumeClaimRetentionPolicy.whenScaled: Delete`
  (:216-217), with the comment :203-215 recording: owner ruling 2026-12-05
  (disk-hygiene bundle §3.2); the scale-down shape that left the
  `gpu-forgejo-runner-gpu-10/-11/-12` data+docker-data PVC pairs behind
  with no pods; "Pairs predating this policy are owner-reclaimed by hand
  (probe and delete runbook: note §4)"; `whenDeleted` stays the library
  Retain default. Field verified against vendored app-template 5.0.1
  (enum Delete|Retain) per the comment. So ordinals 6-9's PVC pairs ARE
  auto-deleted by this policy on the replicas shrink; only the pre-policy
  -11/-12 pairs (and any other orphans) are the owner's by-hand leg.
- VCT shapes: `data` 2Gi globalMounts :223-228; `docker-data` 10Gi,
  dind-only advancedMounts at `/var/lib/docker`, local-path :234-240.

### 5. Prior research artifacts (existence only)

- `/tmp/opencode/forgejo-runner-storage/RESEARCH-gptr.md` — EXISTS
  (31004 bytes, mtime Dec 20 18:31).
- `/tmp/opencode/forgejo-runner-storage/RESEARCH-baseline.md` — EXISTS
  (15777 bytes, mtime Dec 20 18:22).
- Not summarized per the ask; both are outside the repo (machine-local
  /tmp path), so later agents on other machines must not assume them.