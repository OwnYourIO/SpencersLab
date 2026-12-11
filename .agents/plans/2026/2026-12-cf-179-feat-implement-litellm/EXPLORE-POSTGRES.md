# EXPLORE-POSTGRES.md — cf-179 T2 scout: how this repo runs Postgres, and where the LiteLLM DB lands

Scout: agent-explore (cf-179 follow-on), 2026-12-10. Owner ruling in force: pull the
trigger on Postgres for LiteLLM = the T2 flip, done in this run. Grounding is
precedent-only: every fact below is a file:line read in this worktree (branch
`cf-179-feat-implement-litellm`). Skills loaded per launch: `helm-chart-creation`
(+ its CNPG guidance), `pipeline-conventions`. This file complements `EXPLORE.md`
(untouched) and cites `DECISIONS.md` D31/D34/D36/D37, `RESEARCH.md`, and the
runbook `.agents/notes/2026-12-10-cf-179-ai-router-transition-contract.md`.

---

## 1. Cluster inventory — every Postgres rail this repo runs

### 1.1 The operator rail: CloudNativePG, per-cluster, external-chart entry

The ONLY Postgres rail in the repo is the **CloudNativePG operator** +
`postgresql.cnpg.io/v1` CRs (skill: `helm-chart-creation` Known gotchas —
"PostgreSQL clusters use the CloudNativePG operator"). No standalone
`charts/postgres`, no Crunchy, no Bitnami subchart, no sidecar PG containers
(glob `charts/*/templates/pg-*.yaml` → 31 files, all CNPG or their secrets).

Operator deployed per cluster (external chart entries, `charts:` key → base appset):

| Cluster | Evidence | Version |
|---|---|---|
| gpu | `services/gpu/prod/values.yaml:293-297` | `cloudnative-pg 0.29.1`, `https://cloudnative-pg.github.io/charts` |
| dev | `services/dev/prod/values.yaml:137-139` | same repo |
| media | `services/media/prod/values.yaml:42-44` | same repo |
| grow | `services/grow/prod/values.yaml:71-73` | same repo |
| home | operator as umbrella CHART DEP: `services/home/prod/Chart.yaml:36-38` (+ `Chart.lock:23-24`) | same repo |
| infra | `services/infra/prod/Chart.yaml:6-8` (+ `Chart.lock:2-3`) | same repo |

**NOT deployed:** `services/gpu-ai/prod/values.yaml` — full read: its `charts:`
map is exactly `llama-swap`, `external-secrets-bitwarden`, `k8s-monitoring`,
`amd-gpu` (lines 20-69; vllm commented 41-43). **gpu-ai has no CNPG operator and
no database of any kind.** (The MCP tool catalog agrees: postgres servers exist
for gpu/home/grow/infra — none for gpu-ai.)

### 1.2 The two spellings of "a service gets a Postgres"

**Spelling A — chart-internal CNPG leg** (the house default for house charts):
the service chart carries `templates/pg-<svc>.yaml` (Cluster) +
`secret-pg-<svc>.yaml` (ExternalSecret feeding the initdb secret) +
optional `pg-<svc>-mcp-secret.yaml` (read-only MCP role):
- gpu: `charts/n8n/templates/pg-n8n.yaml`, `charts/flowise/templates/pg-flowise.yaml`,
  `charts/langflow/templates/pg-langflow.yaml`, `charts/langfuse/templates/pg-langfuse.yaml`,
  `charts/langgraph/templates/pg-langgraph.yaml`, `charts/supabase/templates/pg-supabase.yaml`
