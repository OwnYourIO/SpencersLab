# DECISIONS — feat-gpu-hw-exporters

Append-only. Plan + coord only.

- **D1 (coord, kickoff):** Model route = `gpu-ai/qwen3.8-flash-next-radiance-i4r` for EVERY role. Owner's kickoff answer: Local (gpu-ai) + Qwen Flash + "same model you're running" — and the server proves it: the plain `qwen3.8-flash-next-radiance` id is no longer served (two child spawns rejected 2026-12-05). Kickoff's combination rule lands on the same lane either way.
- **D2 (coord):** Non-board run (no card): manual chat launch, live `pipeline-kickoff` questions answered: slug `feat-gpu-hw-exporters`, type `feat`. No run tags (retired); all surfaces named from the bare slug.
- **D3 (coord):** In-work mark skipped: chat-launched sessions auto-open in OpenChamber and the scoped `opencode api` leg answers permission.rejected in this session's floor — designed no-op, recorded, not retried.
- **D4 (coord):** Research split into two serial asks in one RESEARCH.md: Ask A = exporter/metrics mechanics (RAPL-through-KVM, EPYC Rome powercap, AMD GPU exporter choice); Ask B = H12SSL-i broken-BMC signs, owner-facing. Serial per the research loop (no Research: Parallel posture — non-board run).
- **D5 (coord, fact):** Topology per owner: H12SSL-i = Proxmox host running the gpu-cluster VM(s); RAPL/powercap is NOT virtualized by KVM on AMD (RESEARCH Ask A), so CPU-package power is host-side-only; GPU telemetry rides the passed-through amdgpu hwmon inside the VM.
- **D6 (coord):** BMC-signs research is a user-facing deliverable of this ticket (Ask B section 4 = the owner's at-machine triage checklist); any future ipmi_exporter leg is a scope decision for plan approval, never an agent's silent add.
- **D7 (plan):** Chunk cut = THREE (C01 gpu-cluster values · C02 host-Alloy repo mirror · C03 owner
  receipts + triage note), two waves. Justification: the owner's three asks resolve into exactly two
  repo changes plus one durable human artifact — RESEARCH Ask A removes the third exporter leg by
  proving in-VM RAPL impossible, and shows the GPU ask needs no new workload at all. DME, ipmi and the
  device-plugin prune are approval-gated follow-ups (D10, D11, plan "Decisions needed at approval"),
  not silent adds.
- **D8 (plan):** C01 lands as the **gpu-only double key** `k8s-monitoring.k8s-monitoring.*` in
  `services/gpu/prod/values.yaml`, with `includeMetrics`, `excludeMetrics` and
  `telemetryServices.node-exporter.extraArgs` **restated in full** and the new entries appended. The
  restatement is forced, not stylistic: Helm replaces lists, measured in this session — a bare
  `extraArgs: ["--collector.drm"]` drops the upstream
  `--collector.filesystem.fs-types-exclude=…`, and a bare two-entry `includeMetrics` drops
  `node_memory_.*`, `node_filesystem_.*`, `node_disk_.*`, `node_network_.*`, `node_load.*` and
  `node_time_seconds` (the integration allow-list enumerates leaf names, not those stems). Accepted
  cost: gpu's allow-list becomes a **pin** that will not inherit future wrapper edits — C01's
  drift-guard test leg is what makes that loud. REJECTED: widening `charts/k8s-monitoring/values.yaml`
  fleet-wide (D16 polarity — a per-cluster ask never changes every cluster's cardinality).
- **D9 (plan):** Host-Alloy mirror direction = **union into the repo reference**. The live
  `/etc/alloy/config.alloy` is authoritative (it already ships `node_hwmon_*` that the reference does
  not admit), so C02 adds `node_hwmon_.*` (closes the drift) **and** `node_rapl_.*` (the ask) to the
  reference keep regex; the host application stays an owner leg with a mandatory drift-diff before any
  STEP-1 push, and any *other* drift that diff reveals is recorded for a follow-up, never silently
  overwritten. `enable_collectors` is deliberately untouched (`rapl`/`hwmon` are default-on in Alloy's
  `prometheus.exporter.unix`; `["systemd"]` is additive). Root-ness is an invariant, not a change:
  `energy_uj` is `0400` since CVE-2020-8694, so the unit must keep running as root — a non-root unit
  is an owner-owned systemd decision.
- **D10 (plan):** No in-cluster RAPL work anywhere in this ticket (RESEARCH Ask A §Q1): no
  `--collector.rapl` flag, no `node_rapl_*` on the gpu allow-list, and `node_scrape_collector_success
  {collector="rapl"} 0` inside the VM is expected-by-design (C01 test T4 bars it; C03 §RECEIPT-GPU-HWMON
  documents it; no alert may key off it). CPU-package power is `rate(node_rapl_package_joules_total
  {instance="pve-svr",job="integrations/unix"}[5m])` — host-scoped, whole-package, never the VM's share,
  never summed with GPU watts as "node power".
- **D11 (plan):** GPU power's source of record is node-exporter **hwmon** (`node_hwmon_power_average_watt`
  or `node_hwmon_power_watt`, asic-gated → queries are a union); `drm` adds busy %/VRAM only. ROCm
  device-metrics-exporter is **gated behind an owner `/metrics` pre-flight** (C03 §DME-PREFLIGHT) and,
  per the plan's approval question (a), recommended OUT of this ticket: AMD's matrix has no RDNA platform
  row, marks Radeon guest power "not available on guest VM", leaves `hypervisor_guest` unassessed, and
  openSUSE Tumbleweed is outside its supported OS list. No dashboard or alert may be authored against
  `gpu_*` before that receipt. Community sysfs exporters are not adopted (they duplicate hwmon at
  one-star maintenance).
- **D12 (plan):** Ask B's triage ladder is packaged as a durable, owner-executed, read-only note
  (`.agents/notes/2026-12-05-gpu-hw-metrics-receipts.md`, C03) with its own contract suite — RESEARCH
  Ask B stays the authority and the note cites it rather than restating sources; the note is the
  at-machine artifact (host RAPL receipts, gpu hwmon receipts, PromQL verification, BMC ladder, DME
  pre-flight, deferred cruft). The Ask B research itself is NOT redone.

- **D13 (owner ruling, 2026-12-05 approval pause; recorded by plan at this replan round):** Scope
  rulings — **(a) ROCm device-metrics-exporter IN** as a new chunk, receipt-first posture accepted
  (the §DME-PREFLIGHT pre-flight and the post-deploy receipt stay owner legs; no `gpu_*` dashboard or
  alert until the owner's receipt enumerates surviving series); **(b) `ipmi_exporter` = follow-up
  card**, created by coord at run end, opened only by a positive `ipmitool -I open mc info` receipt —
  no chunk; **(c) device-plugin cruft IN** as a new chunk (prune the leftover 1.31.0.9 DS + resolve/
  characterize the W7900 pool-absence). The approval covers C01–C03 as planned PLUS this replan
  round; `agent-test` runs once over the full post-replan chunk set; `plan_status` stays `approved` —
  the extension was approved at the pause and is not re-asked.
- **D14 (plan, replan round): C04 delivery shape = ONE vendored raw-manifest file**
  `services/gpu/prod/templates/amd-metrics-exporter.yaml` (privileged DaemonSet + ClusterIP Service +
  label-less ServiceMonitor, image `docker.io/rocm/device-metrics-exporter:v1.5.6` with a renovate
  docker annotation, port 5000, named port `metrics`, job `default/amd-metrics-exporter`), vendored
  from upstream v1.5.6 `helm-charts/templates/daemonsets.yaml` semantics (RESEARCH [dme-ds]).
  REJECTED: a new first-party app-template chart (a `Chart.yaml` Y.M.1 stamp + build-charts CI +
  appset entry + values indirection for one pinned DS on one node; the trio machinery is for
  services, and metrics-only exporters have a witnessed proxy-leg exception — mailcow/mikrotik,
  EXPLORE §3); the upstream ROCm helm chart as an External appset entry (third-party helm-repo
  dependency, release-prefixed names, and a privileged-mount set hidden behind values indirection).
  Raw umbrella templates are the proven gpu shape (`pg-coder.yaml`; cf-145 chose exactly this on
  gpu-ai). Coexistence ruling (one node, two consumers of the same GPUs): `charts/amd-gpu` stays
  BYTE-UNTOUCHED — DME is a read-only second consumer of `/dev/kfd`+`/sys`, the plugin has no metrics
  surface to collide with (RESEARCH Ask A Q3(a)), and the plugin's optional health-socket integration
  is NOT enabled by this ticket.
- **D15 (plan, replan round): C04 wave 2 with depends_on [C01] — an ordering law, not a data
  dependency, stated honestly.** The label-less ServiceMonitor rides the operator-object scrape path
  (unfiltered — EXPLORE §2) and needs no C01 allowlist entry. The dep is: (1) source-of-record order
  — hwmon+drm (C01) is the GPU power source of record per D11 and its sync-window receipts must
  precede a second, unproven exporter becoming the de-facto GPU truth (the owner's receipt-first
  posture); (2) gpu-umbrella render changes stay serialized while C01's drift-guard tests govern that
  same umbrella. Acceptance is plumbing/render only (three objects, selector/port/monitor coherence,
  v1.5.6 pin + renovate annotation, privileged mounts, initContainer kfd/amdgpu gate); "whatever
  `/metrics` subset the driver exposes reaches the TSDB" is an OWNER post-sync receipt (C03
  §DME-PREFLIGHT, extended wave-3), POWER series legitimately absent on this guest is an EXPECTED
  receipt shape (AMD "not available on guest VM", `hypervisor_guest` unassessed, openSUSE Tumbleweed
  off AMD's OS lists). Rollback = revert the one template file, owner-synced removal, no state to
  unwind.
- **D16 (plan, replan round, fact-verified): the leftover device-plugin DS has NO repo home to
  prune.** `grep -rn "rocm/k8s-device-plugin" services/` is empty (re-measured 2026-12-05 at this
  sha) and `services/gpu/prod/values.yaml:124-134` carries the versionless INTERNAL `amd-gpu` entry
  since cf-160 C01 (commit `21784f48c` flipped the entry and the `gpu-amd-gpu` Application source in
  place). The 428-day `amd-gpu-device-plugin-daemonset` is therefore an **ArgoCD orphan that exists
  only on the cluster**; its deletion is an owner cluster leg (ArgoCD prune/delete on the app, or an
  owner-run admin-tier `kubectl delete` — the repo's ArgoCD-only law ships zero cluster-mutating
  artifacts). C05 is accordingly a note+guard chunk editing no `services/**`/`charts/**` file.
  Blast-radius law (the owner's mid-rollout guard): NOTHING claims bare `amd.com/gpu` — TP2 radiance
  lanes claim `amd.com/gpu-r9700: "2"` (`services/gpu/prod/values.yaml:1908,1912` at this sha), TP1
  lanes overlay-pin `amd.com/gpu-w7900: "1"` (:2328,2332, RESTING), routers are claim-less (cf-160
  C10 null-law) — so pruning the orphan removes advertisement no pod holds; acceptance = owner
  post-prune capacity receipts + the note's pre-prune claim scan + render-time greps.
- **D17 (plan, replan round): the W7900 pool-absence is CHARACTERIZED, not guessed.** cf-161 C04
  added the patched `amdgpu.ids` row `7448/00 → w7900` and pre-ruled the assumption verbatim: "the
  pair is ASSUMED without a pre-landed lspci paste; the deploy-time advertisement verifies it — a
  print without gpu-w7900 leaves the W7900-claiming TP1 lanes Pending, loud, and the row is re-ruled,
  never guessed" (`charts/radiance/values.yaml:64-70`). The live advertisement (EXPLORE §4 capacity,
  2026-12-05) shows exactly two cards, both naming `r9700` ⇒ this VM's passthrough contains no device
  matching the w7900 row; the TP1 lanes sit in their DESIGNED loud-Pending branch and are RESTING, so
  nothing is stranded. Closure receipt: owner `lspci -nn -d 1002:` on the VM expecting two
  `[1002:7551]` records; a third `[1002:7448]` would make the plugin's enumeration the suspect instead
  — the note records which branch fires, the re-rule itself stays the owner's cf-161 follow-up.
  Post-prune capacity expectation: `amd.com/gpu-r9700: 2` from ONE plugin, bare `amd.com/gpu` absent
  OR present-at-COUNT-0 (cf-144 kubelet-retention precedent, witnessed on gpu-ai after its own prune:
  `charts/radiance/values.yaml:78-82`) — both shapes pass.
- **D18 (plan, replan round): wave renumber and the C03-extension mechanics.** New topology: wave 1 =
  C01, C02 (byte-untouched); wave 2 = C04 [C01], C05 [] (C05 is dependency-free — its wave-2 placement
  is sequencing, not a dep: the owner-ruled add rides after the approved core so a capacity event
  never stacks into wave 1's render window); wave 3 = C03, deps [C01, C02, C04, C05] — the note quotes
  the shipped C04/C05 strings too, the same prose-after-what-it-governs law that put it in wave 2.
  The two bracketed amendments inside chunks/C03.md (§DME-PREFLIGHT gains the post-deploy-receipt
  leg; §DEFERRED-CRUISE re-anchors to C05's note, leaving `ipmi_exporter` as the sole still-deferred
  item) ARE the scope extension the approval note authorizes; C03's file list (note + its suite) is
  unchanged, so it stays honest. The plan file's Out-of-scope / Decisions / Deferred sections are
  dated-annotated, not rewritten (the repo's annotate-never-rewrite idiom).
- **D19 (coord, 2026-12-07, OWNER RULING):** All subagents ride `gpu-ai/qwen3.8-flash-next-radiance-long-context` — "I moved to the long context model. It's what you're using, please use it for all subagents as well." Supersedes the kickoff `-i4r` pin (D1); the lane churns (plain radiance → -i4r → long-context within two days) — re-verify the served id at each launch wave.
- **D20 (coord, 2026-12-07): Test wave ACCEPTED from disk.** The test session (ses_db7a56167ffe…) was CANCELLED by a server restart after writing all five suites but before its RESULT hand-back. Coord verified all five files complete on disk (proper PASS terminators, three-state fixture self-probes, designed-RED structure per plan Commands baselines). Test-wave gate satisfied; future test fixes resume that session or launch fresh agent-test.

- **D21 (coord, 2026-12-07): C01 validation_at_fault from DEV, routed mechanically+silently per pipeline-gates.** tests/services/gpu-hw-metrics.sh T2 carried two path bugs copied from the plan's own projection leg: (1) wrapper values read at wrong root (charts/k8s-monitoring/values.yaml nests everything under the dependency-alias key `k8s-monitoring:`); (2) projection extract `d["k8s-monitoring"]["k8s-monitoring"]` is one Helm level too deep — alias-scoped keys must ride the APP level (`d["k8s-monitoring"]`); Helm's global-merge made the old scrape_interval probe falsely green. Repairs: test session (authoritative author), plan Commands amended by coord (annotate-never-rewrite), assertions untouched. Lesson for every later gpu render: probe = --collector.drm hit, never a 15s count.

- **D22 (dev C04, coord-recorded): v1.5.6 vendoring deviations, all receipted.** Upstream git tags end at v1.5.4 (semantics read there); pin = v1.5.6 IMAGE tag per D14 ruling. Dropped upstream mounts: /var/run/exporter (Slurm correlation — no Slurm) and /etc/metrics/ (upstream renders it from a config.json that does not exist in the chart tree — upstream's own default mount is an empty file; metrics ride binary built-in defaults, keeping the unfiltered-set contract). Kept verbatim: args (-monitor-gpu=true -monitor-nic=false), env NODE_NAME/METRICS_EXPORTER_PORT, upstream resource defaults. Added upstream's /var/lib/amd-metrics-exporter mount (costs nothing; plugin-side health-socket integration stays OFF per D14). InitContainer gates the literal /sys/class/kfd + /sys/module/amdgpu/drivers paths the chunk names (sys-volume at /sys, not upstream /host-sys), busybox:1.36 pinned. Zero-RBAC per chunk ruling (no upstream SA/ClusterRole vendored) — pods on default SA; consequence recorded: DRA-claim inspection (API-backed) will error on receipt, pod attribution rides the kubelet pod-resources socket (no API needed). Label-less monitor law honored: upstream jobLabel + release label dropped, honorLabels/Timestamps/30s kept, http port renamed metrics. imagePullPolicy omitted (calendar tag rides IfNotPresent, mailcow idiom).

- **D23 (owner ruling 2026-12-08): C04 image re-pinned v1.5.6 -> v1.5.4.** The C04 review proved against the live Docker Hub API that v1.5.6 was NEVER PUBLISHED (listing tops at v1.5.4 + v1.5.5-rc + nightlies); the v1.5.6 string originated in RESEARCH reading ROCm's main-branch helm-charts/values.yaml (an unreleased bump) and was inherited by D14's ruling, AC4, T3's constants and the template — every layer string-matched the same wrong constant, so render-only acceptance could not see it. Landing v1.5.6 = ImagePullBackOff on a privileged system-node-critical DS at sync. v1.5.4 is exactly the DS semantics vendored (reviewer verified the tree). Owner chose: re-pin (renovate annotation advances when a real tag publishes). PROCESS LESSON (added to plan): registry existence must be receipted before any pin reaches a ruling — main-branch chart values are NOT publication evidence. n1 disposition: busybox init image stays unannotated (upstream idiom); n2: D22's "calendar tag" wording was loose prose — semver.

- **D24 (final review M1, 2026-12-08): CPU-temperature disposition, now explicit.** The owner's first ask had no AC and fell between chunks. RULING: host-side SERVED — node_hwmon_temp_celsius{k10temp} for pve-svr is ALREADY live in the central TSDB via integrations/unix (EXPLORE §5 witnessed; C02's node_hwmon_.* admission makes the repo reference correct about it); the owner query ships in C03 note §VERIFY-PROMQL (Tctl/Tdie join via chip_names). Guest-side STRUCTURALLY ABSENT — k10temp binds the AMD Data Fabric function-3 device a default KVM guest does not expose (RESEARCH Ask A), so amdgpu+nvme is the COMPLETE expected in-guest chip set and CPU temp is read host-side on the same physical package. Folded: C03 note (a)+(b) via dev, plan Goal clause via planner; zero YAML touched. Receipts suite stays 7 ok (T3 admits all node_hwmon_* via the shipped stem; node_rapl line-rule untouched). Same-shape lesson recorded: goal items must each map to an AC or an explicit disposition — the per-chunk reviews could not see a gap no AC owned.

## Deferred
- Leftover 1.31.0.9 amd device-plugin DaemonSet double-advertising the GPUs; W7900 absent from the pool capacity (EXPLORE Q4) — planner decides fix-here vs follow-up. **Planned 2026-12-05: follow-up card recommended (plan "Decisions needed at approval" (c)); the owner's answer governs. If ruled here, it is a new chunk + replan, never folded into C01.** **Ruled 2026-12-05 at the pause: IN — became C05 (D13/D16/D17): repo home already retired by cf-160 C01, prune is an owner cluster leg on the ArgoCD orphan, W7900 absence characterized pending the owner `lspci` receipt.**
- pve-host live `/etc/alloy/config.alloy` drift from the repo reference (EXPLORE Q5) — mirror direction + owner leg for planning. **Planned 2026-12-05: union mirror into the reference (D9) as C02; the host-side application is an owner receipt leg with a mandatory drift-diff first (C03 §RECEIPT-HOST-RAPL).**
- Grafana dashboard authoring for the new families (Node Exporter Full `gnetId: 1860` already covers hwmon panels; DME's bundled dashboards are vendored JSON with no `gnetId`, so the repo's renovate dashboard-annotation mechanism cannot manage them).
- AMD node labeller (`amd.com/gpu.*` node labels) as a selector source on a cluster with no NFD labels (RESEARCH Ask A "Adjacent").
- C01 review nits (non-blocking, comment polish in services/gpu/prod/values.yaml): :3529 verbless comment opener ("Inert lists unless true…" → full sentence); :3547-3548 node_scrape_.* enumeration slightly narrow (regex also drops node_scrape_samples_scraped/_samples_post_metric_relabeling). Fold at any later touch of the file. Review notes for C01 ride STATE.chunks.C01.handoffs (coord floor denies chunks/* edits; reviewer ran under no-edit launch) — no information loss.
