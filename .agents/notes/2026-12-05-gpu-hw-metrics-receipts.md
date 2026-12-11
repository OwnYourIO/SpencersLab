# GPU hardware metrics — owner receipts, BMC triage, DME pre-flight

**Posture (read first).** Owner-executed and read-only. Every command below is a receipt the
owner runs at the machine, or an owner-executed prose step; the note is **zero GitOps** — ArgoCD
applies everything, no cluster-mutating kubectl verb and no Helm release operation appears here,
and no pod-exec tier exists in any tier this repo reaches (AGENTS.md MCP law). Landing this file
changes nothing: the repo reference and the gpu values take effect only at the owner's sync.

**Provenance.** Ticket folder `.agents/plans/2026/2026-12-feat-gpu-hw-exporters`; grounded in
EXPLORE.md §5 (exact host receipt commands, the drifted live config), RESEARCH.md Ask A §Q1–§Q2
(RAPL mechanics, node-exporter collector/metric shapes) and Ask B §2–§6 (the BMC triage ladder,
copied rather than paraphrased), and DECISIONS D7–D12 with the replan rulings D13–D18 and D23.
The pasted receipt output is the owner's: this file ships the checklist, the output stays with
the owner unless they choose to commit it.

Sections run in the order an owner works them: host RAPL, gpu hwmon, the queries that read both,
the BMC ladder, the gated exporter, the deferred list, the law.

## §RECEIPT-HOST-RAPL — pve-svr: turn EPYC-Rome powercap into CPU-package watts

Root on `pve-svr` (Proxmox). Run in order; each line is read-only unless marked OWNER-EXECUTED.

```bash
dmidecode -t system | grep -iE 'product|manufacturer'   # board = Supermicro H12SSL-i
dmesg | grep -iE 'hypervisor|rapl|amd_energy|k10temp'   # EXPLORE §5 lines
lsmod | grep -E 'intel_rapl'                            # intel_rapl_msr + intel_rapl_common
ls /sys/class/powercap/                                 # expect intel-rapl:0 (…:0.0 core, :0.1 dram)
cat /sys/class/powercap/intel-rapl:0/name               # expect: package-0
cat /sys/class/powercap/intel-rapl:0/energy_uj          # root-only read; a counter, not watts
systemctl cat alloy | grep -E '^User='                  # expected answer: NO such line = runs as root
```

Why these, and what each stops:

- `energy_uj` is mode `0400` since CVE-2020-8694 (RESEARCH Ask A §Q1.3), so a non-root Alloy can
  never read it. `systemctl cat` printing no `User=` is the pass; a unit that names a user means
  the CPU-power leg stops here and the systemd drop-in is an owner-owned decision, not this
  ticket's (D9).
- `rapl` is already default-on in `prometheus.exporter.unix`, so no collector flag belongs on the
  host — the only gate is the keep regex (Ask A §Q1.5). Module absence is the other stop: EPYC
  Rome family `0x17` is matched by `intel_rapl_msr` (the file name is historical, Ask A §Q1.1),
  so an unloaded module is a finding worth a follow-up, not a flag to add.
- AMD package energy is powercap, **not** hwmon: `amd_energy` was removed in 5.13 (Ask A TLDR),
  which is why the pve-svr receipts chase `node_rapl_.*` and why `node_hwmon_energy_joule_total`
  will stay absent on the host and on the gpu VM.

Drift capture, mandatory before any write. The live `/etc/alloy/config.alloy` is authoritative
and already differs from the repo reference (EXPLORE §5; the direction of the mirror is the union
in D9), so read the diff first — anything the diff shows beyond the keep regex is a follow-up
finding, never something to overwrite silently:

```bash
# on the kubectl machine (a read-only get; lands the reference OUTSIDE /etc):
kubectl -n default get cm alloy-external-config -o jsonpath='{.data.config\.alloy}' \
  > /tmp/alloy-reference.alloy
# on pve-svr, after copying that file to /tmp/alloy-reference.alloy:
diff -u /etc/alloy/config.alloy /tmp/alloy-reference.alloy
```

