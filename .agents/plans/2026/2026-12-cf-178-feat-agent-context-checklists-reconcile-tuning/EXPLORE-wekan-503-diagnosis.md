# EXPLORE — WeKan MCP 503 diagnosis (read-only, 2026-12-08)

Scout run for the owner's question: "is it the MCP container or WeKan itself?"
Owner's hypothesis under test: **"it's only the MCP server."** **Verdict: false**
for the observed 503s. Nothing was mutated; no board was written; `readonly-*`
only; no `admin-*` was called.

## 1. Verdict

**WeKan core was down, not the MCP layer.** The `home` cluster's single node
`home-lab` **rebooted at 2026-12-08 19:46:53Z**; WeKan and its MongoDB went down
with it and WeKan was Ready again at **19:51:56Z** (a ~5-minute window). While
the WeKan pods had no ready endpoints, the ingress answered 503, and the
perfectly-healthy `dev-boards` MCP container faithfully relayed that upstream
503 as `WeKan 503 on /api/boards/...`.

**A second, unrelated failure was found and it is genuinely MCP-only:** the
**gpu** wekan tier (`mcp-wekan-readonly`, `mcp-wekan-admin`) is crash-looping
because its static `WEKAN_TOKEN` is rejected (`WeKan 401 on /api/user`). That
tier is not the surface the coordinator was using, and a crashed MCP container
cannot emit a `WeKan 503 on <path>` string at all — see §2.1.

State at observation time (`now = 2026-12-08T19:58:53Z`): `dev-boards` fully
working, WeKan core answering 200/401, gpu wekan tier still down, home cluster
still partially degraded (§4).

## 2. Evidence

### 2.1 The error text itself proves the MCP container was alive

Source-grounded, `containers/wekan-mcp/wekan_mcp/wekan.py`:

- `_sanitize_error()` (L39–49) builds `f"WeKan {status} on {path}{body_repr}"`
  — the exact shape the coordinator saw.
- It is called from `request()` **L208–213**, reached only after `_send()`
  returned a real `httpx.Response` with `status_code >= 400`.
- A container that is down, or one that cannot reach WeKan, takes a different
  branch: `_send()` L171–173 raises
  `WeKan network error on {method} {path}: {type(e).__name__}` — no status
  code, no `on <path>` shape.
- `_sanitize_error` appends `: <reason>` only when the body is a JSON dict
  carrying `reason`/`error`. The observed message had **no** reason suffix →
  the 503 body was not JSON → a proxy-level 503, not a WeKan JSON error.

So the message is only producible by a **running** wekan-mcp process that
received a real HTTP 503 from `WEKAN_BASE_URL`. "The MCP container is down"
is excluded by construction; "WeKan itself returned 503" is narrowed to
"whatever answers at `WEKAN_BASE_URL` returned 503" — resolved below.

### 2.2 MCP containers were alive (probed independently of WeKan)

| Probe | Result | Reading |
|---|---|---|
| `curl GET https://mcp.dev.scifi.farm/boards/mcp` | **400** `{"jsonrpc":"2.0","error":{"code":-32600,"message":"Bad Request: Missing session ID"}}` | dev-boards MCP is **up** and speaking MCP |
| dev cluster `pods_get mcp-boards-0` | Running **1/1**, `startedAt 2026-12-08T01:24:15Z`, restartCount **8**, image `wekan-mcp:v162` | Container did **not** restart during the 19:46–19:52 outage window — it was up the whole time |
| dev cluster `pods_log mcp-boards-0` | live uvicorn access log (`GET / 404` probe lines) | Process alive and serving |
| `curl GET https://mcp.gpu.spencerslab.com/wekan-readonly/mcp` | **503** body `no available server` (0.024s) | gpu tier has **no ready endpoints** — Traefik's own 503 |
| gpu `pods_list` | `mcp-wekan-readonly-0` CrashLoopBackOff r=291; `mcp-wekan-admin-0` CrashLoopBackOff r=290; `mcp-wekan-admin-56bcf9f6cb-bnk9q` CrashLoopBackOff r=339; `mcp-wekan-readonly-67b99f86d5-mdsms` Running **0/1** | Real MCP-layer outage, **on gpu only** |
| gpu `pods_log mcp-wekan-readonly-0 --previous` | `GET https://wekan.spencerslab.com/api/user "HTTP/1.1 401 Unauthorized"` → `ERROR wekan-mcp: startup failed: WeKan 401 on /api/user. Token invalid/expired or WITH_API is off.` exit 1 | Root cause of the gpu crash loop: rejected static bearer; `server.py` L59–67 validates at startup and `raise SystemExit(1)` on failure → never Ready → proxyrunner times out waiting for the StatefulSet |
| gpu `resources_get ExternalSecret/wekan-mcp` | `Ready=True SecretSynced @2026-12-07T23:43:53Z`, `refreshInterval: 1h` | Secret plumbing is fine — the **value** is bad, not the sync |
| gpu `resources_get StatefulSet/mcp-wekan-readonly` | `replicas 1`, `ready 0`, `observedGeneration 5` | Zero ready replicas → the ingress 503 above |

