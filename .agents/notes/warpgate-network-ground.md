# Warpgate network ground: listener ports and the shared egress address (AD-252 C02)

**What this file is.** The single home of the exposure and egress contract for the two
Warpgate bastions on the **gpu** cluster. It fixes what address the SSH listeners answer on,
which port each instance owns, what traffic policy the Services carry, and what address every
target pins. C09 renders the Services from it, C05 renders the target-side `sshd` pins from
it, C11 passes `WARPGATE_PORT` from it, and C04 carries that port as configuration. A change
here is a change to all four, so it moves only with a new owner decision recorded in the
ticket's `DECISIONS.md`.

**Provenance.** Owner answer 2 of the 2026-12-16 plan round (`DECISIONS.md` owner-round block,
deviations D-7 and D-9; `STATE.json` `kickoff.owner_answers.Q2_egress_lb`), plus live reads of
the gpu cluster re-run on 2026-12-16 through the `readonly-gpu-kubernetes` MCP. Every cluster
read here is read-only; this ticket performs no cluster mutation from the repo. Upstream
behaviour is quoted from the k3s ServiceLB documentation and from the `klipper-lb` entry script
at the image tag the cluster actually runs (`rancher/klipper-lb:v0.4.17`, read off the live
ServiceLB pod).

## The decision: no new component

Nothing in this ticket installs a VIP, an egress-rewrite mechanism, a load-balancer address
pool, or a second node address. No kube-vip, no MetalLB, no egress gateway, no CNI change.

Owner answer 2 takes the runbook's own sanctioned relaxation of inputs I-3 and I-4. The
runbook's Unverified-items row for Phase 4 states the consequence itself: *"Without distinct
egress IPs, the key-per-instance split still holds but the address check does not."* The
plan-time kube-vip adoption is retired with that answer, so `charts/kube-vip/` is not built and
deviation D-5 is void. MetalLB and a Cilium/Calico egress gateway stay rejected, now for a
different reason than the plan gave: the owner declined the address split, not the tools.
`service.spec.externalIPs` is out on its own merits, recorded in the ground table below.

## Live ground

Read 2026-12-16 through `readonly-gpu-kubernetes` (`resources_list`, `resources_get`). The
command column is the `kubectl` equivalent, for the operator who wants to re-run it from a
kubeconfig instead of through MCP.