Then exactly one of the two legal application routes, both OWNER-EXECUTED:

1. **Hand-edit the live keep regex** — smallest blast radius: one line of one
   `prometheus.relabel "node_filter"` rule, everything else on the host stays byte-identical.
   OWNER-EXECUTED: `sudoedit /etc/alloy/config.alloy` on pve-svr, adding `node_rapl_.*|node_hwmon_.*`
   to the keep regex. The C02 reference
   (`services/monitoring/prod/templates/configmap-alloy-external-config.yaml`) now carries that
   pair, so matching the live file to it is the point of the diff above.
2. **Re-run STEP 1 of the `alloy-external-setup` runbook** — the printed one-liner that reads the
   `alloy-external-config` ConfigMap, backs the live file up with a timestamp suffix and replaces
   the whole file. Its blast radius is the entire host config, so it is legal only after the diff
   above has been read (D9).

Either route closes with `OWNER-EXECUTED: systemctl restart alloy`, and the receipt that it took is
`journalctl -u alloy --since -2m` staying free of write errors plus §VERIFY-PROMQL answering.

## §RECEIPT-GPU-HWMON — the gpu cluster after C01's values land

Run after the owner's gpu sync, from the kubeconfig (both commands are read-only `get` calls):

```bash
kubectl -n default get pod -l app.kubernetes.io/name=node-exporter \
  -o jsonpath='{.items[0].metadata.name}'
kubectl get --raw "/api/v1/namespaces/default/pods/<POD>:9100/proxy/metrics" \
  | grep -E '^(node_hwmon|node_drm|node_scrape_collector_success)'
```

Expected answers (RESEARCH Ask A §Q2, EXPLORE §4): `amdgpu` ×2 plus the `nvme` chips;
`node_hwmon_temp_celsius` (edge/junction/memory), `node_hwmon_power_average_watt` **or**
`node_hwmon_power_watt`, `node_hwmon_freq_freq_mhz`, and from the one new flag `--collector.drm`:
`node_drm_gpu_busy_percent` and `node_drm_memory_vram_*`.

Fan speed is the conditional one: `node_hwmon_fan_rpm` appears only if the passed-through card
surfaces a tachometer (`fan1_*` sits in amdgpu's hwmon set but which attributes materialise is
asic-gated, Ask A §Q2), read through the same `chip_name="amdgpu"` join. Record its absence as the
finding if this unit surfaces none — a card with no tachometer leaves fan speed with no hwmon series
at all, and the machine's own chassis fans hang off the BMC's PWM controllers (Ask B §1), reachable
only through §BMC-TRIAGE, never through this VM.

Three by-design shapes that must not be read as breakage:

- **No CPU temperature exists in this guest at all**, so `amdgpu` + `nvme` is the complete expected
  chip set rather than a shortfall: `k10temp` binds the AMD Data Fabric function-3 PCI device, which
  a default KVM guest does not expose (Ask A §Q1). CPU temperature is a host read — pve-svr's own
  chip set does carry it, and that package is the one this VM runs on (§VERIFY-PROMQL).
- `node_scrape_collector_success{collector="rapl"} 0` is expected by design in this VM and must
  never be alerted on (D10): KVM virtualises no AMD package-energy MSR, so the collector inside
  the guest has nothing to read. It is also invisible centrally — `node_scrape_.*` stays excluded,
  which is why this raw scrape is the only receipt for it (plan Risks).
- The gpu allowlist is a **pin** (D8): Helm replaces lists, so the file restates the wrapper's
  entries in full and a future wrapper edit will not reach gpu. The drift-guard leg of
  `tests/services/gpu-hw-metrics.sh` is what makes that loud.

