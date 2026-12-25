# AD-478 C14 — Global-config audit (`~/.config/opencode/opencode.json`)

Read-only scan on 2026-12-23. The file was **read, never written**; no
secret values are recorded below (only key names, counts, server/agent
names, and the one dead `baseURL` the chunk requires flagging).
No `~/.config/` file was edited, moved, or deleted by this run.

## Live census (re-derived, not copied from `AGENTS.md`)

Live file at scan time: `33036` bytes, `1264` lines, mtime
`2026-12-23 09:42` — byte-identical in size/mtime to the C01 §7 census,
so **no drift since C01**. Six `.bak`/backup files sit beside it
(`opencode.json.bak-*`, `opencode.json.openchamber.backup`,
`opencode.json.pre-*.bak`); none was opened.

Top-level keys (13, in file order):

| Key | Census | Classification |
|---|---|---|
| `$schema` | string (`https://opencode.ai/config.json`) | KEEP-MIGRATE — move with the file's surviving keys into project config; harmless either way |
| `auto_collapse_reasoning` | `true` | OWNER-DECIDE — personal display preference; migrate only if the owner wants it project-wide |
| `terminal_command_display` | `"expanded"` | OWNER-DECIDE — display preference, as above |
| `code_edit_display` | `"expanded"` | OWNER-DECIDE — display preference, as above |
| `permissions` | 71 rows (list of `{action, resource, effect}` dicts) | KEEP-MIGRATE — the universal-default-first policy array; project config already carries its own, so owner decides whether to merge or keep machine-only |
| `mcp` | 39 servers (see §1) | KEEP-MIGRATE — regular fleet; owner decides per Q11 whether to migrate into `.opencode/opencode.jsonc` or keep machine-local |
| `disabled_providers` | 5: `kilo`, `llama`, `opencode`, `spencerslab`, `gpu-moe` | REMOVE (with `gpu-moe`) / OWNER-DECIDE for the other four — `gpu-moe` is dead (see §2); the rest are provider disables, owner-owned |
| `providers` | 1 provider: `gpu-moe`, 67 model rows (see §2) | REMOVE — dead endpoint; no live referent |
| `default_agent` | `"plan"` | OWNER-DECIDE — points at a built-in profile, not the retired SDLC fleet; migrate only if wanted project-wide |
| `skills` | 3 paths (see §3) | KEEP-MIGRATE — two are repo paths (`./.agents/skills`, `skills/`); the third is a machine-local home-assistant checkout path, OWNER-DECIDE |
| `compaction` | `{buffer: "5%", keep: {tokens: 30000}, auto: true}` | KEEP-MIGRATE — compaction behaviour the project override already mirrors; owner confirms single home |
| `plugins` | 1 entry: OpenChamber plugin path under `~/.config/openchamber/plugins/` | KEEP-MIGRATE — machine-local by nature; do not project-migrate |
| `experimental` | `{mcp_skills: false, mcp_apps: true}` | OWNER-DECIDE — feature flags, owner-owned |

`agents`: **no `agents` block exists at all** in the live file
(`grep '"agents"'` = 0 hits). There are therefore **0 agents to census**
by mode — the chunk's "18 agents by mode" expectation describes
Scout 2 §4's earlier snapshot, not live disk (see §4).

## 1. MCP servers — 39, by cluster/tier

All 39 entries share the same key shape (`type`, `url`, `timeout`,
`disabled`); URLs are not restated here. Tier counts: `readonly` 24,
`admin` 12, tier-less `global` 3.