The gpu crash loop is self-sustaining and independent of WeKan's health: it was
still crashing at 19:55–19:58Z, minutes **after** WeKan recovered, and WeKan now
answers `/api/user` with 401 to *unauthenticated* callers while `dev-boards`
authenticates fine (login-mint works) — so `WITH_API` is on and the gpu tiers'
token specifically is dead.

### 2.3 WeKan core was down, and is up now (probed independently of MCP)

| Probe | Result |
|---|---|
| `curl GET https://wekan.spencerslab.com/` | **200** (19:58Z, Meteor HTML) — core app up **now** |
| `curl GET https://wekan.spencerslab.com/api/user` | **401** `{"error":"Unauthorized"}` — API layer answering |
| `curl GET https://boards.spencerslab.com/` | **200** |
| `curl GET https://git.spencerslab.com/` | **200** — Forgejo fine, not conflated |
| home `pods_get home-wekan-67c5fc8769-457mx` | Ready=True `lastTransitionTime 2026-12-08T19:51:56Z`; container `startedAt 2026-12-08T19:51:36Z`; `lastState.terminated` reason `Error` exit **1** finished **2026-12-08T19:50:11Z**; restartCount 13; `lastMsg`: `WeKan: Node heap limit 1228 MiB (60% of available memory, capped at 4096 MiB).` |
| home `pods_get home-mongodb-0` | Ready=True **19:50:24Z**; container `startedAt 19:49:47Z`; last termination exit **143** (SIGTERM) at 19:49:45Z; restartCount **132** |
| home `events_list` | `Node/home-lab` **Rebooted** `2026-12-08 19:46:53Z` — "Node home-lab has been rebooted, boot id: 611918b9-d2be-4c72-8afe-b2db6f17cb05"; `Starting kubelet` 19:46:52; **42 × SandboxChanged** 19:46:54–19:46:57 across argocd, home-boards, home-immich, node-exporter, bitwarden-cli et al. |

Home is a **single node** (`home-lab`, 10.0.3.78, k3s v1.37.1, openSUSE
MicroOS) — one node reboot is a full cluster outage for everything it hosts,
including both WeKan instances and their MongoDB.

Re-verified through the same MCP surface the coordinator used, after recovery
(reads only, no board writes):

- `dev-boards.list_boards` → `[{"id":"TNQJ2BrXenZovngTS","title":"AI-Dev"}]`
- `dev-boards.list_lists(TNQJ2BrXenZovngTS)` → full list set (Not Started,
  Executing, Review, Rework, Finished, …) — the endpoint that returned 503
- `dev-boards.list_comments(b6cg9XYGMe8MqLWF8)` → comments returned — the
  exact path from the failure message
- `dev-boards.get_card(6fQXgNuvByJCyxvrJ)` → `Pipeline Control` present,
  description carries `pipeline_cap: 1` — the control card survived the reboot

**New failure mode, matches neither row of the skill's table.** The
`skills/wekan-mcp/SKILL.md` failure-mode table offers "server alive but slow /
stale MCP session id" and "server id absent from the session's MCP catalog".
This is neither: no timeout, no dropped write, catalog present and tools
callable. It is a **third** shape — *a healthy MCP server relaying an upstream
WeKan/ingress 5xx*: every tool on every endpoint fails identically with
`WeKan <status> on <path>`, MCP health is perfect, and the board is unreachable.
Distinguish it from the crashed-tier 503 by whether a WeKan `/api/...` path is
named: a dead MCP tier surfaces as a bare proxy 503 `no available server`, or
in this harness as `MCP server "readonly-global-wekan" lost its connection:
Version negotiation probe failed: getaddrinfo ENOTFOUND
mcp-mcp-wekan-readonly-headless.default` (observed live). Both mean "the MCP
endpoint has no ready pod"; neither carries a WeKan path.