Joining law: hwmon's `chip` label is a PCI path, so a card is identified through
`node_hwmon_chip_names{chip_name="amdgpu"}`, never by `chip`. Which watt attribute the amdgpu
driver exposes is asic-gated, which is why every power query in §VERIFY-PROMQL is a union (Ask A
§Q2, Implications 4).

Finding path: if `amdgpu` is absent from `node_hwmon_chip_names`, or no `power1_*` attribute
materialises on the R9700 in this VM, that is a hardware/passthrough finding — report it into the
ticket (Ask A open question 4). Do not improvise an exporter: the community sysfs exporters
duplicate hwmon at one-star maintenance (D11), and reaching for DME to cover a missing hwmon
attribute inverts the source-of-record order (D15).

## §VERIFY-PROMQL — the queries that read both paths

Grafana datasource uid `prometheus`. For MCP users, `query_prometheus` needs `expr`,
`datasourceUid`, `queryType: "instant"` and `endTime: "now"` — a string epoch or an omitted
`endTime: "now"` answers empty (EXPLORE §5, FRICTION).

CPU-package watts, host-scoped:

```
rate(node_rapl_package_joules_total{instance="pve-svr",job="integrations/unix"}[5m])
```

The `node_rapl_package_joules_total` series is the whole physical package on the host pve-svr —
never the gpu VM's share — and must not be summed with GPU watts as "node power" (D10, Ask A
Implications 3). It is a counter; watts exist only after `rate()`.

CPU temperature, the same physical package, read on the host:

```
node_hwmon_temp_celsius{instance="pve-svr"} * on(chip) group_left(chip_name) node_hwmon_chip_names{instance="pve-svr", chip_name="k10temp"}
```

`k10temp` is the EPYC package's own sensor (Tctl/Tdie, temperature only — Ask A §Q1), and EXPLORE §5
finds it in pve-svr's live chip set alongside `jc42` and `nvme`. This is the read for "what is the
gpu box's CPU doing": the gpu VM runs on that package, and the guest cannot read the sensor itself
(§RECEIPT-GPU-HWMON). Drop the multiplication for a plain sensor list; the `sensor` label is what
separates the Tctl/Tdie pair. Unlike the watts series, this one needs no host change to answer:
`node_hwmon_*` already reaches the TSDB from the pve hosts today (EXPLORE §5), so this query reads
what is already flowing, not a receipt for §RECEIPT-HOST-RAPL.

GPU panels, all on the gpu cluster:

```
node_hwmon_temp_celsius{k8s_cluster_name="gpu"} * on(chip) group_left(chip_name) node_hwmon_chip_names{chip_name="amdgpu"}
node_hwmon_power_average_watt{k8s_cluster_name="gpu"} or node_hwmon_power_watt{k8s_cluster_name="gpu"}
node_drm_gpu_busy_percent{k8s_cluster_name="gpu"}
node_drm_memory_vram_used_bytes{k8s_cluster_name="gpu"}
node_drm_memory_vram_used_bytes{k8s_cluster_name="gpu"} / node_drm_memory_vram_size_bytes{k8s_cluster_name="gpu"}
```

The temperature line multiplies by the info series so the result keeps its value and gains
`chip_name`; the watts line is the `or` union the asic gate requires. Node Exporter Full
(`gnetId: 1860`) already carries hwmon panels, so authoring a dashboard is a separate card
(plan Deferred), and nothing here is a dashboard change.

Sync order, owner-side and human-owned: the parent Application first, then `gpu-k8s-monitoring`;
the owner's monitoring-umbrella sync alone changes no host, because the host reads its own
`/etc/alloy/config.alloy` and §RECEIPT-HOST-RAPL is what applies it (plan Landing shape).

## §BMC-TRIAGE — the H12SSL-i ladder, packaged for the machine