| Cluster | Servers |
|---|---|
| gpu | `readonly-gpu-kubernetes`, `admin-gpu-kubernetes`, `readonly-gpu-postgres-coder`, `readonly-gpu-postgres-flowise`, `readonly-gpu-postgres-langflow`, `readonly-gpu-postgres-n8n`, `readonly-gpu-postgres-open-webui`, `readonly-gpu-postgres-supabase` (8) |
| home | `readonly-home-kubernetes`, `admin-home-kubernetes`, `readonly-home-postgres-immich`, `readonly-home-postgres-postiz`, `readonly-home-postgres-rallly`, `readonly-home-postgres-paperless` (6) |
| grow | `readonly-grow-kubernetes`, `admin-grow-kubernetes`, `readonly-grow-postgres-assistant`, `readonly-grow-postgres-assistant-sensors` (4) |
| infra | `readonly-infra-kubernetes`, `admin-infra-kubernetes`, `readonly-infra-postgres-keycloak` (3) |
| media | `readonly-media-kubernetes`, `admin-media-kubernetes`, `admin-media-argocd` (3) |
| monitoring | `readonly-monitoring-kubernetes`, `admin-monitoring-kubernetes` (2) |
| proxy-local | `readonly-proxy-local-kubernetes`, `admin-proxy-local-kubernetes` (2) |
| ai-gpu | `readonly-ai-gpu-kubernetes`, `admin-ai-gpu-kubernetes` (2) |
| global (tier-less + utilities) | `global-playwright`, `global-searxng`, `global-renovate`, `readonly-global-homeassistant`, `admin-global-homeassistant`, `readonly-global-wekan`, `admin-global-wekan`, `readonly-global-grafana`, `admin-global-grafana` (9) |

No dev-cluster servers live here — those are in the project
`.opencode/opencode.jsonc`. Classification: **KEEP-MIGRATE** as a fleet;
the decision to move them into project config (vs. keep machine-local)
is the owner's under Q11.

## 2. Providers — `gpu-moe` only, 67 rows, dead endpoint

`providers` contains exactly one provider, `gpu-moe`
(`package: aisdk:@ai-sdk/openai-compatible`, display name `GPU-MoE`),
with **67 model rows** and `settings.baseURL` =
`https://llama-moe.spencerslab.com/v1` (plus `headerTimeout` /
`chunkTimeout` of 7200000 ms). That host is **dead**: `llama-moe` was
retired fleet-side in cf-160 (2026-11-28, batched Q7); the sole public
llama host is now `llama.spencerslab.com` under the project `gpu-llama`
provider. Classification: **REMOVE** (provider + its
`disabled_providers` entry) — owner leg only. There is **no `gpu-ai`
row** in this file (see §4).

## 3. Skills, compaction, plugins

- `skills`: 3 paths — `/home/coder/CuratedForest.com/content/tech/home-assistant`
  (machine-local, OWNER-DECIDE), `./.agents/skills` and `skills/`
  (repo paths, KEEP-MIGRATE). Scout 2 §4 recorded 4 paths; the live
  file has 3. Recorded as drift, not silently corrected.
- `compaction`: `buffer: "5%"`, `keep.tokens: 30000`, `auto: true`
  (KEEP-MIGRATE; see table).
- `plugins`: 1 entry — the OpenChamber plugin under
  `~/.config/openchamber/plugins/` (KEEP-MIGRATE = keep machine-local).

## 4. Scout 2 §4 discrepancies — record corrections awaiting owner approval

Flagged, **not fixed** in this run (chunk law: do not "fix" the
`AGENTS.md` record here; correction waits on the owner's Q11 answer):

1. **Agent mode split.** Scout 2 §4 recorded an 18-agent `agents` block
   split 9 `mode: all` / 2 `primary` / 7 `subagent`, contradicting the
   `AGENTS.md` record (18 ids at `mode: all` plus eight subagents; brief
   said 19). Live disk now has **no `agents` block at all** — the
   retired SDLC fleet is already gone from the file, so the split
   discrepancy is moot on disk but the `AGENTS.md` prose still
   describes it as a retired-owner-side fleet. The record correction
   (from `.rulesync/rules/overview.md`) is an owner leg; see
   `OWNER-LEGS.md` step 4.
2. **Absent `gpu-ai` row.** Scout 2 §4 / C01 §7 found no `gpu-ai` row
   in this file, while the cf-205 C15 `AGENTS.md` record describes a
   machine-local `gpu-ai` row diverging from the project config. Live
   scan confirms: still absent. The record's divergence claim is stale
   and stays uncorrected pending owner approval.

## 5. What this run removed

**Nothing.** This run removed nothing, edited nothing under
`~/.config/`, and changed no generated surface. The only writes are
`.gitattributes`, `tests/gitattributes/surface.sh`, this audit, and
`OWNER-LEGS.md`. Removal of the global file is owner-only.