## 3. Topology correction (the launch brief was wrong on one point)

The brief said the WeKan **app** runs on the gpu cluster. It does not. Grounded
from this repo:

| Piece | Where | Evidence |
|---|---|---|
| WeKan app (bot instance, `wekan.spencerslab.com`, `WITH_API=true`) | **home** cluster, ns `default`, pod `home-wekan-*`, image `wekan:v12.99` | `services/home/prod/values.yaml` L283–342 (`wekan:` block, `WITH_API` env); live pod |
| WeKan app (human instance, `boards.spencerslab.com`) | **home**, pod `home-boards-*` | same file L343–387; live pod |
| MongoDB both share | **home**, `home-mongodb-0` (`mongodb://home-mongodb:27017`) | same file L299, L317 |
| `dev-boards` MCP (`mcp.dev.scifi.farm/boards`) | **dev** cluster, ns `default`, StatefulSet `mcp-boards` + proxyrunner Deployment `mcp-boards-66446d954` | `services/dev/prod/values.yaml` L483–519; `charts/hivetools/templates/generic-mcpserver.yaml` L7–8 (`name: mcp-{{ $name }}`, ns `default`) |
| `wekan-readonly` / `wekan-admin` MCP (`mcp.gpu.spencerslab.com/...`) | **gpu** cluster, ns `default`, StatefulSets `mcp-wekan-readonly` / `mcp-wekan-admin` | `services/gpu/prod/values.yaml` L1137–1194; live pods |

`WEKAN_BASE_URL` is hardcoded `https://wekan.spencerslab.com` on both gpu tiers;
on dev it arrives from the Bitwarden LOGIN item's URI field
(`services/dev/prod/templates/secret-wekan-mcp.yaml`) — values deliberately pin
no host ("dev has no local wekan", decision 2026-10-24), so the dev target is
data, not repo-readable. All three tiers front the **same** WeKan instance, so
any WeKan outage degrades all three at once.

## 4. Timeline

| Time (UTC) | Event | Source |
|---|---|---|
| ≤19:46:52 | Everything normal; coordinator's card creates/labels/edges succeed | its report + §2.3 re-read |
| **19:46:52** | kubelet `Starting` on `home-lab` | home events |
| **19:46:53** | **`Node/home-lab` Rebooted**, boot id `611918b9-…` | home events |
| 19:46:53–19:47:36 | 42 × `SandboxChanged`, containers recreated cluster-wide | home events |
| 19:47–19:48 | CSI `FailedMount` (immich, karakeep: `driver name …` unregistered), `bitwarden-cli` startup probe refused, 4 × SecretStore `InvalidProviderConfig` (`dial tcp 10.43.6.237:8087: connect: connection refused`) | home events |
| ~19:47 → 19:51:56 | **WeKan unavailable** — no ready endpoints behind `wekan.spencerslab.com` → ingress 503. This is the coordinator's failure window | §2.3 |
| 19:49:45 / 19:50:24 | `home-mongodb` back (exit 143 → started 19:49:47Z → Ready 19:50:24Z) | home pod status |
| 19:50:11 / 19:50:31 | WeKan bot container dies (exit 1); human instance `Back-off restarting failed container boards` | home pod + events |
| **19:51:36 → 19:51:56** | WeKan container restarted → **Ready** → ingress 503 clears | home pod status |
| 19:55:48–19:58:36 | gpu `mcp-wekan-{readonly,admin}-0` still pulling `v162` and `Back-off restarting failed container mcp` — unaffected by WeKan's recovery | gpu events |
| 19:58:13 | `home-audio-ad-detection` startup probe **still failing with 503**; `home-privatebin` and `home-rallly` still CrashLoopBackOff (r=5) | home events + pods |
| 19:58:53 | All four `dev-boards` reads succeed | §2.3 |

**Earliest timestamp that explains the onset: 2026-12-08 19:46:53Z**, the
`home-lab` reboot. Nothing in the repo explains it — no commit in the window
(`git log --since=2026-12-05` is all cf-178 docs commits), and the failure
spans every workload on the node, not just WeKan. MicroOS is a
transactional-update distro and `/var/log/transactional-update.log` plus
`updateTestcase-2026-12-02-16-41-26/` exist on the node's log dir listing — an
auto-update reboot is the leading candidate but is **not proven here**.

## 5. Blast radius

