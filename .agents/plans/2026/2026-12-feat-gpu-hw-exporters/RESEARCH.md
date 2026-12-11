# RESEARCH — feat-gpu-hw-exporters

Research rounds for this ticket. Read order: EXPLORE.md (repo + live-cluster
grounding, cited by file:line) → this file. Sections are appended per ask;
each carries its own sources and RESULT. In-repo facts are cited as
`EXPLORE §n` rather than re-derived here.

## Ask A — CPU-package power in a KVM guest + AMD GPU telemetry for the R9700

Research Ask A of 2 (metrics path). Run 2026-12-05. Scope: (1) RAPL/powercap
viability inside the gpu VM (EPYC Rome host, KVM/Proxmox), (2) node_exporter
v1.12.1 collector/metric specifics, (3) AMD GPU exporter choice for Radeon AI
PRO R9700 (gfx1201) in a k8s VM. BMC/IPMI is Ask B's domain.

### TLDR

- **In-VM CPU power is dead on arrival — plan it out, not in.** QEMU/KVM has no
  AMD RAPL virtualisation at all: its RAPL-MSR feature is explicitly
  "works only on Intel host CPUs because AMD CPUs are using different MSR
  addresses" ([qemu-rapl]). The guest's `rdmsr(MSR_AMD_PKG_ENERGY_STATUS)` has
  no KVM emulation ([kvm-msrs]), so the RAPL driver probe finds no valid domains
  ([askubuntu-rapl]) and `/sys/class/powercap` never appears. node_exporter's
  `rapl` collector will emit **nothing** and report
  `node_scrape_collector_success{collector="rapl"} 0` ([ne-readme]).
- **The brief's lead needs two corrections.** (a) EPYC Rome *is* supported by
  the kernel's powercap RAPL driver today — `intel_rapl_msr` matches AMD family
  0x17/0x19/0x1A ([rapl-msr-73], [rapl-msr-66]); there is no separate
  `amd_rapl.ko`/Zen4-only requirement in current trees. (b) On AMD, package
  energy is **powercap, not hwmon**: the `amd_energy` hwmon driver was removed
  in the 5.13 merge window ([amd-energy-remove], [phoronix-energy]) and is
  absent from `drivers/hwmon/` at v6.6 and v7.3 ([hwmon-tree]). So
  `node_hwmon_energy_joule_total` will *not* carry CPU energy anywhere here.
- **Host-side (pve-svr) CPU power is feasible and cheap, but root-gated.**
  Kernel 5.11+ restricts `energy_uj` to mode `0400` (root-only) after
  CVE-2020-8694/PLATYPUS ([powercap-root]), confirmed unchanged in v6.6/v6.8/v7.3
  ([powercap-sys]). Alloy's `prometheus.exporter.unix` already has `rapl`
  enabled by default ([alloy-unix]), so the host needs only: module loaded +
  package zone present, Alloy running as root, and `node_rapl_.*` added to that
  host's *live* keep regex (EXPLORE §5 shows the live host config drifts from
  the repo reference).
- **CPU power becomes a host-only metric with a VM attribution caveat.** The
  reading is the whole physical package (one socket here), not the gpu VM's
  share — `rate(node_rapl_package_joules_total[5m])` in W belongs to
  `job="integrations/unix", instance="pve-svr"`, never to the k8s node series.
- **GPU telemetry for the R9700 is already 80% available for free.** The
  deployed node-exporter DS needs no new image: `hwmon` is default-on and reads
  the passed-through cards' `amdgpu` hwmon chip (power/temp/freq/fan), and the
  `drm` collector (default-**off**, one flag) adds busy% + VRAM/GTT
  ([ne-readme], [ne-drm]). Today everything `node_hwmon_*`/`node_drm_*` is
  dropped by the k8s-monitoring allowlist (EXPLORE §1) — that allowlist plus one
  extraArg is the whole change.
- **The official AMD stack (device-metrics-exporter + gpu-agent) is the only
  maintained option that claims Radeon AI support** — v1.5.1 release notes: "MI350P
  and **Radeon AI** platforms are now supported", ROCm 10.x-based images
  `docker.io/rocm/device-metrics-exporter:v1.5.6`, port 5000, privileged DS,
  ServiceMonitor built into the chart, 4 bundled Grafana dashboards
  ([dme], [dme-rel], [dme-values]).
- **…but its GPU *power* story on a passed-through Radeon in a VM is unproven.**
  The only Radeon-tagged power row is `GPU_AVERAGE_PACKAGE_POWER [MI2xx, Radeon]`
  annotated "**not available on guest VM**", `GPU_POWER_USAGE`/`GPU_ENERGY_CONSUMED`
  are `[MI2xx, MI3xx]` only, the support matrix lists no RDNA platform, and its
  `hypervisor_guest` column is explicitly "out of scope … false for all"
  ([dme-metricslist], [dme-matrix]). A community README independently reports
  `gpu_power_usage`/`gpu_energy_consumed` "broken on RDNA3" ([cax-readme]).
- **The device-plugin "built-in metrics" path does not exist.** The
  already-mounted `/var/lib/amd-metrics-exporter` is the *health* gRPC socket
  directory that the plugin **consumes** from the exporter; the plugin exposes
  no Prometheus endpoint and its chart has no metrics knob
  ([dp-readme], [dp-install], [dp-values]).

### Q1 — RAPL/powercap in a KVM guest on EPYC Rome (family 0x17)

**Guest verdict: nothing, structurally.**

- QEMU's RAPL MSR virtualisation exists but is Intel-only, opt-in
  (`-accel kvm,rapl=true,rapl-helper-socket=…` plus the `qemu-vmsr-helper`
  daemon), reads *host* MSRs 0x606/0x610/0x611/0x614 and hands the guest an
  apportioned, thread-ratio-scaled counter. Its own "Current Limitations"
  section: "Works only on Intel host CPUs because AMD CPUs are using different
  MSR addresses" ([qemu-rapl]). Proxmox ships that QEMU, but there is no AMD
  arm to enable.
