# PLAN: GPU hardware metrics — hwmon+DRM on the gpu cluster, host-side CPU power on pve-svr
feature: 2026/2026-12-feat-gpu-hw-exporters
plan: 2026-12-05-feat-gpu-hw-exporters.md
card: none — non-board run (manual chat launch), see DECISIONS D2.

Drafted 2026-12-05 by `agent-plan` from the owner's ask ("CPU temperature, fan speed, power
consumption for the pve-svr / gpu machines … signs a broken BMC on my H12SSL-i … add the rapl and
amd exporters to the gpu cluster"), grounded in EXPLORE.md (repo + live-cluster receipts),
RESEARCH.md Ask A (exporter mechanics) and Ask B (owner-facing BMC triage), and DECISIONS D1–D6.
`plan_status: planning` — the owner approves in the coordinator session; nothing here is approved
until that pause.

**Replan round 2026-12-05** (post-approval; the owner's scope rulings (a)IN / (b)follow-up-card /
(c)IN at the pause, per `STATE.approval.scope_rulings` + DECISIONS D13): **C04** (ROCm
device-metrics-exporter deployment, vendored raw manifests) and **C05** (device-plugin capacity
hygiene: orphan-DS prune note + W7900 characterization) are added; **C03 moves to wave 3** and its
note gains the C04 post-deploy receipt leg + a pointer to C05's note — the scope extension the
approval note authorizes; C01–C02 are byte-untouched and C03 otherwise intact (D14–D18).
`plan_status` stays `approved` — the extension was approved at that pause and is not re-asked.

## Goal
Put GPU hardware telemetry (per-card temperature, power, fan, clocks, busy%, VRAM) into central
Prometheus for the gpu cluster by enabling the collectors the already-deployed node-exporter has
and admitting their metric families through the k8s-monitoring allowlist — one gpu-only values
change, no new image, no new workload. Put CPU-package power on the Proxmox host (`pve-svr`) by
mirroring the host Alloy keep-regex in the repo reference and handing the owner the receipt
checklist that turns the EPYC-Rome powercap RAPL zone into `node_rapl_package_joules_total`.