**Would a WeKan outage independently break the hourly reconcile walk? Yes —
and it breaks it safely (stops, never over-spawns).** The walk's every input is
a `dev-boards` read: the `Rework → Not Started → Low Priority` walk,
`get_card` claim confirmation, `preload_board`, and the `Pipeline Control`
card's `pipeline_cap` line. Per the `boards` skill, "an unavailable board
check" is one of the sanctioned tick stops → marked no-work + archive, no
alert. The cap itself fails closed (default `1` when the card/line can't be
read); only the `Pipelines` checklist filter fails open (`all-active`), and it
is never reached when the board read fails outright. So today's blip cost at
most one skipped tick; it could not cause concurrent overspawn.

Currently the walk is stopped for the unrelated `loopFingerprint` approval
(`.agents/loops/card-reconcile.md` ships `enabled: false` per cf-178 rulings
5+6 / Ruling 2), so nothing was consuming the board during the window anyway.

**Control card verified alive after the reboot:** `6fQXgNuvByJCyxvrJ`
`Pipeline Control` reads back with `pipeline_cap: 1` and the five-item
`Pipelines` checklist semantics intact (§2.3).

**Other consumers of this board / instance, all hit by a WeKan outage:**
- `agent-board-coord{,-local,-pr}` intake and the card-runner prompt hook's
  board prefetch; `/wekan-board-context` collector; `/pipeline-boards*` walks.
- `agent-board` worker (its only MCP grant is `dev-boards`).
- `/wekan-board-provision` + `scripts/provision-board.py`.
- The **fallback path is also down**: `readonly-global-wekan` /
  `admin-global-wekan` are the coord family's gpu-tier fallbacks (cf-126
  grant) and both are crash-looping — so during a WeKan blip there was **no**
  working alternate route to the board, and there still isn't one for the gpu
  tiers even though WeKan recovered. This is the finding with the longest tail.
- Humans on `wekan.spencerslab.com` / `boards.spencerslab.com` (same Mongo),
  plus any rules-engine automation on that instance.

**Wider than WeKan:** the same reboot took down the rest of the home cluster —
ArgoCD (all components), `bitwarden-cli` and every home SecretStore (secret
refresh broken for ~2 min), immich and karakeep (CSI volumes unmounted),
actualbudget, ledfx, node-exporter. At 19:58Z `home-privatebin` and
`home-rallly` were **still** in CrashLoopBackOff and
`home-audio-ad-detection` still failing its startup probe with 503. WeKan's
503 was the visible symptom of a whole-node event.

## 6. Cheapest next step for the owner (ordered by effort)

1. **Nothing for the 503.** Self-healed at 19:51:56Z and re-proven working at
   19:58:53Z through the exact failing paths. Just re-run the coordinator's
   board writes. Zero cost. (Caveat: I verified **reads** only — writing to a
   board was out of scope for this run. The first write is the real retest.)
2. **Fix the gpu wekan MCP tier** (the only thing still broken, and it needs a
   credential, not a restart). Observed names, gpu cluster, namespace
   **`default`**: StatefulSets **`mcp-wekan-readonly`** and
   **`mcp-wekan-admin`**; their proxyrunner Deployments
   `mcp-wekan-readonly-67b99f86d5` / `mcp-wekan-admin-56bcf9f6cb`; Secret and
   ExternalSecret **`wekan-mcp`** (`bitwardenIds.wekan-mcp`). Re-mint a bearer
   for the WeKan service user (`POST /users/login` on
   `https://wekan.spencerslab.com`) and put it in that Bitwarden item; ESO
   refreshes hourly. A restart is not required — the container re-validates on
   its next backoff tick (~5 min) — but to hurry it along:
   `kubectl -n default rollout restart statefulset mcp-wekan-readonly mcp-wekan-admin`
   **Do not restart anything for the 503**; it would have achieved nothing.
3. **Home node hygiene.** Establish why `home-lab` rebooted (MicroOS
   transactional update vs. manual vs. host event) and decide whether an
   unannounced single-node reboot is acceptable for the board that drives the
   pipeline. Then clear the leftovers: `home-privatebin`, `home-rallly`
   (CrashLoopBackOff), the CSI driver that left immich/karakeep volumes
   unmounted, and `home-audio-ad-detection` (still 503 on its startup probe).