Authority: RESEARCH Ask B — the healthy/broken tables and the receipt block below are its §2–§5
copied into runbook shape, not a paraphrase, and its source list is the evidence (D12). Ask B's
one framing to keep in mind at the machine: the mgmt-port **link LED** proves almost nothing —
link LEDs are documented twice on this board family with a dead BMC, so only the KCS verdict in
step 2 decides.

Healthy in ~5 minutes of observation (Ask B §2, condensed; absence of any row is evidence):

| Check | Healthy answer |
|---|---|
| LEDM1 heartbeat, PSU standby, before power button | slow green **blink**; solid = not ready, dark = firmware not running |
| UEFI → IPMI tab (Del at POST) | a real `BMC Firmware Revision`, `IPMI STATUS` working, Station IP shown |
| Chassis fans | PWM-controlled after boot — the BMC is this board's only fan controller |
| `dmesg` `ipmi_si` | `Trying ACPI-specified kcs state machine …` → `IPMI kcs interface initialized` → `Found new BMC` |
| `ipmitool -I open mc info` | Device ID + firmware revision in <1 s; `mc selftest` → passed |

The ranked ladder, cheapest tell first (Ask B §3): rung 0 board-level tells (LEDM1 solid/dark,
fans pinned at full speed, a minutes-long cold boot while BIOS waits for the BMC — and POST
proceeding normally is **not** a broken-BMC sign, the BMC is out-of-band); rung 1 network posture,
where a link LED is weak evidence both ways and no ARP/DHCP lease is still not death (unconfigured
`0.0.0.0`, a stale static from a previous owner, or the default NCSI/shared-LAN failover path);
rung 2 the in-band KCS verdict, which is the real gate; rung 3 refused ≠ dead (a refused RMCP+
session is usually cipher/privilege — try `-C 17`, then in-band `user list 1` and
`channel setaccess 1 2 callin=on link=on ipmi=on privilege=4`); rung 4 firmware-dead (UEFI
`Unknown`/`Not Working` **and** KCS timeout **and** dark LEDM1); rung 5 the hardware class — the
known H12SSL BMC power-VRM/LDO failure, on the twin board family fixed by replacing a regulator.

Paste-ready receipt block, pve-svr as root, verbatim from Ask B §4 — capture the whole session as
`RECEIPT <date> pve-svr BMC`, which is the artifact any follow-up is judged on:

```bash
# 0) tools — OWNER-EXECUTED (Proxmox hosts are Debian; ipmitool is a normal package)
apt-get update && apt-get -y install ipmitool

# 1) kernel side — is the in-band channel up?
lsmod | grep -E '^ipmi'
modprobe ipmi_msghandler; modprobe ipmi_devintf; modprobe ipmi_si   # OWNER-EXECUTED; msghandler first
dmesg | grep -iE 'ipmi|bmc|kcs'          # healthy vs rung-2 strings, note timings
ls -l /dev/ipmi*                          # /dev/ipmi0 = ipmi_si bound + ipmi_devintf loaded
dmidecode -t 38 2>/dev/null               # SMBIOS IPMI Device Info: should list a KCS interface

# 2) BMC liveness WITHOUT any network (KCS) — THIS IS THE VERDICT BLOCK
ipmitool -I open mc info                  # answers => BMC firmware RUNNING
ipmitool -I open mc selftest              # "passed"
ipmitool -I open sdr elist all            # full sensor inventory, incl. any watt sensor (§6 limit)
ipmitool -I open sel elist | tail -50     # boot events, sensor asserts, watchdog events
ipmitool -I open sel time get             # BMC clock sanity for every SEL row you read
ipmitool -I open chassis status           # power state as the BMC sees it
ipmitool -I open lan print 1              # ground truth: IP source, address, MAC, ciphers
ipmitool -I open fru print 0              # board serial / FRU inventory receipt

# 3) LAN-side checks — from any box on the mgmt LAN, using the IP step 2 printed
ping -c2 <BMC-IP>; arp -n <BMC-IP>
ipmitool -I lanplus -C 17 -H <BMC-IP> -U ADMIN -P '<password>' mc info
curl -sk https://<BMC-IP>/redfish/v1/ | head -20   # service root answers JSON with no auth
ipmitool -I lanplus -C 17 -H <BMC-IP> -U ADMIN -P '<password>' sol info

# 4) KCS answers but LAN is wrong/unset — config, not death (owner-executed writes)
ipmitool -I open lan print 1 | grep -E 'IP Address|MAC'   # 0.0.0.0 = unconfigured, not broken
# OWNER-EXECUTED:
ipmitool -I open lan set 1 ipsrc static                   # or ipsrc dhcp
# OWNER-EXECUTED:
ipmitool -I open lan set 1 ipaddr <ip>/<mask>             # + lan defgw ipaddr <gw>
# OWNER-EXECUTED (reboots the BMC ~1 min, host unaffected):
ipmitool mc reset cold
ipmitool -I open channel getciphers ipmi 1
```

