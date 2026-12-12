# EXPLORE.md — cf-251-feat-pr-support (card AD-251, 83kfMKzd5BtohTnP3)

Scouted 2026-12-11 by `agent-explore` (read-only). All paths relative to the
worktree root `/home/coder/SpencersLab/.agents/worktrees/cf-251-feat-pr-support/`
(branch `cf-251-feat-pr-support`; `origin` = `https://git.spencerslab.com/CuratedForest/SpencersLab.git`,
second remote `dev` = `ssh://git@git.scifi.farm:22222/CuratedForest/Dev.git` — note
the dev forge hosts a DIFFERENT repo path, `CuratedForest/Dev`).

---

## 1. WORKTREE ROUTE — grants, contract text, and the fallback gap

### 1.1 The measured build fact (confirmed twice more since the coord's measurement)

This scout session's own `opencode` namespace catalog (launch-time, OpenCode
build of this workspace) contains exactly: `session.move`, `worktree_list`,
`worktree_remove` — **`worktree_create` is ABSENT**. So the absence is not
coord-pr-specific: the tool is not exposed by this build for ANY role. Every
`opencode_worktree_create` permission row in the repo is currently INERT
(exactly like the `pipeline_claim`/`pipeline_release`/`pipeline_status` rows
which the `agent-board-coord-pr.md` comment at ~lines 445–450 already calls
"INERT on v2.1.4 … reachable only through Code Mode"). The sanctioned fallback
this run used — `git worktree add --detach <dir> HEAD` +
`bash scripts/kickoff-mint-branch.sh` — passes the shipped git floor cleanly:
the floor only denies `git worktree add * main*` (deny, e.g.
`agent-coord-pr.md:278`) and re-allows `git worktree add -b * main*` (:353);
a `--detach` add with no `main` token falls under the broad `git *` allow
(:154–156). Nothing had to be worked around — the floor ALREADY permits it.

### 1.2 Permission rows around worktree creation (all six coord variants identical)

Sources `.rulesync/subagents/` (generated mirrors in `.opencode/agents/` carry
the same rows — `grep -c opencode_worktree_create .opencode/agents/agent-coord-pr.md` = 1):

| File | `execute` | `opencode_worktree_create` | `_list` / `_remove` / `session_move` / `session_rename` |
|---|---|---|---|
| `agent-coord-pr.md` / `agent-board-coord-pr.md` | :424 / :417 | :427 / :427 | list/remove/move/rename follow |
| `agent-coord-local.md`, `agent-coord.md`, `agent-board-coord-local.md`, `agent-board-coord.md` | ~:388 | ~:398 | same family |
| implementers (`agent-dev-pr.md:217`, `agent-dev-local.md:187`, `agent-dev-deploy-pr.md:199` + `_deploy.md:173`, `code.md:300`, `code-pr.md:318`, `dev{,-local,-pr}.md`) | NO `execute` row (falls to global ask) | allowed | deploy pair additionally `_remove`; comment at `agent-dev-deploy-pr.md:192-198` states the design: interactive runs mint, unattended pipeline devs stay blocked |

The five-row family comment (`agent-coord-pr.md:417-426`,
`agent-board-coord-pr.md:420-426`): "the reachable set of `tools.opencode.*` is
pinned by the five per-tool allows (worktree create/list/remove, session
rename/move) — nothing else in the namespace". That comment is now partly
fiction: `worktree_create` is in no catalog.

### 1.3 Every place the contract names the native route (and should next name the fallback)

1. `.rulesync/skills/pipeline-kickoff/SKILL.md:33` — the "Worktree + branch"
   bullet: "**Worktree + branch**: `opencode` tool `worktree_create` with name
   `<slug>` … the tool takes only the name: the worktree arrives on **detached
   HEAD**". It documents the mint-after-create degradation ("if
   `worktree_create` ever gains native branch minting…") but has NO sentence for
   `worktree_create` being ABSENT. The `git worktree add --detach <dir>
   <start-point>` fallback feeding the same `kickoff-mint-branch.sh` lands here
   — the mint script already handles detached HEAD with commits
   (`scripts/kickoff-mint-branch.sh:85-90` carries detached commits onto the
   branch by design).
2. `.rulesync/skills/pipeline-kickoff/SKILL.md:40` — the warm bullet
   (`kickoff-warm-location.sh` → `WARMED`/`REJECT`, then `session_move`);
   unchanged by the fallback, but the fallback recipe must still run warm→move.
