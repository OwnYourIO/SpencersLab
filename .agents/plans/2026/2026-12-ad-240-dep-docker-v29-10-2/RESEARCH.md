# RESEARCH.md — AD-240: docker 29.9.3-dind → 29.10.2-dind (Renovate PR #35)

Written by `agent-research` (gpu-ai/route:research-easy), 2026-12-15. Two rounds per the plan's
Research section: (1) external changelog source + the rule shape C01 dev's, (2) the 29.9.3 → 29.10.2
change analysis with a merge recommendation for PR #35 (human-owned).

## TL;DR

- The served image carries **no OCI source label at all** (config blob `Labels: null`), and
  Renovate's curated source-urls map has **no `docker` entry** — so PR #35 has no changelog
  material because there is no resolvable source, one notch worse than the plan's assumed
  docker-library/docker-label shape. Rule is unambiguously needed.
- moby release tags are `docker-v29.10.2`-style; dep version `29.10.2-dind` matches **none** of the
  four 45.28.5 matcher paths → **link-only ceiling**; `sourceUrl` + `changelogUrl` (Q1 shape
  confirmed, node/mariadb pattern). Never `extractVersion` (AD-207 vanished-PR lesson).
- 29.9.3 → 29.10.2 spans v29.10.0/.1/.2: two security releases, incl. CVE-2026-135124
  (docker cp read-only-bind-mount → host write) — directly relevant to a CI daemon. The one
  "breaking change" (v29.10.0 insecure-registries/loopback) does not fire: this repo sets no
  `insecure-registries` (daemon.json is `{"debug": …}` only).
- gid 2375 re-discharge: docker-library's cli template still runs `addgroup -g 2375 -S docker`
  (now on alpine 3.25, values.yaml comment says 3.24 — stale, gid unchanged). `29.10.2-dind`
  exists on Hub (pushed 2026-12-11, multi-arch, alpine variant).
- **Recommendation for PR #35: SAFE TO MERGE** — security-positive, no config-breaking change,
  contract surfaces (`--mtu=1450` args, socket probes, CMD [], VOLUME) untouched. Merge is
  human-owned; the gid-2375 stamp re-discharge + suite re-pins ride the merge per plan OQ-2.

## Round 1 — external changelog source

### 1.1 The image carries NO source label (corrects the plan's premise)

- Docker Hub tag API for `library/docker/29.10.2-dind`: active multi-arch OCI index
  (amd64/arm64/arm/v6/v7/ppc64le/s390x/riscv64), pushed 2026-12-11, index digest
  `sha256:ff6bd2b6…881`. [S1]
- The amd64 child's **config blob has `Labels: null`** — read live from
  `registry-1.docker.io` (token → index → amd64 manifest → config; config `created`
  2026-12-11T01:10:46Z). [S2]
- docker-library/docker's `Dockerfile-cli.template` / `Dockerfile-dind.template` carry **no
  `LABEL` directive**, and neither `generate-stackbrew-library.sh`, `update.sh`, `ci.yml` nor
  `verify-templating.yml` inject one. [S3][S4]
- **Implication:** this is NOT the AD-214 wrong-repo-label trap (no label to be wrong); it is
  label-absence. Renovate's docker datasource resolves `sourceUrl` from the image's OCI labels;
  with none present the resolved sourceUrl is empty → no release fetch is even attempted. The
  plan's premise ("OCI label names docker-library/docker") is refuted in its detail — the rule
  verdict is unaffected (the rule is needed either way), but the rule description should say
  "no source label" not "wrong-repo label".

### 1.2 Renovate's curated map has no docker/docker entry

`lib/data/source-urls.json` at tag **45.28.5** (the running version — `data/source-urls.json`
404s at that tag and on main): the `docker` bucket has ~37 entries (adminer, node, traefik,
dotnet runtime/sdk, …) and **no bare `docker` key**. [S5] So the datasource has neither label nor
curated fallback → nothing resolves.

### 1.3 Upstream release channel: moby GitHub Releases, tag family `docker-vN`

- docker-library/docker publishes **zero GitHub releases** (API returns `[]`). [S6]
- docker/docker (moby) publishes releases with the body as the de-facto changelog; tag_names in
  the window are `docker-v29.10.0`, `docker-v29.10.1`, `docker-v29.10.2` (release *names*
  `v29.10.x`; there is no root CHANGELOG file consumed here). [S7]

### 1.4 Matcher analysis — link-only ceiling (45.28.5 source, read directly)

`lib/workers/repository/update/pr/changelog/release-notes.ts` @ 45.28.5 [S8]:

1. `getExactReleaseMatch` — regex `(?:^|/)(?:<namePatterns>)[@_/-]v?29\.10\.2-dind` against tags:
   `docker-v29.10.2` contains no `-dind` → no match.
