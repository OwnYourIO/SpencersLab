# GPU AMD device-plugin capacity hygiene (gpu cluster)

**Posture (read first).** Read-only and owner-executed. This note changes nothing on
the cluster: the repo is ArgoCD-only, ArgoCD reconciles every object, and no step here
runs a repo-side write, so the file ships zero cluster-mutating artifacts. Every kubectl
write verb and every host action below is an owner cluster leg the owner runs at the
machine; the paste-ready forms are recorded for convenience, never as a GitOps change.

**Provenance.** Ticket folder `.agents/plans/2026/2026-12-feat-gpu-hw-exporters`;
this rests on DECISIONS D13 (scope ruling c), D16 (repo home already clean, plus the
blast-radius law) and D17 (W7900 characterized, plus the post-prune expectation);
EXPLORE.md §4 and OPEN QUESTIONS 7-8. Two grounded facts pin by hash: cf-160 C01
commit 21784f48c flipped the device-plugin entry to the internal product-naming chart
and retired the router claims; cf-161 C04 commit 89cda4cd1 added the patched amdgpu.ids
row `7448/00 -> w7900`. The authority for the naming and pre-rule facts is
`charts/radiance/values.yaml`; the live claim/capacity facts re-grep from
`services/gpu/prod/values.yaml` (strings, not line numbers, are the contract).

**Why this is a note and not a change.** The repo home of the leftover device plugin is
already gone, so there is nothing in `services/**` or `charts/**` to edit. The orphan
DaemonSet it left behind exists only on the cluster, so removing it is an owner action and
this ticket ships no cluster object for it. The note makes that owner action executable and
safe, fixes the post-prune capacity expectation, and characterizes the W7900 pool-absence
without re-ruling cf-161.

## §PRUNE-OWNER-LEG

The gpu node runs two AMD device-plugin DaemonSets, so the two physical R9700 cards are
advertised twice: 4 schedulable units on 2 cards. Identities, as EXPLORE §4 records them:

- `amd-gpu-device-plugin-daemonset` — the leftover external-chart DS, image
  `rocm/k8s-device-plugin:1.31.0.9`, about 428 d old, selector `name=amd-gpu-dp-ds`,
  Labels `<none>`. This is the prune target.
- `gpu-amd-gpu-device-plugin-daemonset` — the current first-party DS, image
  `rocm/k8s-device-plugin:1.31.0.12`, about 6 d old. This one stays; after the prune it is
  the only advertiser.

### Receipt 1, DS identity (read-only)

Run first. Confirms exactly the two DS names, images and selector above:

```
kubectl -n default get daemonset \
  -o custom-columns=NAME:.metadata.name,IMAGE:.spec.template.spec.containers[0].image,DESIRED:.status.desiredNumberScheduled
```

### Receipt 2, claim scan (blast-radius guard, read-only)

Run this BEFORE deleting. It lists every container still holding bare `amd.com/gpu`; the
correct answer is an empty list. Nothing should appear because the TP2 radiance lanes claim
`amd.com/gpu-r9700: "2"` and the TP1 lanes overlay-pin `amd.com/gpu-w7900: "1"`, and cf-160
C01 retired the claim-less routers, so removing the orphan DS takes away advertisement no pod
holds.

```
kubectl get pods -A -o json \
  | jq -r '.items[] | . as $p | .spec.containers[]? | select(((.resources.limits // {}) + (.resources.requests // {})) | has("amd.com/gpu")) | "\($p.metadata.namespace)/\($p.metadata.name)"'
```

Stop condition: any pod listed means STOP and re-rule; do not delete.

### The two legal routes (owner cluster legs)

Both remove the same object and share one blast radius (nothing holds the bare pool); the
owner picks one.

(1) ArgoCD UI, the route the ArgoCD-only law prefers: open the `gpu-amd-gpu` Application and,
    if the orphan DS still appears in its resource history as an orphan tile, remove that tile
    (a prune from the UI).