Reading it: **step 2 answering ⇒ the BMC is alive**, and everything after is configuration.
**Step 2 timing out (or `ipmi_si` never binding) with LEDM1 dark ⇒ firmware-dead or
hardware-dead**, and the recovery ladder is Ask B §5: `mc reset cold` → Web
"Update or Recover" (needs a live BMC; the golden-image rescue on `-ROT-` builds) → in-band KCS
flasher (`SUM`/`SUM.efi`, or the `lUpdate`/`AlUpdate -i kcs` flasher bundled in the firmware ZIP;
`Exit Code 101 … send IPMI failed` means KCS cannot reach the BMC at all) → `IPMICFG -fd`/`-fdl`
as therapy → and since **no recovery jumper exists on this board**, an external SPI clip
programmer, board-level repair or RMA. If `ipmi_si` retries are delaying Proxmox boots mid-triage,
blacklisting it is the standard mitigation (Ask B §4).

The honest limit, stated once because it bounds every BMC verdict: this board has **no watt
sensor** — a standard ATX PSU with no PMBus telemetry, and the manual's health list covers
voltages, temps, fans and PSU *status* only (Ask B §6). Confirm it on this unit with
`ipmitool -I open sdr elist all | grep -iE 'watt|power|psu'`, expecting at most a discrete
Power Unit status row. So a revived BMC adds temps, fans, voltages, SEL and console rescue, and
**never** replaces the two paths above: CPU-package watts stay host RAPL on pve-svr, GPU watts
stay hwmon. The gate the owner answers, per ruling (b): only a **positive `mc info` receipt**
opens an `ipmi_exporter` follow-up card.

## §DME-PREFLIGHT — the gated second GPU telemetry path

C04 ships the deployment (`services/gpu/prod/templates/amd-metrics-exporter.yaml`: privileged
DaemonSet + ClusterIP Service + label-less ServiceMonitor, image pinned
`docker.io/rocm/device-metrics-exporter:v1.5.4` with a renovate annotation, port 5000). That pin
is the D23 ruling: `v1.5.6` was an unreleased main-branch bump that was never published to the
registry, so a pin there is an ImagePullBackOff on a `system-node-critical` DS. Renovate advances
the pin when a real tag publishes; nobody moves it by hand.

Pre-deploy posture — what the receipt is for. AMD's own matrix has no RDNA platform row, leaves
`hypervisor_guest` unassessed ("out of scope … false for all"), marks Radeon power "not available
on guest VM", and openSUSE Tumbleweed is outside its supported OS list (Ask A §Q3(b), D11). So the
null result is the *expected* case here, and this section exists to record which subset survived
rather than to prove the exporter works.