Two of the three asks are **reframed by RESEARCH Ask A, not dropped**: in-VM RAPL is
dead-on-arrival (QEMU/KVM never virtualises AMD package-energy MSRs), so `node_rapl_*` is a
**host-side** metric and no in-cluster collector work exists for it; and the "amd exporter" ask is
already 80 % served by the running node-exporter's default-on `hwmon` collector, so the ROCm
device-metrics-exporter is a gated option, not the primary path (see "Decisions needed at
approval").

**[2026-12-08 final-review M1, D24 — the third ask, CPU temperature, gets its disposition here,
the way the two reframes above record theirs; the ask had no AC and fell between chunks.]**
**Host-side — SERVED**: `node_hwmon_temp_celsius` for `pve-svr`'s `k10temp` (Tctl/Tdie) is **already
live centrally** via `integrations/unix` (EXPLORE §5 chip witness), and C02's `node_hwmon_.*`
admission makes the repo reference correct about it; the owner verification is the
`node_hwmon_chip_names{chip_name="k10temp"}` join in the C03 note §VERIFY-PROMQL. **Guest-side —
STRUCTURALLY ABSENT**: `k10temp` binds the AMD Data Fabric function-3 device a default KVM guest
does not expose (RESEARCH Ask A), so `amdgpu` + `nvme` is the **complete** expected in-guest chip
set and CPU-package temperature is read host-side on the same physical package — recorded as an
honest absence in C03 §RECEIPT-GPU-HWMON, not a failure. Lesson per D24: every goal item maps to an
AC or an explicit disposition; per-chunk reviews cannot see a gap no AC owns.

## Out of scope
- **Any in-cluster RAPL work.** KVM does not virtualise AMD package energy (RESEARCH Ask A §Q1);
  the in-VM `rapl` collector will keep exporting nothing and reporting
  `node_scrape_collector_success{collector="rapl"} 0` **by design**. No alert may key off it.
- **Deploying a new GPU exporter (ROCm device-metrics-exporter / community sysfs exporters).**
  Gated on an owner-run `/metrics` pre-flight (C03 §DME-PREFLIGHT) and on approval question (a). AMD's own
  matrix marks Radeon guest power "not available on guest VM" and leaves `hypervisor_guest`
  unassessed — planning a deployment on that is planning on a guess.
  [Replan round 2026-12-05: ruling (a)=**IN** — **C04** ships the DME deployment with
  render+plumbing-only acceptance (D14/D15); the gate above survives AS the owner-receipt rule:
  C03 §DME-PREFLIGHT's post-deploy receipt enumerates the surviving series and no `gpu_*` dashboard
  or alert may be authored before it — the deployment itself carries no data expectation ("a guess"
  would be planning a DATA expectation on the matrix, which is what this bullet still bars).]
- **BMC/IPMI metrics.** Ask B settles BMC health as an at-machine question; an `ipmi_exporter` leg
  opens only on a positive `ipmitool -I open mc info` receipt (approval question (b)).
- **Host mutations of any kind.** No agent tier has host or pod exec: every pve-svr / gpu-VM host
  command in this plan is an owner receipt leg (C03), never an agent chunk. `kubectl apply` is
  never run from this repo; ArgoCD applies everything and sync is human-owned.
- **The leftover `amd-gpu-device-plugin-daemonset` (1.31.0.9) double-advertising the GPUs, and the
  absent W7900 pool** (EXPLORE §4 / OPEN QUESTIONS 7–8, DECISIONS "Deferred"): approval question
  (c); the plan's recommendation is a follow-up card, not this ticket.
  [Replan round 2026-12-05: ruling (c)=**IN** — **C05** takes it; D16 finds the repo home already
  retired (cf-160 C01, commit `21784f48c`), so the prune is an owner cluster leg on the ArgoCD
  orphan and the W7900 pool-absence is characterized with evidence (D17), never guessed.]
- **Grafana dashboard authoring.** The note carries PromQL + the Node Exporter Full (`gnetId: 1860`)
  pointer; authoring dashboards is a separate card.
- Any chart `version` bump, any `Chart.lock` edit, any proxy or `custom-values/` entry, any
  ExternalSecret/Bitwarden change (this ticket carries no secrets and no new service — the
  metrics-only trio exception, EXPLORE §3).

## Verified facts (re-read/probed by the planning session at `e318cc599`)
1. **The gpu override home and merge path**: `services/gpu/prod/values.yaml:3502-3505` already
   carries `k8s-monitoring: { k8s-monitoring: { global: { scrapeInterval: 15s } } }` — outer key =
   the app subtree the appset folds into the Application `valuesObject`
   (`charts/base/templates/appset-charts.yaml:36,120`), inner key = the wrapper chart's dependency
   alias (`charts/k8s-monitoring/values.yaml:6`). Transport proven this session: `helm template gpu
   services/gpu/prod` renders the `gpu-appset` element `values:` JSON (`services/gpu/prod/
   templates/appset.yaml:36` does `toJson` of the whole service values) and that line contains
   `scrapeInterval`.
2. **The allowlist is the only gate** (EXPLORE §1): `charts/k8s-monitoring/values.yaml:103-124`
   sets `useIntegrationAllowList: true` + a 13-entry `includeMetrics`, **no** `node_hwmon_*`,
   `node_drm_*` or `node_rapl_*`; the rendered `prometheus.relabel` keep regex contains zero
   `hwmon|drm|rapl` hits.
3. **Helm list semantics are the crux (measured, not assumed)** — probed this session with
   `helm template gpu-k8s-monitoring charts/k8s-monitoring -f <inner-subtree>`:
   - `includeMetrics`/`excludeMetrics`/`extraArgs` are **lists**: a per-cluster override REPLACES
     them wholesale. A bare `extraArgs: ["--collector.drm"]` **drops** the upstream
     `--collector.filesystem.fs-types-exclude=…` default (observed in the probe); a bare two-entry
     `includeMetrics` drops the wrapper's broad stems (`node_memory_.*`, `node_filesystem_.*`,
     `node_disk_.*`, `node_network_.*`, `node_load.*`, `node_time_seconds` — the integration
     allow-list enumerates most leaf names but **not** those stems, so `node_time_seconds`
     disappeared in the probe).
   - Therefore the gpu override must **restate both lists in full** and add the new entries. With
     the full restatement the probe render shows the keep regex ending
     `…|node_hwmon_.*|node_drm_.*` with every wrapper entry intact, and DS args carrying
     `--collector.filesystem.fs-types-exclude=…` **and** `--collector.drm`.
   - Consequence to accept knowingly: gpu's `includeMetrics` becomes a **pin** — a future edit to
     the shared wrapper's list will not propagate to gpu. C01's drift-guard test leg is what makes
     that loud instead of silent.