- KVM only emulates MSRs it knows about. `arch/x86/kvm/msrs.c` at v7.3 is where
  guest MSR access is decided (`kvm_msr_allowed` + the MSR filter, default
  allow-all-intercepted); its MSR handling mentions only the Intel pair
  (`MSR_RAPL_POWER_UNIT`, `MSR_PKG_ENERGY_STATUS`, under a "Sandy Bridge must
  support RAPL" comment) and **no** AMD energy MSR
  (`MSR_AMD_PKG_ENERGY_STATUS` 0xc001029b / `MSR_AMD_RAPL_POWER_UNIT` /
  `MSR_AMD_CORE_ENERGY_STATUS` are absent), so a guest `rdmsr` of them takes
  `#GP` unless `ignore_msrs=1` (default 0) ([kvm-msrs]).
  `-cpu host` does not change this — MSR *values* are not passed through, only
  CPUID features.
- Consequence chain in the guest: `intel_rapl_msr` matches the CPU family, then
  finds no readable domains → the well-known `intel_rapl: no valid rapl domains`
  boot message with no powercap zones ([askubuntu-rapl]) → `/sys/class/powercap`
  absent → the `rapl` collector logs "Platform doesn't have powercap files
  present", returns `ErrNoData`, exports zero series and marks the scrape
  unsuccessful ([ne-rapl-src], [ne-readme]).
- Same for hwmon CPU sensors: `k10temp` is a **PCI driver bound to the AMD Data
  Fabric function-3 device** ([k10temp]) which a default KVM guest does not
  expose, and `k10temp` carries no power/energy attributes at all — only Tctl/Tdie
  (no `power1_*`, no `energy1_*` in that driver). This matches the live TSDB
  finding of `node_rapl.*` = 0 and `node_hwmon_energy_*` = 0 (EXPLORE §4).
- Escape hatches exist but are not plan material: unofficial patch sets that
  pass hwmon/energy MSRs through to guests ([kvm-hwmon-patch]) — unmaintained,
  out-of-tree, and they would report the *host package* value anyway.

**Host-side (pve-svr) equivalent — what CPU-package power actually requires:**

1. Module: `intel_rapl_msr` (+ `intel_rapl_common`), Kconfig `INTEL_RAPL`
   ("Intel RAPL Support via MSR Interface", tristate — the file name is
   historical; it drives AMD too) ([rapl-kconfig]). Autoloaded via its
   `MODULE_DEVICE_TABLE(x86cpu, rapl_ids)`; nothing AMD-specific to enable.
   `rapl_ids` includes `X86_MATCH_VENDOR_FAM(AMD, 0x17, &rapl_defaults_amd)` at
   v7.3 (table lives in `intel_rapl_msr.c`) and — the shape a Proxmox 8/9 kernel
   actually has — in `intel_rapl_common.c` at v6.8, which matches AMD families
   0x17/0x19 (+Hygon 0x18) and gates the probe through
   `x86_match_cpu(rapl_ids)` there ([rapl-msr-73], [rapl-common-68]). The AMD
   register map (`rapl_msr_priv_amd`: `MSR_AMD_RAPL_POWER_UNIT`,
   `MSR_AMD_PKG_ENERGY_STATUS`, `MSR_AMD_CORE_ENERGY_STATUS`) with the
   `case X86_VENDOR_AMD` switch is present at v6.6 through v6.14 alike
   ([rapl-msr-66]).
   There is **no** separate `POWERCAP_AMD`/`AMD_ENERGY` Kconfig symbol in
   v6.6 or master — the "amd_energy/amd_atl" driver pair the ticket brief refers
   to is not what a modern kernel uses ([cap-kconfig], [hwmon-kconfig]).
2. Evidence this exact board/CPU reaches that code: a Proxmox 8 install thread
   on "Supermicro H12SSL-i + AMD EPYC 7742" that stalls in `intel_rapl_common`
   ([pve-rapl]) — i.e. the module ships and probes on this platform. (Treat as
   existence evidence, not as a recommendation to expect a hang.)
3. Permissions: `/sys/class/powercap/intel-rapl*/…/energy_uj` is created with
   `S_IRUSR` (0400) — root only — since commit 949dd0104c49 "powercap: restrict
   energy meter to root access" (PLATYPUS/CVE-2020-8694), unchanged v5.13→v7.3
   ([powercap-root], [powercap-sys]). Any exporter reading it must run as root.
   Alloy's systemd unit on the pve hosts is unmodified in this repo beyond an
   `EnvironmentFile` drop-in (no `User=`), so the effective user is a host
   receipt ([setup-cm]).
4. Shape of the reading: the RAPL core registers the control type `intel-rapl`
   even on AMD, package zones named `package-0` (type `core`/`dram` children;
   AMD exposes package + PP0 "core" only, and per-PKG scope rather than per-DIE)
   ([rapl-common]). node_exporter's `rapl` collector reads
   `/sys/class/powercap/*/name` + `energy_uj` and emits
   **`node_rapl_package_joules_total{index="0",path="…"}`** (counter;
   `--collector.rapl.enable-zone-label` switches to
   `node_rapl_joules_total{rapl_zone="package"}`) ([ne-rapl-src], [procfs-powercap]).
   Watts are always derived: `rate(node_rapl_package_joules_total[4-5x…]) * 1`
   — node_exporter exports no watt gauge for RAPL, and no max/limit metric.
5. Why the metric is missing on pve-svr today is most likely **the keep regex**,
   not the driver: `node_hwmon_*` already reaches the TSDB from those hosts while
   the repo's reference keep regex doesn't admit it, i.e. the live host config is
   ahead of the repo copy (EXPLORE §5). `node_rapl_.*` is absent from both
   regexes, so it would be dropped even where RAPL works.

### Q2 — node_exporter v1.12.1 collector and metric specifics

All statements below are from the v1.12.1 tag sources, not master.

| Collector | Default in v1.12.1 | Reads | Notes |
|---|---|---|---|
| `rapl` | **enabled** (Linux) | `/sys/class/powercap` | Zero output + `collector_success 0` when powercap is absent ([ne-readme], [ne-rapl-src]) |
| `hwmon` | **enabled** (Linux) | `/sys/class/hwmon` (+ each chip's `device/` dir) | Flags: `--collector.hwmon.chip-include/-exclude`, `--collector.hwmon.sensor-include/-exclude` ([ne-readme], [ne-hwmon-src]) |
| `drm` | **disabled** (Linux) | `/sys/class/drm/card?/device` | "amdgpu is the only driver which exposes this information through DRM"; needs `--collector.drm` ([ne-readme], [ne-drm]) |

- **No flag changes are needed for hwmon inside the VM.** The DS already mounts
  `/host/sys` read-only and passes `--path.sysfs=/host/sys` (EXPLORE §4), and the
  collector simply walks `class/hwmon`; a chip is exported iff sysfs exposes
  typed attributes (`hwmonSensorTypes` includes `temp`, `power`, `energy`, `in`,
  `fan`, `freq`, …). With the passed-through R9700s driven by `amdgpu` in the
  guest, the `amdgpu` hwmon chip is present and produces the metrics below; the
  NVMe chips contribute temperature only. Nothing in a VM blocks this — unlike
  powercap, hwmon here is plain sysfs, not MSRs ([ne-hwmon-src], [amdgpu-pm]).
- **Metric naming (the strings the allowlist must admit)**, from the collector's
  naming code ([ne-hwmon-src]):
  - `node_hwmon_temp_celsius{chip,sensor}` — `temp1_input`/`temp2_input`/
    `temp3_input` (amdgpu: edge / junction(hotspot) / memory), value ×0.001.
  - `node_hwmon_power_watt{chip,sensor}` — from `power1_input` (µW → W).
  - `node_hwmon_power_average_watt{chip,sensor}` — from `power1_average`.
  - `node_hwmon_power_cap_watt`, `node_hwmon_power_cap_max_watt`, … — the power
    limit attributes (useful "is the card power-limited" series).
  - `node_hwmon_freq_freq_mhz{chip,sensor,label}` — `freq1_input`(sclk)/
    `freq2_input`(mclk), emitted only when the sensor has a `label`.
  - `node_hwmon_fan_rpm`, `node_hwmon_in_volts` (`in0/1/2` = vddgfx/vddnb/vddboard;
    note the metric stem is the hwmon attribute class `in`, not `voltage`).
  - `node_hwmon_chip_names{chip,chip_name}` and `node_hwmon_sensor_label{…}` —
    **info series you must join on**: `chip` is derived from the device path
    (a PCI path like `0000_00_01_1_0000_03_00_0`), the human name (`amdgpu`,
    `nvme`, `k10temp`, `jc42`) is `chip_name`.
  - `node_hwmon_energy_joule_total` exists as a name but requires a chip with
    `energy1_input` — EPYC has none (that was `amd_energy`, removed), so it will
    stay absent on both host and VM. Do not plan a dashboard on it. (Unit note:
    the collector divides the raw value by 1e6, i.e. treats it as µJ.)
  - amdgpu's hwmon attribute set (which of `power1_average` vs `power1_input`
    materialises is asic-gated by the driver's `is_visible`): temp1/2/3_input +
    labels, fan1_*, pwm1, in0/1/2, power1_average, power1_input, power1_cap*,
    power2_cap*, freq1_input, freq2_input ([amdgpu-pm]).
- **`drm` collector output shape** ([ne-drm], [procfs-drm]): `node_drm_card_info`
  (labels card, memory_vendor, power_performance_level, unique_id, vendor),
  `node_drm_gpu_busy_percent{card}`, `node_drm_memory_vram_size_bytes`,
  `node_drm_memory_vram_used_bytes`, `node_drm_memory_vis_vram_{size,used}_bytes`,
  `node_drm_memory_gtt_{size,used}_bytes`. It skips cards whose
  `device/uevent` doesn't say `DRIVER=amdgpu`. **No power** in this collector —
  power must come from hwmon.
- Allowlist consequence: the k8s-monitoring `node_exporter` integration keep
  regex is a list of anchored regexes (EXPLORE §1). Add `node_rapl_.*`
  (host-side path, harmless here), `node_hwmon_.*` and `node_drm_.*`.
  `--collector.drm` goes in the subchart's `extraArgs` under the gpu-only
  double key (EXPLORE §1, D16 polarity precedent) — no wrapper-wide default change.
- Cardinality check before merging: on this node hwmon = 2 GPUs + N NVMe chips
  ≈ tens of series; `drm` = 8 series × cards. Small relative to the existing
  allowlist.

### Q3 — AMD GPU metrics for Radeon AI PRO R9700 (gfx1201) in this cluster

Target hardware is confirmed: **AMD Radeon AI PRO R9700, RDNA 4, LLVM target
`gfx1201`**, in ROCm's supported list (with amdgpu driver 31.60.0/31.70.0, and
documented host OSes Ubuntu/Debian/RHEL/SLES — openSUSE is *not* a documented
target) ([compat]). Third-party trackers agree on gfx1201 and report ROCm
6.4.1–10.0.0 usability ([gpucompat]).

**(a) The deployed device plugin's "built-in metrics" — not a metrics path.**
`rocm/k8s-device-plugin` has no metrics endpoint, no `--metrics-*` flags and no
metrics keys in its Helm values ([dp-values]). `/var/lib/amd-metrics-exporter`
is the *consumer* end of the exporter's health service: "Extends more granular
health detection per GPU using the exporter health service over grpc socket
service mounted on /var/lib/amd-metrics-exporter/" ([dp-readme]); AMD's install
guide pairs it with installing the Device Metrics Exporter and
`socket.path: /var/lib/amd-metrics-exporter/amdgpu_device_metrics_exporter_grpc.socket`
([dp-install]). So GPU metrics require the exporter, not a plugin flag. The
plugin's optional **node labeller** (`amd.com/gpu.*` labels) is a separate,
possibly useful sidecar (see Adjacent) ([dp-install]).

**(b) ROCm device-metrics-exporter — the supported candidate, with caveats.**
Repo/docs [dme]; releases [dme-rel]; chart defaults [dme-values]:

- Image `docker.io/rocm/device-metrics-exporter`, chart tag **`v1.5.6`**
  (v1.5.3 notes it is built on ROCm 10.1 libs); Helm repo
  `https://rocm.github.io/device-metrics-exporter`, chart
  `device-metrics-exporter-charts`; k8s requirements "ROCm 6.2.0+, Ubuntu 22.04+
  or SLES 15/16, k8s ≥1.29".
- DaemonSet, `privileged: true`, mounts `/dev`, `/sys`,
  `/var/lib/kubelet/pod-resources`, `/var/lib/amd-metrics-exporter`,
  `/var/run/exporter`, `/etc/metrics` (config); an initContainer blocks until
  `/sys/class/kfd` **and** `/sys/module/amdgpu/drivers` exist — i.e. `/dev/kfd`
  and KFD are hard requirements (docker usage passes `--device=/dev/kfd
  --device=/dev/dri`), so "works without /dev/kfd" is **no**. In the gpu VM both
  exist today (the router pods mount `/dev/kfd`; the plugin allocates it) —
  EXPLORE §4.
- Architecture since v1.5.x: `gpuagent` (ROCm/gpu-agent, gRPC over
  `/var/run/gpuagent.sock`) + `libamdsmi`; the exporter serves `/metrics` on
  **port 5000** (ClusterIP or NodePort), and the chart has a first-class
  `serviceMonitor:` block (`enabled`, `interval`, `labels: {}`,
  `metricRelabelings`) — compatible with this cluster's labelless
  ServiceMonitor consumption (EXPLORE §2).
- Metric names are plain `gpu_*` (e.g. `gpu_edge_temperature`,
  `gpu_free_vram`, `gpu_gfx_activity`, `gpu_clock`) with a rich label set
  (`gpu_id`, `gpu_uuid`, `card_model`, `card_series`, `card_vendor`,
  `driver_version`, `vbios_version`, `hostname`, `namespace`, `pod`,
  `workload_id`); the AMD dashboards carry a `g_metrics_prefix` variable whose
  other value is `amd_gpu_` ([dme-metricslist], [dme-grafana], [dme-issue171]).
  Pod/workload attribution comes from the kubelet pod-resources socket, which is
  why that mount exists.
- **Radeon (RDNA) support is real but thin**: v1.5.1 "MI350P and Radeon AI
  platforms are now supported"; later notes fix `gfx_activity` idle values and
  CPER health/`GPU_AFID_ERRORS` on Radeon AI ([dme-rel]). Profiling metrics
  (`GPU_PROF_*`) are "not supported … not exported on Radeon" or return 0, and
  the support matrix's platform axis is only `MI2xx`/`MI3xx`/`Radeon`
  ([dme-metricslist], [dme-matrix]).
- **Power on Radeon in a VM is the risk**: the power table marks
  `GPU_AVERAGE_PACKAGE_POWER [MI2xx, Radeon]` "not available on guest VM",
  `GPU_POWER_USAGE`/`GPU_ENERGY_CONSUMED` are `[MI2xx, MI3xx]` (not Radeon), and
  the matrix note says `hypervisor_guest` is "out of scope … false for all",
  i.e. unassessed rather than measured ([dme-metricslist], [dme-matrix]).
  Independent community reporting on RDNA3 consumer cards says DME's power and
  energy series are broken there and that most dashboard panels stay blank
  ([cax-readme]). AMD's own known-issues page confirms VM guests lose
  `card_model`/`serial_number` labels ([dme-known]).
- Docs/OS caveat for this node: openSUSE Tumbleweed is outside both AMD's ROCm
  support matrix ([compat]) and DME's stated OS list ([dme-k8s]) — a support
  caveat, not a technical blocker (ROCm workloads already run on the node).

**(c) amd-smi-based exporters.** AMD SMI is a library + CLI (`AMD SMI 27.2.0`
ships in ROCm 10.2 as the control/monitoring component) ([compat]); there is no
AMD-published Prometheus exporter *besides* DME — DME/gpu-agent **is** the
amd-smi-based exporter ([dme-dev]). Community exporters that shell out to
`amd-smi static --json` exist (see (d)) and degrade gracefully when ROCm is absent.

**(d) Community exporters + dashboards (fallback tier).**

- `kmulvey/radeon_exporter` — Go, Radeon-focused, listens on **9200**,
  `kmulvey/radeon_exporter:latest` container, ships `grafana-config.json`;
  13 stars, last push 2026-09 ([radeon-exporter]).
- `reloaded/prometheus_consumer_amdgpu_exporter` — explicitly "consumer-grade
  AMD GPUs (RDNA/RDNA2/RDNA3)": pure-Go sysfs/hwmon/`/proc/*/fdinfo` reader,
  optional `amd-smi static --json` backend, `amdgpu_` metric prefix, port
  **9504**, multi-arch `ghcr.io/reloaded/prometheus_consumer_amdgpu_exporter`,
  per-process VRAM/busy; 1 star, Go rewrite in flight, **RDNA4 not claimed**
  ([cax-readme]).
- `Haseeb-Arshad-Dev/sysfs-gpu-exporter` (sysfs, k8s-tagged, 0 stars),
  `maple52046/rdc-exporter` (ROCm RDC-based), `MartinEmrich/amdgpu_exporter`;
  the historically cited `poblahblahblah/go-amdgpu-exporter` no longer resolves
  ([gh-search]).
- Dashboards: DME ships four maintained JSON dashboards in-repo
  (`dashboard_overview.json`, `dashboard_gpu.json`, `dashboard_node.json`,
  `dashboard_job.json`, plus AINIC variants) imported via the Grafana UI, with
  the `g_metrics_prefix` variable — there is no grafana.com registry `gnetId`
  for them, so the repo's `gnetId/revision` renovate annotation pattern does
  **not** apply to vendored AMD dashboards ([dme-grafana]). The only widely used
  registry dashboard relevant here remains Node Exporter Full (`gnetId: 1860`),
  which covers hwmon panels ([ne-full]).

**Decision-grade fit for this repo.**

1. **Primary (recommended): the existing node-exporter.** Add `--collector.drm`
   and admit `node_hwmon_.*` + `node_drm_.*` (gpu-only double key). Yields per
   card: power (W) + power cap, edge/junction/memory temperature, sclk/mclk,
   fan, VRAM/GTT used/total, busy %, performance level — from a DS that is
   already running, already scraped, AMD-independent, and RDNA-generation
   agnostic (it reads the kernel's sysfs ABI). No new image, no privileged
   workload, no renovate pin, no trio-rule change (EXPLORE §3).
2. **Secondary (opt-in, richer GPU telemetry): DME v1.5.6.** Only if the
   ticket wants ECC/RAS, PCIe counters, per-process/workload attribution, or
   AMD's health semantics. Deliver as a first-party chart or vendored raw
   manifests (`services/gpu/prod/templates/`), privileged, `/dev`+`/sys`
   mounts, ServiceMonitor labelless, port 5000, and **validate on this node
   first** which `gpu_*` series actually appear (especially power) on a
   passed-through R9700 in a VM. Expect `gpu_energy_consumed`/`gpu_power_usage`
   to be missing and profiling series absent.
3. **Fallback (not recommended to adopt): community sysfs exporters** — they
   duplicate what node_exporter's hwmon+drm already gives, at one-star
   maintenance levels. Prefer them only if per-process GPU attribution becomes
   a requirement that DME can't meet.

### Contradictions and how to weigh them

- Ticket brief vs tree: "`amd_atl`/powercap amd-rapl is Zen4+, `amd_energy` is
  the AMD hwmon route" → **both stale**. Current trees (v6.6 and v7.3) put AMD
  RAPL in `intel_rapl_msr` with family 0x17 matched, and have no `amd_energy`
  at all (removed 2021 after PLATYPUS). Weigh: kernel source over summaries;
  the EXPLORE U-note is resolved in this direction.
- DME "Radeon AI supported" (release notes) vs DME docs (power row "not
  available on guest VM", matrix platforms without RDNA, profiling "not
  supported on Radeon") vs community report "power broken on RDNA3". Weigh:
  support = enumerated platform tags for temperature/activity/VRAM/clocks;
  **power on a Radeon guest remains unproven** → treat as a scrape-to-verify
  risk, and keep hwmon as the power source of record.
- DME docs' `hypervisor_guest` column claims to describe VM guests but its own
  header says the column is out of scope and false for everything — so it is
  *absence of data*, not evidence of failure, for our full-passthrough case.
- Full passthrough vs GIM/SR-IOV: every "hypervisor" statement in AMD's docs is
  about GIM/SR-IOV VFs (issue 171's reporter sees `MI300X VF`). Our topology is
  whole-function passthrough, where the guest driver is the only driver. AMD's
  virtualization matrix covers Instinct only; Radeon passthrough is
  undocumented ([compat]). Say so in the plan rather than implying support.
- EXPLORE's assumption that CPU energy might surface as
  `node_hwmon_energy_joule_total` is wrong for AMD (see above); the CPU-power
  metric name is `node_rapl_package_joules_total`.

### Implications for the plan

1. **Drop the VM-RAPL branch entirely.** No `--collector.rapl` work, no
   `node_rapl_*` expectation on the gpu cluster, no allowlist dependency for it
   on the k8s path. State in the plan that the in-cluster `rapl` collector will
   keep reporting `collector_success 0` by design (README semantics), so no
   alert should key off it.
2. **Move CPU power to the host branch (pve-svr).** Chunk shape: (a) host
   receipts — `lsmod | grep -E 'intel_rapl'`, `ls /sys/class/powercap`, root read
   of `intel-rapl:0/energy_uj`, `systemctl cat alloy | grep User=`; (b) if the
   zone exists, add `node_rapl_.*` to the **live** `/etc/alloy/config.alloy`
   keep regex and mirror that into the repo reference ConfigMap (host edit +
   repo refresh, EXPLORE §9); (c) if the Alloy service is not root, the fix is a
   systemd drop-in (`User=` / ACL) — a host-side decision, keep it owner-owned.
   Module loading itself is expected to be a non-issue on this platform ([pve-rapl]).
3. **Label the CPU-power series honestly**: package-wide, host-scoped,
   `rate()`-derived watts; it is *not* the VM's consumption and must not be
   summed with GPU power as "node power" without saying so.
4. **Make the GPU win cheap and first**: one gpu-only values change
   (`telemetryServices.node-exporter.extraArgs: ["--collector.drm"]` under the
   double key) + allowlist additions `node_hwmon_.*`, `node_drm_.*`. Dashboards
   join `node_hwmon_chip_names{chip_name="amdgpu"}` to identify cards (the
   `chip` label is a PCI path); power queries should accept
   `node_hwmon_power_average_watt` **or** `node_hwmon_power_watt` (which one
   exists is asic-gated) — write the query as a `or`/`label_replace` union, not a
   single name.
5. **Do not plan anything against the device plugin for metrics.** Leave
   `/var/lib/amd-metrics-exporter` mounted (harmless, and it is the health
   socket location if DME is ever added). The leftover 1.31.0.9 device-plugin DS
   double-advertising `amd.com/gpu` stays an owner/coord hygiene item, out of
   scope here (EXPLORE §4, OPEN QUESTIONS 7).
6. **If a richer GPU exporter is chosen**, prefer DME v1.5.6 over community
   exporters, but gate the chunk on a *manual pre-flight*: run the image once on
   the node (or a temporary DS) and capture `/metrics`, to confirm which `gpu_*`
   series exist on gfx1201 passthrough — including whether any power series is
   present at all — before any dashboard or alert is written against them.
   Budget for: `gpu_*` prefix, port 5000, privileged DS, `/sys/class/kfd`
   dependency, and Radeon's missing profiling/energy series.
7. **Dashboard strategy**: hwmon/drm panels can reuse Node Exporter Full
   (`gnetId: 1860`, repo's annotated-dashboard mechanism works); DME panels must
   be vendored JSON imports (no gnetId), so no renovate annotation applies.
8. **Support-matrix caveat to record in the plan**: openSUSE Tumbleweed is not
   in AMD's ROCm/DME supported OS lists ([compat], [dme-k8s]); any AMD-supplied
   stack is best-effort here, which is another argument for the kernel-sysfs
   (node_exporter) path as the primary.

### Adjacent (out of core scope)

- **If Ask B revives the BMC**: node_exporter's `ipmi` collector
  (`--collector.ipmi`, disabled by default, needs `OpenIPMI`/`/dev/ipmi0`) is the
  metrics path for BMC power/thermal sensors, and it exists in the Alloy unix
  exporter's collector list too. Unreachable inside the unprivileged DS
  containers (no `/dev/ipmi0` mount), so it would be a host-side collector.
- **GPU node labelling**: AMD's node labeller adds `amd.com/gpu.{product-name,
  device-id,vram,cu-count,family}` — useful if the plan wants a nodeSelector for
  GPU-bearing nodes on a cluster with no NFD labels at all (EXPLORE §4).
- **`drm` collector also feeds `node_drm_card_info.unique_id`** — a stable
  per-card identity to join DME's `gpu_uuid` against if both paths are ever
  deployed.

### Open questions (receipts needed; EXPLORE §5 scripts most of them)

1. Does `intel_rapl_msr` load and expose a `package-0` zone on pve-svr, readable
   as root (`cat /sys/class/powercap/intel-rapl:0/energy_uj`)?
2. Does the pve-svr Alloy service run as root (0400 `energy_uj`)?
3. What hwmon chips exist inside the gpu VM (`ls /sys/class/hwmon`,
   `cat */name`, `sensors`)? Expected: `amdgpu` ×2 + `nvme` ×N; if `amdgpu` is
   absent, the primary GPU-power path collapses to DME (and then to *no* power).
4. Which power attributes materialise for gfx1201 in hwmon — `power1_average`,
   `power1_input`, both, and does either read non-zero under load?
5. Does DME emit any power series for a passed-through R9700 in a VM
   (`gpu_average_package_power`/`gpu_power_usage`), and is `card_model` empty?
6. Does node_exporter v1.12.1's `drm` collector return series for both cards in
   the VM (it skips cards lacking `DRIVER=amdgpu` in `device/uevent`)?

#### Sources (Ask A)

- [ne-readme] node_exporter v1.12.1 README (collector tables, hwmon include/exclude flags, ErrNoData→success 0): https://raw.githubusercontent.com/prometheus/node_exporter/v1.12.1/README.md
- [ne-rapl-src] node_exporter v1.12.1 `collector/rapl_linux.go` (defaultEnabled, metric names, zone-label flag): https://raw.githubusercontent.com/prometheus/node_exporter/v1.12.1/collector/rapl_linux.go
- [ne-hwmon-src] node_exporter v1.12.1 `collector/hwmon_linux.go` (defaultEnabled, sensor types, unit conversions, naming): https://raw.githubusercontent.com/prometheus/node_exporter/v1.12.1/collector/hwmon_linux.go
- [ne-drm] node_exporter v1.12.1 `collector/drm_linux.go` (defaultDisabled, metric set): https://raw.githubusercontent.com/prometheus/node_exporter/v1.12.1/collector/drm_linux.go
- [procfs-powercap] prometheus/procfs `sysfs/class_powercap.go` (powercap zone `name`/`energy_uj`, index/name split): https://raw.githubusercontent.com/prometheus/procfs/master/sysfs/class_powercap.go
- [procfs-drm] prometheus/procfs `sysfs/class_drm_amdgpu.go` (amdgpu sysfs files read, DRIVER=amdgpu gate): https://raw.githubusercontent.com/prometheus/procfs/master/sysfs/class_drm_amdgpu.go
- [ne-full] Grafana Node Exporter Full dashboard (gnetId 1860): https://grafana.com/grafana/dashboards/1860-node-exporter-full/
- [alloy-unix] Grafana Alloy `prometheus.exporter.unix` reference (rapl/hwmon default-on, drm off; enable/disable/set_collectors): https://grafana.com/docs/alloy/latest/reference/components/prometheus/prometheus.exporter.unix/
- [rapl-msr-73] Linux v7.3 `drivers/powercap/intel_rapl_msr.c` (AMD MSR map, `X86_MATCH_VENDOR_FAM(AMD, 0x17/0x19/0x1A)`, control type `intel-rapl`): https://raw.githubusercontent.com/torvalds/linux/v7.3/drivers/powercap/intel_rapl_msr.c
- [rapl-msr-66] Linux v6.6 same file (AMD MSR map + `case X86_VENDOR_AMD` switch present in Proxmox-class kernels; family table lived elsewhere then): https://raw.githubusercontent.com/torvalds/linux/v6.6/drivers/powercap/intel_rapl_msr.c
- [rapl-common-68] Linux v6.8 `drivers/powercap/intel_rapl_common.c` (`rapl_ids` with `X86_MATCH_VENDOR_FAM(AMD, 0x17/0x19, &rapl_defaults_amd)`, probe gated by `x86_match_cpu(rapl_ids)`) — the Proxmox 8 kernel shape: https://raw.githubusercontent.com/torvalds/linux/v6.8/drivers/powercap/intel_rapl_common.c
- [rapl-common] Linux v7.3 `drivers/powercap/intel_rapl_common.c` (zone names package/core, `package-%d`, AMD per-PKG scope): https://raw.githubusercontent.com/torvalds/linux/v7.3/drivers/powercap/intel_rapl_common.c
- [powercap-sys] Linux v7.3 `drivers/powercap/powercap_sys.c` (energy_uj created `S_IRUSR`): https://raw.githubusercontent.com/torvalds/linux/v7.3/drivers/powercap/powercap_sys.c
- [powercap-root] commit 949dd0104c49 "powercap: restrict energy meter to root access" (CVE-2020-8694/PLATYPUS): https://github.com/torvalds/linux/commit/949dd0104c49
- [rapl-kconfig] Linux `drivers/powercap/Kconfig` (only `INTEL_RAPL`/`INTEL_RAPL_TPMI`, no AMD symbol): https://raw.githubusercontent.com/torvalds/linux/master/drivers/powercap/Kconfig
- [cap-kconfig] Linux v6.6 `drivers/powercap/Kconfig` (no AMD entry): https://raw.githubusercontent.com/torvalds/linux/v6.6/drivers/powercap/Kconfig
- [hwmon-kconfig] Linux v6.6 `drivers/hwmon/Kconfig` (no `CONFIG_AMD_ENERGY`): https://raw.githubusercontent.com/torvalds/linux/v6.6/drivers/hwmon/Kconfig
- [hwmon-tree] Linux v7.3 `drivers/hwmon/` contents listing — no `amd_energy.c` (GitHub API): https://api.github.com/repos/torvalds/linux/contents/drivers/hwmon?ref=v7.3
- [amd-energy-remove] commit 9049572fb145 "hwmon: Remove amd_energy driver" (2021-04-20, PLATYPUS rationale): https://github.com/torvalds/linux/commit/9049572fb145
- [phoronix-energy] Phoronix on the amd_energy removal: https://www.phoronix.com/news/No-More-AMD-Energy
- [phoronix-powercap] Phoronix: AMD Zen1/2/3 PowerCap RAPL support in Linux 5.11 (family 17h/19h): https://www.phoronix.com/news/AMD-Zen-PowerCap-RAPL-5.11
- [amd-energy-out-of-tree] Out-of-tree amd_energy copies (AMD mirror / backport): https://github.com/amd/amd_energy , https://github.com/LAhmos/amd_energy
- [k10temp] Linux v7.3 `drivers/hwmon/k10temp.c` (PCI/D-F bind, temperature-only attributes): https://raw.githubusercontent.com/torvalds/linux/v7.3/drivers/hwmon/k10temp.c
- [amdgpu-pm] Linux v7.3 `drivers/gpu/drm/amd/pm/amdgpu_pm.c` (hwmon attr set: temp1-3, power1_average/input/cap, in0-2, freq1/2, fan): https://raw.githubusercontent.com/torvalds/linux/v7.3/drivers/gpu/drm/amd/pm/amdgpu_pm.c
- [qemu-rapl] QEMU spec "RAPL MSR support" (Intel MSRs only; `-accel kvm,rapl=true`; limitation: Intel hosts only): https://www.qemu.org/docs/master/specs/rapl-msr.html
- [kvm-msrs] Linux v7.3 `arch/x86/kvm/msrs.c` (MSR emulation/filter; no AMD energy MSRs): https://raw.githubusercontent.com/torvalds/linux/v7.3/arch/x86/kvm/msrs.c
- [askubuntu-rapl] "intel_rapl: no valid rapl domains" in a VM: https://askubuntu.com/questions/449574/intel-rapl-no-valid-rapl-domains-message-upon-boot
- [pve-rapl] Proxmox forum thread, Supermicro H12SSL-i + EPYC 7742, boot path through `intel_rapl_common`: https://forum.proxmox.com/threads/can-not-install-proxmox-8-stuck-at-intel_rapl_common.133380/
- [kvm-hwmon-patch] Third-party KVM hwmon/MSR passthrough patch set (existence proof, unofficial): https://deepwiki.com/zarolxyz/kvm_cpu_patch/4.1-hardware-monitoring-passthrough
- [setup-cm] Repo host-Alloy setup runbook (drop-in adds only EnvironmentFile): services/monitoring/prod/templates/configmap-alloy-external-setup.yaml
- [compat] ROCm 10.2.0 compatibility matrix (Radeon AI PRO R9700 = gfx1201, RDNA 4; supported OS list; AMD SMI 27.2.0; virtualization tables Instinct-only): https://rocm.docs.amd.com/en/latest/compatibility/compatibility-matrix.html
- [gpucompat] Third-party R9700 compat page (gfx1201, ROCm 6.4.1–10.0.0): https://gpucompat.com/gpus/amd-radeon-ai-pro-r9700/
- [dme] ROCm/device-metrics-exporter (README, features): https://github.com/ROCm/device-metrics-exporter
- [dme-rel] DME releases/release notes (v1.5.1 "MI350P and Radeon AI platforms are now supported"; ROCm 10.x bases; gpu-agent UDS): https://raw.githubusercontent.com/ROCm/device-metrics-exporter/main/docs/releasenotes.md
- [dme-values] DME Helm chart values (image `docker.io/rocm/device-metrics-exporter:v1.5.6`, port 5000, serviceMonitor block, monitor.resources.gpu): https://raw.githubusercontent.com/ROCm/device-metrics-exporter/main/helm-charts/values.yaml
- [dme-ds] DME chart DaemonSet template (privileged, /dev + /sys + pod-resources + /var/lib/amd-metrics-exporter mounts, kfd/amdgpu initContainer): https://raw.githubusercontent.com/ROCm/device-metrics-exporter/main/helm-charts/templates/daemonsets.yaml
- [dme-k8s] DME Kubernetes (Helm) installation (system requirements; helm repo `rocm.github.io/device-metrics-exporter`): https://raw.githubusercontent.com/ROCm/device-metrics-exporter/main/docs/installation/kubernetes-helm.md
- [dme-metricslist] DME metric list (gpu_* names, platform tags incl. `[MI2xx, Radeon]`, "not available on guest VM", Radeon profiling unsupported): https://raw.githubusercontent.com/ROCm/device-metrics-exporter/main/docs/configuration/metricslist.md
- [dme-matrix] DME metrics-support-matrix.yaml (platform axis MI2xx/MI3xx/Radeon; `hypervisor_guest` out of scope): https://raw.githubusercontent.com/ROCm/device-metrics-exporter/main/docs/configuration/metrics-support-matrix.yaml
- [dme-known] DME known issues (VM guest → empty card_model/serial_number): https://raw.githubusercontent.com/ROCm/device-metrics-exporter/main/docs/knownissues.md
- [dme-issue171] DME issue 171 (real `/metrics` sample: gpu_* names + full label set, empty card_model under virtualization): https://github.com/ROCm/device-metrics-exporter/issues/171
- [dme-grafana] DME Prometheus/Grafana integration (four bundled dashboards, `g_metrics_prefix` → `amd_gpu_`) + ServiceMonitor doc (chart `serviceMonitor.enabled`, `<release>-amd-metrics-exporter`): https://raw.githubusercontent.com/ROCm/device-metrics-exporter/main/docs/integrations/prometheus-grafana.md , https://raw.githubusercontent.com/ROCm/device-metrics-exporter/main/docs/integrations/prometheus-servicemonitor.md
- [dme-dev] DME developer guide (gpu-agent dependency: "AMD Instinct and Radeon AI GPUs", gRPC over `/var/run/gpuagent.sock`): https://raw.githubusercontent.com/ROCm/device-metrics-exporter/main/docs/developerguide.md
- [gpu-agent] ROCm/gpu-agent (the amdsmi-backed agent DME embeds): https://github.com/ROCm/gpu-agent
- [dp-readme] ROCm/k8s-device-plugin README (health service over gRPC socket mounted on /var/lib/amd-metrics-exporter): https://raw.githubusercontent.com/ROCm/k8s-device-plugin/master/README.md
- [dp-install] AMD Device Plugin Installation Guide (health checks require installing DME with the gRPC socket; GPU Operator bundles plugin+labeller+exporter; labeller `amd.com/gpu.*` labels): https://instinct.docs.amd.com/projects/k8s-device-plugin/en/latest/user-guide/installation.html
- [dp-values] ROCm/k8s-device-plugin Helm values (no metrics keys): https://raw.githubusercontent.com/ROCm/k8s-device-plugin/master/helm/amd-gpu/values.yaml
- [cax-readme] `reloaded/prometheus_consumer_amdgpu_exporter` README (consumer/RDNA focus, sysfs+amd-smi backends, `amdgpu_` prefix, port 9504, DME power-series caveats on RDNA3): https://raw.githubusercontent.com/reloaded/prometheus_consumer_amdgpu_exporter/main/README.md
- [radeon-exporter] `kmulvey/radeon_exporter` (port 9200, container, bundled Grafana config): https://github.com/kmulvey/radeon_exporter
- [gh-search] GitHub repository search for amdgpu/ROCm exporters (community landscape, incl. dead `poblahblahblah/go-amdgpu-exporter`): https://api.github.com/search/repositories?q=amdgpu+exporter

RESULT
status: DONE
chunk: research-ask-a
files_changed: [.agents/plans/2026/2026-12-feat-gpu-hw-exporters/RESEARCH.md]
commands_run: [read EXPLORE.md (347 lines) => pass, ls ticket folder (no RESEARCH.md/plan file yet) => pass, searxng MCP over HTTP (session handshake + ~15 web_search calls) => pass, webfetch node_exporter README v1.12.1 + master, QEMU rapl-msr spec, Alloy prometheus.exporter.unix docs, ROCm 10.2 compatibility matrix, AMD device-plugin installation guide => pass, curl linux v5.13/v6.6/v6.8/v7.3/master powercap+hwmon+amdgpu+KVM sources and greps => pass, GitHub API tree/contents/commits/releases lookups (torvalds/linux, prometheus/node_exporter v1.12.1 sources, prometheus/procfs sysfs, ROCm/device-metrics-exporter incl. shallow clone + greps, ROCm/k8s-device-plugin, community exporter repos) => pass, git clone --depth 1 ROCm/device-metrics-exporter (177M, read-only greps) => pass, grep repo alloy host setup ConfigMap => pass]
deviations: global-searxng is NOT in this session's MCP catalog (only reachable as the raw HTTP MCP endpoint from the Coder workspace), so search ran through a hand-rolled JSON-RPC client against `http://mcp-mcp-searxng-headless.default:8080/mcp` (ihor-sokoliuk/mcp-searxng 2.8.1, rate-limited 20 req/60s) with `webfetch` for page reads — same backend, scripted transport. RESEARCH.md did not exist, so the file was created with a 4-line read-order header plus this Ask A section; Ask B appends below. Verification depth was biased toward primary sources (kernel/git sources and vendor docs) because the searxng instance's ranking was poor for the niche queries.
friction: global-searxng absent from the tool catalog — resolved by driving its MCP HTTP endpoint directly (init + session-id reuse) and by using webfetch/API calls instead of search where a direct URL existed (cost ~3 probes to discover the catalog gap); searxng result quality was poor for exporter/dashboard queries (noise from general engines) — resolved by switching to the GitHub API repo/metadata endpoints and vendor docs; `poblahblahblah/go-amdgpu-exporter` (the historically cited community exporter) 404s, so the community landscape had to be re-derived from search results; the Proxmox kernel-config fetch (git.proxmox.com blob paths) failed — the host-module fact is left as a host receipt instead of a doc claim; a compaction fired mid-run just before writing this file (no protocol ran per the handoff note; findings were written out immediately from context).
open_questions: (1) Host receipts still needed to size the CPU-power chunk: is `intel_rapl_msr` loaded on pve-svr with a `package-0` zone readable as root, and does its Alloy service run as root? (2) Do `amdgpu` hwmon chips exist inside the gpu VM, and does the R9700 expose `power1_average`/`power1_input` with non-zero values under load? (3) Will DME v1.5.6 emit any power series for a passed-through R9700 in a guest (AMD's matrix leaves `hypervisor_guest` unassessed) — decide only after a `/metrics` pre-flight scrape; (4) Is a DME deployment wanted at all in this ticket, or is the node_exporter hwmon+drm path the whole GPU scope? (5) Owner-side: does the double-advertised leftover old device-plugin DaemonSet get pruned under this ticket (EXPLORE OPEN QUESTIONS 7)?
next_suggested: Hand RESEARCH.md to agent-plan: chunk 1 = gpu-only `--collector.drm` + `node_hwmon_.*`/`node_drm_.*` allowlist (with the hwmon chip_name join), chunk 2 = pve-svr host-side RAPL receipts + live alloy keep-regex edit mirrored to the repo reference, and keep DME as an explicitly gated optional chunk behind a `/metrics` pre-flight on the node.

## Ask B — Supermicro H12SSL-i: what a healthy BMC looks like, and what "broken" looks like

Research Ask B of 2 (BMC/IPMI triage briefing). Run 2026-12-05. Subject: the pve-svr
Proxmox host board (Supermicro H12SSL-i, EPYC Rome) — owner suspects the BMC is
broken; the lab sees **zero** IPMI data anywhere (EXPLORE §4: TSDB `ipmi.*` = 0; no
ipmi exporter). Method: Supermicro official docs (board manual MNL-2314, X12/H12 BMC
guide, firmware update+recovery guide, IPMI FAQ) + Linux kernel v6.6 IPMI driver
sources + field-experience reports from the large H12SSL-i owner community +
protocol docs (ipmitool, DMTF Redfish). Perspectives covered: vendor doc reader,
kernel/driver, field service, BMC security/config, monitoring exporter. This section
is owner-facing — every claim says how to *check it at the machine*. Ask A owns the
OS-side exporter path; here we only settle BMC health and what a revived BMC would
add. Sources are keyed `[like-this]` at the bottom.

### TLDR (read this first, work through the rest at the machine)

- **Look at LEDM1 first** (small LED on the board, near the BMC). Healthy = slow green
  blink once the PSU is on (even before the box is powered on). Solid green = "BMC not
  ready"; completely dark after a minute on standby = BMC firmware not running or
  BMC power rails dead [mnl][stho-dead].
- **Then look at the UEFI IPMI tab** (Del at boot): it reads `BMC Firmware Revision`
  and `IPMI STATUS` straight from the BMC. Real revision + status Normal = BMC alive;
  `Unknown` / `Not Working` = BMC-side problem — the official next step is a BMC
  re-flash via UEFI/DOS, and if that fails Supermicro calls the firmware corrupted
  [mnl][faq44962].
- **The mgmt-port link LED proves almost nothing.** Real dead-BMC cases on this exact
  board show link LEDs on the IPMI port while the BMC is dead, and a BMC that never
  appears on DHCP despite linking [stho-dead][sth-nt]. Link ≠ alive.
- **Fans tell too**: on this board the BMC is the *only* fan controller; dead/hung BMC
  ⇒ chassis fans run away at full speed (owners report constant 100% with dark LEDM1)
  [mnl][sth-nopost][sth-init].
- **`ipmitool -I open mc info` on pve-svr is the single best command** — it uses the
  KCS hardware channel and needs no BMC network at all. It answering = BMC firmware
  alive and your problem is only LAN config; timeouts / KCS errors = BMC-side fault
  [ipmitool-man][k-si].
- **In-band works but LAN doesn't** ⇒ it's a *config* problem, not a broken BMC: read
  `ipmitool -I open lan print 1` (IP `0.0.0.0` = simply unconfigured; the default LAN
  mode is "Failover" and the BMC may sit on the shared/NCSI path instead of the
  dedicated port), fix with `lan set ...`/`ipmicfg -dhcp off -m ...`, then
  `ipmitool mc reset cold` [mnl][ipmicfg][calnex].
- **LAN reachable but sessions refused** (`Unable to establish IPMI v2 / RMCP+
  session`) is usually credentials/cipher/privilege, not death: try `-C 17`, check user
  2 (ADMIN) has privilege 4 via in-band `user list 1` + `channel setaccess`
  [redhat-cipher][doofer].
- **Recovery ladder if firmware is dead**: BMC Web "Update or Recover" (needs a live
  BMC) → in-band flash (SUM/UEFI shell SUM.efi or the flasher bundled in the BMC FW
  package, via KCS) → external SPI clip programmer (CH341A) / RMA. H12SSL-i has **no
  recovery jumper**; beware the known BMC-VRM hardware failure on early boards
  [rec][sum][stho-dead][sth-init].
- **Even a revived BMC won't meter wall watts on this board** — ATX PSU with no PMBus
  telemetry; sensors cover temps/fans/voltages only. Ask A's package-power path stays
  relevant regardless (verify with `ipmitool sdr elist all | grep -iE 'watt|power'`)
  [mnl][prod].
- **A dead BMC does not stop the host from booting** — you already have this
  symptom if pve-svr boots normally while nothing IPMI answers; it may still slow
  boot by minutes while `ipmi_si` retries (see §4) [stho-dead][ipl-hang].

### 1. What the BMC on this board actually is

Ground truth from the product page and the manual [prod][mnl]:

- **ASPEED AST2500** SoC running Supermicro's IPMI 2.0 stack ("MegaRAC"-family web
  stack; some later firmware builds are the `-ROT-` dual-image variant) [prod][sth-notwork].
  (Marketing pages split H12 across AST2500/AST2600 generations; the H12SSL-i page
  pins AST2500 — trust the product page here [bmcres].)
- **Network**: one rear RJ45 **dedicated IPMI LAN** (Realtek RTL8211F PHY, port
  labeled IPMI_LAN on the board) **plus an NCSI shared-LAN option** (JNCSI1 header).
  UEFI default `IPMI LAN Selection = Failover` — the BMC can be sitting on the shared
  NIC path instead of the dedicated port; `IPMI Network Link Status` in UEFI shows
  which [mnl][prod].
- **Interfaces into the BMC**: (a) **KCS system interface** to the host CPU (what
  `ipmitool -I open` uses in-band — works with zero network); (b) **IPMI-over-LAN
  RMCP+ UDP/623** (`-I lanplus`); (c) **HTTPS web UI :443** with HTML5/iKVM remote
  console, virtual media, and **Redfish** (the X12/H12 BMC guide applies to
  H12SSL-i; live H12 units report e.g. "Redfish Version 1.11.0") [bmcg][sth-reset];
  (d) **SOL** (serial-over-LAN, rear COM port is COM1, Console Redirection in UEFI);
  (e) IPMIView/SMCIPMITool apps [ipmig][bmcg][mnl].
- **The AST2500 is also the board's only video controller** — the rear VGA port is
  "ASPEED AST2500 BMC graphics". A dead BMC = dead onboard VGA (confirmed by owners
  with dead BMCs: "VGA output seems completely dead"); console work then needs a
  discrete GPU or SOL-if-BMC-recovers [prod][sth-nt].
- **Credentials era**: policy split Nov 2019 → Jan 1 2020 (California SB-327). H12SSL-i
  is post-split: it **ships with user `ADMIN` + a unique password printed on a label
  on the motherboard** (near the BMC chip + a spare label on the CPU socket cover)
  — stated verbatim in this board's manual and the H12 recovery guide
  [mnl][rec][ipmifeat]. Older-era pairs you may still meet on a used/reflashed board:
  `ADMIN`/`ADMIN` (pre-2020 firmware line) and `USERID`/`PASSWORD` (X9/X10-era)
  [ipmig][nutanix]. A firmware flash **without "Preserve configuration" resets the
  password back to the label value** — a classic "my password stopped working"
  trigger [rec][mitac][dtu].
- **Everything fan-related lives in the BMC**: 7 PWM fan headers, dual cooling zones,
  PID/Manual modes via web UI only; the BMC "detects" connected fans only at its own
  boot [mnl][sth-noctua]. There is no BIOS fan control fallback on this board.
- **What it monitors** (manual §System Health): voltages (+1.8/3.3/5/12V, standby
  rails, VBAT, memory), CPU/system/memory temperatures, fan tach, PSU *status* — and
  **no watt/energy sensor is listed** (see §6) [mnl].

### 2. Signs of a HEALTHY BMC (absence of any of these = evidence)

Check in this order — each is independent of the others:

| # | Check | Healthy answer |
|---|---|---|
| H1 | **LEDM1 heartbeat LED** on the board, PSU standby power present, *before* pressing power | Slow green **blink** = normal. (Solid = "BMC not ready"; fast blink = initializing; **dark** = firmware not running / BMC rails dead) [mnl] |
| H2 | **UEFI → IPMI tab** (press Del at POST) | `BMC Firmware Revision` shows a version and `IPMI STATUS` reads working; below it `BMC Network Configuration` shows the live Station IP — official values from the BMC over KCS, no network needed [mnl][faq44962] |
| H3 | **Fans**: quiet, PWM-controlled after boot | BMC PID control active; no unexplained full-speed run [mnl] |
| H4 | **On-host dmesg** (`ipmi_si` loaded, see §4) | `ipmi_si IPI0001:00:00.0: Trying ACPI-specified kcs state machine at i/o address 0xca2, slave address 0x20, irq 0` → `IPMI kcs interface initialized`, then `IPMI message handler: Found new BMC (man_id: 0x…, prod_id: …)` — that "Found new BMC" line is the healthy bring-up receipt [k-si][k-msg] |
| H5 | **`ipmitool -I open mc info`** on pve-svr | Device ID / firmware revision / "IPMI Version 2.0" answers in <1 s; `mc selftest` → "self test: passed" [ipmitool-man] |
| H6 | **`ipmitool -I open sdr elist`** | Full sensor list (CPU/System/Memory temps, FAN1–5/A/B RPM, voltage rails) all `ok`; readings change with load |
| H7 | **`ipmitool -I open sel elist`** | Boot events recorded ("System Boot …", "Initiated by power up"); BIOS writes SEL boot records when `SEL Components=Enabled` in UEFI [mnl] |
| H8 | **`ipmitool -I open lan print 1`** | Shows the real IP/netmask/gateway the BMC is using (`IP Address Source` Static or DHCP) — this is your ground truth for the LAN path [safeguard] |
| H9 | **LAN side**: `ipmitool -I lanplus -C 17 -H <ip> -U ADMIN -P '<pass>' mc info` | Same Device ID as H5 (that match also proves dedicated+shared land on the same BMC) |
| H10 | **`curl -k https://<ip>/`** login page; **`/redfish/v1/`** | Web UI up (older TLS stacks like quirky browsers — owners needed Chromium when Firefox refused the session [sth-notwork]); Redfish service root answers JSON **without auth** per DMTF spec; on Supermicro AST2500-era firmware some Redfish *operations* are licensed (SFT-OOB-LIC/SFT-DCMS-SINGLE) — root responding is the health signal, deep API use may not be [dmtf][rfref][sth-reset] |
| H11 | Console: HTML5 remote console / SOL (`ipmitool sol activate` after UEFI Console Redirection=Enabled on COM1) | Live video/serial = the full remote path is healthy [bmcg][mnl] |

One nuance that saves false alarms: the web UI's CPU/RAM "System Information" is
uploaded by the BIOS only after a successful POST (`fullsmbios`); a BMC showing stale
or empty CPU/RAM info is "alive but uninformed", not broken [l1t][sth-reset].

### 3. Signs of a BROKEN BMC — ranked triage ladder (cheapest tell first)

Rung 0 — **board-level, no tools**:
- LEDM1 solid or dark after ≥1 min standby → per the manual, "not ready"/not running
  [mnl]. Real dead-BMC H12SSL-i owners: "LEDM1 … I have not once seen that LED blink"
  [stho-dead], same on the H12SSL-NT twin [sth-nt].
- Chassis fans stuck at full speed + dark LEDM1 → BMC (the only PWM controller) is
  out; observed exactly this on this board family [sth-nopost][sth-init]. (Also: CPU
  fan jumping to full speed the moment the PSU switch flips, before power button, is
  the "BMC hasn't taken over yet / at all" signature [sth-init].)
- ~5 min cold-boot delay before anything appears: the BIOS waits on the BMC
  ("Wait for BMC" BIOS option makes this explicit; BIOS hands SMBIOS data to the BMC
  and stalls if it doesn't answer) [stho-dead][sth-init].
- **What does NOT count as broken**: POST itself proceeding normally, host OS booting
  fine — the BMC is out-of-band, a dead one never stops the box working; and the rear
  UID button lighting the UID LED (hardware/CPLD path — it works even with a dead BMC;
  only *IPMI-triggered* UID needs a live BMC) [stho-dead][sth-nt][mnl].

Rung 1 — **network posture** (do this before believing anything is bricked):
- Link/activity LED on the IPMI port: **weak evidence both ways.** Owners with
  confirmed-dead BMCs report steady green link and even blinking, with the device
  never appearing on DHCP/ARP [stho-dead][sth-nt]. Treat it as "PHY sees cable", not
  "BMC alive".
- No ARP/ICMP and no new DHCP lease ≠ dead: the BMC may be (a) unconfigured static
  (0.0.0.0), (b) sitting on a stale static IP from a previous owner's subnet, (c) on
  the **shared/NCSI failover path** instead of the dedicated port (default
  `Failover`) [mnl]. Check UEFI H2/H8 first, and scan the *old* subnet too if the
  board is used.
- ARP+ICMP answered but web/IPMI dead → BMC network-stack or service problem, or the
  classic config faults in rung 3.

Rung 2 — **in-band KCS verdict** (the real health gate; commands in §4):
- Healthy: see H4/H5.
- Dead/hung BMC with `ipmi_si` loaded: the probe line appears, then commands time
  out — expect minutes-long boot delays while the driver retries, `modprobe ipmi_si`
  hanging in D-state, and timeout/invalid-state noise like `BMC returned 0x.., retry
  get bmc device id`, `KCS in invalid state N`, `ipmi_si(SI_CHECK_BMC): Failed to get
  Global Enables 0xc6` — these are the verified current-tree/field strings; the
  forum-lore forms ("Error adding BMC watch dog", `Error accessing base: -110`) are
  older/paraphrased spellings of the same timeout class (`-110` = ETIMEDOUT)
  [k-si][k-msg][rh-es][ipl-hang][openipmi-ml]. `Unable to find any System
  Interface(s)` instead means the kernel never saw a KCS interface at all (driver
  not loaded / IPMI disabled in BIOS / ACPI entry missing) [k-si].
- `mc info` answers **over LAN** but sensors are blank/garbage: BMC "up but sick" —
  reflash class (see Supermicro's own FAQ: wrong/blank IPMI status → reflash; still
  wrong → firmware corrupted) [faq44962].

Rung 3 — **"refused" is not "dead"** (auth/network faults masquerading as death):
- `Error: Unable to establish IPMI v2 / RMCP+ session` with correct creds: modern
  ipmitool defaults to cipher suite 17, older firmware/clients to 3; BMCs locked
  down by security policy refuse suites/privileges — try `-C 17`, then in-band
  `ipmitool user list 1` and `channel setaccess 1 2 callin=on link=on ipmi=on
  privilege=4` (user 2 = ADMIN on Supermicro), and note the BMC's
  auth-failure **lockout** and password-complexity features can freeze an account
  after repeated bad tries [redhat-cipher][doofer][intel1143][ipmifeat].
- Web page refused / `Session timed out` → old TLS stack on older firmware — try
  Chromium/another browser before declaring death [sth-notwork].
- Password recently "changed itself" → you flashed without Preserve Configuration
  (reverts to label password) or factory-defaulted (`IPMICFG -fd`) [rec][mitac][nutanix].

Rung 4 — **firmware-dead signature**:
- UEFI says `BMC Firmware Revision: Unknown` / `IPMI STATUS: Not Working` AND
  `ipmitool -I open` times out AND LEDM1 dark → firmware not executing. Supermicro's
  own triage: reflash BMC FW via DOS/UEFI (per the instructions in the BMC FW
  package); "If BMC is still unresponsive / not correct state, BMC FW is most likely
  corrupted" [faq44962]. The dead-after-flash form is well documented (flash refused
  mid-write / interrupted AC → BMC reboots into nothing) [sth-notwork][rec].
- SUM.efi on such a board failing with `Exit Code 101 … send IPMI failed` is this
  state: the in-band update path can't reach the BMC at all [stho-dead][sum].

Rung 5 — **hardware-dead** (the H12SSL-specific one):
- The H12SSL-i/C family has a known BMC power-VRM failure mode ("VRMs for BMC
  cracked/damaged"; board revision 1.02 relocated them and, per the repair
  community, did not eliminate the class; boards can also brick by undefined input
  voltage) [stho-dead]. The H12SSL-NT twin case resolved by replacing an
  LDO/regulator (U6) — the BMC chip got 0 V — so "completely dead BMC on an
  otherwise-working board" is sometimes one dead regulator, repairable at board
  level [sth-nt].
- Last-resort diagnostics: measure BMC standby rails / inspect around the AST2500,
  or (the community's phrase) "if you get it repaired, sell it" [stho-dead]. RMA if
  in warranty — this is not a settings fix.

### 4. Host-side triage — run this on pve-svr as root (Proxmox/Debian)

Paste-ready block; each command's healthy answer and what a failure means is in
§2/§3. Capture the whole session as the BMC receipt (same receipt shape EXPLORE §5
uses — label it `RECEIPT <date> pve-svr BMC` and keep the raw output):

```bash
# 0) tools (Proxmox hosts are Debian; ipmitool is a normal package)
apt-get update && apt-get -y install ipmitool

# 1) kernel side — is the in-band channel up?
lsmod | grep -E '^ipmi'
modprobe ipmi_msghandler; modprobe ipmi_devintf; modprobe ipmi_si   # order: msghandler first
dmesg | grep -iE 'ipmi|bmc|kcs'          # H4 strings vs rung-2 strings, note timings
ls -l /dev/ipmi*                          # /dev/ipmi0 = ipmi_si bound + ipmi_devintf loaded
dmidecode -t 38 2>/dev/null               # SMBIOS "IPMI Device Info": should list KCS sys iface
# (optional quick SMBIOS view: dmidecode -t 42 — management component + timestamp)

# 2) BMC liveness WITHOUT any network (KCS) — this is the verdict block
ipmitool -I open mc info                  # version/manufacturer => BMC firmware RUNNING
ipmitool -I open mc selftest              # "passed"
ipmitool -I open sdr elist all            # full sensor inventory incl. any watt sensor (see §6)
ipmitool -I open sel elist | tail -50     # SEL: boot events, sensor asserts, watchdog events
ipmitool -I open sel time get             # BMC clock sanity (affects every SEL row you'll read)
ipmitool -I open chassis status           # power state as the BMC sees it (ACPI vs chassis)
ipmitool -I open lan print 1              # ground truth: IP source/static-or-DHCP, IP, MAC, VLAN, ciphers
ipmitool -I open fru print 0              # board serial/FRU (also useful inventory receipt)

# 3) LAN-side checks — run from any box on the mgmt LAN, after reading the IP from step 2
ping -c2 <BMC-IP>; arp -n <BMC-IP>        # (or: arp-scan --localnet — look for Supermicro/ASPEED MAC)
ipmitool -I lanplus -C 17 -H <BMC-IP> -U ADMIN -P '<password>' mc info
curl -sk https://<BMC-IP>/redfish/v1/ | head -20   # service root needs no auth
ipmitool -I lanplus -C 17 -H <BMC-IP> -U ADMIN -P '<password>' sol info

# 4) If KCS answers but LAN is wrong/unset — fix config (KCS proves BMC salvageable)
ipmitool -I open lan print 1 | grep -E 'IP Address|MAC'   # 0.0.0.0 => just unconfigured, not broken
ipmitool -I open lan set 1 ipsrc static                   # or ipsrc dhcp
ipmitool -I open lan set 1 ipaddr <ip>/<mask>             # + lan defgw ipaddr <gw>
ipmitool mc reset cold                                    # BMC reboots ~1 min; host unaffected
ipmitool -I open channel getciphers ipmi 1                # which cipher suites it will accept
```

Reading the ladder: **step 2 answering ⇒ the BMC is alive** — everything after that
is configuration (IP/DHCP/VLAN/failover-path/user/cipher), fixable in minutes.
**Step 2 timeouts (or `ipmi_si` never binds) with LEDM1 dark ⇒ firmware-dead or
hardware-dead** — UEFI H2 tells you which of rung 4 vs 5 to chase, and §5 is your
recovery ladder. If `ipmi_si` retries are delaying Proxmox boots while you triage,
blacklisting `ipmi_si` (or `modprobe.conf` options `ipmi_si.trydefaults=0
ipmi_si.dont_probe="kcs"`) is the standard mitigation until the BMC is revived
[k-si][ipl-hang].

### 5. Recovery paths ("broken" vs "gone")

In order — each rung assumes the rung above failed:

1. **BMC cold reset first** (`ipmitool -I open mc reset cold` or `IPMICFG -r`, or
   Web UI Maintenance→BMC Reset): ~60–90 s outage of IPMI only, host unaffected;
   cures hung firmware; owner-reported resets are also visible in the BMC event log
   (`MEL-0056 BMC was reset`) so you can see it happened [ipmig][sth-reset][nutanix].
2. **Re-flash via BMC Web UI** ("Maintenance → Firmware Update", the *Update or
   Recover* screen): official H12 procedure; the same screen offers **Recover** and a
   **golden-image / Backup Existing BMC Image** mechanism on the ROT-capable builds
   (Maintenance→Firmware Image Location / golden image, ch. 3) — a dual-image rescue
   that owners have used to restore boards whose main image went bad. Uncheck
   "Preserve configuration" unless you want the password left alone
   [rec][l1t][dtu][mitac].
3. **In-band flash without any network**: (a) **SUM in Linux** (`./sum -c UpdateBmc
   --file …` local, in-band channel) or (b) **UEFI shell `SUM.efi -c UpdateBmc`** —
   official for X12/H12 **except "H12 non-RoT systems"** (check which image class your
   board runs: `-ROT-` in the BMC build name), or (c) the flasher bundled in the BMC
   FW ZIP (`lUpdate`/`AlUpdate -i kcs` — KCS channel, works while the BMC network
   stack is dead as long as the BMC boots its boot service) [bmcg][sum][tk][ahelp].
   Failure `Exit Code 101 / send IPMI failed` = KCS can't reach the BMC at all —
   that's rung-4/5 territory, not a tool problem [stho-dead].
4. **Factory defaults as therapy**: `IPMICFG -fd` (config) / `-fdl` (clean LAN) —
   resets users/network to label defaults; password reverts to the motherboard-label
   value [ipmicfg][nutanix].
5. **There is no BMC recovery jumper on this board.** With the boot service itself
   gone, the remaining paths are external SPI flash programming of the BMC SPI flash
   (community: CH341A clip; the general BMC principle: the SPI boot block is what
   answers KCS, and only a flasher clip gets you back if that's corrupted) or
   board-level repair / RMA — and on H12SSL-class boards the dead-BMC cause is
   sometimes a dead BMC supply regulator, not flash at all
   [sth-init][edsai][sth-nt][stho-dead].
6. **Do not expect the OS to notice loudly.** A firmware-dead BMC leaves pve-svr
   running perfectly — which is exactly the lab's current state (normal boots, zero
   IPMI data). The recovery decision is purely "do I want BMC functions back" (§6).

### 6. What a healthy BMC would add to this lab (and the honest limit)

What you'd actually get back, beyond console rescue:

- **Metrics**: the standard Prometheus route is **ipmi_exporter** (FreeIPMI-backed;
  local `/metrics` on pve-svr — needs root — or the **multi-target remote mode**
  where a monitor-side exporter polls the BMC over the LAN, useful precisely because
  the BMC keeps serving sensors while the host is down). Collectors: `bmc`
  (`ipmi_bmc_info{firmware_revision=…}`), `ipmi` (`ipmi_temperature_celsius`,
  `ipmi_fan_speed_rpm`, `ipmi_voltage_volts`, per-sensor `*_state`), `chassis`
  (power on/off), `sel` (`ipmi_sel_entries_count`) [ipmiexp]. Sensor coverage on
  this board = CPU/system/memory temps, fan RPM (7 headers), voltage rails, PSU
  status per the manual §1 [mnl]. (node_exporter's `--collector.ipmi` exists too —
  Ask A Adjacent — host-side, same hardware.)
- **SEL as a lab event feed** — power-loss events, sensor threshold asserts, boot
  records; a cheap "what happened while nobody was watching" source ([mnl] UEFI SEL
  tab + `sel elist`).
- **SOL + remote power**: serial console (`ipmitool sol activate`) and
  `chassis power cycle/reset/off` for the GPU VM's Proxmox host — rescue and
  headless-reboot paths that don't depend on SSH working. Needs UEFI Console
  Redirection enabled on COM1 [mnl][bmcg].
- **Fan governance**: the Noctua-style "sensor red flag / fan critical" rabbit holes
  are only *manageable* with a live BMC (thresholds, PID vs Manual vs Full-speed
  modes) [sth-noctua][sth-reset].

**The honest power limit (verified against the brief's "verify")**: this board takes
a **standard ATX PSU** (24-pin + 2×8-pin EPS) with **no PMBus/I²C telemetry**, and the
manual's health-monitoring list has **wattage nowhere** — voltages, temps, fans, PSU
*status* only [mnl][prod]. BMC-side system-watts sensors exist only on platforms with
smart (usually redundant, PMBus) PSUs or dedicated power-monitoring chips; freeipmi's
DCMI power metric (`ipmi_dcmi_power_consumption_watts`) will therefore be absent or
error here [ipmiexp]. Definitive on-machine check (part of the §4 receipt):
`ipmitool -I open sdr elist all | grep -iE 'watt|power|psu'` — expect at most a
discrete "Power Unit/PSU Status" sensor [uma]. So: even after a full BMC revival,
**CPU-package watts stay Ask A's RAPL-on-host path and GPU watts stay hwmon**; the BMC
complements them with temps/fans/voltages/SEL/console, not with a wall meter.

### Contradictions and how to weigh them

- **Manual default `IPMI LAN Selection = Failover` / link status "Shared LAN"** vs the
  dedicated-port marketing everywhere: weigh it as "the BMC may genuinely be on the
  shared NIC" — cheap to test (watch link-status + probe both paths), zero cost to
  rule out [mnl][prod].
- **"Link LED green" vs "BMC dead"**: forum evidence twice shows link/activity LEDs
  with a dead BMC (PHY-level link without live firmware). LED evidence is necessary,
  never sufficient — KCS `mc info` is the decider [stho-dead][sth-nt][k-si].
- **Default-credentials claims across Supermicro docs** (`ADMIN/ADMIN` in the IPMI
  guide body vs unique-password Appendix D vs old `USERID/PASSWORD`): era artifacts;
  for a factory-state H12SSL-i the manual's `ADMIN` + label-password statement wins;
  treat anything else on a used board as "someone changed it" [ipmig][mnl][nutanix].
- **AST2500 vs AST2600 in H12 pages**: generation-overlap marketing; product page
  pins the H12SSL-i to AST2500 — and it matters (AST2600-era security/recovery
  features like auto-ROT-recovery are not all present on AST2500 builds) [prod][bmcres][bmcg].
- **SUM.efi on H12SSL-i**: official page says UEFI SUM is for X12/H12 *except H12
  non-RoT*, while STH users report running it on H12SSL-i (it failed there — with a
  dead BMC it would fail identically either way). Ambiguous support status; the
  in-package KCS flasher is the unambiguous fallback [sum][stho-dead][tk].
- **The brief's dmesg examples vs current kernel sources**: the literal strings
  quoted in older posts are not all in v6.6 trees; the verified current set is in §3
  rung 2. Same semantics (KCS timeouts ⇒ BMC-side fault), slightly different letters
  [k-si][k-msg][openipmi-ml].

### Implications for the plan

1. **The BMC-health question is answerable in ~5 minutes from pve-svr root** with the
   §4 block; no repo change depends on the outcome. Recommend the coordinator ask the
   owner to run it and return the receipt before any BMC-flavored chunk is planned.
2. **If §4 step 2 answers** (BMC alive): the ticket gains a cheap optional leg —
   fix LAN config, then add an ipmi_exporter (remote-mode from monitoring, or local
   on pve-svr) feeding temps/fans/SEL into central Prometheus; wiring shape per
   EXPLORE §2/§3 (metrics-only trio exception).
3. **If it doesn't answer**: BMC work is a hardware/firmware side-quest outside this
   repo's pipeline (owner-owned: reflash ladder §5), and the plan should note
   `node_*`/`ipmi_*` BMC metrics as *explicitly out* until hardware returns.
4. **Under no circumstances does BMC state change Ask A's conclusions** — CPU power
   stays host-RAPL, GPU power stays hwmon; the BMC adds no watt series (§6).
5. Plan-language to reuse verbatim: the receipt block of §4 doubles as the AC for an
   "owner-side BMC triage" checklist item.

### Open questions (owner receipts needed)

1. What does **LEDM1** do with PSU standby power present? (blink / solid / dark)
2. What does the UEFI **IPMI tab** report — `BMC Firmware Revision`, `IPMI STATUS`,
   Station IP?
3. `ipmitool -I open mc info` on pve-svr: answer or timeout? (attach dmesg ipmi lines)
4. `ipmitool -I open lan print 1`: IP source and address (or `0.0.0.0`)?
5. `ipmitool -I open sdr elist all | grep -iE 'watt|power|psu'` — confirm absence of
   a watt sensor (§6's claim on *this* unit).

#### Sources (Ask B)

- [mnl] Supermicro H12SSL-i/C/CT/NT User's Manual MNL-2314 (LEDM1 heartbeat states, IPMI_LAN connector, UEFI IPMI tab incl. BMC Firmware Revision / IPMI STATUS / BMC Network Configuration Static|DHCP / Failover default, SEL tab, health-monitoring list, UID switch, unique-password ADMIN appendix A.4, COM1 console redirection): https://www.supermicro.com/manuals/motherboards/EPYC7000/MNL-2314.pdf
- [prod] H12SSL-i product page (AST2500 BMC + VGA, IPMI_LAN RJ45 via RTL8211F, 7 PWM fans, BCM5720 LANs): https://www.supermicro.com/en/products/motherboard/H12SSL-i
- [ipmig] Supermicro BMC IPMI User's Guide (web UI ADMIN/ADMIN-era login flow, Redfish version fields, Appendix D unique password / SB-327, two labels, KCS/SOL feature matrix): https://www.supermicro.com/manuals/other/IPMI_Users_Guide.pdf
- [bmcg] Super BMC User's Manual X12/H12 (platform list includes H12SSL-i/C/CT/NT; HTML5 virtual console, SOL, virtual media, KCS, Post Snooping, ROT rows; firmware update via Web/SUM appendix): https://www.supermicro.com/manuals/other/BMC_Users_Guide_X12_H12.pdf
- [rec] Super Firmware Update and Recovery for X12MP/X12DP/X12SP/B12/H12/BH12 (WebGUI Update **or Recover**; preserve-config options; ch.3 golden image incl. BMC golden image; unique-password note): https://www.supermicro.com/manuals/other/Firmware_Updating_Recovery_X12_H12.pdf
- [faq44962] Supermicro support FAQ (X11DPU "IPMI Status Not Working"): reflash BMC FW via DOS/UEFI per BMC FW PKG; "If BMC is still unresponsive … BMC FW is most likely corrupted": https://www.supermicro.com/en/support/faqs/faq.php?faq=44962
- [ipmicfg] Supermicro IPMICFG utility page (-m/-k/-g/-dhcp/-r/-fd/-fdl/-ver/-selftest; Linux/DOS/UEFI-shell in-band) + IPMICFG User's Guide: https://www.supermicro.com/en/solutions/management-software/ipmi-utilities , https://www.supermicro.com/Bios/sw_download/968/IPMICFG_UserGuide.pdf
- [sum] Supermicro Update Manager page (in-band + OOB channels; **SUM UEFI: X12/H12 "except H12 non-RoT systems"**; example UpdateBmc invocations): https://www.supermicro.com/en/solutions/management-software/supermicro-update-manager
- [ipmifeat] Supermicro Server Management Feature Guide (authentication-failure lockout, password complexity rules, unique pre-programmed password, tools list): https://www.supermicro.com/products/nfo/files/IPMI/BMC_Server_Management_Feature_Guide.pdf
- [bmcres] BMC resources page (AST2500 = X11/H11/H12-class, AST2600 = X12/H12-newer-class; BMC PHY/NCSI note): https://www.supermicro.com/en/solutions/management-software/bmc-resources
- [sth-dead] STH [SOLVED] "H12SSL-i BMC & IPMI both seem to be dead, board works otherwise" (LEDM1 never blinks; BIOS "BMC Firmware unknown / IPMI Status not working"; link LED on, never on network; SUM.efi Exit Code 101 send IPMI failed; 5-min cold delay; BMC VRM damage; rev-1.02 VRM relocation): https://forums.servethehome.com/index.php?threads/solved-supermicro-h12ssl-i-bmc-ipmi-both-seem-to-be-dead-but-board-seems-to-work-otherwise.46829/
- [sth-nopost] STH "Unable to POST with H12SSL-i" (fans 100% + LEDM1 dark + IPMI NIC lights on; "Wait for BMC" BIOS option; JBT1): https://forums.servethehome.com/index.php?threads/unable-to-post-with-supermicro-h12ssl-i-board.45246/
- [sth-init] STH "H12SSL-I Stuck at bmc initiating" (BMC boots before BIOS; BIOS waits for BMC; CPU fan full speed at AC-connect; wait for heartbeat LED; ch341a/flash-chip last resort): https://forums.servethehome.com/index.php?threads/h12ssl-i-stuck-at-bmc-initiating.38043/
- [sth-notwork] STH "H12SSL-i IPMI Status: Not working" (DHCP lease out of the box; browser session quirks; BMC update via Web restored sensors; later Unknown/Not Working state): https://forums.servethehome.com/index.php?threads/h12ssl-i-ipmi-status-not-working.38531/
- [sth-reset] STH "[Solved] H12SSL-i, BMC resets after some time" (MEL event log incl. BMC-reset/fullsmbios entries; firmware 01.04.03, Redfish 1.11.0): https://forums.servethehome.com/index.php?threads/solved-h12ssl-i-bmc-resets-after-some-time.53740/
- [sth-noctua] STH "H12SSL-i & Noctua" (fan critical latch until BMC reset; BMC detects fans only at BMC boot; thresholds editable only on older BMC FW): https://forums.servethehome.com/index.php?threads/supermicro-h12ssl-i-noctua.43216/
- [sth-nt] STH "H12SSL-NT no BMC light" (no heartbeat LED; IPMI port link blink, no DHCP; UID button works via CPLD path; onboard VGA dead with BMC; fixed by replacing 0 V regulator U6): https://forums.servethehome.com/index.php?threads/supermicro-h12ssl-nt-no-bmc-light.43978/
- [l1t] Level1Techs "H12SSL-i does not boot" (IPMI CPU/RAM info only updates after successful POST; golden-image setup via firmware inventory page; heartbeat mode normal): https://forum.level1techs.com/t/supermicro-h12ssl-i-does-not-boot/184735
- [k-si] Linux v6.6 drivers/char/ipmi/ipmi_si_intf.c ("Trying ACPI-specified kcs state machine at …", "IPMI kcs interface initialized", "Unable to find any System Interface(s)", "BMC returned 0x.., retry get bmc device id", ACPI-sourced KCS preferred over SMBIOS): https://raw.githubusercontent.com/torvalds/linux/v6.6/drivers/char/ipmi/ipmi_si_intf.c
- [k-msg] Linux v6.6 ipmi_msghandler.c ("Found new BMC (man_id …, prod_id …, dev_id …)"): https://raw.githubusercontent.com/torvalds/linux/v6.6/drivers/char/ipmi/ipmi_msghandler.c
- [rh-es] Red Hat solution 205253 (ipmi_si SI_CHECK_BMC "Failed to get Global Enables 0xc6" semantics): https://access.redhat.com/solutions/205253
- [ipl-hang] TrueNAS forum (ipmi_si boot-time effects/BMC interaction on boot delay; string "BMC does not support clearing the recv irq bit"): https://forums.truenas.com/t/it-looks-like-my-bmc-is-getting-restarted-reset-during-boot-ipmi-si/61625
- [openipmi-ml] openipmi-developer thread with live dead/hung-BMC kernel output ("KCS in invalid state", "device id fetch failed: 0xd5", prometheus ipmi module context): https://sourceforge.net/p/openipmi/mailman/message/59217562/
- [ipmitool-man] ipmitool man page (open interface = kernel OpenIPMI driver requirement; command set mc/sdr/sel/lan/chassis/sol/fru/user/channel): https://man.archlinux.org/man/extra/ipmitool/ipmitool.1.en
- [doofer] doofer.org X9 Supermicro IPMI debugging (ADMIN=user 2; lanplus refused until `channel setaccess … privilege=4` / `user set password 2`; `-C 3` vs `-C 17`; lUpdate `-i kcs` fallback; `mc reset cold` recovery): https://doofer.org/2026-05-17/supermicro-x9-ipmi-debugging-and-bmc-firmware-flash-1-73-to-3-62
- [intel1143] Intel TA-1143 (newer BMC FW disables cipher suite 3 by default → `-C 17`, plus `-N 5` timeout note; vendor-wide cipher-lockdown precedent): https://www.intel.com/content/www/us/en/support/articles/000032584/server-products.html
- [redhat-cipher] Red Hat 5931381 (ipmitool 1.8.18-14 default cipher switch; "Unable to establish IPMI v2 / RMCP+ session" semantics and `-C` workaround): https://access.redhat.com/solutions/5931381
- [safeguard] safeguard.sh IPMI explainer (ipmitool lanplus default cipher 3→17 history; `lan print` fields incl. RMCP+ Cipher Suites / Cipher Suite Priv Max; UDP-623 scanning hygiene): http://safeguard.sh/resources/blog/ipmi-explained-bmc-lan-access-rmcp-plus-sessions-protocol-weaknesses-and-how-to-isolate-it
- [dmtf] DMTF Redfish User Guide DSP2060 (service root `/redfish/v1/` GET requires no authentication): https://www.dmtf.org/sites/default/files/standards/documents/DSP2060_1.1.0.pdf
- [rfref] Supermicro Redfish Reference Guide (X10/X11 Redfish feature sets under SFT-OOB-LIC/SFT-DCMS-SINGLE; API list incl. Chassis/Thermal/Power): https://update.shared.it/SUPERMICRO/X11DPL-I/IPMI/SMT_X11IPMI_17639/Revised_Redfish_Ref_Guide_2.0b.pdf
- [rfug] Supermicro Redfish User Guide (Gen12+; `/redfish/v1` standard service root; UpdateService OEM BMC actions): https://www.supermicro.com/manuals/other/RedfishUserGuide.pdf
- [dtu] DTU IT-wiki Supermicro operations notes (HTML5 console toggle needs BMC reboot; Node Product Key/OOB license screen; unchecking Preserve configuration resets BMC password to label value): https://wiki.fysik.dtu.dk/ITwiki/Supermicro_servers
- [mitac] MiTAC AST2500 (Supermicro BMC hardware family) user guide (BMC ports 443/623/KVM 7578+; password cleared on load-defaults or FW update without preserve): https://download2.mitaccomputing.com/pub/doc/AST2500_UG_v1.1a.pdf
- [nutanix] Nutanix KB "Reset IPMI/BMC to factory default" (BMC ≤7.07 default ADMIN/ADMIN, ≥7.08 unique SB-327 password; `IPMICFG -fd/-fdl` behavior; `mc reset cold`): https://portal.nutanix.com/page/documents/kbs/details?targetId=kA00e000000CrKRCA0
- [calnex] Calnex NE-ONE setup KB (in-band `IPMICFG -dhcp off / -m / -g / -k` static setup; unique-password-era note): https://calnexsolutions.atlassian.net/wiki/spaces/KB/pages/1723072527/NE-ONE+How+to+set+up+the+BMC+IPMI+on+Supermicro+and+do+IPMI+View
- [tk] Thomas-Krenn wiki (lUpdate Linux KCS flash usage `./lUpdate -f <bin> -i kcs`): https://www.thomas-krenn.com/en/wiki/IPMI_Firmware_Update_for_Supermicro_Motherboards_with_ATEN_IPMI_Software
- [ahelp] ahelpme (AlUpdate usage banner: `-i kcs|lan`, `-h` RMCP port, preserve flags): https://ahelpme.com/servers/supermicro/update-supermicro-bmc-ipmi-firmware-under-linux-console
- [edsai] x9-bmc-cert-rebuild recovery doc (BMC-vs-host independence; boot-loader/boot-block answers KCS; only SPI-boot-block corruption needs an external programmer — platform is X9/Nuvoton, principle cited as such): https://github.com/edsai/x9-bmc-cert-rebuild/blob/main/docs/recovery.md
- [ipmiexp] prometheus-community/ipmi_exporter README + metrics.md (FreeIPMI collectors bmc/ipmi/chassis/dcmi/sel; metric names incl. ipmi_temperature_celsius, ipmi_fan_speed_rpm, ipmi_voltage_volts, ipmi_dcmi_power_consumption_watts; local mode needs root; remote multi-target mode): https://github.com/prometheus-community/ipmi_exporter , https://github.com/prometheus-community/ipmi_exporter/blob/master/docs/metrics.md
- [uma] UMA "How to read server power using ipmitool" (power-sensor name patterns; absence of a watt sensor ⇒ platform doesn't meter; module list ipmi_si/ipmi_devintf/ipmi_msghandler + /dev/ipmi0): https://umatechnology.org/how-to-read-server-power-using-ipmitool

RESULT
status: DONE
chunk: research-ask-b
files_changed: [.agents/plans/2026/2026-12-feat-gpu-hw-exporters/RESEARCH.md]
commands_run: [read EXPLORE.md + RESEARCH.md (Ask A section) => pass, catalog search for searxng => empty (endpoint fallback used via native websearch/webfetch), webfetch+curl H12SSL-i manual MNL-2314 PDF (8.5MB) => pass, pip --break-system-packages pypdf + manual text extraction (100pp, key-section greps: LEDM1, IPMI tab, BMC Network Configuration, UID, console redirection, unique password, watt/power absence) => pass, curl + extract Firmware_Updating_Recovery_X12_H12.pdf (recovery ch.2/3, unique-password note) => pass, webfetch kernel v6.6 ipmi_si_intf.c/ipmi_msghandler.c/ipmi_watchdog.c/kcs.c string greps => pass (kcs.c grep returned empty — current-tree KCS errors cited from field reports + si/msghandler strings), websearch ~8 rounds (product/manual/recovery/VRM-brick threads/cipher-17/Redfish/ipmi_exporter/sdr-power) => pass, git status (read-only) => pass]
deviations: Used the native `websearch`/`webfetch` tools instead of the searxng HTTP endpoint after confirming `global-searxng` is absent from this session's catalog (searxng was not needed; direct-source fetches — Supermicro PDFs, kernel raws — carried the weight and were preferred anyway). Followed Ask A's file layout: appended below Ask A's RESULT untouched, own keyed sources + TLDR + RESULT. Did not run the full storm-runs scaffold (init/merge scripts) — the launch brief fixed the deliverable as a RESEARCH.md section with a prescribed structure; the STORM discipline (multi-perspective survey, grounded interviews, contradiction map) was applied inline and the perspectives are named in the header.
friction: global-searxng absent from catalog — resolved via native websearch + direct vendor/kernel source fetches (cost 1 probe); pdftotext/pypdf unavailable in the workspace python (PEP 668) — resolved with pip --break-system-packages; Supermicro manuals are image-heavy PDFs — pypdf text extraction sufficed but tables (SDR lists) are not machine-readable, so the watt-sensor absence rests on the manual's monitoring list + product page + an explicit on-machine receipt ask (open question 5); kernel v6.6 kcs.c error-string grep came back empty (driver refactor) — the brief's lore strings were re-anchored to verified v6.6/msghandler strings and field-reported output instead.
open_questions: Owner receipts needed to close BMC health (also listed in-section): LEDM1 state on standby power; UEFI IPMI tab readings (BMC Firmware Revision / IPMI STATUS / Station IP); `ipmitool -I open mc info` + `lan print 1` output from pve-svr root; `sdr elist all | grep -iE 'watt|power|psu'` to confirm no watt sensor on this unit. Coord decision: whether a revived-BMC leg (ipmi_exporter remote-mode) enters this ticket's scope or a follow-up card if §4 step 2 answers.
next_suggested: Hand RESEARCH.md (both asks) to agent-plan; carry §4's receipt block to the owner as the BMC-triage checklist item — chunk-1 GPU metrics need nothing from it, and only a positive `mc info` receipt should open an ipmi_exporter leg.
