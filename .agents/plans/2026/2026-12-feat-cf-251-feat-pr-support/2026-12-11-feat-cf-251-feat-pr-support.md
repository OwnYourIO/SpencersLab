# PLAN: -pr support — worktree route, Forgejo MCP access, PR-checklist end state, forgejo-mcp deploy
feature: 2026/2026-12-feat-cf-251-feat-pr-support
card: `CARD.yaml` — BOARD RUN (card 251, `83kfMKzd5BtohTnP3`). Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal
Make the `-pr` agent lane work end to end: an explicit, non-stalling worktree-mint route at kickoff; Forgejo MCP access (readonly/admin/dev endpoints deployed behind ToolHive on infra + dev, wired into agent permissions and client config); and a new end-of-run shape where remaining questions and friction ride the PR as check boxes, Deployment means builds+tests green, the deploy fixer verifies with a route-back-to-coord on unclear fixes, and unanswered questions land on the PR with a self-selection after the 15-minute window.

## Out of scope
- ~~ToolHive operator bump~~ — **IN per owner ruling 2026-12-11 (OQ-2)**: the operator + CRDs bump to ≥0.63.0 lands inside C02; #6684 is fixed fleet-side and no `protocol: legacy` client workaround ships anywhere.
- Fleet-wide OIDC re-enable (beyond what C02's admin posture needs); forgejo 17.0.3 / 15.0.13 patch bumps; renovate tracking of the forgejo-mcp image — all follow-up candidates.
- Two-namespace isolation for the MCP tiers (lab is flat `default`; token scopes are the boundary — recorded in DECISIONS, confirmed by OQ-4).
- Merging to `main` / ArgoCD sync — human-owned per AGENTS.md; this plan ends at the pushed branch + PR (per the released policy this plan asks to ratify).
- Splitting the card into follow-up cards mid-run: **decided NO** — items 1–5 interlock (item 2's grants ride item 4's deploy; item 3's end state reads the endpoints item 2 deploys). One plan, one branch; follow-up *candidates* are recorded for the coord's end-of-run friction round (Inbox cards with `parent_id` + `fixes` lineage per the boards skill, if the owner asks for them).

## Ground rules carried from RESEARCH.md (measured — binding)
- No native Forgejo MCP; ToolHive + stdio `forgejo-mcp` stands. Image pin: `git.b4mad.industries/agentic-forges/forgejo-mcp:v3.7.1@sha256:a994aa5100a5dba31b90840c963e67f7c6896d1349a077ddbbeb0e515588bba4`, **amd64-only** (nodeSelector), uid 65532, `/tmp` emptyDir with `readOnlyRootFilesystem`. Canonical registry only — the Codeberg/GitHub mirrors stopped publishing images.
- 174 tools, verb names — CI guard is a **verb allow-list** (`^(list|get|search|check|download)_` + non-empty + pinned count), per RESEARCH Appendix A. Read tier = **73** (80 read verbs − 4 card exclusions − 3 `download_*`); dev tier = **69** (73 − 4 v16-only Actions tools: `list_action_run_jobs`, `get_action_job_logs`, `list_action_run_artifacts`, `get_action_artifact`).
- ESO path is **Path B** (webhook + `bw serve`, `bitwarden-login`/password item) — NO bitwarden-sdk-server, NO cert-manager work.
- ToolHive operator is **v0.56.0** fleet-wide (< the #6684 fix in v0.63.0) → **owner ruling 2026-12-11 (OQ-2): C02 bumps the operator + CRDs charts to ≥0.63.0**; the fix lands fleet-side, so the filtered servers speak the modern envelope and the client entries carry **no** `protocol: legacy` key.
- The shared `mcp-multi-server-ingress` auto-routes **every** enabled server unauthenticated → the admin instance needs an explicit **ingress opt-out** (new `noIngress` chart flag) + NetworkPolicy, per the card's "off any Ingress" constraint.
- Cluster object names `forgejo-readonly` / `forgejo-admin` (infra) and `forgejo` (dev); **client** names `readonly-forgejo` / `admin-forgejo` / `dev-forgejo` (the card's literals; they fit the `readonly*`/`admin*`/`dev*` prefix rules — two naming namespaces, never conflated).
- Read-token scopes: `read:user, read:repository, read:issue, read:notification, read:organization, read:package` (+`read:misc` verify) — the scopes are the real boundary; the filter is hygiene.

## Commands
Validation commands (agent-test writes suites from these; dev runs, review re-runs). `export PATH=$HOME/.local/bin:$PATH` first (helm lives there — without it suites mass-skip).
- regen: `npx rulesync generate` then `npx rulesync generate --check` (sources + generated commit together; mirrors never hand-edited)
- new suite: `bash tests/services/forgejo-mcp.sh` (C02/C03 cluster+client contract, incl. the toolsFilter verb guard)
- existing sweeps (must stay green): `bash tests/services/hivetools-kubernetes-mcp-toml.sh`, `bash tests/services/dev-mcp-fleet.sh t6 t7 t8 t11` (SEQUENTIAL, never parallel with other suites), `bash tests/agent-perms/surface.sh`, `bash tests/standalone-agents/surface.sh`, `bash tests/cf178-pr-lane/surface.sh`, `bash tests/pipeline-push-pr/surface.sh`, `bash tests/kickoff-branch/surface.sh && bash tests/kickoff-branch/script.sh`, `bash tests/coord-inwork/surface.sh`, `bash tests/agent-dev-deploy/surface.sh`, `bash tests/cf96-lifecycle/surface.sh`, `bash tests/cf96-deploy/surface.sh`
- new suite: `bash tests/cf251-pr-endstate/surface.sh` (C04 contract needles: PR end-state, question-timeout, deploy route-back)
- renders (offline, /tmp/opencode copy after `helm dependency update` — the suites encapsulate this): `helm lint charts/hivetools`, `helm template charts/hivetools` + infra/dev umbrella renders with their custom-values
- quality: `npx aislop ci --changes`
- parity greps: every `OVERRIDE_VIA_CUSTOM_VALUES` under `hivetools.bitwardenIds` matched 1:1 by a `custom-values/{infra,dev}/prod-values.yaml` UUID.
- C05 additions (2026-12-12 fold): `bash tests/services/forgejo-mcp.sh` re-pinned legs (t1–t4, t6–t9, t11 per chunks/C05.md), `bash tests/kickoff-branch/surface.sh` (m4 mutant re-armed to `global-forgejo*`), and the name-hygiene grep: `grep -rn 'admin-forgejo\|forgejo-admin'` must return hits only under `.agents/plans/**` history, the forge-app `forgejo-admin` initial-admin key (`charts/forgejo`/`custom-values`, unrelated), and `tests/services/forgejo-lfs.sh` (forge-context).

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Worktree-mint route explicit in the contract (Item 1) | M | 1 | [] | — |
| C02 | forgejo-mcp cluster deploy: operator bump, hivetools entries, secrets, netpol, ingress opt-out (Items 2+4) | L | 1 | [] | — |
| C03 | Client wiring + agent grants + AGENTS.md table (Item 2) | M | 2 | [C02] | client URLs + parity tests read C02's rendered object names/UUID keys; grant rows are inert before the servers exist |
| C04 | PR-checklist end state + deploy loop + question timeout (Items 3+5) | L | 2 | [C02, C03] | contract names the `readonly-forgejo` server + the deployed endpoints; CI-green verification leg needs the server entry to exist |
| C05 | Write-tier rename to `global-forgejo` + ingress exposure (owner directive 2026-12-12, post-merge follow-up) | M | 3 | [C04] | C04's merged work is the baseline the rename rewrites (client entries, netpol, docs, test pins all landed through it); the fold rides the re-anchored branch |

## Wave order
1. C01, C02 (independent; run in id order — C01 touches `.rulesync` skills/subagent comments, C02 touches charts/services; zero file overlap) — DONE, merged as PR #260 (squash `9887086f7`)
2. C03 (touches the six coord subagent sources again — sequential after C01's comment edits), then C04 (contract skills + deploy definitions + surface re-pins) — DONE, same PR
3. C05 (owner directive 2026-12-12, folded into the plan 2026-12-12: rename + exposure on the re-anchored branch; tests-first re-pin to `test_session`, then dev, then its own PR through the ratified Route 2 flow)

## Run-shape notes (this run follows its own new shape)
Lifecycle checked through `Deployment`; HITL stops at `Final Review` and `Deployment`. After final review: this is a board run with `Deployment` checked → the deploy follow-up is the reconciler's TOP-LEVEL `agent-dev-deploy-pr` spawn per the boards Stage map (C04 rewrites that very contract — the run executes the post-C04 shape). This run's PR (once pushed under `pipeline-push-pr`) carries the C04-style end-state: Open-questions + Friction check boxes, builds+tests verified via `readonly-forgejo`. Agent PR **create/update/comment** on the ticket branch is released to `Deployment`-checked `-pr` runs by **owner ruling 2026-12-11 (OQ-3)**; **merge and `main` stay human-owned unconditionally**. The deploy fixer's post-sync smoke leg re-verifies the WHOLE ToolHive fleet on the bumped operator (C02 AC9) — the bump's accepted blast radius is closed by that receipt, red answers are an owner rollback call, never a silent keep.

**C05 fold (2026-12-12)**: mid-Deployment-HITL the owner ruled the write tier renamed to `global-forgejo` everywhere, EXPOSED on the shared ingress, `noIngress` dropped from the entry (flag stays chart-supported), NetworkPolicy kept as belt with the renamed selector + a Traefik-plane leg, UUIDs standing, and reach carried by the tier-less name through the wildcard roles' `global*` family allow (measured: the coord family's cf-126 grants are per-server name globs and do NOT reach the write tier — no new rows, per the ruling). C05 rides the re-anchored branch on its own commit set + follow-up PR (C04's ratified Route 2 flow); **the Deployment-stage AC9 fleet-smoke receipt fires once, after C05's PR merges and ArgoCD syncs**, covering bump + rename + exposure as one final-state read.

## Risks / assumptions
- **Owner legs this plan cannot execute** (OQ-5 + OQ-9, ruled 2026-12-11): the owner provisions a **NEW distinct Forgejo machine user** (owner-chosen name — not the existing `dev` git-credential user) carrying three scoped PATs, records each as a Bitwarden LOGIN item, and supplies the three UUIDs for `custom-values/{infra,dev}` at C02 close. Missing UUIDs keep the sentinel-parity check red → C02 cannot be `done`.
- **Operator bump blast radius** (accepted by the OQ-2 ruling): the hivetools chart ships to every cluster via base with no per-cluster canary. C02's offline legs pin render + operator-image + CRD-shape; the LIVE fleet smoke (every existing MCPServer Ready, catalogs answering, incl. the filtered forgejo tiers on the modern envelope) is the Deployment-stage receipt per AC9. A red smoke is an owner-visible rollback decision.
- k3s/flannel NetworkPolicy enforcement is plausible-unproven (no pod-exec) — the admin posture therefore never *relies* on the netpol: the ingress opt-out + write-token scope carry it; netpol is belt.
- The 15-minute question window is evaluated by the reconciler's hourly tick — actual self-select latency is 15 min … next tick; the owner ruled (OQ-10) to re-enable a tighter schedule themselves — **owner leg**, recorded in DECISIONS.
- `rulesync generate` may rewrite unrelated generated surfaces if sources drifted — dev must diff the output (agents-sync lesson).

## Open questions
RESOLVED 2026-12-11 — the batched round returned; OQ-2 (operator bump now) and OQ-9 (new machine user) CHANGED from best guess. The full ruling set is appended in `DECISIONS.md` ("Rulings — 2026-12-11 batched round"); no open question remains that gates planning. Two owner legs stay open by nature (PAT/machine-user mint; reconciler schedule) and are tracked there.