Node-side pre-flight (the pre-sync smoke option, OWNER-EXECUTED on the gpu node; the shipped DS
below usually makes it unnecessary): run the pinned image once with `/dev` + `/sys` + the kubelet
pod-resources socket available, scrape `:5000/metrics`, and keep the whole output. The acceptance
bar is a question about **this** unit: which `gpu_*` series exist for a passed-through R9700 in a
guest, above all whether *any* power series exists, and whether `card_model` is empty (AMD's
known-issues page reports VM guests losing `card_model`/`serial_number`).

Post-deploy owner receipt (the leg ruling (a)=IN added): after the owner's gpu-umbrella sync,
confirm the scrape job `default/amd-metrics-exporter` appears as a target, then probe what
survived centrally against the central TSDB, datasource `prometheus`, with `endTime: "now"`:

```
count by (__name__)({__name__=~"gpu_.*", k8s_cluster_name="gpu"})
```

Expected shape: temperature/utilisation/VRAM/clock series present, **power legitimately absent**
on this guest (D15) — an absent power series is not a failed deploy and must not page anyone.

Decision rule, unchanged by the deployment (D11/D15): hwmon stays the GPU power source of record
unless a receipt proves otherwise, and no dashboard or alert may be authored against `gpu_*`
before this receipt enumerates the surviving series. Rollback is one file — revert C04's template,
an owner-synced removal with no state to unwind.

## §DEFERRED-CRUISE — owner follow-up candidates

Prune and capacity are **not** this file's job any more: the orphan `1.31.0.9` device-plugin
DaemonSet, the post-prune capacity expectation and the W7900 pool-absence characterization live in
`.agents/notes/2026-12-05-gpu-device-plugin-capacity.md` (C05, D16/D17/D18 — repo home already
retired by cf-160 C01, so the prune is an owner cluster leg on the ArgoCD orphan).

Still deferred after this ticket:

- `ipmi_exporter` — the **sole** still-deferred exporter of this ticket's scope. Ruling (b): a
  follow-up card, opened only by a positive `ipmitool -I open mc info` receipt from
  §BMC-TRIAGE. Ask B §6's no-watt-sensor limit is why it can never replace the paths above.
- Grafana dashboard authoring for the new families (Node Exporter Full `gnetId: 1860` already
  covers hwmon panels; DME ships vendored JSON dashboards with no `gnetId`, so the repo's
  dashboard-annotation mechanism cannot manage them).
- AMD node labeller (`amd.com/gpu.*` node labels) as a selector source on a cluster with no NFD
  labels (Ask A "Adjacent").
- Two repo-hygiene candidates surfaced by this ticket's suites, owner-owned and out of scope here:
  the spaced filename `charts/hyperion/templates/pvc-hyperion-default .yaml` (a stray space,
  tracked since `0af3a0207`, which shatters whitespace-splitting tooling), and the stale pre-cf-160
  passage in `charts/radiance/values.yaml` (cf-161 follow-up candidate).

## §LAW

- **Owner-executed.** Host writes and cluster changes are the owner's acts: `systemctl restart
  alloy`, the keep-regex edit or the runbook STEP 1, the `ipmitool` config writes and every sync of
  an Application are marked or named as owner steps above. A command without that mark in this
  file is read-only by construction.
- **Read-only.** No pod-exec appears here (no tier grants it), and no cluster-mutating kubectl verb
  or Helm release operation appears anywhere in this note.
- **ArgoCD-only.** This repo ships zero cluster-mutating artifacts; the owner's sync of the parent
  Application and then `gpu-k8s-monitoring` is the only way these values reach a node.
- **What this note never does.** It performs none of the owner's own acts — no owner sync, no
  deploy, no chart or values edit, no pod restart — and it claims no metric the shipped allowlists
  do not admit — §RECEIPT-GPU-HWMON's names are the
  gpu allowlist's `node_hwmon_.*`/`node_drm_.*` stems, and the `node_rapl_.*` family on pve-svr is
  host-side only, on the `integrations/unix` job (D10).
- **Nothing lands by reading this file.** Landing the note and the two repo changes it documents
  changes no host and no cluster until the owner acts on them.