4. **The knob names, verified against the vendored 4.5.5 chart** (`telemetry-services` subchart
   `Chart.yaml` dep alias `node-exporter` → `prometheus-community/prometheus-node-exporter` 4.60.0,
   appVersion v1.12.1): `telemetryServices.node-exporter.extraArgs` and
   `hostMetrics.linuxHosts.metricsTuning.{includeMetrics,excludeMetrics}` — i.e. under the double
   key: `k8s-monitoring.k8s-monitoring.telemetryServices.node-exporter.extraArgs`,
   `k8s-monitoring.k8s-monitoring.hostMetrics.linuxHosts.metricsTuning.*`.
5. **Collector defaults on node-exporter v1.12.1** (RESEARCH Ask A §Q2): `hwmon` default-ON (reads
   the passed-through `amdgpu` hwmon chips: `node_hwmon_temp_celsius`, `node_hwmon_power_average_watt`
   or `node_hwmon_power_watt` — which one materialises is asic-gated — `node_hwmon_freq_freq_mhz`,
   `node_hwmon_fan_rpm`, `node_hwmon_in_volts`, plus the `node_hwmon_chip_names` join series),
   `drm` default-OFF and enabled by exactly one flag `--collector.drm` (adds
   `node_drm_gpu_busy_percent`, `node_drm_memory_vram_*`, `node_drm_memory_gtt_*`,
   `node_drm_card_info`). `rapl` default-on but empty in a VM. The DS already mounts `/host/sys`
   with `--path.sysfs=/host/sys`, so no volume change is needed.
6. **Host-side Alloy is repo-referenced, host-owned**: `services/monitoring/prod/templates/
   configmap-alloy-external-config.yaml:38-46` holds the reference keep regex (no `node_hwmon_.*`,
   no `node_rapl_.*`) and `…configmap-alloy-external-setup.yaml:25` the STEP-1 one-liner that
   pushes it to `/etc/alloy/config.alloy` (with a timestamped backup). Live pve hosts already ship
   `node_hwmon_*` to the TSDB (EXPLORE §5) while the reference does not admit it → the reference is
   **stale**, so any host change is planned as *mirror-first, then owner-applies* (DECISIONS D9).
   `prometheus.exporter.unix` has `rapl` and `hwmon` default-on
   (`enable_collectors = ["systemd"]` is additive), so the C02 delta is the keep regex only.
7. **`energy_uj` is 0400 (root) since CVE-2020-8694** and the repo's setup drop-in adds only
   `EnvironmentFile` (no `User=`) — so the root-ness of the Alloy unit is a host receipt, and a
   non-root unit is an owner-owned fix (RESEARCH Ask A §Q1.3).
8. **No existing guard binds these files**: `grep -rln "k8s-monitoring" tests/ scripts/` yields only
   `tests/services/forgejo-build-charts.sh:1395` (a `helm dep` victims list, not a values byte-pin);
   zero `scrapeInterval` needles in `tests/`. `charts/k8s-monitoring/` has no `tests/` dir, so the
   service-contract idiom (`tests/services/*.sh`) is the test home.