| Fact | Value as read | Command that answers it again |
|---|---|---|
| Nodes | exactly one: `gpu`, Ready, control-plane/etcd/master, openSUSE Tumbleweed, containerd 2.3.4-k3s1.36, `External-IP: <none>` | `kubectl get nodes -o wide` |
| Node address | InternalIP **10.0.22.205** (also `k3s.io/internal-ip` and `flannel.alpha.coreos.com/public-ip`) | `kubectl get node gpu -o jsonpath='{.status.addresses}'` |
| Kubernetes | `v1.36.5+k3s1` | `kubectl get node gpu -o jsonpath='{.status.nodeInfo.kubeletVersion}'` |
| CNI | Flannel **vxlan** (`flannel.alpha.coreos.com/backend-type=vxlan`), podCIDR `10.42.0.0/24`, `kube-subnet-manager=true` | `kubectl get node gpu -o jsonpath='{.metadata.annotations}'` |
| LoadBalancer implementation | **Klipper ServiceLB, and it is the only one**: 121 Services cluster-wide, exactly one of type `LoadBalancer` (`kube-system/traefik`), advertising `10.0.22.205` with `ipMode: VIP` | `kubectl get svc -A --field-selector spec.type=LoadBalancer` |
| Why the node address | The node has no External-IP, so ServiceLB populates the ingress list with the internal address; the node is unlabeled, so ServiceLB uses it (`svccontroller.k3s.cattle.io/svcname=traefik` on the DaemonSet pod) | `kubectl -n kube-system get pod -l svccontroller.k3s.cattle.io/svcname=traefik -o wide` |
| ServiceLB datapath | `svclb-traefik-931db8f4-mkc77`, one `rancher/klipper-lb:v0.4.17` container **per Service port**, each with `hostPort` equal to the Service port (80, 443, 8080), `SRC_PORT` = that port, `DEST_PORT` = the allocated nodePort (31539, 31210, 32411), `NET_ADMIN` added | `kubectl -n kube-system get pod svclb-traefik-931db8f4-mkc77 -o jsonpath='{.spec.containers[*].ports}'` |
| Existing traffic policy | `kube-system/traefik` already runs `externalTrafficPolicy: Local`, and its spec sets neither `loadBalancerIP` nor `externalIPs` | `kubectl -n kube-system get svc traefik -o jsonpath='{.spec.externalTrafficPolicy} {.spec.loadBalancerIP} {.spec.externalIPs}'` |
| Other addresses on Services | `External-IP` is `<none>` on all 120 non-LoadBalancer Services, so no Service anywhere on gpu sets `externalIPs` | `kubectl get svc -A` |
| VIP / MetalLB / egress objects | **none**: 6 namespaces only (`default`, `kube-node-lease`, `kube-public`, `kube-system`, `system-upgrade`, `toolhive-system`); 107 CRDs, none matching vip, metallb, ippool or bgp; no DaemonSet or Deployment named for either | `kubectl get ns` and `kubectl get crd \| grep -Ei 'metallb\|kube-vip\|ippool\|bgp'` |
| Ports 2222/2223 in cluster | No Service publishes either port, and the only pod holding the node's own address besides the ServiceLB containers is `default/gpu-k8s-monitoring-node-exporter` (hostNetwork). Nothing inside the cluster occupies 2222 or 2223 today | `kubectl get svc -A` plus the host-side `ss` check in the O-3 section |
| NetworkPolicy objects | 12 exist, all in `default` (ArgoCD's own set plus `external-secret-2-bw-cli`), so policies are written on this cluster; whether they are enforced is the O-3 question below | `kubectl get networkpolicy -A` |

### One correction to the research note

`RESEARCH.md` Ask 2 records `service.spec.externalIPs` as *"deprecated and removed in
Kubernetes v1.36"*, at a blog URL that no longer resolves. Re-checked upstream on 2026-12-16:
v1.36 **deprecates** the field and emits API warnings; kube-proxy stops honouring it at the
earliest in v1.40 and the code is removed at the earliest in v1.43 (Kubernetes blog
"kubernetes-v1-36-deprecation-and-removal-of-service-externalips", 2026-05-14; KEP-5707). The
conclusion this ticket draws does not change: the field is a documented MITM primitive
(CVE-2020-8554), it is on a published removal path, gpu runs 1.36 where using it already warns,
and the owner declined every extra-address mechanism regardless. What changes is that the
reason is "deprecated and on its way out", not "gone".

## The listener contract

| Instance | Listener | Service |
|---|---|---|
| `warpgate-admin` (release `gpu-warpgate-admin`) | `10.0.22.205:2222` | `spec.type: LoadBalancer`, `spec.externalTrafficPolicy: Local` |
| `warpgate-dev` (release `gpu-warpgate-dev`) | `10.0.22.205:2223` | `spec.type: LoadBalancer`, `spec.externalTrafficPolicy: Local` |

Both Services carry **no** `loadBalancerIP`, **no** `externalIPs`, and no ServiceLB pool or
egress annotation of any kind.

**The distinct ports are forced, not chosen.** ServiceLB creates one pod per node per
LoadBalancer Service, and that pod's `hostPort` is the Service port: the upstream wording is
*"These pods leverage hostPort using the service port, hence they will only be deployed on
nodes that have that port available. If there aren't any nodes with that port available, the LB
will remain Pending. Note that it is possible to expose multiple Services on the same node, as
long as they use different ports."* The live `svclb-traefik` pod above shows the mechanism
exactly. On a one-node cluster, two Services claiming 2222 means the second ServiceLB pod can
never schedule and its Service stays `Pending` with no address. Ports therefore separate the
bastions; addresses cannot.

**Ports live in values as one key per instance** (`sshPort` in the gpu seat's sibling block),
never as a constant in a template or a container argv. Moving the admin listener later costs
one line in `services/gpu/prod/values.yaml`.

`externalTrafficPolicy: Local` is the runbook's Phase 4 step 1 choice and it is free here: one
node means every endpoint is local, and it is already what the cluster's existing LoadBalancer
Service runs.

## The egress contract

Both instances leave the cluster from the same address: **10.0.22.205**. Flannel gives no
egress-identity feature, so pod egress is SNATed to the node address, and one node means one
default egress IP. The target side therefore pins one value for both paths, in `sshd_config`
as `Match User agent-dev Address 10.0.22.205` and `Match User agent-admin Address 10.0.22.205`,
and in `authorized_keys` as `restrict,from="10.0.22.205"` prefixed by the matching instance's
client key. What that costs, stated plainly: the address pin still refuses every other source
on the LAN, but it no longer tells the dev path from the admin path, because both paths arrive
from the same address. Four controls carry the separation instead: the per-instance Warpgate
client key, the per-instance Unix account on the target, the separate per-instance databases,
and the NetworkPolicies. This is deviation D-7, and it narrows runbook test T-10: a connection
presenting the dev key from any address other than `10.0.22.205` still fails, but a connection
presenting it *from* `10.0.22.205` is discriminated by the key and the account, not the address.

## Addendum rider (2026-12-18, AD-252 C20)

The addendum's operator input "Dev and admin egress IPs (base runbook input
I-4, derive)" resolves to the single shared `10.0.22.205` for both paths —
D-7 and D-9 stand unchanged, and the `source-address` critical option
therefore cannot discriminate the paths (D-G: it ships off by default, and
the sshd `Match … Address` block keeps doing that job). Consumers of this
contract now include C15's optional `--source-address` flag in
`scripts/openbao/openbao-ssh-setup.sh` and C19's two `Match … Address`
blocks in `scripts/warpgate-target/sshd-90-agents.conf` (and its migration
twin). This note stays the contract it is: a change here is still a change
to C09, C05, C11 and C04 together — plus the two addendum consumers named
above.

## What Warpgate's audit log sees (source IP)

Expect the client source IP to be **lost** on both listeners: Warpgate sees `10.0.22.205`, not
the connecting host. That is not just an O-3 unknown, it is what the shipped datapath does.
`klipper-lb`'s entry script at the tag gpu runs programs, for each node address, a PREROUTING
DNAT of the host port to the node's nodePort followed by `-t nat -A POSTROUTING -d
<node-ip>/32 -p <proto> -j MASQUERADE`, so the packet reaching the Service is already SNATed to
the node. The k3s Known Issue about `externalTrafficPolicy=Local` and client source IP
preservation applies to nodes that define `node-external-ip`; gpu defines none (the recorded
server args are `server --cluster-init --write-kubeconfig-mode 600` and the node reports no
External-IP), so nothing else is interfering with the check.

PROXY protocol is **not** an available fix. The runbook forbids enabling `proxy_protocol` on a
listener that untrusted clients can reach directly, and these listeners are reachable from the
LAN by design. If the O-3 check confirms the loss, the answer is the recorded limitation below,
not a config change.

## O-3: the three checks only a human can run

Read-only MCP cannot answer any of these; they need a shell on the node or a real connection.
Leg O-3 runs them at the deploy window and records the answers in the ticket folder.

1. **Does the listener preserve the client source IP into Warpgate's audit log?**
   From a workstation whose LAN address is known and not `10.0.22.205`, after C09 syncs:

   ```bash
   ssh -T -p 2223 mcp-dev:<target>@10.0.22.205 true
   kubectl -n warpgate-dev logs deploy/gpu-warpgate-dev --since=5m | grep -iE 'login|source|<workstation-ip>'
   ```

   A `<workstation-ip>` match means the source IP survives. Only `10.0.22.205` appearing means
   it does not, and that is the recorded limitation in the section above.

2. **Is anything on the node already holding 2222 or 2223?** ServiceLB binds the host port, so a
   collision leaves the Service `Pending` forever. The cluster-side reads show nothing inside
   the cluster holding either port; the node's own daemons are only visible on the host:

   ```bash
   ssh root@gpu 'ss -ltnp | grep -E ":(2222|2223)\b"; iptables-save | grep -E "dport (2222|2223)"'
   ```

3. **Is NetworkPolicy enforced at all?** k3s embeds kube-router's netpol controller library in
   the server process and enables it unless a server starts with `--disable-network-policy`; the
   recorded gpu server args carry no such flag, so enforcement is the expected answer, but the
   config file cannot be read through the API and the only proof is functional. Belts that
   enforce nothing are worse than no belts plus an honest note, which is why D-7 and the plan
   never let an isolation claim rest on a policy alone:

   ```bash
   ssh root@gpu 'iptables-save | grep -c KUBE-ROUTER'
   ```

   A non-zero count means the kube-router chains are programmed. Zero means the policies in this
   repo are inert on gpu, and then C09's netpols are documentation.

## If check 1 comes back unacceptable

Two escalation paths, both owner decisions, neither implemented by this ticket:

- A dedicated `hostNetwork` listener per instance, so the bastion sees the real peer address on
  a port it owns directly. It costs the ServiceLB abstraction and puts the pod on the host
  network.
- Revisiting owner answer 2, which brings back the per-instance address split and with it the
  component this chunk retired.

## Consumers of this contract

- **C09** renders the two `Service` objects and reads both ports from `sshPort` in each seat
  block: admin 2222, dev 2223, `externalTrafficPolicy: Local`, no address field set.
- **C05** renders the sshd `Match ... Address` lines and the `restrict,from=` prefix from one
  shared egress value, `10.0.22.205`, in `scripts/warpgate-target/`.
- **C11** passes `WARPGATE_PORT` to the two MCP servers: 2222 for `ssh-admin`, 2223 for
  `ssh-dev`.
- **C04** takes that port from `WARPGATE_PORT` in the ssh argv and gives it no default, so a
  missing port fails loudly instead of silently dialing the admin listener.