4. **Optional hardening, once the above is settled.** `server.py` L59–67 exits
   the process when `validate()` fails, so one bad token turns an MCP tier into
   a permanent CrashLoop with no signal to anyone; and `boards` (admin tier)
   survives an outage only because it login-mints lazily-ish at startup. Worth
   a card: alert on `mcp-wekan-*` not-Ready, and consider whether the gpu tiers
   should ride the same username/password pair as `dev-boards` instead of a
   static long-lived bearer (WeKan keeps old tokens valid forever — issue
   #1437 — so a static bearer is also the weaker design).

**If the owner wants the 503's provenance proven from inside the pod** (no tier
grants exec, including `admin-*`, by design) — the command, for them to run:

```bash
kubectl -n default exec mcp-boards-0 -- \
  python -c "import httpx;r=httpx.get('https://wekan.spencerslab.com/api/user',timeout=10);print(r.status_code, r.text[:120])"
```

Expected today: `401 {"error":"Unauthorized"}` (path alive). During the window
it would have printed `503 no available server`.

## 7. Commands run (all read-only; failures included)

| Command / call | Result |
|---|---|
| `curl -o /dev/null -w '%{http_code}' GET` × 6 (`wekan.spencerslab.com/`, `/api/user`, `boards.spencerslab.com/`, `mcp.dev.scifi.farm/boards/mcp`, `mcp.gpu.spencerslab.com/wekan-readonly/mcp`, `git.spencerslab.com/`) | `200`, `401`, `200`, `400 (Missing session ID)`, **`503 no available server`**, `200` |
| `readonly-{home,gpu,dev}-kubernetes.pods_list_in_namespace(default)` + `pods_list` — first attempt | returned `{columns,items,…}` not a list → my parser yielded 0 rows; **re-run corrected**. Negative result, no cluster fault |
| same, corrected | home 97 pods, gpu 94, dev 95; the wekan/mcp/notRunning tables in §1/§2 |
| `readonly-home-kubernetes.pods_get` `home-wekan-67c5fc8769-457mx`, `home-mongodb-0` | timestamps in §2.3 |
| `readonly-home-kubernetes.resources_list` Node | `home-lab` Ready, 2y264d, single node |
| `readonly-gpu-kubernetes.pods_get` + `pods_log --previous` for `mcp-wekan-readonly-67b99f86d5-mdsms`, `mcp-wekan-admin-56bcf9f6cb-bnk9q` | proxyrunner `statefulset applied but failed to become ready: timed out waiting for the condition`; `workload started successfully` → `transport is no longer running, attempting automatic restart` + panic stack |
| `readonly-gpu-kubernetes.pods_log mcp-wekan-readonly-0 --previous` | the decisive `WeKan 401 on /api/user` startup failure |
| `readonly-gpu-kubernetes.pods_log mcp-wekan-admin-0 --previous` | `unable to retrieve container logs for containerd://d2c79…` — negative, container recycled too recently |
| `readonly-dev-kubernetes.pods_get/pods_log mcp-boards-0` | Running 1/1, up since 01:24:15Z; uvicorn access log only |
| `readonly-home-kubernetes.events_list` (300 then 400) | 42 SandboxChanged, `Rebooted` 19:46:53, probe failures, span 18:49:00–19:59:08 |
| `readonly-gpu-kubernetes.events_list` | gpu wekan BackOff/Pull/probe failures 19:42–19:58 |
| `readonly-home-kubernetes.nodes_log(home-lab,"kubelet")` | returned a **directory listing of `/var/log`**, not kubelet logs (the MCP proxy serves the kubelet log proxy differently on k3s/MicroOS). Negative — did not use it; note `/var/log/transactional-update.log` exists for the owner |
| `readonly-gpu-kubernetes.resources_get` ExternalSecret `wekan-mcp`, StatefulSet `mcp-wekan-readonly` | `Ready=True SecretSynced @2026-12-07T23:43:53Z`; `ready 0/1` |
| `dev-boards.list_boards` / `list_lists` / `get_card` / `list_comments` (reads) | all succeed at 19:58:53Z |
| `readonly-global-wekan.list_boards` | failed: `getaddrinfo ENOTFOUND mcp-mcp-wekan-readonly-headless.default` — the gpu tier being down, from the client side |
| `git log --oneline -12 --since=2026-12-05`, `git rev-parse --abbrev-ref HEAD` | all cf-178 docs commits; branch `cf-178-feat-agent-context-checklists-reconcile-tuning`. No infra change in the window |

No `admin-*` server was called. No restart, scale, delete, exec, port-forward,
or board write was performed. No file outside this ticket folder was touched.