(2) If ArgoCD no longer tracks the DS (the cf-160 C01 flip orphaned it), it is a plain cluster
    object and only the owner's admin tier can remove it:

```
# owner cluster leg, route (2), only when the orphan DS is untracked by ArgoCD:
OWNER-EXECUTED: kubectl -n default delete daemonset amd-gpu-device-plugin-daemonset
```

Stop condition: after the delete, if kubelet plugin registration looks wrong (the DS gone but
the node still showing a stale advertisement), a kubelet restart is the owner's host-side call
to make, and this note does not instruct it.

## §EXPECTED-CAPACITY

After the prune exactly ONE plugin, the first-party product-naming DS, should advertise. The
owner's post-prune receipt on node `gpu`:

```
kubectl get node gpu -o jsonpath='{.status.capacity}{"\n"}{.status.allocatable}{"\n"}'
```

Pass shapes:

- `amd.com/gpu-r9700: 2` — the two R9700s from that one plugin. This count must survive.
- Bare `amd.com/gpu` — both shapes pass: the key is either absent, or present at COUNT 0. The
  present-at-zero shape is the documented kubelet retention of the pruned single-naming
  advertisement, the cf-144 precedent recorded at `charts/radiance/values.yaml:78-82`, not a
  second advertiser. Requiring the key to vanish instantly is the fiction this section rejects:
  a stray bare claim schedules Pending-forever and is loud by design, so a present-at-zero key
  is harmless.

The bar is one plugin advertising the named pool. Two plugins still advertising r9700 (the
`amd.com/gpu-r9700` count doubling) or a non-zero bare `amd.com/gpu` count means the prune did
not land.

## §W7900-CHARACTERIZATION

Evidence chain, with `charts/radiance/values.yaml` as the authority.

cf-161 C04 added the patched `amdgpu.ids` row `7448/00 -> w7900` and pre-ruled the assumption
verbatim from `charts/radiance/values.yaml:64-70`:

> "the pair is ASSUMED without a pre-landed lspci paste; the deploy-time advertisement
> verifies it — a print without gpu-w7900 leaves the W7900-claiming TP1 lanes Pending,
> loud, and the row is re-ruled, never guessed"

The live advertisement (EXPLORE §4, capacity read 2026-12-05) shows exactly two cards, both
naming as r9700, and `gpu-w7900` absent from capacity. On that evidence this VM's passthrough
holds no device matching the w7900 row. The TP1 lanes sit in their designed loud-Pending branch
and are RESTING, so nothing is stranded.

Closure receipt, owner-executed on the VM (1002 is the AMD PCI vendor id):

```
lspci -nn -d 1002:
```

Expect two `[1002:7551]` (R9700) records, the two passed-through cards, and no third AMD
display device on this guest.

The `[1002:7448]` branch is posed, not decided: a third record carrying `[1002:7448]` would
mean cf-161's row is right and the plugin's enumeration is the suspect instead. The receipt
decides which branch fires; this note only records which one it picked, and the re-rule stays
the owner's cf-161 follow-up.

**Status: OPEN, owner-pending.** The `lspci` receipt has not been captured at this writing;
until it is, the W7900 absence stays a characterization, not a ruling.

## §LAW

Read-only, owner-executed, ArgoCD-only, the same verb law C03's §LAW states for the metrics
note:

- Read-only is the default; the owner runs every observation at the machine.
- Owner-executed: the only cluster write in this note is the single `delete daemonset` in route
  (2), owner-run and marked as such; nothing here carries a pod-exec step.
- ArgoCD-only: this repo ships zero cluster-mutating artifacts, so the prune is either the
  ArgoCD UI action on the `gpu-amd-gpu` Application or the owner's admin-tier delete, never a
  repo-side write.

Landing this file changes nothing on the cluster. The two cited commits already moved the repo
home; this note only records how to finish the owner-side prune safely and what capacity to
expect after it.
