# PROBE — AD-485 C03: dind cgroup / BuildKit / cache evidence record

Status: evidence on record only. This probe gates nothing: the dind CPU
limit raise (2 → 4, C03) and the C04 storage/registry-cache work ship as
insurance regardless of the verdict below (batched-round Q3/Q6/Q7,
2026-12-24). If the owner never runs the exec block, the verdict stays
`UNDECIDED` and that is an honest, non-blocking outcome.

## 1. Owner-run exec block

Agents have no pod-exec grant in this repo, so every command below is for
the owner to run from a shell with `kubectl` access to the gpu or dev
cluster. Run it against one idle runner ordinal at a time (capacity is 1
job per pod). The `cpu.stat` sampling must be taken during a cold
`coder-workspace` or `pipecat` build: capture the baseline first, start
the cold build in a second terminal (a Forgejo dispatch or a push that
touches that Dockerfile), then re-run the sampling loop while it builds.
Paste the raw output back into this file and only then fill in §4.

```bash
POD="${POD:-gpu-forgejo-runner-gpu-0}"   # dev: dev-forgejo-runner-dev-0
NS=default

# --- Q2: daemon identity — Cgroup Driver / Cgroup Version /
#         Storage Driver / driver-type (containerd image store?) ---
kubectl -n "$NS" exec "$POD" -c dind -- docker info
kubectl -n "$NS" exec "$POD" -c dind -- docker info \
  | grep -Ei 'Cgroup|Storage Driver|Driver type|Backing|Server Version|Kernel'

# --- Q1: cgroup placement — dind's own cgroup, then a nested
#         container's /proc/self/cgroup (alpine; substitute any cached
#         image if a pull is unwanted) ---
kubectl -n "$NS" exec "$POD" -c dind -- cat /proc/self/cgroup
kubectl -n "$NS" exec "$POD" -c dind -- docker run --rm alpine cat /proc/self/cgroup

# --- Q1: throttling — cpu.stat (throttled_usec) on the dind cgroup.
#         Baseline now; re-run the loop during the cold build. ---
dind_cpu_stat() {
  kubectl -n "$NS" exec "$POD" -c dind -- sh -c '
    CG=$(cut -d: -f3 /proc/self/cgroup | head -1)
    echo "dind cgroup: $CG"
    grep -E "^(nr_throttled|throttled_usec)" "/sys/fs/cgroup$CG/cpu.stat" 2>/dev/null \
      || grep -E "^(nr_throttled|throttled_usec)" "/sys/fs/cgroup/cpu$CG/cpu.stat" 2>/dev/null \
      || find /sys/fs/cgroup -maxdepth 3 -name cpu.stat -print -exec grep -H -E "^(nr_throttled|throttled_usec)" {} \;
  '
}
dind_cpu_stat
# During the cold build (5-minute window; repeat as needed):
for i in $(seq 1 30); do date -u +%FT%TZ; dind_cpu_stat; sleep 10; done

# --- Q1 (memory only if a memory claim is made) ---
kubectl -n "$NS" exec "$POD" -c dind -- sh -c '
  CG=$(cut -d: -f3 /proc/self/cgroup | head -1)
  grep -E "^(high|low|max|oom|oom_kill|oom_group_kill)" "/sys/fs/cgroup$CG/memory.events" 2>/dev/null \
    || grep -E "^(high|low|max|oom|oom_kill|oom_group_kill)" "/sys/fs/cgroup/memory$CG/memory.events" 2>/dev/null \
    || echo "memory.events not readable from inside dind — read on the node host"
'

# --- Q3: store sizing after the cold build — images vs build cache ---
kubectl -n "$NS" exec "$POD" -c dind -- docker system df
kubectl -n "$NS" exec "$POD" -c dind -- docker system df --format 'table {{.Type}}\t{{.Size}}'
```

## 2. How to read the output

| Question | World A (nested containers escape) | World B (nested containers are bound) |
|---|---|---|
| Cgroup placement (`/proc/self/cgroup` in a nested container) | Parent is a root-level `/docker/...` or `system.slice/...` path — outside the pod/dind cgroup. The dind limit then binds only dockerd/containerd and the in-daemon BuildKit library. | Path sits under the pod/dind cgroup (e.g. a `kubepods...` path containing the pod). The dind CPU limit is shared with every `RUN` step. |
| `docker info` | Record `Cgroup Driver`, `Cgroup Version`, `Storage Driver` and `Driver type` verbatim. A containerd image store (`Storage Driver: containerd`, driver-type `overlayfs`) is the precondition for the C04 registry `--cache-to`; the legacy graphdriver is not. | Same read — this question is independent of A/B. |
| `cpu.stat` (`throttled_usec`) during a cold build | A rising `throttled_usec` on the dind cgroup shows dockerd/BuildKit throttling; `RUN` steps are unaffected either way in World A. A flat counter shows no throttling evidence at all. | A rising `throttled_usec` shows the shared ceiling biting the build itself; a flat counter shows the 2-CPU cap was not the binding constraint. |
| `docker system df` after a cold build | Images vs BuildKit build-cache split is the sizing read for any future PVC / `builder.gc` tuning. It does not change the shipped C04 numbers. | Same read — sizing only. |
| `memory.events` (only if a memory claim is made) | `oom` / `oom_kill` rising shows daemon-side memory pressure. Nested containers escape the dind memory limit in World A, so this read cannot prove a `RUN` container was OOM-killed. | Rising `oom`/`oom_kill` shows the shared memory ceiling biting. |