2. Fallback `r.tag === version || r.tag === 'v'+version || r.tag === gitRef || r.tag === 'v'+gitRef`
   — `docker-v29.10.2` equals none of `29.10.2-dind`, `v29.10.2-dind`, gitRef variants → no match.
3. `extractVersion` path — absent from the rule (and forbidden by the AD-207 vanished-PR lesson).

→ `matchedRelease` undefined → no embedded notes, not even compare links (the cf-166 wekan
finding class). **Ceiling: link-only.** Nuance worth recording: the `docker-v` prefix would be
harmless — `docker-v29.10.2`.endsWith-bare-`29.10.2` matches if the version had no `-dind`
suffix; it is the `-dind` suffix alone that breaks every path, and no legal config bridges it.

### 1.5 Rule-shape verdict (C01's input)

**Confirmed: `sourceUrl` + link-only `changelogUrl`** — the plan's Q1 best guess stands, node
(index 38) / mariadb (index 30) pattern:

```json
{
  "description": "<docker dep: no OCI source label on the served image + no curated source-url
    entry, so nothing resolves; moby GitHub Releases are the only viable source and the tag
    family (docker-v29.10.2 vs dep 29.10.2-dind) matches no 45.28.5 matcher path — link-only
    ceiling (AD-207/AD-214 pattern). NEVER extractVersion here.>",
  "matchDatasources": ["docker"],
  "matchPackageNames": ["docker"],
  "sourceUrl": "https://github.com/docker/docker",
  "changelogUrl": "https://github.com/docker/docker/releases"
}
```

`sourceUrl` alone would fetch the release list and match nothing (wasted fetch, zero visible
gain); `changelogUrl` is pure PR-body link rendering (AD-214 finding) — it is the only key that
produces a visible artifact at this ceiling. Standing policy (owner directive 2026-12-14)
applies: add without asking. Insert at index 40, before catthehacker (tail-position law);
count 41 → 42, pair-whole re-pins in the same commit.

## Round 2 — 29.9.3 → 29.10.2 change analysis

Window: current pin `29.9.3-dind` (moby v29.9.3, 2026-11-03) → `29.10.2-dind`. Stable releases in
between: **v29.10.0** (2026-11-16), **v29.10.1** (2026-11-24), **v29.10.2** (2026-12-10, marked
Latest). [S7]

### 2.1 v29.10.0 [S9]