- home: `charts/immich/templates/pg-immich.yaml`, `charts/rallly/…`, `charts/postiz/templates/pg-{postiz,temporal,temporal-visibility}.yaml` (3 CRs)
- grow: `charts/home-assistant/templates/pg-home-assistant{,-sensors}.yaml`, `charts/mayan-edms/…`, `charts/mediamanager/…`
- infra: `charts/keycloakx/templates/pg-keycloak.yaml`
- dev: `charts/coder/templates/pg-coder.yaml` (wrapper chart — `services/dev/prod/values.yaml:227-229`
  "its subchart config, OIDC/PG ExternalSecrets and the pg-coder CNPG cluster
  live in the chart itself"), `charts/forgejo/templates/pg-forgejo.yaml`, `charts/okd/…`

**Spelling B — umbrella-level CNPG CR** (used when the app is an EXTERNAL
values-only chart that cannot own templates): gpu runs the official coder +
open-webui charts (`services/gpu/prod/values.yaml:298-307`:
`open-webui 17.0.0 https://helm.openwebui.com/`, `coder 2.39.5 https://helm.coder.com/v2`)
with the DB CRs living in the service umbrella:
`services/gpu/prod/templates/pg-{coder,open-webui}.yaml` + their
`pg-*-secret.yaml` + `pg-*-mcp-secret.yaml` (custom-values note: "Consumed by the
gpu-specific MCP ExternalSecret templates in services/gpu/prod/templates/
(umbrella chart level)" — `custom-values/gpu/prod-values.yaml:51-52`).
`services/home/prod/templates/pg-paperless.yaml` is the home-cluster twin pattern.
(The dev-cluster `pg-coder` and gpu-cluster `pg-coder` are the same name on
DIFFERENT clusters — no collision; one is chart-internal per spelling A on dev,
the other umbrella-level per spelling B on gpu.)

The MCP server catalog confirms the live inventory: readonly-gpu-postgres-
{coder,flowise,langflow,n8n,open-webui}, readonly-home-postgres-{immich,
paperless,postiz,rallly}, readonly-grow-postgres-{assistant,assistant-sensors},
readonly-infra-postgres-keycloak — i.e. **the gpu cluster already runs ≥5 live
Postgres instances today**, including the ones serving this repo's own Coder.

### 1.3 Shared-instance "logical DB on an existing cluster" — exists, one instance

`charts/immich/templates/pg-immich.yaml:66-89` renders a CNPG **`kind: Database`**
CR (`spec.cluster.name: pg-immich`, `owner: immich`, extensions incl.
`vchord 0.3.0`) beside the Cluster — the repo's only declarative extra-logical-DB
rail. Note it attaches to the SERVICE'S OWN cluster (pg-immich + pg-immich-dev),
never to another app's cluster: **no existing cluster in this repo is a shared
multi-service host** (per-service Cluster CRs everywhere — 1.2).

### 1.4 Storage + backup story

- Every Cluster CR: `storage.size: 5Gi`, `storageClass: local-path`,
  `postgresql.parameters: max_connections "600" / shared_buffers 512MB`,
  `monitoring.enablePodMonitor: true` (`services/gpu/prod/templates/pg-open-webui.yaml:8-22`,
  `charts/n8n/templates/pg-n8n.yaml:10-24`). Image pin precedent where a
  specific PG version matters: `charts/n8n/templates/pg-n8n.yaml:8`
  (`ghcr.io/cloudnative-pg/postgresql:17.5-19-bookworm`),
  `charts/immich/.../pg-immich.yaml:108` (pgvecto image).
- **Backups: NO live DB backup rail exists.** Every `barmanObjectStore` block and
  every `ScheduledBackup` document in the repo is COMMENTED (grep 38 hits,
  e.g. `services/gpu/prod/templates/pg-open-webui.yaml:40-74`,
  `charts/n8n/templates/pg-n8n.yaml:42-108` — the R2 `s3://cloudnative-pg/`
  destination design sits parked in all of them; `services/backups/` umbrella
  contains no pg_dump/velero/restic hits). Recovery precedent is manual in-pod
  `pg_dump` — `.agents/plans/2026-11-bug-coder-dbcrypt-recovery/RESEARCH.md:325,438`.
  Enabling T2 backups = new owner decision, consistent across the fleet today (= none).

## 2. gpu-cluster reality check (where LiteLLM actually runs)

- **LiteLLM lives on gpu, not gpu-ai.** Seat: `services/gpu/prod/values.yaml:115`
  (`litellm:` under `charts:`, namespace default :116) → appset concatenates the
  Application/release **gpu-litellm** (:108-109 comment), Service `gpu-litellm:4000`
  behind hosts `ai-router.<domain>` (+cluster hop) `services/gpu/prod/values.yaml:362-368`
  and alias `litellm.<domain>` (:379-383, D37). Live pod per STATE.json deployment:
  `gpu-litellm-5b544c89f4 Running`.
- **gpu runs the CNPG operator (1.1) and ≥5 healthy clusters** — a 6th, small
  single-instance DB is the established shape, not a new capability. Capacity
  note: gpu is the post-cf-160 home of the radiance lanes (GPU claims) but the
  five existing PGs already coexist there at 5Gi local-path each; LiteLLM's
  config/keys/spend store is the same order of magnitude (skill tier:
  databases 10-20Gi PVC, request 1Gi/limit 4Gi — existing CRs ship 5Gi/512MB).
- **Cross-cluster DB networking: NO precedent.** All DSNs in the repo are
  same-cluster CNPG service names: `postgresql://…@pg-coder-rw:5432/coder`
  (`services/gpu/prod/templates/secrets-coder.yaml:13`),
  `@pg-open-webui-rw:5432/open-webui` (`…/secrets-open-webui.yaml:18`); grep
  `5432|\.rw|cluster\.local` across `services/` finds only in-cluster targets.
  Cross-cluster STATEFUL traffic exists only as public cluster-hop HTTPS:
  gpu→infra SeaweedFS filer `seaweedfs-filer.infra.spencerslab.com:888x`
  (`custom-values/gpu/prod-values.yaml:144`), gpu llama-swap → gpu-ai
  `ai-llama-swap` peers hop (`services/gpu/prod/values.yaml:673, 739-1062`),
  forgejo-runner-gpu → infra Forgejo over HTTPS (:130-133). Routing raw TCP
  5432 between clusters would be brand-new plumbing with zero precedent.
  **Verbatim in-repo hint at the dead cross-cluster variant:** the commented
  `externalClusters … host: postgres16-rw.default.svc.cluster.local` blocks
  (`charts/n8n/templates/pg-n8n.yaml:90-97`, `services/home/prod/templates/pg-paperless.yaml:84`)
  — same-cluster only, and commented.

## 3. Database+user creation precedents (nobody hand-creates anything)

**Rail = declarative CNPG, everything in the CR; the only human act is minting
one Bitwarden LOGIN item.** No init Jobs, no operator auto-create, no manual
`CREATE DATABASE` anywhere found.

- **DB + owner:** `bootstrap.initdb { database, owner, secret }` —
  `services/gpu/prod/templates/pg-coder.yaml:57-62` (coder/coder/pg-coder-secret),
  `pg-open-webui.yaml:57-62`, `charts/n8n/templates/pg-n8n.yaml:60-65`
  (+ `postInitApplicationSQL: CREATE EXTENSION vector` :66-67).
- **Owner credentials:** ExternalSecret renders the initdb secret from a
  `<svc>-pg`-style Bitwarden **LOGIN** item, username+password both from the
  item: `charts/n8n/templates/secret-pg-n8n.yaml:13-27` (reads
  `bitwardenIds.n8n`, `property: username` / `password`);
  `services/gpu/prod/templates/pg-coder-secret.yaml` +
  `pg-open-webui-secret.yaml` (umbrella spelling). UUIDs in
  `custom-values/gpu/prod-values.yaml` — `coder-pg :30`, `open-webui-pg :48`,
  `flowise-pg :106`, `langflow-pg :110`. Skill law (storage-and-secrets): the
  LOGIN item's **username must equal the initdb `owner`**.
- **Extra roles:** declared in `spec.managed.roles` — the `readonly` MCP role
  (`pg_read_all_data`, `connectionLimit: 5`, passwordSecret) at
  `services/gpu/prod/templates/pg-open-webui.yaml:24-38`,
  `charts/n8n/templates/pg-n8n.yaml:26-40` (its password = the
  `mcp-pg-<svc>` item, e.g. `custom-values/gpu/prod-values.yaml:81-86`).
- **Extra logical DBs on an existing cluster:** `kind: Database` CR —
  `charts/immich/templates/pg-immich.yaml:66-89` (only precedent; same-app
  cluster).
- **Owner-leg pattern (IdP-style, same as litellm-api-key/litellm-salt):** the
  human mints the LOGIN item, pastes the UUID in-session; coord lands it in
  BOTH D24 homes. Precedent executed in-ticket: DECISIONS D35 ("MINT LANDED in-git
  (owner delivered the two Bitwarden LOGIN item UUIDs in-session…)"),
  runbook :287-306. Generation-law precedent: `custom-values/gpu/prod-values.yaml:38-43`
  (coder-token-encryption documents its exact `dd|base64` mint command).

## 4. DSN secret rail for LiteLLM — the parked package, exact bytes

All three legs of the T2 flip are already staged and commented; the salt is
ALREADY LIVE (D31/D34 satisfied the immutability law pre-DB):

| Leg | File:line | Current state | T2 action |
|---|---|---|---|
| `bitwardenIds.litellm_database_url` (chart sentinel) | `charts/litellm/values.yaml:35-38` | `OVERRIDE_VIA_CUSTOM_VALUES` (renders inert — ES leg off) | keep; UUID lands in both homes |
| top-level custom-values | `custom-values/gpu/prod-values.yaml:19-24` | `litellm` + `litellm_salt_key` UUIDs live; `#litellm_database_url: T2 UUID pending` COMMENTED (:21) | uncomment + owner UUID |
| per-app twin (D24 both-homes law) | `services/gpu/prod/values.yaml:475-484` | twin block carries 2 UUIDs; DB leg "deliberately absent — stays chart-parked until T2" (:478-480) | add 3rd UUID to the twin |
| ExternalSecret DATABASE_URL | `charts/litellm/templates/secret-litellm.yaml:54-74` | inside `{{- /* */ -}}` Helm comment; `bitwarden-login`, `property: password` (whole-DSN item); uncomment = "deleting the two marker lines" (:60-61) | uncomment at T2 |
| container env DATABASE_URL | `charts/litellm/values.yaml:760-764` | 5 commented lines `secretKeyRef: {name: litellm, key: DATABASE_URL}`; header law :751-754 "UNCOMMENT IT ONLY WITH A LIVE POSTGRES" | uncomment at T2 |
| LITELLM_SALT_KEY | ES `secret-litellm.yaml:36-53`; env `values.yaml:755-759`; UUIDs both homes (`prod-values:20`, `gpu/prod/values:484`) | **LIVE** (D34/D35) | nothing — already pinned before first DB key |

The parked design chose the **whole DSN as one LOGIN password** (runbook :298-302:
"T2 adds the DSN as a THIRD LOGIN item of the same shape") — that is legal but
is NOT how every other DB in the repo does it: the in-cluster precedent builds
the DSN inside an ExternalSecret TEMPLATE from a username/password LOGIN item
(`secrets-coder.yaml:13` `postgresql://{{ .pg_username }}:{{ .pg_password }}@pg-coder-rw:5432/coder`,
creds legs :86-107; `secrets-open-webui.yaml:18` twin). Both rails exist; the
parked one needs zero template change, the built-DSN one matches coder/open-webui
byte-shape. (The built form additionally keeps host/port/user/db out of the
vault copy-paste path — and `pg-litellm-rw:5432` is the skill's fixed
`pg-<service>-rw` endpoint name.)

## 5. LiteLLM@Postgres boot-order laws (all cited, all in force at v1.113.0 pin)

1. **DATABASE_URL-at-boot law (D31):** the env's mere presence opens a real
   Prisma connection at startup regardless of `store_model_in_db`
   (`charts/litellm/values.yaml:29-34` + `secret-litellm.yaml:54-57`, source
   cite v1.113.0 `proxy_server.py:1905-1915`). → Boot order is FORCED:
   live CNPG cluster + reachable DSN + synced ES/Secret BEFORE any uncomment.
   Deploying the env against a dead DSN = boot fails loud (designed posture).
2. **D36 general_settings landmine:** `store_model_in_db` is read ONLY from
   `general_settings` (`proxy_server.py:7313`; runbook :334-339). The chart's
   current `store_model_in_db: false` sits at `charts/litellm/values.yaml:128`,
   **inside `litellm_settings:` (block starts :121)** — a flip in place silently
   no-ops. T2 must MOVE the key into `general_settings:` (:107 block) while
   flipping. (Same class as the D36 hotfix that moved the health pair to
   `general_settings` :119-120; `require_auth_for_metrics_endpoint: false` at
   :127 is a dead knob — runbook :340-341 — leave as-is, not T2's job.)
3. **Salt immutability (D31 law, D34/D35 executed):** satisfied — the salt ships
   live (§4). Flip order note: salt must precede first DB key — already true.
4. **Prisma migrations under ArgoCD:** the official chart carries a dedicated
   `migrationJob` with `migrationJob.hooks.argocd` (RESEARCH S20 :138, Q6
   :696-697); the house monolith instead runs migrations at boot inside the
   single `litellm` process — RESEARCH stage-2 note :373-378. No job exists in
   `charts/litellm/` and none is needed at `num_workers: 1`
   (`values.yaml:730-731`; the single-worker stance the comment at :722-724
   records is exactly the DB-migration-safe posture). First boot against the
   fresh DB does the schema creation; slow-start tolerable because liveness is
   `/health/liveness` with modest delays (`values.yaml:774-784` — the DB-less
   fast-boot assumption there is the one value T2 may need to widen; RESEARCH
   :737 cites docs' 120 s for the DB case).
5. **v1.103.0 YAML-vs-API ownership trap:** since v1.103.0 **YAML owns what it
   lists**; keys the YAML omits are DB-owned (RESEARCH :332-336, S3 :121,
   S34 :152). With the 49-entry `model_list` staying in Git, `store_model_in_db:
   true` buys virtual keys/spend/UI (RESEARCH :80-83, :329, :703-716) WITHOUT
   silently ceding model ownership — but any model later added via API/UI must
   not share a name with a YAML entry expectation change. D31a per-key MCP
   filtering also only activates with the DB (runbook :348-349).
6. **Restart posture:** config flip rides the existing swap path — Git →
   ConfigMap (`configmap-litellm.yaml:16-21` renders `config.yaml` via toYaml) →
   `reloader.stakater.com/auto: "true"` (`values.yaml:690`) with
   RollingUpdate surge 1 / unavailable 0 (:706-709) → zero-blank restart onto
   the DB.

## 6. Options table + recommendation

| | A. New `pg-litellm` CNPG Cluster on **gpu**, chart-internal (Spelling A) | A′. Same, CR in **gpu umbrella templates** (Spelling B) | B. Logical `Database` CR on an **existing gpu cluster** | C. **Cross-cluster** DSN to another cluster's PG |
|---|---|---|---|---|
| What exists today | 6 sibling precedents incl. the gpu ones (n8n :1.2), the skill's named exemplar (`charts/n8n` — and `EXPLORE.md:278` already points at it), operator live (`gpu/prod/values.yaml:293`) | gpu umbrella already hosts 2 live CRs + secrets (`pg-coder`, `pg-open-webui`) | CNPG `Database` CR renders once repo-wide (`pg-immich.yaml:66-89`), never cross-app; no cluster is a shared host | ZERO: every 5432 target in-repo is same-cluster (§2); cross-cluster is HTTPS-only (§2) |
| What is missing | 3 files (`pg-litellm.yaml`, `secret-pg-litellm.yaml`, optional mcp-secret) + owner mints `litellm-pg` LOGIN item | same owner leg; CR files live in the umbrella instead | owner decision to couple LiteLLM onto another app's cluster; role grants via `managed.roles` there; breaks the per-service isolation every 20+ CRs keep | new transport rail (LB/TCP ingress), plus latency/failure domain nobody runs |
| Chart legs to flip | per §4 table (both homes + 2 marker pairs + move `store_model_in_db` to `general_settings`) | identical | identical + DB/role CRs on the host cluster | identical + non-standard DSN host |
| Verdict | **Recommended — the established rail** | sanctioned fallback, deliberately used only when the app chart can't own templates; charts/litellm CAN (it's a house chart) → no reason | precedent too thin (one CR, same-app) — reject per "don't invent patterns when existing ones work" (skill anti-pattern) | no rail — reject |

**Recommendation (grounded):** **Option A** — `charts/litellm/templates/pg-litellm.yaml`
cloned from `charts/n8n/templates/pg-n8n.yaml` (instances 1, local-path 5Gi,
max_connections/shared_buffers pair, `enablePodMonitor`, initdb
`database: litellm / owner: litellm / secret: pg-litellm-secret`, optional
`managed.roles` readonly leg), + `secret-pg-litellm.yaml` cloned from
`secret-pg-n8n.yaml:1-27`. Then, in boot order (§5.1): CR syncs first (ArgoCD
applies; initdb self-creates DB+owner — §3, no owner terminal work); owner mints
the DB LOGIN item (username MUST equal `owner: litellm`) and the T2 DSN item;
UUIDs land in BOTH homes; the two DATABASE_URL marker pairs open; `store_model_in_db`
MOVES into `general_settings: true` (D36). DSN spelling: prefer the house
built-DSN precedent (`secrets-coder.yaml:13` shape, `@pg-litellm-rw:5432/litellm`);
the parked whole-DSN item (runbook :299-300) remains a valid lower-diff choice —
plan-time pick, one sentence either way. Salt already satisfies immutability.
Backups: stay fleet-consistent (none, §1.4) unless the owner rules otherwise —
the barman block is copy-ready-commented in every sibling CR if ever enabled.

**Owner legs (complete list):** (1) mint LOGIN item for DB creds (username =
initdb owner, password = the password CNPG will set; generation precedent
`custom-values/gpu/prod-values.yaml:38-43`), optionally (1b) the whole-DSN item
if the parked spelling is kept; (2) paste UUID(s) in-session (D35 pattern);
(3) any backup decision (fleet default = none). Everything else is in-CR/Git.

## Commands run (probes)

- `grep cnpg/postgresql.cnpg.io` over `charts/` (30 hits, 17 charts) and
  `services/` (operator entries ×6) => §1.1-1.2
- `glob charts/*/templates/pg-*.yaml` (31 files) => §1.2
- reads: `services/gpu/prod/values.yaml` (seat/ingress/twin/ operator),
  `services/gpu-ai/prod/values.yaml` (full — zero DB), `charts/litellm/{values.yaml,templates/secret-litellm.yaml,templates/configmap-litellm.yaml}`,
  `services/gpu/prod/templates/{pg-open-webui,pg-coder,secrets-coder}.yaml`,
  `charts/n8n/templates/{pg-n8n,secret-pg-n8n}.yaml`,
  `charts/immich/templates/pg-immich.yaml`, `custom-values/gpu/prod-values.yaml`
- `grep 5432|\.rw|cluster\.local` over `services/`; `grep
  ScheduledBackup|barmanObjectStore|pg_dump|velero|restic` repo-wide;
  `grep config\.|toYaml` in `configmap-litellm.yaml`; `glob
  services/gpu/prod/templates/*.yaml`
- ticket reads: `STATE.json`, `DECISIONS.md` (D31/D34/D35/D36/D37),
  `RESEARCH.md` (T2/Postgres lines), runbook `:280-357`, `EXPLORE.md:278` (read-only, untouched)
- No live cluster probe was needed for any fact above (all facts are in-tree);
  none was run.