3. `.rulesync/skills/pipeline-role-coord/SKILL.md:16` (step 0 — names the mint
   step), `:62`+ (`Git` section — sole-committer + worktree-add posture), `:74`
   (Hard rules: "Never call any other opencode tool" — scoped grants list).
4. `.rulesync/skills/boards/SKILL.md:35` — Stage map `Kickoff (rename +
   worktree)` row: "the mint (`worktree_create` + `scripts/kickoff-mint-branch.sh`),
   then the warm script and `session_move`". Single cite-site; it defers to
   `pipeline-kickoff` so the fallback text belongs in `pipeline-kickoff`, with
   this row only touched if wording moves.
5. `.rulesync/skills/agents-sync/references/permissions.md:25,28` (coord /
   board-coord MCP+opencode cells), `:37,:39` (dev cells), `:44` (family
   summary), `:61-62` (MCP prefix rules), friction entries `:96,:100,:104` —
   the 2026-10-26 entry `:96` is the mint-script provenance ("A raw
   `git -C * checkout -b *` grant was rejected"), `:100` the five-row
   provenance. Any contract change must move the matrix rows in the same commit
   (matrix-parity rule, `pipeline-role-coord/SKILL.md:66`).
6. The INERT-row comments in all six coord frontmatter blocks (see 1.2) —
   should be annotated the way the `pipeline_*` rows already are.
7. Third-party `.agents/skills/using-git-worktrees/SKILL.md` already codifies
   the general posture ("Prefer native tools … Step 1b: `git worktree add`
   only when no native tool is available", :10-12,:57-61,:96). It is
   SHA-pinned/vendored (`skills-lock.json`) — cite it, don't edit it.

### 1.4 The two scoped kickoff scripts (call shapes)

- `scripts/kickoff-mint-branch.sh <worktree-dir> <branch>` — linked-worktree
  roots only ("the main checkout is never a mint target", :72), branch MUST
  equal worktree basename (:76), verdicts `MINTED|EXISTS <branch> <sha>` exit 0
  / `REJECT <reason>` exit 1 / usage exit 2. Idempotent; safe on resume.
- `scripts/kickoff-warm-location.sh <dir>` — `WARMED <dir>` exit 0 / `REJECT`
  exit 1; required BEFORE `session_move` (OpenCode v2.1.4 does not boot
  destination location services; `pipeline-kickoff/SKILL.md:40`).
- Shell grants: `bash scripts/kickoff-mint-branch.sh *` /
  `bash scripts/kickoff-warm-location.sh *` on all six coords
  (e.g. `agent-coord-pr.md:92-97`).

---

## 2. FORGEJO MCP WIRING

### 2.1 Agent frontmatter MCP grant shapes (how a grant is expressed)

Two shapes coexist (full law: `.rulesync/skills/agents-sync/references/permissions.md:5,61-62`):

- **Wildcard rows** (13 roles): `- action: admin* / deny` then
  `- action: readonly* / allow`, `- action: global* / allow`,
  `- action: dev* / allow` — verbatim example `agent-dev-deploy-pr.md:180-191`,
  `agent-explore.md:69-80`. Tool ids are `<server-name-with-hyphens>_<tool>`;
  `dev*`/`readonly*`/`global*` match by leading segment, hyphens included.
  ⇒ **A new server named `readonly-forgejo`, `admin-forgejo` or `dev-forgejo` is
  automatically granted (or denied) to: agent-plan, agent-research,
  agent-explore, agent-test, agent-review, agent-fuser, agent-dev-local,
  agent-dev-pr, agent-dev-deploy, agent-dev-deploy-pr, dev, dev-local, dev-pr —
  zero frontmatter edits.**
- **Explicit per-server rows** (coord six-pack + board/reconciler): the coord
  family carries exactly `global-searxng*`, `global-playwright*`,
  `global-renovate*`, `readonly-global-grafana*`,
  `readonly-global-homeassistant*`, `readonly-global-wekan*`
  (`agent-coord-pr.md:55-72`) plus `dev-boards*` (`agent-board-coord-pr.md:442`;
  the plain coord trio do NOT carry dev-boards). `admin*` and all
  cluster-facing `readonly-*` stay denied by their `action:'*'` deny baseline.
  ⇒ **For coords to reach forgejo, new explicit rows must be added to all six
  files** (e.g. `- action: readonly-forgejo* / allow`), twin-parity rule
  respected, positioned before the load-bearing git push tail.
  `agent-board.md:44` and `agent-card-reconcile.md:41` keep `dev-boards*` only.
- Standalone `code`, `code-pr`, `ask`, `planner`, `review`, `debug` carry NO MCP
  rows at all (falls through to machine-global `ask`).

Naming caveat for the plan: the repo convention is
`<priv>-<cluster>-<service>` (AGENTS.md "MCP servers"). The card's literal
names `readonly-forgejo`/`admin-forgejo` omit the cluster segment (the fleet
predecessors are `readonly-gpu-kubernetes`, `readonly-home-wuulf-budget`, …);
`dev-forgejo` fits the tier-less `dev-<service>` pattern exactly. Whatever the
choice, all three spellings are covered by the wildcards for the 13 wildcard
roles.

### 2.2 Client-side declaration (`.opencode/opencode.jsonc:25-155`)

Remote-server entry shape (copy this):

```jsonc
"<name>": {
  "type": "remote",
  "url": "https://<host>/<path>/mcp",
  "oauth": false,               // REQUIRED for credential-free ToolHive endpoints (arm-OAuth 404-discovery trap, :92-102)
  "disabled": false,
  "timeout": { "catalog": 60000, "execution": 60000 }
  // optional: "headers": { "x-litellm-api-key": "Bearer {env:VAR}" }   // gpu-ai-mcp precedent, :141-153
}
```

Precedents: dev fleet `https://mcp.dev.scifi.farm/<path>/mcp` (`:27-83`, paths
`kubernetes-readonly`, `playwright`, `renovate`, `searxng`, `boards`); home
`https://mcp.home-lab.spencerslab.com/<path>/mcp` (`:106-125`).
The machine-global fleet (`~/.config/opencode/opencode.json`, NOT
version-controlled) shows the two URL idioms per cluster: in-cluster direct
`http://mcp-mcp-<name>-headless.default:<port>/mcp` (gpu block) and cross-cluster
`https://mcp.<cluster>.spencerslab.com/<path>/mcp` — cluster names there: grow,
home-lab, infra, monitoring, media, proxy-local, gpu-ai (each with
`kubernetes-readonly|admin`), plus postgres paths `postgres-<db>`,
`argocd`, `kubernetes-readonly`. AGENTS.md: regular-fleet changes are
machine-local edits recorded into AGENTS.md in the same change; project-scoped
servers go in `.opencode/opencode.jsonc` (the wuulf pair's "project-scoped by
owner ruling" comment, `:84-91`).

### 2.3 Cluster-side deployment — ToolHive, NOT a new chart

**Authority: `skills/helm-chart-creation/references/mcp-servers.md`** (642
lines; read it before planning this leg). Hard "Do not" list (:63-70): do NOT
create `charts/<mcp-server>/`, do NOT ship kubectl-apply manifests, do NOT add
ApplicationSet or `ingress.subdomains` proxy entries for an MCP server, do NOT
put service-specific templates in `charts/hivetools/templates/`.

Platform facts:

- `charts/hivetools/` = ToolHive operator + CRDs + MCP servers, deployed on
  EVERY cluster via `charts/base/values.yaml` `charts:` list (`hivetools:`
  entry; base renders `<svc>-charts-appset` → one `<svc>-hivetools`
  Application, ServerSideApply).
- A server = one entry under `mcp.<name>` in `charts/hivetools/values.yaml`
  (all clusters) or under `hivetools.mcp` in
  `services/<svc>/prod/values.yaml` (one cluster — the common case;
  deep-merge, lists replace). Rendered by
  `templates/generic-mcpserver.yaml` into
  `toolhive.stacklok.dev/v1beta1 MCPServer` named `mcp-<name>` in
  `namespace: default`; ingress `mcp-multi-server-ingress`
  (`templates/generic-mcp-ingress.yaml`) auto-routes
  `https://mcp.<subDomain|clusterName>.<domain>/<name>` →
  `mcp-mcp-<name>-proxy:<proxyPort>`, path-strip middleware
  `normalize-mcp-path` (`templates/mcp-middleware.yaml`).
- Required fields: `image` (pinned, never `:latest` in prod),
  `transport` (`streamable-http` | `stdio` — stdio gets ToolHive's proxy
  wrapper; the common `mcp/*` registry images use stdio), `mcpPort`. Optional:
  `env`, `args`, `configFile` (ConfigMap `mcp-<name>-config`), `secrets[]`
  (list-map keyed by Secret NAME — one entry per secret; multi-key secrets ride
  `envFrom.secretRef` in `podTemplateSpec`), `serviceAccount`, `resources`,
  `podTemplateSpec` (container MUST be named `mcp`), `oidc:` (currently
  commented-out fleet-wide since 2026-09).
- Tier precedent (readonly+admin pair, server-side enforcement):
  `mcp-kubernetes-readonly`/`-admin` (`charts/hivetools/values.yaml:105-201`,
  RBAC `templates/rbac-kubernetes-mcp.yaml`, readonly `read_only = true` in
  mounted `config.toml`); grafana (`--disable-write` + Viewer SA token vs
  Admin token — `services/gpu/prod/values.yaml` +
  `services/gpu/prod/templates/secret-grafana-mcp-token.yaml` /
  `secret-grafana-mcp-admin-token.yaml`); HA (`READ_ONLY_MODE=true` env on the
  readonly tier, same token).
- Secrets: ExternalSecret template in `services/<svc>/prod/templates/secret-<name>.yaml`
  (namespace `default`), stores are namespaced SecretStores
  `bitwarden-login`/`bitwarden-fields`/`bitwarden-uri` (see §4), sentinel
  `bitwardenIds.<name>: OVERRIDE_VIA_CUSTOM_VALUES`, real UUID in
  `custom-values/<svc>/prod-values.yaml`.
- In-repo-image precedent: `containers/wekan-mcp` → `ghcr.io/ownyourio/wekan-mcp:v162`
  as `hivetools.mcp.boards` in `services/dev/prod/values.yaml:483-510`
  (streamable-http, `envFrom: secretRef wekan-mcp`, `imagePullPolicy: Always`);
  `containers/renovate-mcp` (stdio bridged by supergateway; `:v84`). gpu hosts
  the 12+5-server fleet (`services/gpu/prod/values.yaml`).
- Cross-cluster target precedent: `GRAFANA_URL` points at the PUBLIC ingress of
  a service living on another cluster; dev's `boards` server reaches WeKan at
  `wekan.spencerslab.com` (URI field of the Bitwarden item). ⇒ hosting a
  forgejo MCP on gpu/infra/dev pointing at a public forge URL is fully precedented.

---

## 3. PR-CHECKLIST END STATE + DEPLOY LOOP — where the end-of-run contract lives

Exact modification targets for items 3 (+5):

- `.rulesync/skills/pipeline-push-pr/SKILL.md` (whole file = the push/PR single
  authority; MUST-loaded by every `-pr` variant):
  - `## PR creation` (:26-30): Route 1 push-options measured IGNORED (cf-178
    D87); Route 2 API single-call form measured WORKING (`POST /pulls` → 201,
    PR #192, D88) but **closed to agent runs by OWNER POLICY, not capability**.
  - `### USER-OWNED by policy` (:80-94): "every `-pr` lane holding those two
    rows can create, update, comment on and even merge a PR; what stops it is
    this contract and rulings 10 + 19". Item 3 of this card (agent-side PR via
    forgejo MCP + PR checklist end state) directly re-opens this policy line.
  - Grant rows the change touches: `curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*`
    + `git credential fill*` (`agent-coord-pr.md:139-144`,
    `agent-board-coord-pr.md:139-144`, `agent-dev-deploy-pr.md:135-140`, and
    the same pair on agent-dev-pr/code-pr).
  - `## -pr testing flow (assumed)` (:126-141) — draft PR = unit tier, ready =
    integration; ledger cards L7-L12.
  - `## Verify after push` (:143-145) + `## Deployment stage hook` (:147-149).
- `.rulesync/skills/pipeline-role-coord/SKILL.md`: step 8 final review (:28),
  step 8b deploy hook (:29 + board note :48-50), step 9 completion/report +
  done-mark (:30), step 10 landing/content gate + cleanup (:31-34), step 11
  friction (:35-44). The PR-ready hand-back phrasing lives in `## Git` (:62).
- `.rulesync/skills/pipeline-role-deploy/SKILL.md`: `## Hand-back` (:29),
  `## Variant split` (:33) — the loop is "expect the initial deployment broken"
  (:16-25), issue → 2-3 options → who-picks → examine.
- `.rulesync/skills/boards/SKILL.md`: Stage map `Deployment` row (:45),
  Release/Review end comment with the `PR: <url> (<state>)` forge line (:560),
  Reconcile-loop deploy follow-up = top-level `agent-dev-deploy-pr` spawn
  (:231), reconciler `prUrl` lookup + always-link law (:250).
- `.rulesync/subagents/agent-dev-deploy-pr.md` (+ alias
  `agent-dev-deploy.md`): the definitions twin-parity rule applies.
- Card-side checklists: the 12-item `Lifecycle` incl. `Deployment`
  (`boards/SKILL.md:22`); a "PR" end state would ride the `Deployment` row and
  the step-9/10 texts — there is no separate PR checklist item today (legacy
  `Human in the Loop` mapping `PR → Deployment`, :58).
- Surface tests that pin today's shapes (must be re-run/updated):
  `tests/agent-perms/surface.sh`, `tests/cf178-pr-lane/surface.sh`,
  `tests/agent-explore/surface.sh`, plus `tests/services/hivetools-kubernetes-mcp-toml.sh`
  (sweeps every `mcp:` entry repo-wide — a new hivetools entry must satisfy it).

---

## 4. FORGEJO-MCP DEPLOY GROUNDING (cluster facts, read-only)

- **ESO: PRESENT everywhere.** Chart `charts/external-secrets-bitwarden/`
  (bitwarden-sdk/b CLI server deployment + SecretStores); enabled per cluster in
  `services/<svc>/prod/values.yaml` `charts:` (dev :94, gpu-ai :25, gpu :315,
  grow :39, home :66, infra :10, media :10, monitoring :8, proxy-backup :36,
  proxy-local :28 + a second `external-secrets-bitwarden-kube-system` instance
  :11 scoped RBAC). Stores are **namespaced `SecretStore`** (NO
  ClusterSecretStore in this repo): `bitwarden-login`, `bitwarden-uri`,
  `bitwarden-fields`, `bitwarden-notes`, `bitwarden-item`
  (`charts/external-secrets-bitwarden/templates/bitwarden-secret-store.yaml:5,19,31,43,60`).
- **cert-manager: PRESENT** as a dependency of `charts/base`
  (`charts/base/Chart.yaml:9`; issuer + wildcard cert templates
  `cert-manager-issuer.yaml`, `cert-manager-wildcard-cert.yaml`, solver token
  via ESO). `cluster-wildcard-cert` is what the MCP ingress TLS uses.
- **ToolHive: PRESENT** on every cluster via base's `charts:` list — see §2.3.
  CRDs group `toolhive.stacklok.dev/v1beta1`, operator `namespace: default`.
- **Namespaces:** all MCP/ESO/forge machinery lives in `namespace: default`
  (hivetools values `namespace: default`; ExternalSecret templates `namespace:
  default`; client URLs `…headless.default…`). The kube-system ESO second
  instance is the only deviation.
- **NetworkPolicy precedent:** exactly one — `external-secret-2-bw-cli`
  (`charts/external-secrets-bitwarden/templates/bitwarden-cli-deployment.yaml:98-110`).
  No CNI-specific policy elsewhere; MCP servers ship NONE.
- **CNI:** not visible from repo files; nothing constrains an in-cluster MCP
  server beyond the RBAC/SecurityContext patterns in `charts/hivetools`.
- **Forge instances (measured today via `GET /api/v1/version`, anonymous):**
  - prod `https://git.spencerslab.com` → **`17.0.2+gitea-1.22.0`**; runs on the
    **infra** cluster as `infra-forgejo-http` (hosts `git` + alias `forgejo` in
    `services/infra/prod/values.yaml:94-99`); chart `charts/forgejo`
    (`values.yaml:47` tag `17.0.2`; Chart.yaml appVersion `15.0.9` is stale
    metadata — the tag governs).
  - dev `https://git.scifi.farm` → **`15.0.10+gitea-1.22.0`**; runs on the
    **dev** cluster as `dev-forgejo-http`
    (`services/dev/prod/values.yaml:152`); SSH `git.scifi.farm:22222`; its
    repo for this org is `CuratedForest/Dev` (per the `dev` git remote).
- **Categories:** `services/{backups,dev,gpu,gpu-ai,grow,home,infra,media,monitoring,personal,proxy-backup,proxy-local,proxy-remote}/prod/`.
  infra already runs hivetools with one postgres MCP (`hivetools.postgresMcp`
  block, `services/infra/prod/values.yaml:327+`); dev runs playwright,
  renovate, searxng, boards under `hivetools.mcp` (`services/dev/prod/values.yaml:260+`).
- **Where the three entries fit (per §2.3 + the repo's MCP recipe):**
  `services/infra/prod/values.yaml` → `hivetools.mcp.forgejo-readonly` +
  `forgejo-admin` (MCPServer names `mcp-forgejo-readonly`/`-admin`, ingress
  routes `mcp.infra.spencerslab.com/forgejo-readonly`, secret template
  `services/infra/prod/templates/secret-forgejo-mcp.yaml` (token via
  `bitwarden-fields` or `bitwarden-login` store), UUIDs
  `custom-values/infra/prod-values.yaml` under `hivetools.bitwardenIds`);
  dev equivalent under `hivetools.mcp.forgejo` on `services/dev/prod/values.yaml`
  (host `mcp.dev.scifi.farm/forgejo`). Then client entries in
  `.opencode/opencode.jsonc` with `oauth: false` + `headers` bearer if the
  server needs the PAT (gpu-ai-mcp's `{env:…}` precedent). The "chart entry +
  ApplicationSet values entry + proxy values entry" trio is EXPLICITLY N/A for
  MCP servers — hivetools owns routing (reference file :262-273). Dev already
  has `services/dev/prod/templates/secret-forgejo-token.yaml` (a Forgejo access
  token Bitwarden PASSWORD item used by the renovate leg — a reusable item).
- **OpenChamber location:** not a cluster workload — it runs INSIDE the Coder
  workspace container (`containers/coder-workspace/workspace-startup.sh:188-190`
  `openchamber serve --foreground --host 0.0.0.0 --port 3000`; version pin +
  UI password in `charts/coder/coder-templates/kubernetes/main.tf:54-57,163,188`).

---

## 5. RUN SHAPE — files the items would touch (frontmatter + sources)

- Forgejo MCP grants needed ONLY in: the six coord sources
  (`agent-coord{,-local,-pr}.md`, `agent-board-coord{,-local,-pr}.md`) if coords
  must reach it (today they reach NO cluster-facing server at all — matrix
  :44 "coord … never touches the cluster"; adding forgejo rows is a doctrine
  change, plan should confirm it's wanted). All 13 wildcard roles auto-cover any
  `readonly-*`/`dev-*`/`global-*` spelling; `admin-forgejo` stays denied for
  every role (`admin*` deny rows, AGENTS.md user-confirmation gate).
- `agent-card-reconcile.md` / `agent-board.md` stay `dev-boards*`-only unless a
  card asks.
- Generated mirrors `.opencode/agents/*.md` regenerate via
  `npx rulesync generate` (verify `--check`); sources + generated commit
  together (AGENTS.md). Never hand-edit mirrors.
- Matrix cells to update in the same change:
  `.rulesync/skills/agents-sync/references/permissions.md` (coord :25,
  board-coord :28, MCP-law paragraph :61-62) — "a permission-block change is
  only done when its matrix row moved too" (:96 lesson).

## 6. What only the owner can answer

1. The verbatim forgejo-mcp guide / which image: Forgejo **native** `/mcp`
   (17.0.2 may serve it behind an `OTHER` config toggle — needs upstream docs,
   i.e. research) vs a third-party `forgejo-mcp` container vs an in-repo
   `containers/forgejo-mcp` (wekan-mcp pattern). The repo carries zero
   `forgejo-mcp` references today.
2. Minting the Bitwarden item for the forge PAT (which identity: the `dev`
   git-credential PAT already API-valid per cf-178 D10, or a new scoped token)
   and its UUID(s) for `custom-values/`.
3. Whether agent-side PR creation (Route 2 / forgejo MCP) is released from the
   `pipeline-push-pr` USER-OWNED policy, and whether the `-pr` curl/credential
   rows get narrowed in exchange (rulings 10+19 pending owner decision).
4. Whether coords gain ANY forge MCP row (cluster-facing doctrine line), and
   the final server names (`readonly-forgejo` vs convention-per
   `readonly-infra-forgejo`, `dev-forgejo` vs `dev-forge`).
5. Whether the dev forge instance (v15.0.10, hosts `CuratedForest/Dev`, not
   this repo) should host a `dev-forgejo` MCP at all.

## 7. Commands / probes run (evidence)

- `webfetch` GET `https://git.spencerslab.com/api/v1/version` →
  `{"version":"17.0.2+gitea-1.22.0"}` (anonymous, read-only).
- `webfetch` GET `https://git.scifi.farm/api/v1/version` →
  `{"version":"15.0.10+gitea-1.22.0"}`.
- Repo reads/greps per the citations above; `git remote -v` /
  `git branch --show-current` (read-only). No cluster MCP calls were needed —
  every cluster fact above is grounded in tracked files or the two public
  version endpoints; the reachable `readonly-*-kubernetes` servers (gpu, dev,
  grow, home, infra, media, monitoring, proxy-local) stand ready for the plan
  to verify live MCPServer/ingress state post-deploy.