- **⚠️ "Potential breaking change" — insecure-registries/loopback (moby#53868):** with
  `insecure-registries` explicitly configured, loopback (127.0.0.0/8, ::1/128) is no longer
  auto-insecure. **Does not fire here:** the chart ships no such key — the only daemon.json the
  dind sidecar receives is `{"debug": <bool>}` (templates/configmap-dind-config.yaml, cf-159 C22
  minimal-key law), and with `insecure-registries` omitted "loopback registries remain insecure
  by default". Verified by grep: no `insecure`/`registry-mirror`/`storage-driver` anywhere in
  charts/forgejo-runner, tests/services/dev-forgejo-runner.sh, services/dev. [S10]
- Engine API spec → OpenAPI 3.2 (moby#53630): tooling-file change only; nothing in this repo
  consumes api/swagger.yaml.
- New: experimental daemon-managed jobs (opt-in extension flag — inert), containerd config
  files under `/etc/docker/containerd.d/` (unused), `restarting` attribute on die events.
- Fixes with repo relevance: **AppArmor/seccomp default profiles block obsolete socket families
  (moby#54093)** — a hardening tightening; dind runs `privileged: true` so profile deltas are
  moot for the sidecar itself. docker0-interface-deleted-on-restart fix (moby#54157, user-managed
  bridge only — not our config). Several nftables-backend fixes (backend default unchanged —
  still iptables unless configured; the dind image's iptables-legacy symlink farm is untouched).
  runc → 1.5.3 (static binaries), BuildKit → 0.35.0, Go → 1.27.4. Rootless fixes (irrelevant —
  privileged dind). API version → 1.57 (forgejo-runner talks the socket, version-negotiated).

### 2.2 v29.10.1 — SECURITY release [S11]

- **CVE-2026-135844** (GHSA-ffh6-8jcg-cjmw): unbounded reads parsing user/group/ID-mapping files
  (moby/sys/security).
- **CVE-2026-135124** (GHSA-vfmq-r373-x89f): a process in a running container could make a
  read-only bind mount writable while `docker cp` copied files into it, letting copied files
  modify the host directory behind the mount. **Most relevant CVE of the window** — this daemon
  serves Forgejo CI jobs (untrusted PR code) over a pod-shared socket; the trust-boundary note
  in values.yaml (cf-6/cf-97) is exactly this surface.
- AppArmor default-profile fix for `kernel.apparmor_restrict_unprivileged_unconfined=1` hosts
  (moby/profiles#58, moby#54271) — positive for recent-Ubuntu nodes.
- BuildKit → 0.35.1 (fixes "invalid Read on closed Body" build-context failures with
  `Expect: 100-continue` — a real build-lane flake class); networking race fixes.

### 2.3 v29.10.2 — SECURITY release [S12]

- **CVE-2026-115540** (GHSA-336h-j2jj-g2qg): Windows junction handling — N/A on linux dind.
- **BuildKit 0.35.2 carries nine CVE fixes** (state-dir escape writes GHSA-43mw-2ggh-m759 /
  GHSA-vwjg-v86h-w7hx, daemon-crash classes, **build-cache poisoning** via ambiguous Git refs
  GHSA-2mhm-hpgm-wp93 / inconsistent Git tag metadata GHSA-9524-c648-7r6j, signed-tag append
  GHSA-q3w6-f9jc-6rqw) — build-cache poisoning matters for a shared CI daemon.
- golang.org/x/net CVE-2026-97044/97047 (CPU-exhaustion), x/crypto SSH-cert fixes, gRPC
  resource-leak fix, Go → 1.27.5, PQ TLS for the CLI, containerd static → 2.4.3.

### 2.4 dind-contract re-checks (C17 stamp law items)

- **gid 2375:** docker-library `Dockerfile-cli.template` (master, read 2026-12-15) still runs
  `addgroup -g 2375 -S docker`; base is now `alpine:3.25` — values.yaml's stamp comment says
  "alpine 3.24" (stale by one alpine bump; **gid unchanged**). The dind variant is
  `FROM docker:<ver>-cli` so it inherits the group. [S3]
- **Entrypoint/args contract:** `Dockerfile-dind.template` — `ENTRYPOINT ["dockerd-entrypoint.sh"]`,
  `CMD []` — unchanged shape: chart args (`--mtu=1450`) still land on dockerd, socket probes
  (`test -S /var/run/docker.sock`) and `VOLUME /var/lib/docker` / `EXPOSE 2375 2376` untouched.
  [S4] This matches test t2's "declares no Cmd" claim (CMD is the empty list).
- **Embedded containerd:** the dind template excludes the containerd binary from the tarball for
  all versions except 29.8.2 (moby#53388) — already true at the current 29.9.3 pin; unchanged.
- **Image existence/variant:** `29.10.2-dind` live on Hub, pushed 2026-12-11, multi-arch, and the
  dind template's `FROM alpine:3.25` chain confirms the **alpine variant**. A plain `29.10.2` tag
  also exists (pushed 2026-12-13) — the plan's "bridge family" question — but it is irrelevant to
  the matcher: the dep version Renovate tracks is the `-dind` tag string. [S1][S13]
- Daemon flags/defaults: no storage-driver, cgroup v1/v2, or iptables-backend default changes in
  any of the three releases (nothing in the notes touches them). moby#54017 (the 29.9.3-era gid
  incident) stays fixed — it predates the current pin.

### 2.5 Risk assessment and recommendation

| Surface | Verdict |
|---|---|
| `--mtu=1450` args / entrypoint | Untouched (CMD [] + dockerd-entrypoint.sh) |
| Socket probes / gid 2375 / supplementalGroups | Untouched (addgroup line intact; comment's alpine version stale only) |
| daemon.json `{"debug":…}` | Untouched key; v29.10.0 breaking change gated on `insecure-registries`, which is never set |
| Storage driver / cgroup / iptables backend | No default changes in window |
| Seccomp/AppArmor | Tightened (moby#54093) — privileged dind unaffected; net-positive |
| Security | Two security releases; CVE-2026-135124 + BuildKit cache-poisoning fixes are materially relevant to a CI daemon |

**Recommendation: SAFE TO MERGE.** No configuration change is required; the change is security-
positive on the exact surface (shared CI daemon, untrusted job code) this pod exists to serve.
The merge carries the re-pin legs per the plan's deferral: values.yaml tag, dev-forgejo-runner.sh
t2/t13/t21 expectations, and the C17 stamp comment re-discharge (update the alpine-version note
to 3.25 while re-affirming gid 2375). PR merge/close stays human-owned.

## Contradictions & corrections

- **Plan premise vs measurement:** plan assumed "the image's OCI label names docker-library/docker
  (AD-214 no-releases build-repo class)". Measured: **no label at all** (S2) and no curated entry
  (S5). Same rule verdict, different mechanism — worth one clause in the rule description and the
  PR comment so the next reader doesn't go looking for a wrong-repo label.
- **values.yaml staleness (minor):** stamp comment says the cli base is "alpine 3.24"; master's
  template says 3.25. gid law unaffected. Ride the merge-time stamp re-discharge.
- **AD-214 non-transfer:** its embedded-notes result relied on family match (`3.22.2` ↔ `v3.22.2`);
  here `29.10.2-dind` ↔ `docker-v29.10.2` matches nothing (S8) — the AD-207 link-only ceiling
  applies, not the AD-214 embed.
- cf-166's caution stands: its round-1 matcher claim was refuted by AD-207; this round re-derived
  the matcher from the 45.28.5 source directly (S8), so the ceiling claim is source-grounded, not
  precedent-borrowed.

## Adjacent

- The dind sidecar is a plain daemon (the launch brief's "registry mirror/cache sidecar" phrasing
  doesn't match the chart — there is no mirror sidecar; docuum is the GC sidecar). No mirror
  config exists to break under v29.10.0's registry change.
- Renovate data-file relocation: `data/source-urls.json` moved to `lib/data/source-urls.json` by
  45.28.5 (and 404s on main's old path) — future rounds should fetch the tag-pinned path.

## Open questions

- **OQ-R1 (non-blocking):** the gid-2375 verification used master's cli template, not the exact
  docker-library commit that built `29.10.2-dind` (2026-12-11) — GitHub commit-history API was
  rate-limited at read time. The template's `addgroup -g 2375 -S docker` line has been stable
  across many releases and the merge-time stamp re-discharge re-verifies against the then-current
  template anyway; recorded as a best-guess continuation, no question needed.
- Plan Q2 (pre-staging the bump) — research adds no new force either way; the OQ-2 "NO" guess
  stands (security-positive change strengthens "merge the Renovate PR as-is" over pre-staging).

## Sources

- [S1] Docker Hub tags API, `library/docker/29.10.2-dind` — fetched 2026-12-15 (tag active, multi-arch index, pushed 2026-12-11).
- [S2] `registry-1.docker.io` config blob for the amd64 child of `29.10.2-dind` — fetched 2026-12-15 (`config.Labels: null`, created 2026-12-11T01:10:46Z).
- [S3] https://raw.githubusercontent.com/docker-library/docker/master/Dockerfile-cli.template — fetched 2026-12-15 (alpine:3.25, `addgroup -g 2375 -S docker`, no LABEL).
- [S4] https://raw.githubusercontent.com/docker-library/docker/master/Dockerfile-dind.template — fetched 2026-12-15 (FROM docker:<ver>-cli, ENTRYPOINT dockerd-entrypoint.sh, CMD [], VOLUME/EXPOSE, containerd exclusion since 29.8.2, iptables-legacy farm).
- [S5] https://raw.githubusercontent.com/renovatebot/renovate/45.28.5/lib/data/source-urls.json — fetched 2026-12-15 (docker bucket, no bare `docker` key).
- [S6] `https://api.github.com/repos/docker-library/docker/releases` — fetched 2026-12-15 (`[]`).
- [S7] `https://api.github.com/repos/docker/docker/releases?per_page=30` — fetched 2026-12-15 (tag_names `docker-v29.10.0/.1/.2`, dates, prerelease flags).
- [S8] https://raw.githubusercontent.com/renovatebot/renovate/45.28.5/lib/workers/repository/update/pr/changelog/release-notes.ts — fetched 2026-12-15 (`getReleaseNotes` matcher: getExactReleaseMatch regex + four equality paths + extractVersion path).
- [S9] https://github.com/docker/docker/releases/tag/docker-v29.10.0 — fetched 2026-12-15 (full body: insecure-registries breaking change gated on explicit config, moby#53868; OpenAPI 3.2; moby#54093; runc 1.5.3; BuildKit 0.35.0).
- [S10] Repo grep (charts/forgejo-runner/, tests/services/dev-forgejo-runner.sh, services/dev) + templates/configmap-dind-config.yaml — 2026-12-15 (daemon.json is `{"debug": …}` only; no insecure-registries/storage-driver/registry-mirror anywhere).
- [S11] https://api.github.com/repos/docker/docker/releases/tags/docker-v29.10.1 — fetched 2026-12-15 (CVE-2026-135844, CVE-2026-135124, AppArmor fix, BuildKit 0.35.1).
- [S12] https://github.com/docker/docker/releases/tag/docker-v29.10.2 — fetched 2026-12-15 (full body: CVE-2026-115540, BuildKit 0.35.2 nine-CVE list incl. cache-poisoning GHSAs, x/net CVEs, containerd 2.4.3).
- [S13] Docker Hub tags API, `library/docker/29.10.2` — fetched 2026-12-15 (plain tag exists, pushed 2026-12-13).
- Local: `skills/dependency-management` (AD-207/AD-214 prior art, matcher paths, standing policy); plan file + DECISIONS.md + CARD.yaml in this folder.