## 3. Read-only facts gathered (2026-12-24, C03 dev session)

Live cluster reads, pre-change (the deployed StatefulSets still carry
the 2-CPU limit; C03's raise is unmerged chart source). Sources are the
read-only Kubernetes MCPs; chart/service facts are the files named.

### gpu cluster — `readonly-gpu-kubernetes`

- `resources_get` `apps/v1 StatefulSet gpu-forgejo-runner-gpu`
  (namespace `default`): `replicas: 6`; the list read showed
  `Ready: 6/6`.
- Pod template: dind initContainer `docker:29.10.2-dind`, args
  `["--mtu=1450"]`, `privileged: true`, resources requests
  `cpu: 100m, memory: 256Mi`, limits `cpu: 2, memory: 4Gi`.
  Runner container: requests `cpu: 250m, memory: 512Mi`, limits
  `cpu: 2, memory: 4Gi`. Docuum: requests `10m / 32Mi`, limits
  `100m / 128Mi`, args `--threshold 20 GiB --min-age 24h`.
- `volumeClaimTemplates`: `data` 2Gi, `docker-data` 10Gi, both
  `ReadWriteOnce`, `storageClassName: local-path`.
- `resources_get` `v1 Node gpu`: Ready, `v1.36.5+k3s1`,
  containerd `2.3.4-k3s1`. `status.allocatable`: `cpu: 28`,
  `memory: 231436828Ki` (~220.7 GiB); `capacity` identical for CPU
  and memory. One node was returned for this cluster.

### dev cluster — `readonly-dev-kubernetes`

- `resources_get` `apps/v1 StatefulSet dev-forgejo-runner-dev`
  (namespace `default`): `replicas: 6`; the list read showed
  `Ready: 6/6`. The pod template, dind/runner/docuum resources and
  both VCTs are identical to the gpu read above (dind limits
  `cpu: 2, memory: 4Gi`; requests `100m / 256Mi`; `docker-data` 10Gi).
- `resources_get` `v1 Node dev`: Ready, `v1.37.3+k3s1`,
  containerd `2.3.7-k3s1`. `status.allocatable`: `cpu: 10`,
  `memory: 29997312Ki` (~28.6 GiB); `capacity` identical. One node
  was returned for this cluster.

### Chart and service sources (re-verified, not copied blindly)

- `charts/forgejo-runner/values.yaml` (pre-change): dind resources
  requests `100m / 256Mi`, limits `cpu: 2, memory: 4Gi` (lines
  306–312); `runner.dind.builder_gc_keep_storage: 10GB` (line 151);
  `docker-data` VCT `size: 10Gi` (line 244); chart default
  `replicas: 1` (line 207).
- `charts/forgejo-runner/templates/configmap-dind-config.yaml:24`
  renders `builder.gc` with `enabled: true` and
  `defaultKeepStorage` from `runner.dind.builder_gc_keep_storage`.
- `services/gpu/prod/values.yaml` (`forgejo-runner-gpu`, lines
  1372–1381) and `services/dev/prod/values.yaml`
  (`forgejo-runner-dev`, lines 211–231) carry only `runner.url` and
  `replicas: 6` — no resource, VCT or `builder.gc` overrides, so
  both releases ride the chart defaults above. Node capacity was
  read from the Node objects, not inferred from pod counts.

No pod-exec read was available in this session, so no `docker info`,
cgroup, `cpu.stat` or `docker system df` output exists yet.

## 4. Verdict

**Verdict: UNDECIDED — owner exec not yet run.**

- World A / World B: UNDECIDED (no `/proc/self/cgroup` output obtained).
- Containerd image store: UNDECIDED (no `docker info` output obtained).
- Throttling evidence (`cpu.stat` `throttled_usec`): UNDECIDED
  (no build-time sample obtained).
- `docker system df` breakdown: UNDECIDED (no post-build read obtained).

An UNDECIDED verdict does not block C03 or C04: the 2 → 4 limit raise
and the C04 cache/PVC work ship as insurance regardless (Q3/Q6/Q7
reconciliation, `DECISIONS.md`). This section is filled only from
pasted raw probe output — never from expectation.