9. **Toolchain**: helm `~/.local/bin` v3.16.4; `helm dependency build charts/k8s-monitoring` and
   `… services/gpu/prod` succeed in this fresh worktree (deps land in the gitignored `charts/**/charts`),
   `helm lint services/monitoring/prod` passes with one pre-existing naming WARNING
   (`traefik-OVERRIDE_VIA_APPSET-ingress`) that is baseline, not new — [folded 2026-12-08 per the
    C01/C02/C03 review re-measures, identical at `e318cc599` and the working tree: the true baseline
    is 0-failed / **2** pre-existing naming WARNINGs (`cluster-OVERRIDE_VIA_APPSET-ingress` +
    `traefik-OVERRIDE_VIA_APPSET-ingress`); this session's count missed the `cluster-` twin, and the
    suites gate on 0-failed, not WARNING counts].

## Commands (validation battery — every session exports PATH first)
```bash
export PATH=$HOME/.local/bin:$PATH           # without it helm-guarded tests silently mass-skip
helm dependency build charts/k8s-monitoring  # fresh worktree; deps are gitignored (FRICTION)
helm dependency build services/gpu/prod
```
- **C01 renders**: `helm lint charts/k8s-monitoring` ·
  `helm template gpu services/gpu/prod --set domain=spencerslab.com --set clusterName=gpu --set serviceName=gpu`
  (transport leg: the rendered ApplicationSet `values:` line must carry the new keys) ·
  projection leg (cf-143 D26 — render what the cluster actually gets): extract the app subtree and
  render the wrapper with it,
  ```bash
  python3 -c 'import yaml; d=yaml.safe_load(open("services/gpu/prod/values.yaml")); yaml.safe_dump(d["k8s-monitoring"], open("/tmp/opencode/gpu-k8sm.yaml","w"))'
  helm template gpu-k8s-monitoring charts/k8s-monitoring -f /tmp/opencode/gpu-k8sm.yaml   # corrected 2026-12-07 per C01 dev: valid probe = the node-exporter DS args carry --collector.drm (see D21)
  ```
  then assert on that output: the node-exporter DaemonSet `args:` block contains both
  `--collector.drm` and `--collector.filesystem.fs-types-exclude=`, and the `alloy-metrics`
  ConfigMap keep regex contains `node_hwmon_.*`, `node_drm_.*` and every wrapper `includeMetrics`
  entry.
- **C02 renders**: `helm lint services/monitoring/prod` ·
  `helm template monitoring services/monitoring/prod --set domain=spencerslab.com --set
  clusterName=monitoring --set serviceName=monitoring`, then grep the rendered
  `alloy-external-config` ConfigMap for `node_rapl_.*` and `node_hwmon_.*` in the `node_filter`
  keep rule.
- **C04 renders**: `helm lint services/gpu/prod` (baseline per C01-dev re-measure 2026-12-07: 0
  failed / **2** pre-existing naming WARNINGs — `cluster-OVERRIDE_VIA_APPSET-ingress` +
  `llama-OVERRIDE_VIA_APPSET-ingress`; the replan round's 1-WARNING count missed the `cluster-`
  twin, and the suites gate on **0-failed, not WARNING counts**) · `helm template gpu
  services/gpu/prod --set domain=spencerslab.com --set clusterName=gpu --set serviceName=gpu`,
  then assert on that output: exactly one each of DaemonSet/Service/ServiceMonitor named
  `amd-metrics-exporter` (baseline: the render carries **zero** `kind: ServiceMonitor` hits today →
  1 after C04), Service selector ⊆ DS pod labels, monitor `endpoints[].port` == the Service's
  named port with 5000 on both sides, monitor carries zero labels.
- **C05 checks**: `grep -rn "rocm/k8s-device-plugin" services/` → **0 hits today, must stay empty**
  (the repo-clean claim; C05's own suite re-greps it, and C05 edits only its note + test files).
- **Scope bars**: `git diff --name-only` for the chunk's turn (C01 must leave `charts/` untouched,
  incl. `Chart.yaml`/`Chart.lock`; C02 must leave `services/gpu/**` untouched) ·
  `grep -c "OVERRIDE_VIA_CUSTOM_VALUES" services/gpu/prod/values.yaml` unchanged by this ticket ·
  `grep -rn "exporter" services/proxy-local/prod/values.yaml services/proxy-remote/prod/values.yaml`
  stays empty (metrics-only trio exception).
- **Contract suites** (written by `agent-test`, run by dev and review):
  `bash tests/services/gpu-hw-metrics.sh` · `bash tests/services/alloy-external-hw-rapl.sh` ·
  `bash tests/notes/gpu-hw-metrics-receipts.sh` · `bash tests/services/gpu-dme.sh` (C04) ·
  `bash tests/notes/gpu-device-plugin-capacity.sh` (C05).
- **Baseline (measured this session, so review can tell new from pre-existing)**: `helm lint
  services/monitoring/prod` → 0 failed / **2** WARNINGs (naming, pre-existing —
  `cluster-OVERRIDE_VIA_APPSET-ingress` + `traefik-OVERRIDE_VIA_APPSET-ingress`; re-measured by the
  C01/C02 reviews at `e318cc599` and the working tree, the first-round note missed the `cluster-`
  twin; suites gate on 0-failed, not WARNING counts); `helm template gpu
  services/gpu/prod` → rc 0; no pytest suite exists for `charts/k8s-monitoring` (absent dir);
  `grep -rn exporter services/proxy-local/prod/values.yaml services/proxy-remote/prod/values.yaml` →
  **0** hits today; `grep -c OVERRIDE_VIA_CUSTOM_VALUES services/gpu/prod/values.yaml` → **10** today;
  `grep -c "node_hwmon\|node_drm" charts/k8s-monitoring/values.yaml` → **0** today (C01 must keep it
  there); `grep -c "node_rapl_\.\*\|node_hwmon_\.\*" services/monitoring/prod/templates/
  configmap-alloy-external-config.yaml` → **0** today (C02 makes it 2). Replan-round additions
   (measured 2026-12-05 by the replanning session, helm v3.16.4, deps built): `helm lint
   services/gpu/prod` → 0 failed / **2** WARNINGs (naming, pre-existing — `cluster-` +
   `llama-OVERRIDE_VIA_APPSET-ingress`; re-measured at `e318cc599` and the working tree by the
   C01/C02 reviews, the replan note missed the `cluster-` twin; gate is 0-failed, not WARNING
   counts); the gpu-umbrella render's
   `kind: ServiceMonitor` hits → **0** today (C04 makes it 1); `grep -rn rocm/k8s-device-plugin
   services/` → **0** hits today (C05's repo-clean claim — must stay 0).
- **Quality**: `npx --yes aislop@0.20.0 ci --changes` must clear the gate on every chunk (comments
  and the note are the risk surface — apply `comment-slop` before hand-back).

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | gpu-cluster hwmon+DRM: gpu-only `k8s-monitoring.k8s-monitoring.*` override — full-list restatement `includeMetrics`/`excludeMetrics` + `node_hwmon_.*`/`node_drm_.*`, `extraArgs` + `--collector.drm` | M | 1 | [] | — |
| C02 | pve-svr CPU power, repo side: external-Alloy reference keep-regex += `node_rapl_.*` + `node_hwmon_.*` (mirror the live drift, admit the RAPL family) + root/`energy_uj` notes | S | 1 | [] | — (different file, different cluster: C01 is the gpu Application's values, C02 is the monitoring umbrella's ConfigMap that the standalone host Alloy reads — no interface, no data, no fixture between them) |
| C03 | Durable receipts + triage note `.agents/notes/2026-12-05-gpu-hw-metrics-receipts.md` (+ its notes contract suite): pve-svr RAPL receipts, gpu-VM hwmon/DRM receipts, PromQL/verification, Ask B BMC ladder packaged for the machine, DME pre-flight recipe, deferred cruft | S | 3 | [C01, C02, C04, C05] | the note quotes the **shipped** strings (metric families, the flag, the keep-regex entries) and the sync order; writing it before the chunks land would freeze prose the reviews may still change (cf-144 C02 precedent: prose + needles move in the same wave as what they govern); the replan round extends this law to the C04 DME strings (job `default/amd-metrics-exporter`, the gpu_* receipt recipe) and the C05 capacity posture — hence wave 2→3 (D18) |
| C04 | AMD device-metrics-exporter on the gpu cluster: vendored privileged DS + ClusterIP Service + label-less ServiceMonitor in one raw template (`services/gpu/prod/templates/amd-metrics-exporter.yaml`, image `rocm/device-metrics-exporter:v1.5.4` renovate-pinned (v1.5.6 never published — owner ruling D23, 2026-12-08; renovate advances when a real tag publishes), port 5000, job `default/amd-metrics-exporter`) — render/plumbing acceptance ONLY; temp/util/VRAM expected, POWER legitimately absent on this guest (owner receipt closes it, C03 §DME-PREFLIGHT) | M | 2 | [C01] | NOT a data dependency — the label-less ServiceMonitor rides the operator-object scrape path (unfiltered, EXPLORE §2) and needs no C01 allowlist entry. Ordering law (D15): C01's hwmon+drm is the GPU power source of record (D11) and its sync-window receipts must precede a second, unproven exporter becoming the de-facto truth (owner's receipt-first posture), and gpu-umbrella render changes stay serialized while C01's drift-guard tests govern that umbrella |
| C05 | device-plugin capacity hygiene: `.agents/notes/2026-12-05-gpu-device-plugin-capacity.md` (+ its notes suite) — prune of the orphan `amd-gpu-device-plugin-daemonset` 1.31.0.9 (**owner cluster leg**: the repo home was already retired by cf-160 C01, D16 — nothing in `services/**` renders it), post-prune capacity law (`amd.com/gpu-r9700: 2` from ONE plugin, bare `amd.com/gpu` absent OR present-at-0 per the cf-144 kubelet-retention precedent), W7900 pool-absence characterization with the `lspci -d 1002:` closure receipt; blast-radius guard: no pod claims bare `amd.com/gpu` (radiance claims `gpu-r9700`/`gpu-w7900`, routers claim-less) | S | 2 | [] | — (independent of every other chunk: a capacity/scheduling concern with no interface, data or fixture to the metrics path; its wave-2 placement is the owner-ruled add sequencing after the approved core — do not stack a capacity event into wave 1's render window — not a dependency, D16/D18) |

## Wave order
1. **C01** (the owner's GPU ask, cheapest and reversible) and **C02** (host-side CPU power, repo
   half) — independent, run in id order. (Approved set, unchanged.)
2. **C04** (DME deployment — after C01 per the source-of-record/receipt-order law above) and
   **C05** (capacity-hygiene note — dependency-free; wave 2 by owner-ruled sequencing, D18) — the
   approval-pause scope adds, run in id order.
3. **C03** — the receipts/runbook note, after all four land: it now quotes C01/C02's shipped strings
   **and** the shipped C04/C05 shapes (same prose-after-what-it-governs law, D18).

## Decisions needed at approval (answers land in DECISIONS before any chunk starts)
These are the three scope questions from `STATE.open_questions_for_plan_approval`. The plan does
not proceed past the pause on assumptions.

- **(a) Is ROCm device-metrics-exporter in this ticket at all?** Plan recommendation: **OUT of this
  ticket** — ship C01 (hwmon+DRM), and gate DME behind the C03 §DME-PREFLIGHT owner pre-flight (run
  `docker.io/rocm/device-metrics-exporter:v1.5.4` [tag corrected 2026-12-08 per D23 — v1.5.6 never
  published] on the node, capture `:5000/metrics`, and see
  which `gpu_*` series — above all *any power series* — materialise for a passed-through R9700 in a
  guest). RESEARCH Ask A: AMD marks `GPU_AVERAGE_PACKAGE_POWER` "not available on guest VM", the
  support matrix has no RDNA platform row, `hypervisor_guest` is "out of scope … false for all",
  and community reporting has RDNA power broken; openSUSE Tumbleweed is outside AMD's supported OS
  lists. If the answer is **in**, the pre-flight receipt lands first and the chart work is a
  re-plan round — a deployment chunk cannot be honestly written before that scrape exists.
- **(b) `ipmi_exporter` if the BMC revives — this ticket or a follow-up card?** Plan recommendation:
  **follow-up card**, opened only by a positive `ipmitool -I open mc info` receipt (Ask B §4 step 2).
  Either answer costs nothing now: the triage block ships in C03, and Ask B §6 is the honest limit —
  this board has an ATX PSU with no PMBus, so a revived BMC adds temps/fans/voltages/SEL/console
  and **no watt meter**; C01/C02 stay necessary regardless.
- **(c) The leftover 1.31.0.9 amd device-plugin DaemonSet (double-advertising `amd.com/gpu`,
  428 d old, cf-160 prune leftover) — prune here or follow-up?** Plan recommendation: **follow-up
  card**: it is a scheduling-capacity hygiene item (4 schedulable units on 2 physical cards, plus
  the absent W7900 pool, EXPLORE §4) with its own blast radius on running radiance pods, and it is
  unrelated to the metrics path. If the owner rules **here**, it is a new chunk (values-level
  `enabled`/roster edit + its own sync window) and the plan is replanned at that round — it is not
  smuggled into C01.

**Answers (owner at the 2026-12-05 approval pause, recorded in DECISIONS D13): (a) IN → C04** —
the receipt-first posture stands (pre-flight/post-deploy receipts stay owner legs; the chart work is
this replan round) · **(b) follow-up card — coord creates at run end, no chunk** · **(c) IN → C05**
(per the law quoted above: a new chunk + this replan round, never folded into C01).

## Landing shape (Deployment is human-owned — nothing here lands main or syncs itself)
- The coordinator commits chunks locally on `feat-gpu-hw-exporters`; **push / PR / merge / ArgoCD
  sync are owner legs** (repo hard rules: never advance `main`, never `kubectl apply`).
- Post-merge, the owner syncs (order matters only in that the parent must exist first; C01 and C02
  are independent syncs):
  1. `gpu-k8s-monitoring` Application (gpu cluster): the node-exporter DaemonSet gains
     `--collector.drm`, so its pod rolls on the single node — a few seconds of scrape gap, no
     workload impact; the `alloy-metrics` StatefulSet's ConfigMap changes, which rolls Alloy.
     Confirm Health = Healthy, then run C03 §RECEIPT-GPU-HWMON receipts.
  2. `monitoring` umbrella (monitoring cluster): the `alloy-external-config` ConfigMap changes —
     **no host changes by itself**. The owner applies it to `pve-svr` per C03 §RECEIPT-HOST-RAPL (hand-edit the live
     keep regex, or capture the drift diff first and re-run STEP 1), then runs the §RECEIPT-HOST-RAPL receipts.
  3. The **`gpu` umbrella** sync (same Application as C01, or its next sync) additionally applies
     **C04**: the `amd-metrics-exporter` DS+Service+ServiceMonitor appear (one privileged pod on the
     single node), and the scrape job `default/amd-metrics-exporter` surfaces centrally; the owner
     then runs the C03 §DME-PREFLIGHT post-deploy receipt — which `gpu_*` series survive (power may
     legitimately be absent). If the image cannot run on this node (the openSUSE/driver-ABI edge
     RESEARCH Ask A flags), the rollback is reverting the single template file — an owner-synced
     removal with no state to unwind. **C05's prune** is a cluster-side owner leg independent of any
     sync: per its §PRUNE-OWNER-LEG pre-checks (claim scan proves nothing holds bare `amd.com/gpu`),
     delete the orphan via the ArgoCD UI or an owner-run admin `kubectl delete`, close on the
     §EXPECTED-CAPACITY receipt (`amd.com/gpu-r9700: 2` from ONE plugin, bare key absent or at 0).
- Verification (owner, Grafana datasource `prometheus`, all with `endTime: "now"` — FRICTION):
  CPU-package watts `rate(node_rapl_package_joules_total{instance="pve-svr",job="integrations/unix"}[5m])`
  · GPU temps `node_hwmon_temp_celsius{k8s_cluster_name="gpu"}` joined to
  `node_hwmon_chip_names{chip_name="amdgpu"}` · GPU watts
  `node_hwmon_power_average_watt{k8s_cluster_name="gpu"} or node_hwmon_power_watt{k8s_cluster_name="gpu"}`
  · busy% `node_drm_gpu_busy_percent{k8s_cluster_name="gpu"}` · VRAM
  `node_drm_memory_vram_used_bytes{k8s_cluster_name="gpu"}`.

## Risks / assumptions
- **The list-replacement pin (measured, fact 3).** The gpu override now owns a copy of the allow-list.
  A future change to `charts/k8s-monitoring/values.yaml:106-118` will not reach gpu; the C01
  drift-guard leg reddens when that happens, and the comment says why. REJECTED alternative:
  widening the shared wrapper (D16 polarity — a fleet-wide sample-rate/cardinality change for a
  one-cluster ask).
- **Cardinality**: gpu hwmon ≈ 2 `amdgpu` + N `nvme` chips (tens of series) and `drm` ≈ 8 per card
  (RESEARCH Ask A §Q2). `node_scrape_.*` stays excluded, so the collector-success series do **not**
  reach the TSDB — the raw `/metrics` scrape via `kubectl get --raw` (C03 §RECEIPT-GPU-HWMON) is the only receipt
  for `collector_success`, by design.
- **C01's acceptance is plumbing, not data.** If the §RECEIPT-GPU-HWMON receipt shows the R9700 exposes no
  `power1_*` attribute in this VM (RESEARCH open question 4), that is a finding about the hardware,
  not a failed chunk — the plan then escalates (it does not silently reach for DME).
- **CPU watts are package-wide and host-scoped** — `job="integrations/unix", instance="pve-svr"`.
  They are *not* the gpu VM's share and must never be summed with GPU watts as "node power" without
  saying so (RESEARCH Ask A §Implications 3). The note states this in its own words.
- **Host drift**: the live `/etc/alloy/config.alloy` is authoritative and known to differ from the
  reference. The mirror is a **union** (DECISIONS D9); any *other* drift the owner's diff surfaces is
  recorded in the note for a follow-up, never silently overwritten by a STEP-1 push.
- **Root-ness**: if `pve-svr`'s Alloy unit turns out non-root, `energy_uj` is unreadable and the CPU
  power leg stops at a systemd drop-in decision that is owner-owned (fact 7) — C02 still lands and
  C03 records the blocked receipt.
- **No agent chunk can observe the metrics** (no host/pod exec, and `admin-*` MCP needs explicit
  owner confirmation): first-metric visibility is an owner leg by construction.
- **Image-pin provenance (added 2026-12-08 per D23).** C04's original `v1.5.6` constant came from
  ROCm's main-branch `helm-charts/values.yaml` — an unreleased bump, never published to the registry
  (the review proved it against the live Docker Hub API) — and every layer that inherited it
  string-matched the same wrong constant, so render-only acceptance was structurally blind to it.
  The law this lesson leaves behind: **registry existence must be receipted before any pin reaches a
  ruling — main-branch values are not publication evidence.** The re-pin is v1.5.4 (the reviewed-
  matching DS semantics); the renovate annotation advances it when a real tag publishes.

## Deferred (recorded, not planned)
- DME deployment, `ipmi_exporter`, the device-plugin DS prune and the W7900 pool — see "Decisions
  needed at approval" and DECISIONS "Deferred". **[Replan round 2026-12-05: DME → C04 (planned);
  device-plugin DS prune + W7900 → C05 (planned); still deferred on this line: `ipmi_exporter`
  only — ruling (b), follow-up card, opened only on a positive `mc info` receipt.]**
- Grafana dashboard authoring (Node Exporter Full `gnetId: 1860` covers hwmon panels; DME's bundled
  dashboards are vendored JSON with no `gnetId`, so the repo's renovate dashboard-annotation
  mechanism does not apply to them — RESEARCH Ask A §Q3(d)).
- AMD node labeller (`amd.com/gpu.*` node labels) as a selector source on a cluster with no NFD
  labels at all (RESEARCH Ask A "Adjacent").
